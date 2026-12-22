# What changed at a client's site after the installation:
#   added    - an extra item was fitted. It leaves the stock and its price is added to the client's bill.
#   returned - an item was taken back from the client. If it is in good condition it goes back into the stock.
# Both belong to the client's job, so they show on the client's account, on the bill and in the client portal.
class SiteItemChange < ApplicationRecord
  KINDS = { "added" => "Extra item added", "returned" => "Item returned" }.freeze
  CONDITIONS = { "good" => "Good: back to stock", "damaged" => "Damaged / faulty: not added to stock" }.freeze

  belongs_to :service_request
  belongs_to :catalog_item
  belongs_to :replaces_item, class_name: "CatalogItem", optional: true   # a fitted item that replaced another one

  scope :added, -> { where(kind: "added") }
  scope :returned, -> { where(kind: "returned") }

  validates :kind, inclusion: { in: KINDS.keys }
  validates :quantity, numericality: { greater_than: 0 }
  validates :unit_price, numericality: { greater_than_or_equal_to: 0 }
  validates :condition, inclusion: { in: CONDITIONS.keys }, allow_nil: true
  validates :happened_on, presence: true

  def kind_label = KINDS[kind]
  def total = quantity.to_d * unit_price.to_d
  def to_s = "#{format('%g', quantity)} × #{catalog_item.name}"

  # rows: [[catalog_item, quantity, price], ...]. Raises ArgumentError with a plain message when it cannot be done.
  def self.add_items!(request:, rows:, by:, note: nil)
    payment = request.payment
    raise ArgumentError, "This client has no bill amount yet, so the extra items cannot be added to it." unless payment&.amount_due

    rows.each do |item, qty, _|
      next unless item.tracks_stock?
      free = item.available_quantity
      raise ArgumentError, "#{item.name}: only #{format('%g', [free, 0].max)} #{item.unit} in stock, but #{format('%g', qty)} are needed. Receive stock first." if free < qty
    end

    transaction do
      changes = rows.map do |item, qty, price|
        item.add_stock!(-qty, kind: "used", note: "Extra item added at #{request.name}'s site (request ##{request.id})", request: request) if item.tracks_stock?
        create!(service_request: request, catalog_item: item, kind: "added", quantity: qty, unit_price: price, unit_cost: item.cost_price,
                happened_on: Date.current, note: note.to_s.strip.presence, creator_name: by)
      end
      total = changes.sum(&:total)
      payment.update!(amount_due: payment.amount_due + total)
      payment.refresh_status!      # a bill that was paid in full is open again for the extra amount
      request.updates.create!(status: request.status, progress: request.progress,
                              note: "Extra items added at the site by #{by}: #{changes.map(&:to_s).to_sentence}. #{Rupees.display(total)} was added to the client's bill (now #{Rupees.display(payment.amount_due)})." \
                                    "#{" #{note.to_s.strip}" if note.present?}")
      changes
    end
  end

  # Replacements. rows: [[old_item, old_qty, old_condition, new_item, new_qty, price_each], ...]
  # the new items leave the stock; an old item in good condition goes back into the stock, a damaged or faulty one is only recorded;
  # a price of 0 means free (a warranty replacement), a price above 0 goes on the client's bill
  def self.replace_items!(request:, rows:, by:, note: nil)
    charge = rows.sum { |_, _, _, _, new_qty, price| new_qty.to_d * price.to_d }
    payment = request.payment
    raise ArgumentError, "This client has no bill amount yet, so a paid replacement cannot be added to it. Make it free, or add it to the quotation." if charge.positive? && !payment&.amount_due

    rows.each do |_, _, _, new_item, new_qty, _|
      next unless new_item.tracks_stock?
      free = new_item.available_quantity
      raise ArgumentError, "#{new_item.name}: only #{format('%g', [free, 0].max)} #{new_item.unit} in stock, but #{format('%g', new_qty)} are needed. Receive stock first." if free < new_qty
    end

    transaction do
      changes = []
      rows.each do |old_item, old_qty, condition, new_item, new_qty, price|
        new_item.add_stock!(-new_qty, kind: "used", note: "Fitted in place of #{old_item.name} at #{request.name}'s site (request ##{request.id})", request: request) if new_item.tracks_stock?
        old_item.add_stock!(old_qty, kind: "received", note: "Taken back from #{request.name}, replaced by #{new_item.name} (request ##{request.id})", request: request) if condition == "good" && old_item.tracks_stock?
        changes << create!(service_request: request, catalog_item: old_item, kind: "returned", quantity: old_qty, unit_price: 0, unit_cost: old_item.cost_price, condition: condition,
                           happened_on: Date.current, note: ["Replaced by #{new_item.name}", note.to_s.strip.presence].compact.join(". "), creator_name: by)
        changes << create!(service_request: request, catalog_item: new_item, replaces_item: old_item, kind: "added", quantity: new_qty, unit_price: price, unit_cost: new_item.cost_price,
                           happened_on: Date.current, note: ["Replaces #{old_item.name}", note.to_s.strip.presence].compact.join(". "), creator_name: by)
      end
      if charge.positive?
        payment.update!(amount_due: payment.amount_due + charge)
        payment.refresh_status!
      end
      pairs = rows.map { |old_item, old_qty, _, new_item, new_qty, _| "#{format('%g', old_qty)} × #{old_item.name} → #{format('%g', new_qty)} × #{new_item.name}" }
      text = "Items replaced at the site by #{by}: #{pairs.to_sentence}. "
      text += charge.positive? ? "#{Rupees.display(charge)} was added to the client's bill. " : "No charge (free replacement). "
      back = rows.select { |old_item, _, cond, _, _, _| cond == "good" && old_item.tracks_stock? }
      text += back.any? ? "The old items in good condition are back in the stock. " : "The old items were not added to the stock. "
      text += note.to_s.strip if note.present?
      request.updates.create!(status: request.status, progress: request.progress, note: text.strip)
      changes
    end
  end

  # what the client paid for this item: a part fitted later, else the price on the quotation, else the price list
  def self.billed_price(request, item)
    later = added.where(service_request_id: request.id, catalog_item_id: item.id).order(:id).last&.unit_price
    quoted = request.accepted_quote&.quote_items&.find { |q| q.catalog_item_id == item.id }&.unit_price
    later || quoted || item.unit_price
  end

  Outcome = Struct.new(:changes, :credit, :refund, :due_now, keyword_init: true)

  # rows: [[catalog_item, quantity, price, condition], ...]   (price = what the client gets back for one)
  # 1. good items go back into the stock
  # 2. the client's bill goes down by the value of the items
  # 3. money the client had already paid beyond the new bill becomes a payment return (for the admin to approve)
  def self.return_items!(request:, rows:, by:, note: nil, give_back: true, mode: "bank_transfer", requester: {})
    payment = request.payment
    transaction do
      changes = rows.map do |item, qty, price, condition|
        item.add_stock!(qty, kind: "received", note: "Returned by #{request.name} (request ##{request.id})", request: request) if condition == "good" && item.tracks_stock?
        create!(service_request: request, catalog_item: item, kind: "returned", quantity: qty, unit_price: price, unit_cost: item.cost_price,
                condition: condition, happened_on: Date.current, note: note.to_s.strip.presence, creator_name: by)
      end

      value = changes.sum(&:total)
      credit = 0.to_d
      refund = nil
      if payment&.amount_due&.positive? && value.positive?
        new_due = [payment.amount_due - value, 0].max
        credit = payment.amount_due - new_due
        payment.update!(amount_due: new_due)
        payment.refresh_status!
        left = credit
        changes.each { |c| part = [left, c.total].min; c.update_columns(credit_applied: part); left -= part }

        if give_back
          already = PaymentReturn.where(payment_id: payment.id).where.not(status: "rejected").sum(:amount)
          excess = payment.amount_paid.to_d - already - new_due     # paid beyond what the client now owes
          if excess.positive?
            refund = PaymentReturn.create!(payment: payment, amount: excess, mode: mode, reason: "Items returned: #{changes.map(&:to_s).to_sentence}".truncate(300),
                                           status: requester[:approved] ? "approved" : "requested", requester_name: requester[:name], requester_kind: requester[:kind],
                                           requester_id: requester[:id], decided_by: (requester[:name] if requester[:approved]), decided_at: (Time.current if requester[:approved]))
          end
        end
      end

      back = changes.select { |c| c.condition == "good" && c.catalog_item.tracks_stock? }
      text = "Items taken back from the client by #{by}: #{changes.map(&:to_s).to_sentence}. "
      text += back.any? ? "#{back.map(&:to_s).to_sentence} added back to the stock. " : "Nothing was added to the stock. "
      text += credit.positive? ? "The bill went down by #{Rupees.display(credit)} (now #{Rupees.display(payment.amount_due)}). " : "There was no bill amount to lower. "
      text += refund ? "A payment return of #{Rupees.display(refund.amount)} #{refund.status == 'approved' ? 'was approved' : 'was sent to the admin for approval'}. " : (credit.positive? ? "No money has to be paid back: the client had not paid that much. " : "")
      text += note.to_s.strip if note.present?
      request.updates.create!(status: request.status, progress: request.progress, note: text.strip)
      Outcome.new(changes: changes, credit: credit, refund: refund, due_now: payment&.amount_due)
    end
  end
end
