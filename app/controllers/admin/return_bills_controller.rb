module Admin
  # The bill of a payment return: what was given back to the client, by whom and when
  class ReturnBillsController < BaseController
    def show
      @return = PaymentReturn.includes(payment: :service_request).find(params[:id])
      redirect_to(admin_payment_returns_path, alert: "The money has not been returned yet, so there is no return bill.") unless @return.billable?
    end
  end
end
