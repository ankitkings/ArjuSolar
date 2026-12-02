module Admin
  # Admin > Site items: everything added to, or taken back from, a client's site after the installation
  class SiteItemsController < BaseController
    def index
      @kind = params[:kind].presence_in(SiteItemChange::KINDS.keys)
      scope = SiteItemChange.includes(:catalog_item, service_request: :customer).order(created_at: :desc)
      scope = scope.where(kind: @kind) if @kind
      @changes = scope.to_a
      @counts = SiteItemChange.group(:kind).count
      @added_total = SiteItemChange.added.sum { |c| c.total }
    end
  end
end
