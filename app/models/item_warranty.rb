# The warranty of one installed item. It runs from the day the item was fitted:
#   the installation day for the items of the quotation, the day of fitting for an item added or replaced later.
# The period is the one set for the item (Admin > Warranty). Left empty, the item has the warranty of the system (Admin > Clients).
module ItemWarranty
  # the warranty of the whole system is read once for a page, not for every item
  class State < ActiveSupport::CurrentAttributes
    attribute :system_months
  end

  module_function

  def system_months = (State.system_months ||= Warranty.months)
  def months(item) = item.warranty_months.nil? ? system_months : item.warranty_months.to_i

  def ends_on(item, since)
    return nil unless since && months(item).positive?
    since + months(item).months
  end

  def active?(item, since, on: Date.current)
    ends = ends_on(item, since)
    ends.present? && on <= ends
  end

  def days_left(item, since, on: Date.current)
    ends = ends_on(item, since)
    ends ? (ends - on).to_i : nil
  end

  # a short sentence for lists
  def label(item, since)
    return "no warranty" if months(item).zero?
    return "date not known" unless since
    ends = ends_on(item, since)
    active?(item, since) ? "warranty until #{ends.strftime('%d %b %Y')}" : "out of warranty since #{ends.strftime('%d %b %Y')}"
  end

  # "3 years 2 months" / "45 days"
  def time_left_text(item, since)
    days = days_left(item, since)
    return nil unless days && days >= 0
    return "#{days} #{'day'.pluralize(days)} left" if days < 60
    years, rest = days.divmod(365)
    months = (rest / 30)
    parts = []
    parts << "#{years} #{'year'.pluralize(years)}" if years.positive?
    parts << "#{months} #{'month'.pluralize(months)}" if months.positive?
    "#{parts.join(' ')} left"
  end
end
