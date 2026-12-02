# The e-mail with the link to choose a new owner password
class OwnerMailer < ActionMailer::Base
  default from: -> { ENV["MAIL_FROM"].presence || "#{SiteSetting.current.company_name} <no-reply@arjusolars.in>" }
  layout false

  def reset(email, link)
    @link = link
    @company = SiteSetting.current.company_name
    mail to: email, subject: "Reset the owner password of #{@company}"
  end
end
