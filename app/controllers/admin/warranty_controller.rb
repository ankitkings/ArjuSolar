module Admin
  # Admin > Warranty: the warranty period of each part. A part left empty has the warranty of the system (Admin > Clients).
  class WarrantyController < BaseController
    def show
      @items = CatalogItem.order(:name).to_a.group_by(&:category)
      @default = Warranty.months
    end

    def update
      changed = 0
      problems = []
      (params[:months] || {}).each_pair do |id, value|
        item = CatalogItem.find_by(id: id)
        next unless item
        text = value.to_s.strip
        months = text.empty? ? nil : (text =~ /\A\d+\z/ ? text.to_i : :bad)
        if months == :bad || (months && months > 600)
          problems << "#{item.name}: enter whole months, 0 to 600."
          next
        end
        next if item.warranty_months == months
        item.update_column(:warranty_months, months)
        changed += 1
      end
      if problems.any?
        redirect_to admin_warranty_path, alert: problems.to_sentence
      else
        redirect_to admin_warranty_path, notice: changed.zero? ? "Nothing changed." : "#{changed} #{'warranty'.pluralize(changed)} saved."
      end
    end
  end
end
