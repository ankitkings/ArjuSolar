class WorkOrderItem < ApplicationRecord
  belongs_to :work_order
  belongs_to :catalog_item
  validates :quantity, numericality: { greater_than: 0 }
  validates :condition, inclusion: { in: SiteItemChange::CONDITIONS.keys }, allow_nil: true

  def to_s = "#{format('%g', quantity)} × #{catalog_item.name}"
end
