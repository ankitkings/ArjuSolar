module Staff
  # Payment returns. Everybody sees the ones he asked for. The cashier also sees the ones the admin approved:
  # he gives the money back to the client and marks it returned.
  class PaymentReturnsController < BaseController
    def index
      @cashier = cashier?
      @mine = PaymentReturn.where(requester_kind: "staff", requester_id: current_staff.id).includes(payment: :service_request).order(created_at: :desc).to_a
      return unless @cashier
      @to_pay = PaymentReturn.with_cashier.includes(payment: :service_request).order(:decided_at, :id).to_a
      @waiting = PaymentReturn.waiting.includes(payment: :service_request).order(:created_at).to_a
      @recent = PaymentReturn.where(status: "returned").includes(payment: :service_request).order(returned_on: :desc, id: :desc).limit(15).to_a
    end

    def returned
      return redirect_to(staff_payment_returns_path, alert: "Only the cashier gives the money back.") unless cashier?
      ret = PaymentReturn.find(params[:id])
      day = (Date.iso8601(params[:returned_on].to_s) rescue nil) || Date.current
      ret.mark_returned!(by: current_staff.name, reference: params[:reference], on: [day, Date.current].min, mode: params[:mode])
      redirect_to staff_payment_return_bill_path(ret), notice: "#{helpers.inr(ret.amount)} returned to #{ret.service_request.name}. Here is the return bill: print it for the client to sign."
    rescue ArgumentError, ActiveRecord::RecordInvalid => e
      redirect_to staff_payment_returns_path, alert: e.message
    end

    private

    def cashier? = current_staff.department == "cashier"
  end
end
