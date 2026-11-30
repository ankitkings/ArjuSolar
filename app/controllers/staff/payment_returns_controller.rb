module Staff
  # the payment returns this team member asked for, and what became of them
  class PaymentReturnsController < BaseController
    def index
      @returns = PaymentReturn.where(requester_kind: "staff", requester_id: current_staff.id).includes(payment: :service_request).order(created_at: :desc).to_a
    end
  end
end
