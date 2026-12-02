module Admin
  # Admin > Team > a member's completed tasks, month by month
  class TeamCompletedController < BaseController
    def show
      @member = TeamMember.find(params[:id])
      @work = CompletedWork.new(@member)
      @month = parse_month(params[:month])
      @items = @work.in_month(@month)
    end

    private

    def parse_month(value)
      Date.strptime(value.to_s, "%Y-%m")
    rescue ArgumentError
      Date.current.beginning_of_month
    end
  end
end
