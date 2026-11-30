# Money given back to a client. Anyone can ask for it; the admin approves it and marks it returned.
class PaymentReturn < ApplicationRecord
  STATUSES = { "requested" => "Waiting for approval", "approved" => "Approved: to be returned", "rejected" => "Rejected", "returned" => "Returned to the client" }.freeze
  MODES = { "cash" => "Cash", "bank_transfer" => "Bank transfer", "upi" => "UPI", "cheque" => "Cheque" }.freeze

  belongs_to :payment
  scope :waiting, -> { where(status: "requested") }

  before_validation { self.reason = reason.to_s.strip }

  validates :amount, numericality: { greater_than: 0 }
  validates :reason, length: { in: 5..300 }
  validates :mode, inclusion: { in: MODES.keys }
  validates :status, inclusion: { in: STATUSES.keys }
  validate :not_more_than_was_paid, on: :create

  def service_request = payment.service_request
  def status_label = STATUSES[status]
  def mode_label = MODES[mode]

  # what can still be returned for this payment: what was received minus what was already asked back
  def self.returnable(payment)
    payment.amount_paid.to_d - where(payment_id: payment.id).where.not(status: "rejected").sum(:amount)
  end

  def approve!(by:)
    raise ArgumentError, "Only a waiting request can be approved." unless status == "requested"
    update!(status: "approved", decided_by: by, decided_at: Time.current)
    note!("Payment return of #{Rupees.display(amount)} approved by #{by}. It is returned by #{mode_label.downcase}.")
  end

  def reject!(by:, note: nil)
    raise ArgumentError, "Only a waiting request can be rejected." unless status == "requested"
    update!(status: "rejected", decided_by: by, decided_at: Time.current, decision_note: note.to_s.strip.first(200).presence)
    note!("Payment return of #{Rupees.display(amount)} rejected by #{by}#{" (#{decision_note})" if decision_note}.")
  end

  def mark_returned!(by:, reference: nil, on: Date.current)
    raise ArgumentError, "Only an approved return can be marked as returned." unless status == "approved"
    transaction do
      update!(status: "returned", returned_on: on, reference: reference.to_s.strip.first(100).presence)
      Wallet.charge_return!(self)
      note!("#{Rupees.display(amount)} was returned to the client (#{mode_label.downcase}#{", ref #{self.reference}" if self.reference}). Recorded by #{by}.")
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
