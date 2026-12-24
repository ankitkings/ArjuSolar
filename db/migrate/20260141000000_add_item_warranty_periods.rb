# Safe to run again. Every part can have its own warranty (in months). Empty = the warranty of the system (Admin > Clients). 0 = no warranty.
class AddItemWarrantyPeriods < ActiveRecord::Migration[7.1]
  def up
    add_column :catalog_items, :warranty_months, :integer unless column_exists?(:catalog_items, :warranty_months)
    add_column :work_order_items, :charge_anyway, :boolean, null: false, default: false unless column_exists?(:work_order_items, :charge_anyway)   # the admin charges for a replacement although it is in warranty
  end

  def down
    remove_column :work_order_items, :charge_anyway if column_exists?(:work_order_items, :charge_anyway)
    remove_column :catalog_items, :warranty_months if column_exists?(:catalog_items, :warranty_months)
  end
end
