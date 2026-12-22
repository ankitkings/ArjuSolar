class WorkOrderItem < ApplicationRecord
  belongs_to :work_order
  belongs_to :catalog_item                                              # extra items / returns: the item. Replacements: the NEW item
  belongs_to :replaces_item, class_name: "CatalogItem", optional: true  # replacements: the OLD item that is taken back
  validates :quantity, numericality: { greater_than: 0 }
  validates :condition, inclusion: { in: SiteItemChange::CONDITIONS.keys }, allow_nil: true

  def to_s
    return "#{format('%g', quantity)} × #{catalog_item.name}" unless replaces_item
    "#{format('%g', replaces_quantity || 1)} × #{replaces_item.name} → #{format('%g', quantity)} × #{catalog_item.name}"
  end
end
