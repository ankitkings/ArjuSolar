# A task with a direction. The flow is always the same:
#   Requested -> Assigned to a team member -> (he does the first part) -> (he finishes it, and the system settles it)
#   extra_items : needed items listed -> items collected from the stock -> fitted at the site: the parts leave the stock and the price goes on the bill
#   item_return : items to take back listed -> collected from the client -> received at the store: good items go back to the stock, the bill goes down, money is paid back
class WorkOrder < ApplicationRecord
  KINDS = { "extra_items" => "Extra items added later", "item_return" => "Item returned by a client", "item_replace" => "Item replacement" }.freeze
  ICONS = { "extra_items" => "🧰", "item_return" => "↩️", "item_replace" => "🔄" }.freeze
  FIRST_STEP = { "extra_items" => "Items collected from the stock", "item_return" => "Collected from the client", "item_replace" => "New items collected from the stock" }.freeze
  LAST_STEP = { "extra_items" => "Fitted at the site and put on the bill", "item_return" => "Received at the store and settled", "item_replace" => "Old item taken back, new item fitted and settled" }.freeze

  belongs_to :service_request
  belongs_to :assignee, class_name: "TeamMember"
  has_many :items, class_name: "WorkOrderItem", dependent: :destroy
  has_many :events, -> { order(:id) }, class_name: "WorkOrderEvent", dependent: :destroy
  has_many :payment_returns

  scope :in_progress, -> { where(status: %w[assigned collected]) }

  validates :kind, inclusion: { in: KINDS.keys }
  validate { errors.add(:base, "Add at least one item.") if items.reject(&:marked_for_destruction?).empty? }

  def self.create_for!(kind:, request:, rows:, assignee:, creator:, note: nil, give_back: true, refund_mode: nil)
    transaction do
      order = new(kind: kind, service_request: request, assignee: assignee, creator_name: creator[:name], creator_kind: creator[:kind], creator_id: creator[:id],
                  note: note.to_s.strip.first(300).presence, give_back: give_back, refund_mode: refund_mode)
      rows.each { |item, qty, price, condition, old_item, old_qty, charge| order.items.build(catalog_item: item, quantity: qty, unit_price: price, condition: condition, replaces_item: old_item, replaces_quantity: old_qty, charge_anyway: !!charge) }
      order.save!
      order.log!("Task created by #{creator[:name]} and assigned to #{assignee.name}. #{order.needed_text}", creator[:name])
      order
    end
  end

  def kind_label = KINDS[kind]
  def icon = ICONS[kind]
  def extra? = kind == "extra_items"
  def replace? = kind == "item_replace"
  def needs_stock? = extra? || replace?       # the items leave the stock
  def active? = %w[assigned collected].include?(status)
  def done? = status == "done"
  def cancelled? = status == "cancelled"
  def needed_text = "#{extra? ? 'Items needed' : (replace? ? 'To replace' : 'Items to take back')}: #{items.map(&:to_s).to_sentence}."

  # what must be done next
  def next_action
    case status
    when "assigned" then FIRST_STEP[kind]
    when "collected" then LAST_STEP[kind]
    end
  end

  def short_items
    return [] unless needs_stock?
    items.select { |i| i.catalog_item.tracks_stock? && i.catalog_item.available_quantity < i.quantity }
  end

  def log!(text, actor)
    events.create!(text: text.to_s.first(255), actor: actor)
    request = service_request
    request.updates.create!(status: request.status, progress: request.progress, note: "[Task ##{id}: #{kind_label}] #{text}".first(500))
  end

  # ----- the steps -----
  def first_step!(by:)
    raise ArgumentError, "This task is not waiting for this step." unless status == "assigned"
    if short_items.any?
      raise ArgumentError, "Not enough in stock: #{short_items.map { |i| "#{i.catalog_item.name} (needs #{format('%g', i.quantity)}, #{format('%g', [i.catalog_item.available_quantity, 0].max)} free)" }.to_sentence}. Order or receive the parts first."
    end
    update!(status: "collected", collected_at: Time.current, collected_by: by)
    log!("#{FIRST_STEP[kind]} (#{by}).", by)
  end

  # rows: [[work_order_item, quantity, price, condition], ...] as confirmed by the person who did it (quantities may differ from the plan)
  def finish!(by:, confirmed: nil)
    raise ArgumentError, "Do the first step before this one." unless status == "collected"
    transaction do
      list = (confirmed.presence || items.map { |i| [i, i.quantity, i.unit_price, i.condition, i.replaces_quantity] }).select { |_, qty, _, _| qty.to_d.positive? }
      raise ArgumentError, "Nothing is left to settle: every quantity is empty." if list.empty?

      if replace?
        since = InstalledItems.for_request(service_request)[:since]
        changes = SiteItemChange.replace_items!(request: service_request, by: by, note: note,
                                                rows: list.map { |i, qty, _price, condition, old_qty| [i.replaces_item, (old_qty.presence || i.replaces_quantity || 1).to_d, condition || "damaged", i.catalog_item, qty.to_d, replacement_price(i, since)] })
        charged = changes.select { |c| c.kind == "added" }.sum(&:total)
        summary = "#{items.map(&:to_s).to_sentence} replaced. #{charged.positive? ? "#{Rupees.display(charged)} went on the client's bill." : 'No charge (free replacement).'}"
      elsif extra?
        changes = SiteItemChange.add_items!(request: service_request, rows: list.map { |i, qty, price, _| [i.catalog_item, qty.to_d, price || i.catalog_item.unit_price] }, by: by, note: note)
        summary = "#{changes.map(&:to_s).to_sentence} fitted. #{Rupees.display(changes.sum(&:total))} went on the client's bill and the parts left the stock."
      else
        creator = { name: creator_name, kind: creator_kind, id: creator_id, approved: creator_kind == "admin" }
        outcome = SiteItemChange.return_items!(request: service_request, by: by, note: note, give_back: give_back, mode: refund_mode.presence || "bank_transfer", requester: creator,
                                               rows: list.map { |i, qty, price, condition| [i.catalog_item, qty.to_d, price || SiteItemChange.billed_price(service_request, i.catalog_item), condition || "good"] })
        outcome.refund&.update_columns(work_order_id: id)
        summary = "#{outcome.changes.map(&:to_s).to_sentence} received. " \
                  "#{outcome.credit.positive? ? "The bill went down by #{Rupees.display(outcome.credit)}. " : ''}" \
                  "#{outcome.refund ? "A payment return of #{Rupees.display(outcome.refund.amount)} #{outcome.refund.status == 'approved' ? 'goes to the cashier' : 'waits for the admin'}." : 'No money has to be paid back.'}"
      end
      update!(status: "done", done_at: Time.current, done_by: by, result: summary.first(255))
      log!("#{LAST_STEP[kind]} (#{by}). #{summary}", by)
    end
  end

  # Inside the warranty of the old item the replacement is free (unless the admin chose to charge); otherwise the price set when the task was made
  def replacement_price(order_item, since_map)
    old = order_item.replaces_item
    covered = old && ItemWarranty.active?(old, since_map[old.id])
    return 0.to_d if covered && !order_item.charge_anyway
    (order_item.unit_price || order_item.catalog_item.unit_price).to_d
  end

  def reassign!(member, by:)
    raise ArgumentError, "A finished task cannot be given to someone else." unless active?
    old = assignee
    update!(assignee: member)
    log!("Given to #{member.name} by #{by}#{" (before: #{old.name})" if old && old != member}.", by)
  end

  def cancel!(by:)
    raise ArgumentError, "A finished task cannot be cancelled." unless active?
    update!(status: "cancelled", cancelled_at: Time.current)
    log!("Task cancelled by #{by}.", by)
  end
end
