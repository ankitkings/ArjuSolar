# Who can be given a task: the people who usually do it first, with how busy they are today
class AssigneeOptions
  USUAL = { "extra_items" => %w[installation daily_servicing], "item_return" => %w[installation daily_servicing], "item_replace" => %w[installation daily_servicing], "payment_return" => %w[cashier] }.freeze
  HINT = { "extra_items" => "Installation Team or Daily Servicing", "item_return" => "Installation Team or Daily Servicing", "item_replace" => "Installation Team or Daily Servicing", "payment_return" => "the Cashier Department" }.freeze
  Option = Struct.new(:member, :label, :usual, :suggested, keyword_init: true)

  def self.for(kind)
    new(kind).options
  end

  def initialize(kind)
    @kind = kind
  end

  def options
    members = TeamMember.where(active: true).order(:name).to_a
    ids = members.map(&:id)
    away = Availability.unavailable_ids
    load = Hash.new(0)
    ServiceRequest.where(team_member_id: ids, status: RequestWorkflow::ACTIVE_STATUSES).group(:team_member_id).count.each { |id, n| load[id] += n }
    WorkOrder.in_progress.where(assignee_id: ids).group(:assignee_id).count.each { |id, n| load[id] += n }
    PaymentReturn.with_cashier.where(assignee_id: ids).group(:assignee_id).count.each { |id, n| load[id] += n }

    usual = USUAL.fetch(@kind, [])
    list = members.map do |m|
      present = !away.include?(m.id)
      Option.new(member: m, usual: usual.include?(m.department), suggested: false,
                 label: "#{m.name} — #{m.department_label} · #{present ? 'present' : 'on leave / absent'} · #{load[m.id]} #{load[m.id] == 1 ? 'task' : 'tasks'}")
    end
    best = list.select { |o| o.usual && !away.include?(o.member.id) }.min_by { |o| [load[o.member.id], o.member.name] }
    best ||= list.reject { |o| away.include?(o.member.id) }.min_by { |o| [load[o.member.id], o.member.name] }
    best&.suggested = true
    list.sort_by { |o| [o.usual ? 0 : 1, load[o.member.id], o.member.name] }
  end

  def self.suggested_id(kind) = self.for(kind).find(&:suggested)&.member&.id
end
