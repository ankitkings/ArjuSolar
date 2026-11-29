module Admin
  # Admin > Payment returns: approve the money to be given back to a client, and mark it returned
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

    def returned
      act do |ret|
        on = (Date.iso8601(params[:returned_on].to_s) rescue nil) || Date.current
        ret.mark_returned!(by: admin_name, reference: params[:reference], on: [on, Date.current].min)
        "Marked as returned to the client."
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
