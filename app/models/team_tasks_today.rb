# What every team member has to do today, for the admin dashboard:
#   installations booked for today, servicing visits due (or late), and every request that waits for that person
class TeamTasksToday
  Task = Struct.new(:icon, :title, :detail, :record, :tone, keyword_init: true)
  Row = Struct.new(:member, :tasks, :total, :done_today, keyword_init: true)
  LIMIT = 6

  def initialize(members, today: Date.current)
    @members = members
    @today = today
  end

  def rows
    ids = @members.map(&:id)
    open = ServiceRequest.where(team_member_id: ids, status: RequestWorkflow::ACTIVE_STATUSES).order(:updated_at).group_by(&:team_member_id)
    visits = MaintenanceVisit.where(team_member_id: ids, status: %w[scheduled assigned]).where("due_on <= ?", @today).includes(:service_request).order(:due_on).group_by(&:team_member_id)

    @members.map do |member|
      tasks = []
      installs, others = open[member.id].to_a.partition { |r| r.installation_status == "scheduled" && r.installation_scheduled_on == @today }
      installs.each { |r| tasks << Task.new(icon: "🔧", title: "Installation today", detail: "#{r.name} · #{r.address.to_s.truncate(45)}", record: r, tone: "hot") }
      visits[member.id].to_a.each do |v|
        late = v.due_on < @today
        tasks << Task.new(icon: "🛠️", title: late ? "Servicing visit – late" : "Servicing visit today", detail: "#{v.service_request.name} · #{v.title.to_s.truncate(50)}", record: v, tone: late ? "late" : "hot")
      end
      others.each do |r|
        waiting = (@today - r.updated_at.to_date).to_i
        tasks << Task.new(icon: "📋", title: r.status.to_s.tr("_", " ").capitalize, detail: "#{r.name} · #{waiting.positive? ? "waiting #{waiting} #{'day'.pluralize(waiting)}" : 'new today'}", record: r, tone: waiting >= 3 ? "late" : "normal")
      end
      Row.new(member: member, tasks: tasks.first(LIMIT), total: tasks.size, done_today: CompletedWork.new(member).today)
    end
  end
end
