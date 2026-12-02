# Adds "Completed tasks" for every team member at the bottom of Admin > Team (site visitors, installers, cashiers, servicing ...)
module TeamCompletedSection
  extend ActiveSupport::Concern

  included do
    after_action :add_team_completed_section, only: :index
  end

  private

  def add_team_completed_section
    return unless response.successful? && response.media_type == "text/html"
    body = response.body.to_s
    position = body.rindex("</main>")
    return unless position
    members = TeamMember.order(:department, :name).to_a.sort_by { |m| [m.active? ? 0 : 1, m.department.to_s, m.name.to_s] }
    html = view_context.render(partial: "admin/team_completed/section", locals: { rows: members.map { |m| [m, CompletedWork.new(m)] } })
    response.body = body.dup.insert(position, html)
  end
end
