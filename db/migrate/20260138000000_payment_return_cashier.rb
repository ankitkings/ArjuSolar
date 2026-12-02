# Safe to run again. The admin approves a payment return; the cashier gives the money back, and his name is kept.
class PaymentReturnCashier < ActiveRecord::Migration[7.1]
  def up
    add_column :payment_returns, :returned_by, :string unless column_exists?(:payment_returns, :returned_by)
  end

  def down
    remove_column :payment_returns, :returned_by if column_exists?(:payment_returns, :returned_by)
  end
end
