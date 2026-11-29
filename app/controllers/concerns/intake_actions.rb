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

  private

  # what the page needs, depending on the type
  def prepare
    @packages = SolarPackage.available.order(:capacity_kw)
    @installed = ServiceRequest.joins(:installation).includes(:installation).order(id: :desc).limit(300).to_a if @type == "technical_issue"
    if @type == "payment_return"
      @payments = Payment.joins(:receipts).where(receipts: { clearing_status: [nil, "cleared"] }).distinct.includes(:service_request, :receipts).order(id: :desc).limit(150).to_a
      @asked_back = PaymentReturn.where.not(status: "rejected").group(:payment_id).sum(:amount)
    end
  end
end
