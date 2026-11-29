# When the subsidy is rejected (or withdrawn), the job does not wait for the admin or the net meter any more:
# it goes on exactly like a job without a subsidy.
module SubsidyRejectedLetsJobGoOn
  def self.included(base)
    base.after_save :let_the_job_go_on, if: -> { saved_change_to_status? && %w[rejected withdrawn].include?(status) }
  end

  # also used once for jobs that were already waiting when this was installed
  def let_the_job_go_on
    request = service_request
    return unless request
    why = status == "rejected" ? "The subsidy was rejected" : "The subsidy was withdrawn"
    if request.installation_status == "waiting_for_approval"
      scheduled = InstallationScheduler.new(request).call
      request.updates.create!(status: request.status, progress: request.progress, note: "#{why}: the job does not wait for DISCOM approval. It goes on as without a subsidy. #{scheduled}")
    elsif request.installation_status == "waiting_for_net_meter"
      request.advance!(to: "payment", note: "#{why}: the payment starts now, without waiting for the net meter. It goes on as without a subsidy.")
    end
  end
end

Rails.application.config.to_prepare do
  SubsidyApplication.include(SubsidyRejectedLetsJobGoOn) unless SubsidyApplication.include?(SubsidyRejectedLetsJobGoOn)
end
