# One place that creates what the admin or a team member asks for:
#   installation    - a new request, starts the normal way (the office calls the client)
#   site_visit      - a new request that starts at the site visit
#   technical_issue - a visit to an installed system, because of a problem or a change
#   payment_return  - money to be given back to a client (the admin approves it)
class RequestIntake
  TYPES = { "installation" => "Installation", "site_visit" => "Site visit", "technical_issue" => "Technical issue / change", "payment_return" => "Payment return",
            "extra_items" => "Extra items at a site", "item_return" => "Item returned by a client" }.freeze
  ICONS = { "installation" => "☀️", "site_visit" => "📍", "technical_issue" => "🛠️", "payment_return" => "💸", "extra_items" => "🧰", "item_return" => "↩️" }.freeze
  INFO = {
    "installation" => "A client wants solar. The request starts normally and the office calls the client first.",
    "site_visit" => "A client wants a site visit. The request starts at the Site visit stage.",
    "technical_issue" => "A problem or a change at an installed system. A servicing visit is planned.",
    "payment_return" => "Give money back to a client. The admin has to approve it.",
    "extra_items" => "Items fitted at a client's site later. They leave the stock and are added to the client's bill.",
    "item_return" => "Items taken back from a client. They go back into the stock and are kept on the client's account."
  }.freeze

  Result = Struct.new(:errors, :message, :service_request, :payment_return, :mine, keyword_init: true) do
    def ok? = errors.blank?
  end

  def initialize(creator:, ip:)
    @creator = creator
    @ip = ip
  end

  def admin? = @creator.is_a?(AdminUser)
  def name = admin? ? "Admin (#{@creator.email.to_s.split('@').first})" : @creator.name
  def staff = admin? ? nil : @creator

  def call(type, params)
    case type
    when "installation", "site_visit" then new_request(type, params)
    when "technical_issue" then technical_issue(params)
    when "payment_return" then payment_return(params)
    when "extra_items", "item_return" then site_items(type, params)
    else Result.new(errors: ["Choose what you want to create."])
    end
  end

  private

  def new_request(type, params)
    attrs = params.require(:service_request).permit(:name, :phone, :email, :address).to_h
    extra = ["#{TYPES[type]} request created by #{name}#{' (Site Visitor)' if staff&.department == 'site_visitor'}."]
    request = ServiceRequest.new(attrs.merge(ip_address: @ip, message: RequestDetails.compose(params, extra_lines: extra)))

    twin = open_request_with_same_phone(request)
    if twin && params[:force] != "1"
      request.errors.add(:base, "There is already an open request for this phone number: ##{twin.id} (#{twin.name}). If this is a new, different request, tick “Create it anyway”.")
      return Result.new(errors: request.errors.full_messages, service_request: request)
    end

    mine = false
    if type == "site_visit"
      request.status = "site_visit"                                           # starts at the site visit
      if staff&.department == "site_visitor" && params[:mine] == "1"
        request.team_member = staff                                           # the person who creates it does the visit
        mine = true
      end
    end

    return Result.new(errors: request.errors.full_messages, service_request: request) unless request.save
    request.updates.create!(status: request.status, progress: request.progress, team_member: staff, admin_user: (@creator if admin?),
                            note: "#{TYPES[type]} request created by #{name}#{' on site' if mine}.")
    where = mine ? "It is at the Site visit stage and assigned to you." : "It was assigned automatically."
    Result.new(errors: [], service_request: request, mine: mine, message: "Request ##{request.id} created (#{TYPES[type].downcase}). #{where}")
  end

  def technical_issue(params)
    request = ServiceRequest.joins(:installation).find_by(id: params[:request_id])
    details = params[:details].to_s.strip
    errors = []
    errors << "Choose the client's installation." unless request
    errors << "Describe the problem or the change in 10 to 1000 characters." unless details.length.between?(10, 1000)
    if request && request.maintenance_visits.where(kind: "client_issue", status: %w[scheduled assigned]).exists? && params[:force] != "1"
      errors << "A servicing visit is already planned for this system. Tick “Plan another visit” if this is a different issue."
    end
    return Result.new(errors: errors) if errors.any?

    day = (Date.iso8601(params[:preferred_on].to_s) rescue nil)
    day = Date.current if day.nil? || day < Date.current
    day = Date.current + 30 if day > Date.current + 30
    request.maintenance_visits.create!(installation: request.installation, title: "Technical issue (reported by #{name}): #{details.truncate(110)}",
                                       due_on: day, status: "scheduled", kind: "client_issue", issue_details: details)
    warranty = Warranty.active?(request.installation) ? "" : " (the warranty has ended)"
    request.updates.create!(status: request.status, progress: request.progress, team_member: staff, admin_user: (@creator if admin?),
                            note: "Technical issue reported by #{name}#{warranty}: #{details.truncate(300)} – servicing visit asked for #{day.strftime('%d %b %Y')}.")
    MaintenanceVisit.assign_due!
    Result.new(errors: [], service_request: request, message: "The servicing visit for #{request.name} is planned for #{day.strftime('%d %b %Y')} or soon after.#{warranty}")
  end

  def payment_return(params)
    payment = Payment.find_by(id: params[:payment_id])
    amount = params[:amount].to_s.to_d
    errors = []
    errors << "Choose the client's payment." unless payment
    errors << "Enter the amount to return." unless amount.positive?
    return Result.new(errors: errors) if errors.any?

    ret = PaymentReturn.new(payment: payment, amount: amount, reason: params[:reason], mode: params[:mode].presence_in(PaymentReturn::MODES.keys) || "bank_transfer",
                            status: admin? ? "approved" : "requested", requester_name: name, requester_kind: (admin? ? "admin" : "staff"), requester_id: @creator.id,
                            decided_by: (name if admin?), decided_at: (Time.current if admin?))
    return Result.new(errors: ret.errors.full_messages) unless ret.save

    request = payment.service_request
    request.updates.create!(status: request.status, progress: request.progress, team_member: staff, admin_user: (@creator if admin?),
                            note: "Payment return of #{Rupees.display(amount)} #{admin? ? 'created (approved)' : 'asked for'} by #{name}: #{ret.reason}")
    Result.new(errors: [], service_request: request, payment_return: ret,
               message: admin? ? "Payment return of #{Rupees.display(amount)} created and approved. Mark it as returned when the money is given back." : "Payment return of #{Rupees.display(amount)} was sent to the admin for approval.")
  end

  # the rows of the items table: [[catalog_item, quantity, price, condition], ...]
  def item_rows(params)
    list = params[:items]
    list = list.values if list.respond_to?(:values) && !list.is_a?(Array)
    Array(list).filter_map do |row|
      next unless row.respond_to?(:[])
      item = CatalogItem.find_by(id: row[:catalog_item_id])
      qty = row[:quantity].to_s.to_d
      next unless item && qty.positive?
      price = row[:price].to_s.strip.present? ? row[:price].to_s.to_d : nil     # empty: the price the client paid
      [item, qty, price, row[:condition].to_s.presence_in(SiteItemChange::CONDITIONS.keys) || "good"]
    end
  end

  def site_items(type, params)
    request = ServiceRequest.joins(:installation).find_by(id: params[:request_id])
    rows = item_rows(params)
    errors = []
    errors << "Choose the client's installed system." unless request
    errors << "Add at least one item with a quantity." if rows.empty?
    errors << "A price cannot be negative." if rows.any? { |_, _, price, _| price&.negative? }
    return Result.new(errors: errors) if errors.any?

    if type == "extra_items"
      changes = SiteItemChange.add_items!(request: request, rows: rows.map { |item, qty, price, _| [item, qty, price || item.unit_price] }, by: name, note: params[:note])
      total = changes.sum(&:total)
      Result.new(errors: [], service_request: request, message: "#{changes.map(&:to_s).to_sentence} fitted at #{request.name}'s site. #{Rupees.display(total)} was added to the client's bill and the parts left the stock.")
    else
      mode = params[:mode].to_s.presence_in(PaymentReturn::MODES.keys) || "bank_transfer"
      outcome = SiteItemChange.return_items!(request: request, rows: rows.map { |item, qty, price, condition| [item, qty, price || SiteItemChange.billed_price(request, item), condition] },
                                             by: name, note: params[:note], give_back: params[:give_back] != "0", mode: mode,
                                             requester: { name: name, kind: (admin? ? "admin" : "staff"), id: @creator.id, approved: admin? })
      changes = outcome.changes
      message = "#{changes.map(&:to_s).to_sentence} taken back from #{request.name}. #{changes.any? { |c| c.condition == 'good' } ? 'The good items are back in the stock. ' : 'Nothing was added to the stock. '}"
      message += "The client's bill went down by #{Rupees.display(outcome.credit)}. " if outcome.credit.positive?
      message += if outcome.refund
                   outcome.refund.status == "approved" ? "A payment return of #{Rupees.display(outcome.refund.amount)} was created and approved: mark it returned when the money has gone back." : "A payment return of #{Rupees.display(outcome.refund.amount)} was sent to the admin for approval."
                 elsif outcome.credit.positive? then "Nothing has to be paid back, because the client had not paid that much yet."
                 else "There was no bill to lower, so no money is returned."
                 end
      Result.new(errors: [], service_request: request, payment_return: outcome.refund, message: message.strip)
    end
  rescue ArgumentError => e
    Result.new(errors: [e.message])
  end

  def open_request_with_same_phone(candidate)
    key = Customer.phone_key_for(candidate.phone)
    return nil if key.length < 10
    ServiceRequest.where(phone_key: key).where.not(status: %w[completed cancelled]).where("created_at > ?", 3.days.ago).order(:created_at).last
  end
end
