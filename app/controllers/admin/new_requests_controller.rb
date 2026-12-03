module Admin
  # The admin can create the same four kinds of request
  class NewRequestsController < BaseController
    include IntakeActions

    private

    def creator = current_admin
    def home_path = admin_root_path

    def after_path(result)
      return admin_work_order_path(result.work_order) if result.work_order
      return admin_payment_returns_path if result.payment_return
      admin_service_request_path(result.service_request)
    end
  end
end
