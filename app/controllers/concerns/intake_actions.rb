# The "New request" page of the admin and of every team member (creator, home_path and after_path come from the controller)
module IntakeActions
  extend ActiveSupport::Concern

  def new
    @type = RequestIntake::TYPES.key?(params[:type]) ? params[:type] : nil
    @service_request = ServiceRequest.new
    prepare
  end

  def create
    @type = params[:type].to_s
    @result = RequestIntake.new(creator: creator, ip: request.remote_ip).call(@type, params)
    if @result.ok?
      redirect_to after_path(@result), notice: @result.message
    else
      @service_request = @result.service_request || ServiceRequest.new
      @error = @result.errors.to_sentence
      @duplicate = true if @error.include?("Create it anyway") || @error.include?("Plan another visit")
      prepare
      render :new, status: :unprocessable_entity
    end
  end

  # Is this person already known? Answers the form while the number or e-mail is being typed.
  def lookup
    key = Customer.phone_key_for(params[:phone])
    address = params[:email].to_s.strip.downcase
    matches = if key.length >= 10 then ServiceRequest.where(phone_key: key)
              elsif address.present? then ServiceRequest.where("LOWER(email) = ?", address)
              else ServiceRequest.none
              end
    latest = matches.order(created_at: :desc).first
    open_ones = matches.where.not(status: %w[completed cancelled]).order(created_at: :desc).limit(3)
    profile = (key.length >= 10 || address.present?) ? Customer.match_for(email: address, phone: params[:phone]) : nil
    render json: {
      found: latest.present? || profile.present?,
      name: profile&.name || latest&.name, email: profile&.email || latest&.email, address: latest&.address,
      count: matches.count,
      open: open_ones.map { |r| { id: r.id, status: PortalStatus.title(r.status), name: r.name } }
    }
  end

  private

  # what the page needs, depending on the type
  def prepare
    @packages = SolarPackage.available.order(:capacity_kw)
    @assign = AssigneeOptions.for(@type) if %w[extra_items item_return item_replace payment_return].include?(@type)   # who can be given the task
    @installed = ServiceRequest.joins(:installation).includes(:installation).order(id: :desc).limit(300).to_a if %w[technical_issue extra_items item_return item_replace].include?(@type)
    if %w[item_return item_replace].include?(@type)   # what each client has installed, paid, owes and was already asked to get back
      @installed = ServiceRequest.joins(:installation).includes({ installation: { solar_package: { package_items: :catalog_item } } }, { payment: :receipts }, { quotes: { quote_items: :catalog_item } }).order(id: :desc).limit(300).to_a
      @asked_back = PaymentReturn.where.not(status: "rejected").group(:payment_id).sum(:amount)
      @installed_items = InstalledItems.batch(@installed)
    end
    @parts = CatalogItem.available.to_a.sort_by { |c| [c.category.to_s, c.name] } if %w[extra_items item_return item_replace].include?(@type)
    if @type == "payment_return"
      @payments = Payment.joins(:receipts).where(receipts: { clearing_status: [nil, "cleared"] }).distinct.includes(:service_request, :receipts).order(id: :desc).limit(150).to_a
      @asked_back = PaymentReturn.where.not(status: "rejected").group(:payment_id).sum(:amount)
    end
  end
end
