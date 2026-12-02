# Safe to run again. Items added at a client's site after the installation (they go on the bill and leave the stock)
# and items taken back from a client (they go back into the stock).
class SiteItemChanges < ActiveRecord::Migration[7.1]
  def up
    return if table_exists?(:site_item_changes)
    create_table :site_item_changes do |t|
      t.references :service_request, null: false, foreign_key: true
      t.references :catalog_item, null: false, foreign_key: true
      t.string :kind, null: false                                             # added / returned
      t.decimal :quantity, precision: 10, scale: 2, null: false
      t.decimal :unit_price, precision: 10, scale: 2, null: false, default: 0  # what the client pays for each (added) / the price of the item (returned)
      t.decimal :unit_cost, precision: 10, scale: 2                          # what the item cost us, for the earnings
      t.string :condition                                                     # returned items: good (back to stock) / damaged (not)
      t.date :happened_on, null: false
      t.string :note
      t.string :creator_name
      t.timestamps
    end
    add_index :site_item_changes, :kind
    add_index :site_item_changes, :happened_on
  end

  def down
    drop_table :site_item_changes if table_exists?(:site_item_changes)
  end
end
