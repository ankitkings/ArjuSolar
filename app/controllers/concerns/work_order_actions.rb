# The steps of a task (extra items at a site / item returned by a client), shared by the admin and the team panels
module WorkOrderActions
  extend ActiveSupport::Concern

  def show
    @order = WorkOrder.includes(:service_request, :assignee, items: :catalog_item).find(params[:id])
  end

  # the first step: the items are collected (from the stock, or from the client)
  def collect
    order = WorkOrder.find(params[:id])
    return refuse(order) unless can_act?(order)
    order.first_step!(by: actor_name)
    redirect_to order_path(order), notice: "Done: #{order.reload.status == 'collected' ? WorkOrder::FIRST_STEP[order.kind] : 'saved'}. Next: #{order.next_action}."
  rescue ArgumentError, ActiveRecord::RecordInvalid => e
    redirect_to order_path(order), alert: e.message
  end

  # the last step: the system settles it (stock, bill, money)
  def complete
    order = WorkOrder.find(params[:id])
    return refuse(order) unless can_act?(order)
    order.finish!(by: actor_name, confirmed: confirmed_rows(order))
    redirect_to order_path(order), notice: "The task is finished. #{order.reload.result}"
  rescue ArgumentError, ActiveRecord::RecordInvalid => e
    redirect_to order_path(order), alert: e.message
  end

  private

  def confirmed_rows(order)
    sent = params[:rows].respond_to?(:to_unsafe_h) ? params[:rows].to_unsafe_h : {}
    return nil if sent.empty?
    order.items.map do |item|
      row = sent[item.id.to_s] || {}
      [item, row["quantity"].to_s.to_d, (row["price"].to_s.strip.present? ? row["price"].to_s.to_d : nil), row["condition"].to_s.presence_in(SiteItemChange::CONDITIONS.keys), (row["old_quantity"].to_s.strip.present? ? row["old_quantity"].to_s.to_d : nil)]
    end
  end

  def refuse(order)
    redirect_to order_path(order), alert: "Only #{order.assignee.name}, to whom the task was given, can do this step."
  end
end
