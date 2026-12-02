# Safe to run again. An item taken back from a client lowers the client's bill by its value: this keeps how much.
class SiteItemCredit < ActiveRecord::Migration[7.1]
  def up
    add_column :site_item_changes, :credit_applied, :decimal, precision: 12, scale: 2, null: false, default: 0 unless column_exists?(:site_item_changes, :credit_applied)
  end

  def down
    remove_column :site_item_changes, :credit_applied if column_exists?(:site_item_changes, :credit_applied)
  end
end
