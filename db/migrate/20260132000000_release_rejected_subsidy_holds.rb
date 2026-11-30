# Safe to run again. Jobs that were already waiting for a subsidy that has since been rejected or withdrawn go on now.
class ReleaseRejectedSubsidyHolds < ActiveRecord::Migration[7.1]
  def up
    return unless table_exists?(:subsidy_applications)
    freed = 0
    SubsidyApplication.where(status: %w[rejected withdrawn]).find_each do |application|
      request = application.service_request
      next unless request && %w[waiting_for_approval waiting_for_net_meter].include?(request.installation_status)
      application.let_the_job_go_on
      freed += 1
    rescue StandardError => e
      say "Request ##{application.service_request_id} was not released: #{e.message}"
    end
    say "#{freed} job(s) waiting for a rejected subsidy were let go on"
  end

  def down; end
end
