Rails.application.config.to_prepare do
  Admin::TeamMembersController.include(TeamCompletedSection) unless Admin::TeamMembersController.include?(TeamCompletedSection)
end
