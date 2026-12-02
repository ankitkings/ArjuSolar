# Edit and delete of a person's own chat messages, like WhatsApp:
#   edit   : only in the first 5 minutes after sending ("edited" is shown on the message)
#   delete : up to 24 hours after sending, for everybody ("This message was deleted" stays in its place)
#   after 24 hours nothing can be changed any more
module ChatMessageRules
  EDIT_WINDOW = 5.minutes
  DELETE_WINDOW = 24.hours

  def deleted? = deleted_at.present?
  def edited? = edited_at.present? && !deleted?
  def written_by?(user) = sender_type == user.class.name && sender_id == user.id
  def editable_by?(user) = written_by?(user) && !deleted? && created_at > EDIT_WINDOW.ago
  def deletable_by?(user) = written_by?(user) && !deleted? && created_at > DELETE_WINDOW.ago

  # written without touching the chat, so an edited or deleted message does not move the chat to the top of the list
  def edit_body!(text)
    text = text.to_s.strip
    raise ArgumentError, "A message cannot be empty." if text.blank?
    raise ArgumentError, "A message can have at most 2000 characters." if text.length > 2000
    update_columns(body: text, edited_at: Time.current)
  end

  def delete_for_everyone!
    update_columns(body: "", deleted_at: Time.current)
  end
end

Rails.application.config.to_prepare do
  ChatMessage.include(ChatMessageRules) unless ChatMessage.include?(ChatMessageRules)
  [Admin::ChatsController, Staff::ChatsController].each do |controller|
    controller.include(ChatMessageEditing) unless controller.include?(ChatMessageEditing)
  end
end
