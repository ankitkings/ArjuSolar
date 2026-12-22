# Safe to run again. An item replacement: the old item is taken back and the new item is fitted.
class ItemReplace < ActiveRecord::Migration[7.1]
  def up
    add_column :work_order_items, :replaces_item_id, :bigint unless column_exists?(:work_order_items, :replaces_item_id)           # the OLD item (the row's own item is the NEW one)
    add_column :work_order_items, :replaces_quantity, :decimal, precision: 10, scale: 2 unless column_exists?(:work_order_items, :replaces_quantity)
    add_column :site_item_changes, :replaces_item_id, :bigint unless column_exists?(:site_item_changes, :replaces_item_id)        # for a fitted item: the item it replaced
  end

  def down
    remove_column :site_item_changes, :replaces_item_id if column_exists?(:site_item_changes, :replaces_item_id)
    remove_column :work_order_items, :replaces_quantity if column_exists?(:work_order_items, :replaces_quantity)
    remove_column :work_order_items, :replaces_item_id if column_exists?(:work_order_items, :replaces_item_id)
  end
end
