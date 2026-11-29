# Safe to run again. A request to give a client's money back (a refund).
class PaymentReturns < ActiveRecord::Migration[7.1]
  def up
    return if table_exists?(:payment_returns)
    create_table :payment_returns do |t|
      t.references :payment, null: false, foreign_key: true
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :reason, null: false
      t.string :mode, null: false, default: "bank_transfer"       # how the money goes back
      t.string :status, null: false, default: "requested"          # requested / approved / rejected / returned
      t.string :requester_name
      t.string :requester_kind                                     # admin / staff
      t.bigint :requester_id
      t.string :decided_by
      t.datetime :decided_at
      t.string :decision_note
      t.date :returned_on
      t.string :reference
      t.timestamps
    end
    add_index :payment_returns, :status
  end

  def down
    drop_table :payment_returns if table_exists?(:payment_returns)
  end
end
