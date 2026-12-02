# Safe to run again. The owner password can be reset with a link sent by e-mail.
class OwnerPasswordReset < ActiveRecord::Migration[7.1]
  def up
    add_column :owner_locks, :owner_email, :string unless column_exists?(:owner_locks, :owner_email)
    add_column :owner_locks, :reset_digest, :string unless column_exists?(:owner_locks, :reset_digest)
    add_column :owner_locks, :reset_sent_at, :datetime unless column_exists?(:owner_locks, :reset_sent_at)
  end

  def down
    remove_column :owner_locks, :reset_sent_at if column_exists?(:owner_locks, :reset_sent_at)
    remove_column :owner_locks, :reset_digest if column_exists?(:owner_locks, :reset_digest)
    remove_column :owner_locks, :owner_email if column_exists?(:owner_locks, :owner_email)
  end
end
