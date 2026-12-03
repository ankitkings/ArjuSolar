module Staff
  # Every team member can create a request: installation, site visit, technical issue or payment return
  class RequestsController < BaseController
    include IntakeActions

    private

    def creator = current_staff
    def home_path = staff_root_path

    def after_path(result)
      return staff_work_order_path(result.work_order) if result.work_order
      return staff_payment_returns_path if result.payment_return
      return staff_task_path(result.service_request) if result.mine
      staff_root_path
    end
  end
end
