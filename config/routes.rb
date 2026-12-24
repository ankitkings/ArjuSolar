Rails.application.routes.draw do
  root "pages#home"
  %w[about services projects systems team contact].each { |p| get p, to: "pages##{p}" }
  resources :service_requests, only: :create
  get "q/:token/pdf", to: "public_quotes#pdf", as: :public_quote_pdf
  get "q/:token", to: "public_quotes#show", as: :public_quote   # the client's quotation page (opened from WhatsApp)

  # ----- any visitor can ask for an installation (no login) -----
  get  "request-installation", to: "installation_requests#new", as: :new_installation_request
  post "request-installation", to: "installation_requests#create", as: :installation_requests

  # ----- client portal: clients log in with the e-mail they registered with -----
  get    "portal/login", to: "portal/sessions#new", as: :portal_login
  post   "portal/login", to: "portal/sessions#create"
  delete "portal/logout", to: "portal/sessions#destroy", as: :portal_logout
  get    "portal/password/forgot", to: "portal/passwords#forgot", as: :portal_forgot_password
  post   "portal/password/forgot", to: "portal/passwords#send_reset"
  get    "portal/password/set/:token", to: "portal/passwords#edit", as: :portal_set_password, constraints: { token: /[^\/]+/ }
  patch  "portal/password/set/:token", to: "portal/passwords#update", constraints: { token: /[^\/]+/ }
  get    "portal", to: "portal/dashboard#show", as: :portal_root
  get    "portal/returns/:id/bill", to: "portal/return_bills#show", as: :portal_return_bill
  get    "portal/account", to: "portal/accounts#show", as: :portal_account
  patch  "portal/account", to: "portal/accounts#update"
  patch  "portal/account/password", to: "portal/accounts#change_password", as: :portal_change_password
  resources :portal_requests, path: "portal/requests", controller: "portal/requests", only: %i[new create show] do
    resources :issues, controller: "portal/issues", only: :create
  end

  get    "admin/login",  to: "sessions#new",     as: :admin_login
  post   "admin/login",  to: "sessions#create"
  delete "admin/logout", to: "sessions#destroy", as: :admin_logout

  get    "staff/login",  to: "staff_sessions#new",     as: :staff_login
  post   "staff/login",  to: "staff_sessions#create"
  delete "staff/logout", to: "staff_sessions#destroy", as: :staff_logout

  namespace :staff do
    root "tasks#index"
    get "parts", to: "parts#index"
    get "completed", to: "completed#index"
    get "requests/new", to: "requests#new", as: :new_request
    get "requests/lookup", to: "requests#lookup", as: :lookup_request
    post "requests", to: "requests#create", as: :requests
    get "payment_returns", to: "payment_returns#index"
    post "payment_returns/:id/returned", to: "payment_returns#returned", as: :returned_payment_return
    get "payment_returns/:id/bill", to: "return_bills#show", as: :payment_return_bill
    resources :work_orders, only: %i[index show] do
      member do
        post :collect
        post :complete
      end
    end
    get "attendance", to: "attendance#show"
    post "attendance/check_in", to: "attendance#check_in", as: :attendance_check_in
    post "attendance/check_out", to: "attendance#check_out", as: :attendance_check_out
    resources :leave_requests, only: %i[index create] do
      member { patch :cancel }
    end
    resources :chats, only: %i[index show new create] do
      member do
        get :poll
        post :send_message
        patch "messages/:message_id", action: :update_message, as: :edit_message
        delete "messages/:message_id", action: :delete_message
        get :message_changes
      end
      collection do
        post :direct
        get :unread
        get :notifications
      end
    end
    resources :tasks, only: %i[index show update] do
      member do
        post :advance
        post :complete
      end
      resources :quotes, only: %i[new create]
      resource :subsidy_documents, only: :update
    end
    resources :quotes, only: :show do
      member do
        post :whatsapp
        post :shared
        get :pdf
      end
    end
    resources :maintenance_visits, only: %i[show update]
    resources :payments, only: %i[show update] do
      member { get :upi_qr }
    end
    get "payments/:payment_id/bill", to: "bills#show", as: :payment_bill
    post "cheques/:receipt_id/clear", to: "cheque_clearances#clear", as: :clear_cheque
    post "cheques/:receipt_id/bounce", to: "cheque_clearances#bounce", as: :bounce_cheque
    resources :receipts, only: :show
  end

  namespace :admin do
    root "dashboard#index"
    get "overdue", to: "overdue#index"
    patch "overdue/limits", to: "overdue#update_limits", as: :overdue_limits
    delete "overdue/limits", to: "overdue#reset_limits"
    get "my_tasks", to: "my_tasks#index"
    get "my_tasks/alert", to: "my_tasks#alert", as: :my_tasks_alert
    resource :website, only: %i[show update], controller: "website"
    resource :subsidy_switch, only: %i[show update], controller: "subsidy_switch"
    resource :system_types, only: %i[show update], controller: "system_types"
    get "team/:id/completed", to: "team_completed#show", as: :team_completed
    get "site_items", to: "site_items#index", as: :site_items
    resource :warranty, only: %i[show update], controller: "warranty"
    get "new_request", to: "new_requests#new", as: :new_request
    get "new_request/lookup", to: "new_requests#lookup", as: :lookup_new_request
    post "new_request", to: "new_requests#create", as: :create_request
    get "payment_returns/:id/bill", to: "return_bills#show", as: :payment_return_bill
    resources :payment_returns, only: :index do
      member do
        post :approve
        post :reject
        post :assign
      end
    end
    resources :work_orders, only: %i[index show] do
      member do
        post :collect
        post :complete
        post :reassign
        post :cancel
      end
    end
    get "owner/unlock", to: "owner_unlock#new", as: :owner_unlock
    post "owner/unlock", to: "owner_unlock#create"
    delete "owner/lock", to: "owner_unlock#destroy", as: :owner_lock
    post "owner/reset", to: "owner_unlock#reset_request", as: :owner_reset_request
    get "owner/reset/:token", to: "owner_unlock#reset_form", as: :owner_reset
    patch "owner/reset/:token", to: "owner_unlock#reset_update"
    get "owner/password", to: "owner_unlock#password", as: :owner_password
    patch "owner/password", to: "owner_unlock#update_password"
    get "earnings", to: "earnings#show", as: :earnings
    resources :expenses, only: %i[create destroy]
    get "wallet", to: "wallet#show", as: :wallet
    post "wallet/setup", to: "wallet#setup", as: :wallet_setup
    post "wallet/entries", to: "wallet#entry", as: :wallet_entries
    patch "wallet/settings", to: "wallet#settings", as: :wallet_settings
    get "package_builder/new", to: "package_builder#new", as: :new_package_builder
    post "package_builder", to: "package_builder#create", as: :package_builder
    get "package_builder/:id/edit", to: "package_builder#edit", as: :edit_package_builder
    patch "package_builder/:id", to: "package_builder#update", as: :update_package_builder
    resources :contact_entries, only: %i[create update destroy]
    resources :faq_items, only: %i[create update destroy]
    resources :customers, only: %i[index show create edit update destroy] do
      member { post :resend }
      collection { patch :settings }
    end
    resource :margins, only: %i[show update], controller: "margins"
    get "attendance", to: "attendance#index"
    post "attendance", to: "attendance#mark"
    get "attendance/:id", to: "attendance#show", as: :attendance_member
    resources :holidays, only: %i[index create destroy] do
      collection { post :national }
    end
    resources :leave_requests, only: :index do
      member do
        patch :approve
        patch :cancel
      end
    end
    get "payroll", to: "payroll#index"
    patch "payroll/settings", to: "payroll#settings", as: :payroll_settings
    get "payroll/:member_id", to: "payroll#show", as: :payroll_member
    patch "payroll/:member_id/salary", to: "payroll#salary", as: :payroll_salary
    get "payroll/:member_id/pay", to: "salary_payments#new", as: :pay_salary
    post "payroll/:member_id/pay", to: "salary_payments#create"
    post "payroll/:member_id/pay_now", to: "salary_payments#pay_now", as: :pay_salary_now
    post "payroll/pay_all", to: "salary_payments#pay_all", as: :pay_all_salaries
    resources :salary_payments, only: %i[index show destroy]
    resources :chats, only: %i[index show new create] do
      member do
        get :poll
        post :send_message
        patch "messages/:message_id", action: :update_message, as: :edit_message
        delete "messages/:message_id", action: :delete_message
        get :message_changes
      end
      collection do
        post :direct
        get :unread
        get :notifications
      end
    end
    resources :visits, only: :index
    resources :users, only: %i[index edit update destroy]
    resources :service_requests, only: %i[index show update destroy] do
      member do
        post :complete
        get :edit_details
        post :release_installation
        post :release_payment
        patch :details
      end
    end
    resources :maintenance_visits, only: %i[index create update destroy]
    get "payments/:payment_id/bill", to: "bills#show", as: :payment_bill
    post "cheques/:receipt_id/clear", to: "cheque_clearances#clear", as: :clear_cheque
    post "cheques/:receipt_id/bounce", to: "cheque_clearances#bounce", as: :bounce_cheque
    resources :payments, only: %i[index show update]
    resource :payment_settings, only: %i[show update], controller: "payment_settings"
    resources :receipts, only: :show
    resources :quotes, only: :show do
      member { get :pdf }
    end
    resources :installations, only: :update
    resources :solar_packages, except: :show
    resources :catalog_items, path: "parts", except: :show
    resource :stock, only: :show, controller: "stock" do
      post :receive
      post :order
      post "orders/:id/receive", action: :receive_order, as: :receive_order
      post "orders/:id/cancel", action: :cancel_order, as: :cancel_order
      post :adjust
      patch :min_level
      patch :rules
    end
    resource :subsidy, only: %i[show update], controller: "subsidy_schemes"
    resources :subsidy_applications, only: %i[index show create update]
    resources :team_members
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
