# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_01_41_000000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.integer "record_id", null: false
    t.integer "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.integer "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admin_users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "tasks_seen_at"
    t.index ["email"], name: "index_admin_users_on_email", unique: true
  end

  create_table "attendance_settings", force: :cascade do |t|
    t.decimal "half_day_hours", precision: 4, scale: 1, default: "4.0", null: false
    t.boolean "sunday_off", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "full_day_hours", precision: 4, scale: 1, default: "8.0", null: false
  end

  create_table "attendances", force: :cascade do |t|
    t.integer "team_member_id", null: false
    t.date "date", null: false
    t.string "status", default: "present", null: false
    t.datetime "check_in_at"
    t.datetime "check_out_at"
    t.string "note"
    t.string "marked_by", default: "self", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_attendances_on_date"
    t.index ["team_member_id", "date"], name: "index_attendances_on_team_member_id_and_date", unique: true
    t.index ["team_member_id"], name: "index_attendances_on_team_member_id"
  end

  create_table "catalog_items", force: :cascade do |t|
    t.string "category", null: false
    t.string "name", null: false
    t.string "unit", default: "piece", null: false
    t.decimal "unit_price", precision: 10, scale: 2, null: false
    t.decimal "capacity_kw", precision: 6, scale: 3
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "stock_quantity", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "min_stock", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "cost_price", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "margin", precision: 10, scale: 2, default: "0.0", null: false
    t.integer "warranty_months"
    t.index ["category", "name"], name: "index_catalog_items_on_category_and_name"
  end

  create_table "chat_memberships", force: :cascade do |t|
    t.integer "chat_id", null: false
    t.string "member_type", null: false
    t.bigint "member_id", null: false
    t.bigint "last_read_message_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_id", "member_type", "member_id"], name: "index_chat_memberships_uniqueness", unique: true
    t.index ["chat_id"], name: "index_chat_memberships_on_chat_id"
    t.index ["member_type", "member_id"], name: "index_chat_memberships_on_member_type_and_member_id"
  end

  create_table "chat_messages", force: :cascade do |t|
    t.integer "chat_id", null: false
    t.string "sender_type", null: false
    t.bigint "sender_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "edited_at"
    t.datetime "deleted_at"
    t.index ["chat_id", "id"], name: "index_chat_messages_on_chat_id_and_id"
    t.index ["chat_id"], name: "index_chat_messages_on_chat_id"
  end

  create_table "chats", force: :cascade do |t|
    t.string "kind", null: false
    t.string "name"
    t.string "direct_key"
    t.string "system_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["direct_key"], name: "index_chats_on_direct_key", unique: true
    t.index ["system_key"], name: "index_chats_on_system_key", unique: true
  end

  create_table "contact_entries", force: :cascade do |t|
    t.string "kind", null: false
    t.string "label"
    t.string "value", null: false
    t.integer "position", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "customers", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "phone", null: false
    t.string "password_digest"
    t.datetime "password_set_at"
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_until"
    t.datetime "last_login_at"
    t.datetime "setup_sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone_key"
    t.boolean "auto_created", default: false, null: false
    t.index ["email"], name: "index_customers_on_email", unique: true
    t.index ["phone_key"], name: "index_customers_on_phone_key"
  end

  create_table "expenses", force: :cascade do |t|
    t.date "spent_on", null: false
    t.string "label", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["spent_on"], name: "index_expenses_on_spent_on"
  end

  create_table "faq_items", force: :cascade do |t|
    t.string "question", null: false
    t.text "answer", null: false
    t.integer "position", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "holidays", force: :cascade do |t|
    t.date "date", null: false
    t.string "name", null: false
    t.string "kind", default: "festival", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_holidays_on_date", unique: true
  end

  create_table "installation_settings", force: :cascade do |t|
    t.integer "cutoff_hour", default: 15, null: false
    t.integer "work_end_hour", default: 19, null: false
    t.integer "jobs_per_installer_per_day", default: 1, null: false
    t.boolean "sunday_off", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "installations", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.date "installed_on", null: false
    t.decimal "capacity_kw", precision: 6, scale: 2, null: false
    t.integer "panel_count"
    t.string "panel_brand"
    t.string "inverter_model"
    t.text "site_address"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "solar_package_id"
    t.decimal "package_price", precision: 10, scale: 2
    t.string "public_location"
    t.boolean "show_on_website", default: true, null: false
    t.integer "quote_id"
    t.index ["quote_id"], name: "index_installations_on_quote_id"
    t.index ["service_request_id"], name: "index_installations_on_service_request_id", unique: true
    t.index ["solar_package_id"], name: "index_installations_on_solar_package_id"
  end

  create_table "leave_requests", force: :cascade do |t|
    t.integer "team_member_id", null: false
    t.string "kind", default: "paid", null: false
    t.date "from_date", null: false
    t.date "to_date", null: false
    t.text "reason"
    t.string "status", default: "pending", null: false
    t.string "decided_by"
    t.string "admin_note"
    t.datetime "decided_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_leave_requests_on_status"
    t.index ["team_member_id"], name: "index_leave_requests_on_team_member_id"
  end

  create_table "maintenance_visits", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.integer "installation_id", null: false
    t.integer "team_member_id"
    t.string "title", null: false
    t.date "due_on", null: false
    t.string "status", default: "scheduled", null: false
    t.datetime "assigned_at"
    t.datetime "completed_at"
    t.text "report"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "kind", default: "check", null: false
    t.text "issue_details"
    t.index ["installation_id"], name: "index_maintenance_visits_on_installation_id"
    t.index ["service_request_id"], name: "index_maintenance_visits_on_service_request_id"
    t.index ["status", "due_on"], name: "index_maintenance_visits_on_status_and_due_on"
    t.index ["team_member_id"], name: "index_maintenance_visits_on_team_member_id"
  end

  create_table "module_seens", force: :cascade do |t|
    t.integer "admin_user_id", null: false
    t.string "module_key", null: false
    t.datetime "seen_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admin_user_id", "module_key"], name: "index_module_seens_on_admin_user_id_and_module_key", unique: true
    t.index ["admin_user_id"], name: "index_module_seens_on_admin_user_id"
  end

  create_table "overdue_limits", force: :cascade do |t|
    t.string "key", null: false
    t.integer "days", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_overdue_limits_on_key", unique: true
  end

  create_table "owner_locks", force: :cascade do |t|
    t.string "password_digest", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_until"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "owner_email"
    t.string "reset_digest"
    t.datetime "reset_sent_at"
  end

  create_table "package_items", force: :cascade do |t|
    t.integer "solar_package_id", null: false
    t.integer "catalog_item_id", null: false
    t.decimal "quantity", precision: 8, scale: 2, default: "1.0", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_item_id"], name: "index_package_items_on_catalog_item_id"
    t.index ["solar_package_id"], name: "index_package_items_on_solar_package_id"
  end

  create_table "payment_returns", force: :cascade do |t|
    t.integer "payment_id", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "reason", null: false
    t.string "mode", default: "bank_transfer", null: false
    t.string "status", default: "requested", null: false
    t.string "requester_name"
    t.string "requester_kind"
    t.bigint "requester_id"
    t.string "decided_by"
    t.datetime "decided_at"
    t.string "decision_note"
    t.date "returned_on"
    t.string "reference"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "returned_by"
    t.bigint "assignee_id"
    t.bigint "work_order_id"
    t.index ["payment_id"], name: "index_payment_returns_on_payment_id"
    t.index ["status"], name: "index_payment_returns_on_status"
  end

  create_table "payment_settings", force: :cascade do |t|
    t.string "upi_id"
    t.string "upi_name"
    t.string "bank_name"
    t.string "branch"
    t.string "account_name"
    t.string "account_number"
    t.string "ifsc"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "payments", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.integer "team_member_id"
    t.string "status", default: "pending", null: false
    t.decimal "amount", precision: 10, scale: 2
    t.date "received_on"
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "amount_due", precision: 10, scale: 2
    t.string "bill_number"
    t.date "bill_issued_on"
    t.index ["service_request_id"], name: "index_payments_on_service_request_id", unique: true
    t.index ["team_member_id"], name: "index_payments_on_team_member_id"
  end

  create_table "portal_settings", force: :cascade do |t|
    t.integer "warranty_months", default: 60, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "quote_items", force: :cascade do |t|
    t.integer "quote_id", null: false
    t.integer "catalog_item_id"
    t.string "category"
    t.string "description", null: false
    t.string "unit"
    t.decimal "quantity", precision: 8, scale: 2, default: "1.0", null: false
    t.decimal "unit_price", precision: 10, scale: 2, null: false
    t.decimal "capacity_kw", precision: 6, scale: 3
    t.decimal "line_total", precision: 12, scale: 2, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "cost_price", precision: 10, scale: 2
    t.index ["catalog_item_id"], name: "index_quote_items_on_catalog_item_id"
    t.index ["quote_id"], name: "index_quote_items_on_quote_id"
  end

  create_table "quotes", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.integer "solar_package_id"
    t.integer "team_member_id"
    t.string "number"
    t.string "status", default: "sent", null: false
    t.string "system_name"
    t.string "panel_brand"
    t.string "inverter_model"
    t.decimal "capacity_kw", precision: 6, scale: 2
    t.integer "panel_count"
    t.decimal "list_price", precision: 10, scale: 2, null: false
    t.decimal "discount", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "total", precision: 10, scale: 2, null: false
    t.date "valid_until", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "public_token"
    t.datetime "whatsapp_sent_at"
    t.boolean "subsidy_applies", default: false, null: false
    t.decimal "subsidy_amount", precision: 10, scale: 2, default: "0.0", null: false
    t.string "system_type", default: "on_grid", null: false
    t.index ["number"], name: "index_quotes_on_number", unique: true
    t.index ["public_token"], name: "index_quotes_on_public_token", unique: true
    t.index ["service_request_id"], name: "index_quotes_on_service_request_id"
    t.index ["solar_package_id"], name: "index_quotes_on_solar_package_id"
    t.index ["team_member_id"], name: "index_quotes_on_team_member_id"
  end

  create_table "receipts", force: :cascade do |t|
    t.integer "payment_id", null: false
    t.integer "team_member_id"
    t.string "number"
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "mode", default: "cash", null: false
    t.string "reference"
    t.date "received_on", null: false
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.json "details"
    t.string "clearing_status"
    t.date "cleared_on"
    t.date "bounced_on"
    t.string "clearing_note"
    t.index ["clearing_status"], name: "index_receipts_on_clearing_status"
    t.index ["number"], name: "index_receipts_on_number", unique: true
    t.index ["payment_id"], name: "index_receipts_on_payment_id"
    t.index ["team_member_id"], name: "index_receipts_on_team_member_id"
  end

  create_table "request_updates", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.integer "admin_user_id"
    t.string "status"
    t.integer "progress"
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "team_member_id"
    t.index ["admin_user_id"], name: "index_request_updates_on_admin_user_id"
    t.index ["service_request_id"], name: "index_request_updates_on_service_request_id"
    t.index ["team_member_id"], name: "index_request_updates_on_team_member_id"
  end

  create_table "salary_payments", force: :cascade do |t|
    t.integer "team_member_id"
    t.string "member_name", null: false
    t.string "department"
    t.date "month", null: false
    t.decimal "monthly_salary", precision: 10, scale: 2, null: false
    t.integer "working_days", default: 0, null: false
    t.integer "present_days", default: 0, null: false
    t.integer "half_days", default: 0, null: false
    t.integer "paid_leave_days", default: 0, null: false
    t.integer "unpaid_leave_days", default: 0, null: false
    t.integer "absent_days", default: 0, null: false
    t.decimal "payable_days", precision: 5, scale: 1, default: "0.0", null: false
    t.decimal "earned", precision: 10, scale: 2, null: false
    t.decimal "bonus", precision: 10, scale: 2, default: "0.0", null: false
    t.string "bonus_note"
    t.decimal "deduction", precision: 10, scale: 2, default: "0.0", null: false
    t.string "deduction_note"
    t.decimal "net_amount", precision: 10, scale: 2, null: false
    t.string "mode", default: "cash", null: false
    t.string "reference"
    t.date "paid_on", null: false
    t.string "note"
    t.string "paid_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["month"], name: "index_salary_payments_on_month"
    t.index ["team_member_id", "month"], name: "index_salary_payments_on_team_member_id_and_month", unique: true
    t.index ["team_member_id"], name: "index_salary_payments_on_team_member_id"
  end

  create_table "service_requests", force: :cascade do |t|
    t.string "name", null: false
    t.string "phone", null: false
    t.string "email"
    t.string "ip_address"
    t.text "message"
    t.string "status", default: "pending", null: false
    t.integer "progress", default: 0, null: false
    t.integer "team_member_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "address"
    t.date "final_touch_due_on"
    t.date "installation_scheduled_on"
    t.string "installation_status"
    t.boolean "assigned_to_admin", default: false, null: false
    t.datetime "admin_assigned_at"
    t.integer "customer_id"
    t.string "phone_key"
    t.index ["customer_id"], name: "index_service_requests_on_customer_id"
    t.index ["phone_key"], name: "index_service_requests_on_phone_key"
    t.index ["status"], name: "index_service_requests_on_status"
    t.index ["team_member_id"], name: "index_service_requests_on_team_member_id"
  end

  create_table "site_item_changes", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.integer "catalog_item_id", null: false
    t.string "kind", null: false
    t.decimal "quantity", precision: 10, scale: 2, null: false
    t.decimal "unit_price", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "unit_cost", precision: 10, scale: 2
    t.string "condition"
    t.date "happened_on", null: false
    t.string "note"
    t.string "creator_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "credit_applied", precision: 12, scale: 2, default: "0.0", null: false
    t.bigint "replaces_item_id"
    t.index ["catalog_item_id"], name: "index_site_item_changes_on_catalog_item_id"
    t.index ["happened_on"], name: "index_site_item_changes_on_happened_on"
    t.index ["kind"], name: "index_site_item_changes_on_kind"
    t.index ["service_request_id"], name: "index_site_item_changes_on_service_request_id"
  end

  create_table "site_settings", force: :cascade do |t|
    t.string "company_name", default: "Arju Solars", null: false
    t.string "tagline"
    t.string "hero_eyebrow"
    t.string "hero_title"
    t.text "hero_subtitle"
    t.string "about_title"
    t.text "about_text"
    t.text "footer_text"
    t.string "office_hours"
    t.text "meta_description"
    t.string "facebook_url"
    t.string "instagram_url"
    t.string "youtube_url"
    t.string "linkedin_url"
    t.boolean "show_stats", default: true, null: false
    t.boolean "show_why", default: true, null: false
    t.boolean "show_services", default: true, null: false
    t.boolean "show_systems", default: true, null: false
    t.boolean "show_how", default: true, null: false
    t.boolean "show_projects", default: true, null: false
    t.boolean "show_faq", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "legal_name"
    t.string "gstin"
    t.decimal "gst_rate", precision: 5, scale: 2, default: "0.0", null: false
    t.boolean "subsidy_enabled", default: true, null: false
  end

  create_table "solar_packages", force: :cascade do |t|
    t.string "name", null: false
    t.decimal "capacity_kw", precision: 6, scale: 2, null: false
    t.integer "panel_count", null: false
    t.string "panel_brand", null: false
    t.string "inverter_model", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "price", precision: 10, scale: 2
    t.boolean "subsidy_eligible", default: true, null: false
    t.string "system_type", default: "on_grid", null: false
  end

  create_table "stock_movements", force: :cascade do |t|
    t.integer "catalog_item_id", null: false
    t.integer "service_request_id"
    t.decimal "quantity", precision: 10, scale: 2, null: false
    t.string "kind", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_item_id"], name: "index_stock_movements_on_catalog_item_id"
    t.index ["service_request_id"], name: "index_stock_movements_on_service_request_id"
  end

  create_table "stock_orders", force: :cascade do |t|
    t.integer "catalog_item_id", null: false
    t.decimal "quantity", precision: 10, scale: 2, null: false
    t.decimal "quantity_received", precision: 10, scale: 2
    t.string "status", default: "ordered", null: false
    t.string "supplier"
    t.string "note"
    t.date "ordered_on", null: false
    t.date "received_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "unit_cost", precision: 10, scale: 2
    t.index ["catalog_item_id"], name: "index_stock_orders_on_catalog_item_id"
    t.index ["status"], name: "index_stock_orders_on_status"
  end

  create_table "stock_reservations", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.integer "catalog_item_id", null: false
    t.decimal "quantity", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["catalog_item_id"], name: "index_stock_reservations_on_catalog_item_id"
    t.index ["service_request_id", "catalog_item_id"], name: "index_stock_reservations_uniqueness", unique: true
    t.index ["service_request_id"], name: "index_stock_reservations_on_service_request_id"
  end

  create_table "subsidy_applications", force: :cascade do |t|
    t.integer "service_request_id", null: false
    t.string "status", default: "preparing", null: false
    t.string "consumer_number"
    t.string "discom"
    t.string "portal_application_no"
    t.decimal "system_capacity_kw", precision: 6, scale: 2
    t.decimal "expected_amount", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "received_amount", precision: 10, scale: 2
    t.date "applied_on"
    t.date "feasibility_on"
    t.date "net_meter_on"
    t.date "commissioned_on"
    t.date "bank_submitted_on"
    t.date "received_on"
    t.text "rejection_reason"
    t.text "notes"
    t.boolean "electricity_bill_received", default: false, null: false
    t.boolean "bank_account_confirmed", default: false, null: false
    t.boolean "cancelled_cheque_received", default: false, null: false
    t.boolean "roof_ownership_confirmed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["service_request_id"], name: "index_subsidy_applications_on_service_request_id", unique: true
    t.index ["status"], name: "index_subsidy_applications_on_status"
  end

  create_table "subsidy_schemes", force: :cascade do |t|
    t.string "name", default: "PM Surya Ghar: Muft Bijli Yojana", null: false
    t.decimal "first_slab_kw", precision: 5, scale: 2, default: "2.0", null: false
    t.decimal "first_rate", precision: 10, scale: 2, default: "30000.0", null: false
    t.decimal "cap_kw", precision: 5, scale: 2, default: "3.0", null: false
    t.decimal "second_rate", precision: 10, scale: 2, default: "18000.0", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "team_members", force: :cascade do |t|
    t.string "name", null: false
    t.string "department", null: false
    t.string "phone"
    t.text "bio"
    t.boolean "show_on_website", default: true, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "email"
    t.string "password_digest"
    t.decimal "monthly_salary", precision: 10, scale: 2
    t.index ["email"], name: "index_team_members_on_email", unique: true
  end

  create_table "visits", force: :cascade do |t|
    t.string "ip_address"
    t.string "user_agent"
    t.string "browser"
    t.string "os"
    t.string "device"
    t.string "path"
    t.string "referrer"
    t.datetime "visited_at", null: false
    t.index ["ip_address"], name: "index_visits_on_ip_address"
    t.index ["visited_at"], name: "index_visits_on_visited_at"
  end

  create_table "wallet_entries", force: :cascade do |t|
    t.string "kind", null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.date "happened_on", null: false
    t.string "label"
    t.string "source_type"
    t.bigint "source_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["happened_on"], name: "index_wallet_entries_on_happened_on"
    t.index ["source_type", "source_id", "kind"], name: "index_wallet_entries_on_source_type_and_source_id_and_kind", unique: true
  end

  create_table "wallets", force: :cascade do |t|
    t.decimal "opening_balance", precision: 14, scale: 2, default: "0.0", null: false
    t.date "opened_on"
    t.boolean "enabled", default: false, null: false
    t.boolean "deduct_salaries", default: false, null: false
    t.boolean "add_client_payments", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "work_order_events", force: :cascade do |t|
    t.integer "work_order_id", null: false
    t.string "text", null: false
    t.string "actor"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["work_order_id"], name: "index_work_order_events_on_work_order_id"
  end

  create_table "work_order_items", force: :cascade do |t|
    t.integer "work_order_id", null: false
    t.integer "catalog_item_id", null: false
    t.decimal "quantity", precision: 10, scale: 2, null: false
    t.decimal "unit_price", precision: 10, scale: 2
    t.string "condition"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "replaces_item_id"
    t.decimal "replaces_quantity", precision: 10, scale: 2
    t.boolean "charge_anyway", default: false, null: false
    t.index ["catalog_item_id"], name: "index_work_order_items_on_catalog_item_id"
    t.index ["work_order_id"], name: "index_work_order_items_on_work_order_id"
  end

  create_table "work_orders", force: :cascade do |t|
    t.string "kind", null: false
    t.integer "service_request_id", null: false
    t.bigint "assignee_id", null: false
    t.string "status", default: "assigned", null: false
    t.string "creator_name"
    t.string "creator_kind"
    t.bigint "creator_id"
    t.string "note"
    t.boolean "give_back", default: true, null: false
    t.string "refund_mode"
    t.datetime "collected_at"
    t.string "collected_by"
    t.datetime "done_at"
    t.string "done_by"
    t.datetime "cancelled_at"
    t.string "result"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["assignee_id"], name: "index_work_orders_on_assignee_id"
    t.index ["service_request_id"], name: "index_work_orders_on_service_request_id"
    t.index ["status"], name: "index_work_orders_on_status"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "attendances", "team_members", on_delete: :cascade
  add_foreign_key "chat_memberships", "chats"
  add_foreign_key "chat_messages", "chats"
  add_foreign_key "installations", "quotes", on_delete: :nullify
  add_foreign_key "installations", "service_requests"
  add_foreign_key "installations", "solar_packages"
  add_foreign_key "leave_requests", "team_members", on_delete: :cascade
  add_foreign_key "maintenance_visits", "installations"
  add_foreign_key "maintenance_visits", "service_requests"
  add_foreign_key "maintenance_visits", "team_members"
  add_foreign_key "module_seens", "admin_users", on_delete: :cascade
  add_foreign_key "package_items", "catalog_items"
  add_foreign_key "package_items", "solar_packages"
  add_foreign_key "payment_returns", "payments"
  add_foreign_key "payments", "service_requests"
  add_foreign_key "payments", "team_members"
  add_foreign_key "quote_items", "catalog_items"
  add_foreign_key "quote_items", "quotes"
  add_foreign_key "quotes", "service_requests"
  add_foreign_key "quotes", "solar_packages"
  add_foreign_key "quotes", "team_members"
  add_foreign_key "receipts", "payments"
  add_foreign_key "receipts", "team_members"
  add_foreign_key "request_updates", "admin_users"
  add_foreign_key "request_updates", "service_requests"
  add_foreign_key "request_updates", "team_members"
  add_foreign_key "salary_payments", "team_members", on_delete: :nullify
  add_foreign_key "service_requests", "customers"
  add_foreign_key "service_requests", "team_members"
  add_foreign_key "site_item_changes", "catalog_items"
  add_foreign_key "site_item_changes", "service_requests"
  add_foreign_key "stock_movements", "catalog_items"
  add_foreign_key "stock_movements", "service_requests"
  add_foreign_key "stock_orders", "catalog_items"
  add_foreign_key "stock_reservations", "catalog_items"
  add_foreign_key "stock_reservations", "service_requests"
  add_foreign_key "subsidy_applications", "service_requests"
  add_foreign_key "work_order_events", "work_orders"
  add_foreign_key "work_order_items", "catalog_items"
  add_foreign_key "work_order_items", "work_orders"
  add_foreign_key "work_orders", "service_requests"
end
