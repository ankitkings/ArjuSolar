module Portal
  # A client opens the bill of money that was returned to him
  class ReturnBillsController < BaseController
    def show
      @return = PaymentReturn.includes(payment: :service_request).find(params[:id])
      owner = @return.payment.service_request.customer_id == current_customer.id
      return redirect_to(portal_root_path, alert: "This bill was not found.") unless owner && @return.billable?
    end
  end
end
