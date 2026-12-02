# Safe to run again. A chat message can be edited (for 5 minutes) and deleted (for 24 hours) by the person who wrote it.
class ChatMessageEditDelete < ActiveRecord::Migration[7.1]
  def up
    add_column :chat_messages, :edited_at, :datetime unless column_exists?(:chat_messages, :edited_at)
    add_column :chat_messages, :deleted_at, :datetime unless column_exists?(:chat_messages, :deleted_at)
  end

  def down
    remove_column :chat_messages, :deleted_at if column_exists?(:chat_messages, :deleted_at)
    remove_column :chat_messages, :edited_at if column_exists?(:chat_messages, :edited_at)
  end
end
