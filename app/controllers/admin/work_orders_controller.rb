module Admin
  # Admin > Work orders: tasks for extra items at a site and items returned by clients, with who does them and how far they are
  class WorkOrdersController < BaseController
    include WorkOrderActions

    def index
      @view = params[:view].presence_in(%w[open done cancelled all]) || "open"
      @kind = params[:kind].presence_in(WorkOrder::KINDS.keys)
      scope = WorkOrder.includes(:service_request, :assignee, items: :catalog_item).order(created_at: :desc)
      scope = scope.in_progress if @view == "open"
      scope = scope.where(status: "done") if @view == "done"
      scope = scope.where(status: "cancelled") if @view == "cancelled"
      scope = scope.where(kind: @kind) if @kind
      @orders = scope.to_a
      @counts = WorkOrder.group(:status).count
    end

    def reassign
      order = WorkOrder.find(params[:id])
      member = TeamMember.find_by(id: params[:assignee_id], active: true)
      return redirect_to(admin_work_order_path(order), alert: "Choose a team member.") unless member
      order.reassign!(member, by: actor_name)
      redirect_to admin_work_order_path(order), notice: "The task is now with #{member.name}."
    rescue ArgumentError => e
      redirect_to admin_work_order_path(order), alert: e.message
    end

    def cancel
      order = WorkOrder.find(params[:id])
      order.cancel!(by: actor_name)
      redirect_to admin_work_orders_path, notice: "The task was cancelled."
    rescue ArgumentError => e
      redirect_to admin_work_order_path(order), alert: e.message
    end

    private

    def actor_name = "Admin (#{current_admin.email.to_s.split('@').first})"
    def can_act?(_order) = true
    def order_path(order) = admin_work_order_path(order)
  end
end
