module Staff
  # the tasks given to this team member (and the ones he created), with the next step to do
  class WorkOrdersController < BaseController
    include WorkOrderActions

    def index
      base = WorkOrder.includes(:service_request, :assignee, items: :catalog_item).order(created_at: :desc)
      @mine = base.in_progress.where(assignee_id: current_staff.id).to_a
      @created = base.in_progress.where(creator_kind: "staff", creator_id: current_staff.id).where.not(assignee_id: current_staff.id).to_a
      @done = base.where(status: "done").where("assignee_id = :id OR (creator_kind = 'staff' AND creator_id = :id)", id: current_staff.id).limit(15).to_a
    end

    private

    def actor_name = current_staff.name
    def can_act?(order) = order.assignee_id == current_staff.id
    def order_path(order) = staff_work_order_path(order)
  end
end
