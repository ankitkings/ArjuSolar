module ApplicationHelper
  def inr(amount)
    Rupees.display(amount)
  end

  # Progress bar; a cancelled deal is drawn fully red (and shows 0%)
  def progress_bar(record, big: false)
    classes = ["bar", ("big" if big), ("cancelled" if record.status == "cancelled")].compact.join(" ")
    content_tag(:div, content_tag(:i, "", style: "width:#{record.progress}%"), class: classes)
  end

  # The picture the admin uploaded for a system, or a default solar photo
  def package_image_src(package)
    if package.image.attached? && package.image.blob.persisted?
      url_for(package.image)
    else
      SiteImages::DEFAULT_SYSTEM
    end
  end

  # <option>s for "Assigned to": grouped by department, every person with their number of
  # active tasks, least busy first. Example: "Neha Sharma (Contact Person) (3 active tasks)"
  def team_member_options(service_request)
    counts = TeamMember.active_task_counts
    away = Availability.unavailable_ids
    members = TeamMember.where(active: true).or(TeamMember.where(id: service_request.team_member_id)).to_a.group_by(&:department)
    groups = TeamMember::DEPARTMENTS.filter_map do |key, label|
      list = members[key]
      next if list.blank?
      options = list.sort_by { |m| [counts[m.id], m.name] }.map do |m|
        n = counts[m.id]
        ["#{m.name} (#{label}) (#{n} active #{n == 1 ? 'task' : 'tasks'})#{' – on leave today' if away.include?(m.id)}", m.id]
      end
      [label, options]
    end
    grouped_options_for_select(groups, service_request.team_member_id)
  end

  # Requests nobody has addressed yet (still "pending"); shown as a badge for the admin
  def new_request_count
    @_new_request_count ||= ServiceRequest.where(status: "pending").count
  end

  # Link the client opens to see the quotation. Set PUBLIC_BASE_URL (e.g. https://www.arjusolars.com)
  # in production; otherwise the address of the current request is used.
  def public_quote_link(quote)
    base = ENV["PUBLIC_BASE_URL"].to_s.chomp("/").presence || request.base_url
    "#{base}#{public_quote_path(quote.ensure_public_token!)}"
  end

  # Direct link to the quotation PDF (opens on the client's phone)
  def public_quote_pdf_link(quote)
    base = ENV["PUBLIC_BASE_URL"].to_s.chomp("/").presence || request.base_url
    "#{base}#{public_quote_pdf_path(quote.ensure_public_token!)}"
  end

  # Text of the "are you sure?" box when a request is deleted: lists what goes with it
  def delete_request_warning(req)
    parts = ["its timeline (#{req.updates.count} entries)"]
    parts << pluralize(req.quotes.count, "quote") if req.quotes.any?
    parts << "the installation record and its photos" if req.installation
    if req.payment
      paid = req.payment.amount_paid
      parts << (paid.positive? ? "the payment record with #{inr(paid)} received (#{pluralize(req.payment.receipts.count, 'receipt')})" : "the payment record")
    end
    parts << pluralize(req.maintenance_visits.count, "maintenance visit") if req.maintenance_visits.any?
    parts << "the subsidy application" if req.subsidy_application
    "Delete request ##{req.id} (#{req.name})?\n\nThis also permanently deletes: #{parts.to_sentence}.\n\nThis cannot be undone."
  end

  def delete_client_warning(name, phone, requests_count)
    "Delete the client #{name} (#{phone}) and all #{pluralize(requests_count, 'request')}?\n\n" \
    "Everything linked to those requests goes too: quotes, installation records and photos, payments and receipts, maintenance visits and subsidy applications.\n\nThis cannot be undone."
  end

  def delete_member_warning(member)
    @_task_counts ||= TeamMember.active_task_counts
    open_tasks = @_task_counts[member.id]
    "Remove #{member.name}?\n\n" \
    "#{open_tasks.positive? ? "Their #{pluralize(open_tasks, 'open task')} will become unassigned. " : ''}" \
    "Their login stops working and their chat messages stay as 'Former teammate'. This cannot be undone."
  end

  # Parts that have to be ordered (short for accepted installations or below their minimum level)
  def parts_short_count
    @_parts_short ||= RequiredParts.new.count_to_order
  end

  # "Install on" in the installer's list: the date, or what the job is waiting for
  def installation_cell(request)
    case request.installation_status
    when "waiting_for_stock"    then "⚠ Waiting for parts"
    when "waiting_for_approval" then "⏳ Waiting for DISCOM approval"
    when "waiting_for_net_meter" then "⏳ Installed – waiting for net meter"
    else
      request.installation_scheduled_on && request.status == "installation" ? l(request.installation_scheduled_on, format: :short) : "—"
    end
  end

  # Steps that are overdue (badge on the dashboard link)
  def overdue_count
    @_overdue_count ||= OverdueSteps.new.count
  end

  # where "Open" goes for an overdue item
  def overdue_item_path(item)
    item.record.is_a?(SubsidyApplication) ? admin_subsidy_application_path(item.record) : admin_service_request_path(item.record)
  end

  # Leave requests waiting for the admin's decision
  def pending_leave_count
    @_pending_leaves ||= LeaveRequest.where(status: "pending").count
  end

  # The admin's own to-do list (Admin > My tasks) and how many of it is new
  def admin_tasks
    @_admin_tasks ||= AdminTasks.for(current_admin)
  end

  def new_task_count = admin_tasks.new_count
  def admin_task_count = admin_tasks.count

  # Every page that loads the main stylesheet also gets the modern panel theme.
  # The theme only changes pages whose <body> has the class "admin" (Admin and Staff panels).
  def stylesheet_link_tag(*sources)
    options = sources.last.is_a?(Hash) ? sources.pop : {}
    names = sources.map(&:to_s)
    return super(*sources, **options) unless names.include?("application") && !names.include?("modern")
    safe_join([super(*sources, "modern", **options), modern_theme_script])
  end

  # marks the menu entry of the page you are on
  def modern_theme_script
    javascript_tag("window.SUBSIDY_OFF = #{SubsidySwitch.off?};\nwindow.PACKAGE_TYPES = #{package_types_json};\nwindow.PORTAL_LABEL = #{(session[:customer_id] ? 'My portal' : 'Client login').to_json};\n" + <<~'JS')
      document.addEventListener("DOMContentLoaded", function () {
        // shows `per` items at a time, with Previous / Next under the list
        function paginate(items, per, anchor) {
          var pages = Math.ceil(items.length / per), page = 1;
          var pager = document.createElement("div");
          pager.className = "pager no-print";
          anchor.insertAdjacentElement("afterend", pager);
          function show(n) {
            page = Math.min(Math.max(n, 1), pages);
            items.forEach(function (item, i) { item.classList.toggle("pg-hidden", i < (page - 1) * per || i >= page * per); });
            pager.innerHTML = "";
            var info = document.createElement("span");
            info.className = "pg-info";
            info.textContent = "Showing " + ((page - 1) * per + 1) + "–" + Math.min(page * per, items.length) + " of " + items.length;
            pager.appendChild(info);
            function button(label, target, current, off) {
              var b = document.createElement("button");
              b.type = "button"; b.textContent = label;
              if (current) b.className = "on";
              if (off) b.disabled = true;
              b.addEventListener("click", function () { show(target); });
              pager.appendChild(b);
            }
            button("‹ Previous", page - 1, false, page === 1);
            for (var i = 1; i <= pages; i++) {
              if (pages > 7 && i !== 1 && i !== pages && Math.abs(i - page) > 1) {
                if (i === 2 || i === pages - 1) { var dots = document.createElement("span"); dots.textContent = "…"; pager.appendChild(dots); }
                continue;
              }
              button(String(i), i, i === page, false);
            }
            button("Next ›", page + 1, false, page === pages);
          }
          show(1);
        }
        if (!document.body.classList.contains("admin")) {
          var nav = document.querySelector("header.site-header nav");
          if (nav && !nav.querySelector(".portal-link")) {
            var portal = document.createElement("a");
            portal.href = "/portal"; portal.className = "portal-link"; portal.textContent = window.PORTAL_LABEL || "Client login";
            nav.appendChild(portal);
          }
          document.querySelectorAll("body.site .s-grid").forEach(function (grid) {
            var cards = Array.prototype.slice.call(grid.children).filter(function (c) { return c.classList.contains("s-proj"); });
            if (cards.length > 9) paginate(cards, 9, grid);
          });
          return;
        }
        var path = location.pathname.replace(/\/$/, "") || "/", best = null, bestLength = 0;
        document.querySelectorAll("body.admin > aside a[href]").forEach(function (link) {
          var target = (link.getAttribute("href") || "").split("?")[0].replace(/\/$/, "");
          if (!target || target === "/") return;
          if ((path === target || path.indexOf(target + "/") === 0) && target.length > bestLength) { best = link; bestLength = target.length; }
        });
        if (best) best.classList.add("active");
        // the Requests search box also finds the requests of a team member
        document.querySelectorAll('body.admin input[name="q"]').forEach(function (box) {
          if (/^Search name \/ phone \/ email\s*$/i.test(box.getAttribute("placeholder") || "")) box.setAttribute("placeholder", "Search name / phone / email / assigned member");
        });
        // subsidy switched off: the "subsidy applies" tick box of a quotation is hidden
        if (window.SUBSIDY_OFF) {
          document.querySelectorAll('body.admin input[name$="[subsidy_applies]"]').forEach(function (box) {
            box.checked = false; box.disabled = true;
            var wrap = box.closest("label") || box.parentElement;
            if (wrap) wrap.style.display = "none";
          });
        }
        // the type of the chosen system decides about the battery and the subsidy of a quotation
        var packageSelect = document.getElementById("quote_solar_package_id");
        if (packageSelect && window.PACKAGE_TYPES && !document.getElementById("quote-type-step")) {
          var typeNames = { on_grid: "On-grid", off_grid: "Off-grid", hybrid: "Hybrid" };
          var typeNote = document.createElement("p");
          typeNote.className = "muted small";
          packageSelect.insertAdjacentElement("afterend", typeNote);
          var applyType = function () {
            var type = window.PACKAGE_TYPES[packageSelect.value];
            typeNote.textContent = type ? "System type: " + typeNames[type] + (type === "on_grid" ? " – no battery price is added." : (type === "off_grid" ? " – no subsidy is added." : " – battery and subsidy are possible.")) : "";
            document.querySelectorAll('.add-extra[data-cat="battery"]').forEach(function (button) { button.style.display = type === "on_grid" ? "none" : ""; });
            var tick = document.querySelector('input[name$="[subsidy_applies]"]');
            if (tick && !window.SUBSIDY_OFF) {
              var label = tick.closest("label");
              if (type === "off_grid") { tick.checked = false; tick.disabled = true; if (label) label.style.opacity = ".45"; }
              else { tick.disabled = false; if (label) label.style.opacity = ""; }
            }
          };
          packageSelect.addEventListener("change", applyType);
          applyType();
        }
        // every long table shows 20 rows at a time
        document.querySelectorAll("body.admin table").forEach(function (table) {
          if (table.parentElement.closest("table") || table.hasAttribute("data-no-paginate") || table.closest("[data-no-paginate]")) return;
          var rows = Array.prototype.slice.call(table.rows).filter(function (row) { return !row.querySelector("th"); });
          if (rows.length > 20) paginate(rows, 20, table.closest(".table-wrap") || table);
        });
      });
    JS
  end

  # ----- the website content the admin can change (Admin > Website) -----
  def site_setting = (@_site_setting ||= SiteSetting.current)

  # the active entries of one kind (phone / whatsapp / email / address), main one first
  def site_contacts(kind)
    @_site_contacts ||= ContactEntry.active.listed.to_a
    @_site_contacts.select { |entry| entry.kind == kind }
  end

  def site_phone = site_contacts("phone").first&.value
  def site_phone_href = site_contacts("phone").first&.href

  # "Powering *your future* with the sun": the words between stars shine in gold
  def highlighted(text)
    ERB::Util.html_escape(text.to_s).to_str.gsub(/\*(.+?)\*/, '<em>\1</em>').html_safe
  end

  # small tag next to a cheque: waiting for the bank / received in the bank / not received
  def receipt_clearing_chip(receipt)
    return "".html_safe unless receipt.mode == "cheque" && receipt.clearing_status.present?
    css = { "pending" => "pending", "cleared" => "completed", "bounced" => "cancelled" }[receipt.clearing_status]
    content_tag(:span, receipt.clearing_label, class: "badge #{css}")
  end

  # ----- "N new" next to the menu items of the admin panel -----
  def module_counts = (@_module_counts ||= (current_admin ? ModuleSeen.counts_for(current_admin) : {}))

  def module_badge(key)
    count = module_counts[key].to_i
    content_tag(:span, "#{count} new", class: "nav-badge", data: { module_badge: key }, title: "New since you last opened this page", style: ("display:none" unless count.positive?))
  end

  # { "12" => "on_grid", ... } for the quotation form (only for the team; nothing breaks before the update is installed)
  def package_types_json
    return "{}" unless current_admin || current_staff
    SolarPackage.pluck(:id, :system_type).to_h.transform_keys(&:to_s).to_json
  rescue ActiveRecord::StatementInvalid
    "{}"
  end
end
