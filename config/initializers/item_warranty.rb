Rails.application.config.to_prepare do
  CatalogItem.class_eval do
    validates :warranty_months, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 600 }, allow_nil: true
  end
end
