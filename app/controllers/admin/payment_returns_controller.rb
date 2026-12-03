module Admin
  # Admin > Payment returns: the admin approves or rejects. After the approval the cashier returns the money (Staff > Payment returns).
  class PaymentReturnsController < BaseController
    def index
      @status = params[:status].presence_in(PaymentReturn::STATUSES.keys)
      scope = PaymentReturn.includes(payment: :service_request).order(created_at: :desc)
      scope = scope.where(status: @status) if @status
      @returns = scope.to_a
      @counts = PaymentReturn.group(:status).count
    end

    def approve = act { |ret| ret.approve!(by: admin_name); "Approved." }
    def reject = act { |ret| ret.reject!(by: admin_name, note: params[:note]); "Rejected." }

    # who gives the money back
    def assign
      act do |ret|
        member = TeamMember.find_by(id: params[:assignee_id], active: true)
        raise ArgumentError, "Choose a cashier." unless member
        ret.assign!(member, by: admin_name)
        "#{member.name} will return the money."
      end
    end

    private

    def act
      ret = PaymentReturn.find(params[:id])
      redirect_to admin_payment_returns_path(status: params[:back].presence), notice: yield(ret)
    rescue ArgumentError, ActiveRecord::RecordInvalid => e
      redirect_to admin_payment_returns_path, alert: e.message
    end

    def admin_name = "Admin (#{current_admin.email.to_s.split('@').first})"
  end
end
