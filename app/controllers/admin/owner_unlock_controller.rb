module Admin
  # The owner's password: it opens the money pages (earnings, wallet, payroll, salary records, payment setup, margins)
  class OwnerUnlockController < BaseController
    def new
      @lock = OwnerLock.current
      @return_to = safe_return(params[:return_to])
    end

    def create
      @lock = OwnerLock.current
      @return_to = safe_return(params[:return_to])

      if @lock.nil?                                   # the first time: the owner makes the password
        fresh = OwnerLock.new(password: params[:password].to_s, password_confirmation: params[:password_confirmation].to_s, owner_email: current_admin.email)
        return open_and_go(@return_to) if fresh.save
        @error = fresh.errors.full_messages.to_sentence
      elsif @lock.locked?
        @error = "Too many wrong attempts. Try again after #{OwnerLock::LOCK_MINUTES} minutes."
      elsif @lock.authenticate(params[:password].to_s)
        @lock.clear_failures!
        return open_and_go(@return_to)
      else
        @lock.register_failure!
        @error = "That is not the owner password."
      end
      render :new, status: :unprocessable_entity
    end

    def destroy
      session.delete(:owner_unlocked_at)
      redirect_to admin_root_path, notice: "The money pages are locked."
    end

    # forgotten password: the link goes to the owner's e-mail address, never to the screen (except while developing)
    def reset_request
      lock = OwnerLock.current
      return redirect_to(admin_owner_unlock_path, alert: "There is no owner password yet. Choose one.") unless lock
      if lock.reset_recently_sent?
        return redirect_to(admin_owner_unlock_path(return_to: params[:return_to]), notice: "A reset link was sent a moment ago to #{lock.masked_email}. Check that inbox, or try again in 2 minutes.")
      end
      email = lock.reset_email
      return redirect_to(admin_owner_unlock_path, alert: "No e-mail address is known for the owner. Reset it in the server console: bin/rails runner 'OwnerLock.reset!'") if email.blank?

      token = lock.start_reset!
      path = admin_owner_reset_path(token)
      base = ENV["PUBLIC_BASE_URL"].to_s.chomp("/")
      link = base.present? ? "#{base}#{path}" : "#{request.base_url}#{path}"
      begin
        OwnerMailer.reset(email, link).deliver_now
        hint = Rails.env.development? ? " (Development: no e-mail is sent. Use this link: #{link})" : ""
        redirect_to admin_owner_unlock_path(return_to: params[:return_to]), notice: "A link to choose a new owner password was sent to #{lock.masked_email}. It works for #{OwnerLock::RESET_HOURS} hour and only once.#{hint}"
      rescue StandardError => e
        Rails.logger.error("Owner password e-mail failed: #{e.class}: #{e.message}")
        redirect_to admin_owner_unlock_path(return_to: params[:return_to]), alert: "The e-mail could not be sent. Check the e-mail settings (SMTP) on the server, or reset in the server console: bin/rails runner 'OwnerLock.reset!'"
      end
    end

    def reset_form
      @lock = OwnerLock.current
      redirect_to(admin_owner_unlock_path, alert: "This reset link is not valid any more. Ask for a new one.") unless @lock&.reset_token_ok?(params[:token])
    end

    def reset_update
      @lock = OwnerLock.current
      return redirect_to(admin_owner_unlock_path, alert: "This reset link is not valid any more. Ask for a new one.") unless @lock&.reset_token_ok?(params[:token])
      if @lock.finish_reset!(params[:password].to_s, params[:password_confirmation].to_s)
        session[:owner_unlocked_at] = Time.current.to_i
        redirect_to admin_earnings_path, notice: "The new owner password is set. The money pages are open."
      else
        @error = @lock.errors.full_messages.to_sentence
        render :reset_form, status: :unprocessable_entity
      end
    end

    def password
      return redirect_to(admin_owner_unlock_path(return_to: admin_owner_password_path)) unless owner_unlocked?
    end

    def update_password
      return redirect_to(admin_owner_unlock_path(return_to: admin_owner_password_path)) unless owner_unlocked?
      lock = OwnerLock.current
      if lock.nil? || !lock.authenticate(params[:current_password].to_s)
        redirect_to admin_owner_password_path, alert: "The current owner password is not correct."
      elsif params[:owner_email].to_s.strip.present? && params[:owner_email].to_s.strip !~ URI::MailTo::EMAIL_REGEXP
        redirect_to admin_owner_password_path, alert: "That e-mail address does not look right."
      elsif lock.update({ owner_email: params[:owner_email].to_s.strip.presence || lock.owner_email }.merge(params[:password].to_s.present? ? { password: params[:password].to_s, password_confirmation: params[:password_confirmation].to_s } : {}))
        redirect_to admin_earnings_path, notice: "The owner password was changed."
      else
        redirect_to admin_owner_password_path, alert: lock.errors.full_messages.to_sentence
      end
    end

    private

    def open_and_go(path)
      session[:owner_unlocked_at] = Time.current.to_i
      redirect_to path
    end

    # only pages of the admin panel; never another website
    def safe_return(path)
      path = path.to_s
      path.start_with?("/admin/") && !path.start_with?("//") ? path : admin_earnings_path
    end
  end
end
