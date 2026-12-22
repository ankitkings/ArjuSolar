module Staff
  # The cashiers and the person who asked for the return can open its bill
  class ReturnBillsController < BaseController
    def show
      @return = PaymentReturn.includes(payment: :service_request).find(params[:id])
      allowed = current_staff.department == "cashier" || (@return.requester_kind == "staff" && @return.requester_id == current_staff.id)
      return redirect_to(staff_payment_returns_path, alert: "You cannot open this bill.") unless allowed
      redirect_to(staff_payment_returns_path, alert: "The money has not been returned yet, so there is no return bill.") unless @return.billable?
    end
  end
end
