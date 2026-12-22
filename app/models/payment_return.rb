# Money given back to a client. Anyone can ask for it; the admin approves or rejects it; the cashier gives the money back.
class PaymentReturn < ApplicationRecord
  STATUSES = { "requested" => "Waiting for approval", "approved" => "Approved: the cashier returns the money", "rejected" => "Rejected", "returned" => "Returned to the client" }.freeze
  MODES = { "cash" => "Cash", "bank_transfer" => "Bank transfer", "upi" => "UPI", "cheque" => "Cheque" }.freeze

  belongs_to :payment
  belongs_to :assignee, class_name: "TeamMember", optional: true      # the cashier who gives the money back
  belongs_to :work_order, optional: true                              # the item return it came from
  scope :waiting, -> { where(status: "requested") }          # waits for the admin
  scope :with_cashier, -> { where(status: "approved") }      # approved: the cashier gives the money back

  before_validation { self.reason = reason.to_s.strip }

  validates :amount, numericality: { greater_than: 0 }
  validates :reason, length: { in: 5..300 }
  validates :mode, inclusion: { in: MODES.keys }
  validates :status, inclusion: { in: STATUSES.keys }
  validate :not_more_than_was_paid, on: :create

  def service_request = payment.service_request
  def billable? = status == "returned"                                                                  # the return bill exists once the money was given back
  def bill_number = "RET-#{(returned_on || created_at).year}-#{id.to_s.rjust(4, '0')}"
  def status_label = STATUSES[status]
  def mode_label = MODES[mode]

  # what can still be returned for this payment: what was received minus what was already asked back
  def self.returnable(payment)
    payment.amount_paid.to_d - where(payment_id: payment.id).where.not(status: "rejected").sum(:amount)
  end

  def assign!(member, by:)
    raise ArgumentError, "Only a cashier can give the money back." unless member&.department == "cashier"
    raise ArgumentError, "The money was already returned." if status == "returned"
    update!(assignee: member)
    note!("Payment return of #{Rupees.display(amount)}: #{member.name} (cashier) will return the money. Assigned by #{by}.")
  end

  def approve!(by:)
    raise ArgumentError, "Only a waiting request can be approved." unless status == "requested"
    update!(status: "approved", decided_by: by, decided_at: Time.current)
    note!("Payment return of #{Rupees.display(amount)} approved by #{by}. It goes to the cashier, who returns the money (#{mode_label.downcase}).")
  end

  def reject!(by:, note: nil)
    raise ArgumentError, "Only a waiting request can be rejected." unless status == "requested"
    update!(status: "rejected", decided_by: by, decided_at: Time.current, decision_note: note.to_s.strip.first(200).presence)
    note!("Payment return of #{Rupees.display(amount)} rejected by #{by}#{" (#{decision_note})" if decision_note}.")
  end

  # done by the cashier, after the admin approved it
  def mark_returned!(by:, reference: nil, on: Date.current, mode: nil)
    raise ArgumentError, "Only an approved payment return can be marked as returned." unless status == "approved"
    transaction do
      update!(status: "returned", returned_on: on, returned_by: by, reference: reference.to_s.strip.first(100).presence, mode: mode.presence_in(MODES.keys) || self.mode)
      Wallet.charge_return!(self)
      note!("#{Rupees.display(amount)} was returned to the client (#{mode_label.downcase}#{", ref #{self.reference}" if self.reference}) by the cashier, #{by}.")
    end
  end

  private

  def not_more_than_was_paid
    return unless payment && amount
    left = self.class.returnable(payment)
    errors.add(:amount, "is more than can still be returned (#{Rupees.display([left, 0].max)})") if amount > left
  end

  def note!(text)
    request = service_request
    request.updates.create!(status: request.status, progress: request.progress, note: text)
  end
end
