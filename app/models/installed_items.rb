# What is installed at a client's site right now:
#   the items of the accepted quotation (or, without one, the parts of the ready-made system)
#   + items added later  - items already taken back or replaced  - items inside an open return or replacement task
# "known" is false when nothing is on record about this client (an old installation): then every part may be chosen.
class InstalledItems
  Entry = Struct.new(:quantity, :price, :since, :base, keyword_init: true)   # since: the day it was fitted (its warranty starts then)

  # { request_id => { known: true/false, items: { catalog_item_id => Entry } } }, for many requests with few queries
  def self.batch(requests)
    ids = requests.map(&:id)
    added = SiteItemChange.added.where(service_request_id: ids).order(:id).pluck(:service_request_id, :catalog_item_id, :quantity, :unit_price, :happened_on, :replaces_item_id)
    returned = SiteItemChange.returned.where(service_request_id: ids).group(:service_request_id, :catalog_item_id).sum(:quantity)
    open_work = { status: %w[assigned collected], service_request_id: ids }
    held_returns = WorkOrderItem.joins(:work_order).where(work_orders: open_work.merge(kind: "item_return")).group("work_orders.service_request_id", :catalog_item_id).sum(:quantity)
    held_swaps = WorkOrderItem.joins(:work_order).where(work_orders: open_work.merge(kind: "item_replace")).where.not(replaces_item_id: nil).group("work_orders.service_request_id", :replaces_item_id).sum(:replaces_quantity)

    requests.to_h do |r|
      stock = Hash.new { |h, k| h[k] = Entry.new(quantity: 0.to_d, price: nil, since: nil, base: false) }
      known = false
      fitted_on = r.installation&.installed_on
      quote = r.quotes.find { |q| q.status == "accepted" }
      if quote && quote.quote_items.any?
        quote.quote_items.each { |qi| next unless qi.catalog_item_id; e = stock[qi.catalog_item_id]; e.quantity += qi.quantity.to_d; e.price = qi.unit_price; e.since = fitted_on; e.base = true }
        known = true
      elsif (pack = r.installation&.solar_package) && pack.package_items.any?
        pack.package_items.each { |pi| e = stock[pi.catalog_item_id]; e.quantity += pi.quantity.to_d; e.price = pi.catalog_item.unit_price; e.since = fitted_on; e.base = true }
        known = true
      end
      added.each { |rid, cid, qty, price, day, swapped| next unless rid == r.id; e = stock[cid]; e.quantity += qty.to_d; e.price = price; e.since = [e.since, day].compact.max if swapped || !e.base; known = true }

      items = {}
      stock.each do |cid, e|
        left = e.quantity - returned[[r.id, cid]].to_d - held_returns[[r.id, cid]].to_d - held_swaps[[r.id, cid]].to_d
        items[cid] = Entry.new(quantity: left, price: e.price, since: e.since, base: e.base) if left.positive?
      end
      [r.id, { known: known, items: items, since: stock.transform_values(&:since) }]   # since: for every item, also those already taken back
    end
  end

  def self.for_request(request) = batch([request])[request.id]
end
