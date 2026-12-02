# The edit, delete and "what changed" steps of the chat (added on top of ChatActions, for both panels)
module ChatMessageEditing
  extend ActiveSupport::Concern

  included do
    helper_method :message_path_for, :changes_path_for
  end

  def update_message
    message = find_chat.messages.find(params[:message_id])
    return refuse(message, "A message can be changed only in the first 5 minutes after it was sent.") unless message.editable_by?(chat_user)
    message.edit_body!(params[:body])
    render json: message_payload(message)
  rescue ArgumentError => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def delete_message
    message = find_chat.messages.find(params[:message_id])
    return refuse(message, "A message can be deleted only in the first 24 hours after it was sent.") unless message.deletable_by?(chat_user)
    message.delete_for_everyone!
    render json: message_payload(message)
  end

  # messages that were edited or deleted since a moment (the open chat asks every few seconds)
  def message_changes
    since = (Time.zone.parse(params[:since].to_s) rescue nil) || 15.seconds.ago
    changed = find_chat.messages.includes(:sender).where("chat_messages.edited_at > :t OR chat_messages.deleted_at > :t", t: since).order(:id).limit(100).to_a
    render json: { changes: changed.map { |m| message_payload(m) }, since: (Time.current - 2.seconds).iso8601(3) }
  end

  private

  def message_path_for(message) = send("edit_message_#{chat_namespace}_chat_path", message.chat_id, message_id: message.id)
  def changes_path_for(chat) = send("message_changes_#{chat_namespace}_chat_path", chat)

  def message_payload(message)
    { id: message.id, html: render_to_string(partial: "chats/message", formats: [:html], locals: { message: message, me: chat_user }) }
  end

  def refuse(message, text)
    text = "Only the person who wrote a message can change it." unless message.written_by?(chat_user)
    text = "This message was already deleted." if message.deleted?
    render json: { error: text }, status: :forbidden
  end
end
