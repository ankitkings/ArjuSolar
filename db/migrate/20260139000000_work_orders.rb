# Safe to run again. "Extra items at a site" and "Item returned by a client" are tasks with a flow: who does it, what is needed,
# and the steps up to the end. A payment return also knows who gives the money back.
class WorkOrders < ActiveRecord::Migration[7.1]
  def up
    unless table_exists?(:work_orders)
      create_table :work_orders do |t|
        t.string :kind, null: false                                  # extra_items / item_return
        t.references :service_request, null: false, foreign_key: true
        t.bigint :assignee_id, null: false                           # the team member who does it
        t.string :status, null: false, default: "assigned"           # assigned / collected / done / cancelled
        t.string :creator_name
        t.string :creator_kind                                       # admin / staff
        t.bigint :creator_id
        t.string :note
        t.boolean :give_back, null: false, default: true             # item returns: pay the money back when it is settled
        t.string :refund_mode
        t.datetime :collected_at
        t.string :collected_by
        t.datetime :done_at
        t.string :done_by
        t.datetime :cancelled_at
        t.string :result
        t.timestamps
      end
      add_index :work_orders, :assignee_id
      add_index :work_orders, :status
    end

    unless table_exists?(:work_order_items)
      create_table :work_order_items do |t|
        t.references :work_order, null: false, foreign_key: true
        t.references :catalog_item, null: false, foreign_key: true
        t.decimal :quantity, precision: 10, scale: 2, null: false
        t.decimal :unit_price, precision: 10, scale: 2                 # extra items: the price for the client / returns: the refund price (empty = what the client paid)
        t.string :condition                                            # returns: good / damaged
        t.timestamps
      end
    end

    unless table_exists?(:work_order_events)
      create_table :work_order_events do |t|
        t.references :work_order, null: false, foreign_key: true
        t.string :text, null: false
        t.string :actor
        t.timestamps
      end
    end

    add_column :payment_returns, :assignee_id, :bigint unless column_exists?(:payment_returns, :assignee_id)       # the cashier who gives the money back
    add_column :payment_returns, :work_order_id, :bigint unless column_exists?(:payment_returns, :work_order_id)   # the item return it came from
  end

  def down
    remove_column :payment_returns, :work_order_id if column_exists?(:payment_returns, :work_order_id)
    remove_column :payment_returns, :assignee_id if column_exists?(:payment_returns, :assignee_id)
    drop_table :work_order_events if table_exists?(:work_order_events)
    drop_table :work_order_items if table_exists?(:work_order_items)
    drop_table :work_orders if table_exists?(:work_orders)
  end
end
