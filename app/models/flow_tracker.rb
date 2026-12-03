# The steps of a task and where it stands: shown as a progress bar with the steps under it.
class FlowTracker
  Step = Struct.new(:label, :state, :detail, keyword_init: true)   # state: done / current / todo / stopped

  attr_reader :steps, :headline

  def self.for(record)
    case record
    when WorkOrder then work_order(record)
    when PaymentReturn then payment_return(record)
    end
  end

  def percent
    return 0 if steps.empty?
    ((steps.count { |s| s.state == "done" }.to_f / steps.size) * 100).round
  end

  def stopped? = steps.any? { |s| s.state == "stopped" }

  def initialize(steps, headline)
    @steps = steps
    @headline = headline
  end

  def self.stamp(time) = time ? time.in_time_zone.strftime("%d %b, %I:%M %p") : nil

  def self.work_order(o)
    done_upto = { "assigned" => 2, "collected" => 3, "done" => 4, "cancelled" => 0 }[o.status]
    labels = [["Requested", "#{o.creator_name} · #{stamp(o.created_at)}"],
              ["Assigned", "to #{o.assignee.name} (#{o.assignee.department_label})"],
              [WorkOrder::FIRST_STEP[o.kind], o.collected_at ? "#{o.collected_by} · #{stamp(o.collected_at)}" : nil],
              [WorkOrder::LAST_STEP[o.kind], o.done_at ? "#{o.done_by} · #{stamp(o.done_at)}" : nil]]
    if o.cancelled?
      steps = labels.each_with_index.map { |(l, d), i| Step.new(label: l, state: (i < 2 ? "done" : "stopped"), detail: (i < 2 ? d : nil)) }
      return new(steps, "Cancelled")
    end
    steps = labels.each_with_index.map { |(l, d), i| Step.new(label: l, state: (i < done_upto ? "done" : (i == done_upto ? "current" : "todo")), detail: d) }
    new(steps, o.done? ? "Done" : "Next: #{o.next_action} – #{o.assignee.name}")
  end

  def self.payment_return(r)
    cashier = r.assignee ? "cashier #{r.assignee.name}" : "the cashier"
    case r.status
    when "rejected"
      new([Step.new(label: "Asked", state: "done", detail: "#{r.requester_name} · #{stamp(r.created_at)}"),
           Step.new(label: "Rejected by the admin", state: "stopped", detail: "#{r.decided_by}#{" – #{r.decision_note}" if r.decision_note.present?}"),
           Step.new(label: "Money returned", state: "todo", detail: nil)], "Rejected")
    else
      idx = { "requested" => 1, "approved" => 2, "returned" => 3 }[r.status]
      labels = [["Asked", "#{r.requester_name} · #{stamp(r.created_at)}"],
                ["Approved by the admin", r.decided_at ? "#{r.decided_by} · #{stamp(r.decided_at)}" : nil],
                ["Money returned by #{cashier}", r.status == "returned" ? "#{r.returned_by} · #{r.returned_on&.strftime('%d %b %Y')}" : (r.assignee ? "assigned to #{r.assignee.name}" : nil)]]
      steps = labels.each_with_index.map { |(l, d), i| Step.new(label: l, state: (i < idx ? "done" : (i == idx ? "current" : "todo")), detail: d) }
      new(steps, { "requested" => "Next: the admin approves or rejects", "approved" => "Next: #{cashier} returns the money", "returned" => "Done" }[r.status])
    end
  end
end
