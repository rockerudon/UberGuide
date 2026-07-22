require('common');

local imgui = require('imgui');
local data = require('uberguide_data');

local ui = T{};

local function addons_imgui43()
    local ok, addons = pcall(function()
        return AshitaCore:GetPluginManager():Get('addons');
    end);
    if (not ok or addons == nil or addons.GetInterfaceVersion == nil) then
        return false;
    end
    return (tonumber(addons:GetInterfaceVersion()) or 0) >= 4.3;
end

local IMGUI43 = addons_imgui43();
local CHILD_BORDER = ImGuiChildFlags_Borders or 1;
local CHILD_NONE = ImGuiChildFlags_None or 0;

local function begin_child(id, size, border, window_flags)
    if (IMGUI43) then
        local child_flags = border and CHILD_BORDER or CHILD_NONE;
        local ok, result = pcall(imgui.BeginChild, id, size, child_flags, window_flags or 0);
        if (ok) then return result; end
        ok, result = pcall(imgui.BeginChild, id, size, child_flags);
        if (ok) then return result; end
    end
    return imgui.BeginChild(id, size, border, window_flags);
end

local STYLE_WINDOW_PADDING = 2;
local STYLE_WINDOW_ROUNDING = 3;
local STYLE_CHILD_ROUNDING = 7;
local STYLE_POPUP_ROUNDING = 9;
local STYLE_FRAME_PADDING = 11;
local STYLE_FRAME_ROUNDING = 12;
local STYLE_ITEM_SPACING = 14;
local STYLE_SCROLLBAR_ROUNDING = 19;

local function push_style_var(idx, value)
    local ok = pcall(imgui.PushStyleVar, idx, value);
    return ok and 1 or 0;
end

local THEME_COLORS = T{
    { 'ImGuiCol_WindowBg',             { 0.10, 0.10, 0.10, 0.94 } },
    { 'ImGuiCol_ChildBg',              { 0.12, 0.12, 0.12, 0.60 } },
    { 'ImGuiCol_PopupBg',              { 0.10, 0.10, 0.10, 0.96 } },
    { 'ImGuiCol_Border',               { 0.30, 0.30, 0.30, 0.50 } },
    { 'ImGuiCol_FrameBg',              { 0.18, 0.18, 0.18, 0.82 } },
    { 'ImGuiCol_FrameBgHovered',       { 0.28, 0.28, 0.28, 0.88 } },
    { 'ImGuiCol_FrameBgActive',        { 0.36, 0.36, 0.36, 0.95 } },
    { 'ImGuiCol_TitleBg',              { 0.08, 0.08, 0.08, 1.00 } },
    { 'ImGuiCol_TitleBgActive',        { 0.14, 0.14, 0.14, 1.00 } },
    { 'ImGuiCol_Button',               { 0.24, 0.24, 0.24, 0.82 } },
    { 'ImGuiCol_ButtonHovered',        { 0.34, 0.34, 0.34, 0.90 } },
    { 'ImGuiCol_ButtonActive',         { 0.44, 0.44, 0.44, 0.96 } },
    { 'ImGuiCol_Header',               { 0.24, 0.24, 0.24, 0.82 } },
    { 'ImGuiCol_HeaderHovered',        { 0.34, 0.34, 0.34, 0.90 } },
    { 'ImGuiCol_HeaderActive',         { 0.44, 0.44, 0.44, 0.96 } },
    { 'ImGuiCol_ScrollbarBg',          { 0.05, 0.05, 0.05, 0.35 } },
    { 'ImGuiCol_ScrollbarGrab',        { 0.42, 0.42, 0.42, 0.72 } },
    { 'ImGuiCol_ScrollbarGrabHovered', { 0.56, 0.56, 0.56, 0.86 } },
    { 'ImGuiCol_ScrollbarGrabActive',  { 0.70, 0.70, 0.70, 0.96 } },
    { 'ImGuiCol_CheckMark',            { 0.82, 0.82, 0.82, 1.00 } },
    { 'ImGuiCol_SliderGrab',           { 0.58, 0.58, 0.58, 0.92 } },
    { 'ImGuiCol_SliderGrabActive',     { 0.78, 0.78, 0.78, 1.00 } },
    { 'ImGuiCol_Tab',                  { 0.18, 0.18, 0.18, 0.86 } },
    { 'ImGuiCol_TabHovered',           { 0.36, 0.36, 0.36, 0.90 } },
    { 'ImGuiCol_TabActive',            { 0.30, 0.30, 0.30, 1.00 } },
    { 'ImGuiCol_TextSelectedBg',       { 0.55, 0.55, 0.55, 0.45 } },
};

local ctx = T{
    settings = nil,
    destinations = T{},
    destination_by_id = T{},
    warp = nil,
    save = nil,
    search = T{ '' },
    system_filter = 'all',
    selected_region = nil,
    selected_expansion = nil,
    nearby_target = nil,
    active_tab = 2,
    nav_focus = 'rows',
    nav_index = 1,
    nav_changed = false,
    nav_rows = T{},
    nav_groups = T{},
    nav_group_index = 1,
    nav_group_field = nil,
    action_destination = nil,
    open_action_popup = false,
    action_popup_visible = false,
    action_popup_close = false,
    action_popup_index = 1,
    action_popup_pos = nil,
    selected_row_rect = nil,
    last_geometry_save = 0,
    uberwarp_loaded = false,
};

local TABS = T{
    { id = 'favorites', label = 'Favorites' },
    { id = 'current', label = 'Current Area' },
    { id = 'regions', label = 'Regions' },
    { id = 'expansions', label = 'Expansions' },
    { id = 'all', label = 'All' },
    { id = 'config', label = 'Config' },
};

local TAB_WIDTHS = {
    favorites = 104,
    current = 138,
    regions = 104,
    expansions = 126,
    all = 84,
    config = 96,
};

local SYSTEM_COLORS = {
    hp = { 0.72, 0.20, 0.16, 1.00 },
    sg = { 0.18, 0.54, 0.26, 1.00 },
    wp = { 0.12, 0.48, 0.72, 1.00 },
    pw = { 0.35, 0.38, 0.72, 1.00 },
    uc = { 0.73, 0.62, 0.18, 1.00 },
    aw = { 0.54, 0.30, 0.68, 1.00 },
    ab = { 0.46, 0.25, 0.64, 1.00 },
    ep = { 0.12, 0.58, 0.64, 1.00 },
    rp = { 0.70, 0.42, 0.16, 1.00 },
};

local function push_theme()
    for _, c in ipairs(THEME_COLORS) do
        imgui.PushStyleColor(_G[c[1]], c[2]);
    end

    local var_count = 0;
    var_count = var_count + push_style_var(STYLE_WINDOW_PADDING, { 12, 10 });
    var_count = var_count + push_style_var(STYLE_FRAME_PADDING, { 7, 4 });
    var_count = var_count + push_style_var(STYLE_ITEM_SPACING, { 8, 6 });
    var_count = var_count + push_style_var(STYLE_FRAME_ROUNDING, 4.0);
    var_count = var_count + push_style_var(STYLE_WINDOW_ROUNDING, 5.0);
    var_count = var_count + push_style_var(STYLE_CHILD_ROUNDING, 4.0);
    var_count = var_count + push_style_var(STYLE_POPUP_ROUNDING, 4.0);
    var_count = var_count + push_style_var(STYLE_SCROLLBAR_ROUNDING, 4.0);

    return #THEME_COLORS, var_count;
end

local function pop_theme(color_count, var_count)
    if (var_count > 0) then
        imgui.PopStyleVar(var_count);
    end
    imgui.PopStyleColor(color_count);
end

local function lower(text)
    return tostring(text or ''):lower();
end

local function unlocked_filter_active()
    return ctx.settings ~= nil and ctx.settings.filters ~= nil and
        ctx.settings.filters.show_unlocked_only ~= nil and
        ctx.settings.filters.show_unlocked_only[1] == true;
end

local function matches(destination)
    if (unlocked_filter_active()) then
        if (not data.is_system_learned(destination.system) or not data.destination_unlocked(destination)) then
            return false;
        end
    end

    if (ctx.system_filter ~= 'all' and destination.system ~= ctx.system_filter) then
        return false;
    end

    local search = lower(ctx.search[1]);
    if (search == '') then
        return true;
    end

    local haystack = lower(destination.alias) .. ' ' ..
        lower(destination.zone_name) .. ' ' ..
        lower(destination.region_name) .. ' ' ..
        lower(destination.system_label) .. ' ' ..
        lower(destination.expansion);
    return haystack:find(search, 1, true) ~= nil;
end

local function filtered(items)
    local result = T{};
    for _, destination in ipairs(items) do
        if (matches(destination)) then
            table.insert(result, destination);
        end
    end
    return result;
end

local function unlock_hint(items)
    if (not unlocked_filter_active()) then
        return nil;
    end

    local missing = T{};
    for _, destination in ipairs(items or T{}) do
        if ((ctx.system_filter == 'all' or destination.system == ctx.system_filter) and
            not data.is_system_learned(destination.system)) then
            missing[destination.system] = true;
        end
    end

    local systems = T{};
    for system_id, _ in pairs(missing) do
        table.insert(systems, system_id);
    end
    table.sort(systems);

    if (#systems == 1) then
        return 'Check a ' .. data.system_label(systems[1]) .. ' once to learn unlocked destinations.';
    elseif (#systems > 1) then
        return 'Check each teleport type once to learn unlocked destinations.';
    end

    return nil;
end

local function rebuild_destination_index()
    ctx.destination_by_id = T{};
    for _, destination in ipairs(ctx.destinations) do
        ctx.destination_by_id[destination.id] = destination;
    end
end

local function save_settings()
    if (ctx.save ~= nil) then
        ctx.save();
    end
end

local function favorites()
    if (ctx.settings.favorites == nil) then
        ctx.settings.favorites = T{};
    end
    return ctx.settings.favorites;
end

local function favorite_index(destination)
    if (destination == nil) then
        return nil;
    end

    for index, id in ipairs(favorites()) do
        if (id == destination.id) then
            return index;
        end
    end
    return nil;
end

local function is_favorite(destination)
    return favorite_index(destination) ~= nil;
end

local function add_favorite(destination)
    if (destination == nil or is_favorite(destination)) then
        return;
    end
    table.insert(favorites(), destination.id);
    save_settings();
end

local function remove_favorite(destination)
    local index = favorite_index(destination);
    if (index == nil) then
        return;
    end
    table.remove(favorites(), index);
    save_settings();
end

local function move_favorite(from_index, to_index)
    local favs = favorites();
    if (from_index == nil or to_index == nil or from_index == to_index) then
        return;
    end
    if (from_index < 1 or from_index > #favs or to_index < 1 or to_index > #favs) then
        return;
    end

    local id = table.remove(favs, from_index);
    table.insert(favs, to_index, id);
    save_settings();
end

local function swap_favorites(index_a, index_b)
    local favs = favorites();
    if (index_a < 1 or index_b < 1 or index_a > #favs or index_b > #favs) then
        return;
    end
    favs[index_a], favs[index_b] = favs[index_b], favs[index_a];
    save_settings();
end

local function favorite_destinations()
    local result = T{};
    for _, id in ipairs(favorites()) do
        local destination = ctx.destination_by_id[id];
        if (destination ~= nil) then
            table.insert(result, destination);
        end
    end
    return result;
end

local function draw_system_tag(destination)
    local color = SYSTEM_COLORS[destination.system] or { 0.55, 0.55, 0.55, 1.00 };
    imgui.PushStyleColor(ImGuiCol_Text, color);
    imgui.Text(destination.system_short or destination.system:upper());
    imgui.PopStyleColor();
end

local function draw_destination_context(id, index, destination)
    if (imgui.BeginPopupContextItem(id .. '_ctx_' .. tostring(index))) then
        imgui.Text(destination.alias);
        imgui.TextDisabled(destination.system_label or destination.system);
        imgui.Separator();

        if (is_favorite(destination)) then
            if (imgui.MenuItem('Remove from favorites')) then
                remove_favorite(destination);
            end
        else
            if (imgui.MenuItem('Add to favorites')) then
                add_favorite(destination);
            end
        end

        if (imgui.MenuItem('Warp')) then
            if (ctx.warp ~= nil) then
                ctx.warp(destination);
            end
        end
        imgui.EndPopup();
    end
end

local function draw_destination_table(id, items, options)
    options = options or T{};
    local rows = filtered(items);
    ctx.nav_rows = rows;
    ctx.selected_row_rect = nil;
    local rows_focused = ctx.nav_focus == 'rows';
    if (ctx.nav_index < 1) then ctx.nav_index = 1; end
    if (#rows > 0 and ctx.nav_index > #rows) then ctx.nav_index = #rows; end

    imgui.Text(string.format('%d destination%s', #rows, #rows == 1 and '' or 's'));
    begin_child(id, { 0, options.height or 430 }, true);

    if (#rows == 0) then
        local hint = unlock_hint(items);
        if (hint ~= nil) then
            imgui.TextDisabled(hint);
        else
            imgui.TextDisabled('No destinations for this view.');
        end
        imgui.EndChild();
        return;
    end

    local flags = bit.bor(
        ImGuiTableFlags_RowBg,
        ImGuiTableFlags_BordersInnerH,
        ImGuiTableFlags_Resizable,
        ImGuiTableFlags_ScrollY
    );

    local first_width = 36.0;
    if (imgui.BeginTable(id .. '_table', 4, flags)) then
        imgui.TableSetupColumn(' ', ImGuiTableColumnFlags_WidthFixed, first_width);
        imgui.TableSetupColumn('Area', ImGuiTableColumnFlags_WidthFixed, 175.0);
        imgui.TableSetupColumn('Warp', ImGuiTableColumnFlags_WidthStretch);
        imgui.TableSetupColumn('Type', ImGuiTableColumnFlags_WidthFixed, 118.0);
        imgui.TableHeadersRow();

        for index, destination in ipairs(rows) do
            imgui.TableNextRow();

            imgui.TableSetColumnIndex(0);
            draw_system_tag(destination);

            imgui.TableSetColumnIndex(1);
            imgui.Text(destination.region_name or 'Other');

            imgui.TableSetColumnIndex(2);
            local selectable_flags = ImGuiSelectableFlags_SpanAllColumns;
            if (options.favorite_order) then
                selectable_flags = bit.bor(selectable_flags, ImGuiSelectableFlags_AllowDoubleClick);
            end
            local is_selected = rows_focused and (ctx.nav_rows == rows and ctx.nav_index == index);
            if (imgui.Selectable(destination.alias .. '##ug_dest_' .. id .. '_' .. index, is_selected, selectable_flags, { 0, 22 })) then
                ctx.nav_index = index;
                ctx.nav_focus = 'rows';
                if (ctx.warp ~= nil and (not options.favorite_order or imgui.IsMouseDoubleClicked(0))) then
                    ctx.warp(destination);
                end
            end
            if (is_selected) then
                local min_x, min_y = imgui.GetItemRectMin();
                local max_x, max_y = imgui.GetItemRectMax();
                ctx.selected_row_rect = T{ min_x = min_x, min_y = min_y, max_x = max_x, max_y = max_y };
            end
            if (imgui.IsItemHovered()) then
                imgui.SetTooltip(destination.command_text);
            end
            if (is_selected and ctx.nav_changed) then
                imgui.SetScrollHereY(0.5);
                ctx.nav_changed = false;
            end
            if (options.favorite_order) then
                if (imgui.IsItemActive() and not imgui.IsItemHovered()) then
                    local _, dy = imgui.GetMouseDragDelta(0, 0.0);
                    local row_h = imgui.GetTextLineHeightWithSpacing();
                    local fav_index = favorite_index(destination);
                    if (dy ~= nil and dy <= -row_h and fav_index ~= nil and fav_index > 1) then
                        swap_favorites(fav_index, fav_index - 1);
                        ctx.nav_index = math.max(1, index - 1);
                        imgui.ResetMouseDragDelta(0);
                    elseif (dy ~= nil and dy >= row_h and fav_index ~= nil and fav_index < #favorites()) then
                        swap_favorites(fav_index, fav_index + 1);
                        ctx.nav_index = math.min(#rows, index + 1);
                        imgui.ResetMouseDragDelta(0);
                    end
                end
            end
            draw_destination_context(id, index, destination);

            imgui.TableSetColumnIndex(3);
            imgui.Text(destination.system_label or destination.system);
        end

        imgui.EndTable();
    end

    imgui.EndChild();
end

local function draw_toolbar()
    imgui.Text('Teleport');
    imgui.SameLine();
    imgui.TextDisabled('UberWarp directory');

    imgui.SetNextItemWidth(-1);
    imgui.InputTextWithHint('##ug_search', 'Search destination, area, or warp type...', ctx.search, 96);
    imgui.Separator();
end

local function draw_checkbox(label, box)
    if (box ~= nil and imgui.Checkbox(label, box)) then
        save_settings();
    end
end

local function draw_combo(label, box, options)
    if (box == nil) then
        return;
    end

    local current = tostring(box[1] or options[1]);
    if (imgui.BeginCombo(label, current, ImGuiComboFlags_None)) then
        for _, option in ipairs(options) do
            local selected = current == option;
            if (imgui.Selectable(option, selected)) then
                box[1] = option;
                save_settings();
            end
        end
        imgui.EndCombo();
    end
end

local function clamp_range_yalms(value)
    local n = tonumber(value) or 6.0;
    if (n < 0.1) then
        return 0.1;
    elseif (n > 6.0) then
        return 6.0;
    end
    return n;
end

local function draw_range_slider(box)
    if (box == nil) then
        return;
    end

    local value = { clamp_range_yalms(box[1]) };
    if (value[1] ~= box[1]) then
        box[1] = value[1];
    end

    imgui.SetNextItemWidth(260);
    if (imgui.SliderFloat('Teleport proximity range##ug_range_yalms', value, 0.1, 6.0, '%.1f yalm')) then
        box[1] = math.floor((clamp_range_yalms(value[1]) * 10.0) + 0.5) / 10.0;
        save_settings();
    end
    if (imgui.IsItemHovered()) then
        imgui.SetTooltip('Distance used for opening near teleport objects and closing when you leave range.');
    end
end

local function controller_scheme_key()
    if (ctx.settings == nil or ctx.settings.controller == nil) then
        return 'xbox';
    end

    local scheme = tostring(ctx.settings.controller.scheme[1] or 'Xbox'):lower();
    scheme = scheme:gsub('%s+', ''):gsub('[^%w]', '');
    if (scheme == 'dualsense' or scheme == 'dualshock' or scheme == 'playstation') then
        return 'dualsense';
    elseif (scheme == 'switch' or scheme == 'switchpro') then
        return 'switchpro';
    elseif (scheme == 'stadia') then
        return 'stadia';
    elseif (scheme == 'directinput' or scheme == 'dinput') then
        return 'directinput';
    end
    return 'xbox';
end

local function confirm_button_label(value)
    value = tostring(value or 'A'):upper();
    if (value ~= 'A' and value ~= 'B') then
        value = 'A';
    end

    local scheme = controller_scheme_key();
    if (scheme == 'dualsense') then
        return value == 'A' and 'Cross' or 'Circle';
    elseif (scheme == 'directinput') then
        return value == 'A' and 'Button A' or 'Button B';
    end
    return value;
end

local function draw_confirm_button_combo(box)
    if (box == nil) then
        return;
    end

    local current = tostring(box[1] or 'A'):upper();
    if (current ~= 'A' and current ~= 'B') then
        current = 'A';
        box[1] = current;
    end

    if (imgui.BeginCombo('Confirm Button##ug_ctrl_confirm', confirm_button_label(current), ImGuiComboFlags_None)) then
        for _, option in ipairs(T{ 'A', 'B' }) do
            local selected = current == option;
            if (imgui.Selectable(confirm_button_label(option), selected)) then
                box[1] = option;
                save_settings();
            end
        end
        imgui.EndCombo();
    end
end

local function draw_config_tab()
    local s = ctx.settings;
    if (s == nil) then
        return;
    end

    begin_child('##ug_config', { 0, 460 }, true);
    imgui.Text('Behavior');
    imgui.Separator();
    draw_checkbox('Open when near a teleport object', s.window.open_nearby);
    draw_checkbox('Open when interacting with a teleport object', s.window.open_on_interact);
    draw_checkbox('Close when leaving proximity range', s.window.close_out_of_range);
    draw_checkbox('Close after sending an UberWarp command', s.window.close_on_warp);
    draw_checkbox('Show only unlocked destinations', s.filters.show_unlocked_only);
    draw_range_slider(s.window.range_yalms);

    imgui.Spacing();
    imgui.Text('Controller');
    imgui.Separator();
    draw_checkbox('Enable controller navigation', s.controller.enabled);
    imgui.SetNextItemWidth(210);
    draw_combo('Controller Type##ug_ctrl_scheme', s.controller.scheme, T{ 'Xbox', 'DualSense', 'SwitchPro', 'Stadia', 'DirectInput' });
    imgui.SetNextItemWidth(210);
    draw_confirm_button_combo(s.controller.confirm_button);
    draw_checkbox('Block game input while controlling UberGuide', s.controller.block_input);

    imgui.EndChild();
end

local function current_nav_destination()
    if (ctx.nav_rows == nil or #ctx.nav_rows == 0) then
        return nil;
    end
    if (ctx.nav_index < 1) then ctx.nav_index = 1; end
    if (ctx.nav_index > #ctx.nav_rows) then ctx.nav_index = #ctx.nav_rows; end
    return ctx.nav_rows[ctx.nav_index];
end

local function active_tab_is_grouped()
    local tab = TABS[ctx.active_tab];
    return tab ~= nil and (tab.id == 'regions' or tab.id == 'expansions');
end

local function select_nav_group(index)
    if (ctx.nav_groups == nil or #ctx.nav_groups == 0 or ctx.nav_group_field == nil) then
        return;
    end

    if (index < 1) then
        index = 1;
    elseif (index > #ctx.nav_groups) then
        index = #ctx.nav_groups;
    end

    ctx.nav_group_index = index;
    local group = ctx.nav_groups[index];
    if (group ~= nil) then
        ctx[ctx.nav_group_field] = group.key;
        ctx.nav_index = 1;
        ctx.nav_changed = true;
    end
end

local function open_action_popup(destination)
    if (destination == nil) then
        return;
    end
    ctx.action_destination = destination;
    ctx.action_popup_index = 1;
    if (ctx.selected_row_rect ~= nil) then
        ctx.action_popup_pos = {
            ctx.selected_row_rect.min_x + 18,
            ctx.selected_row_rect.max_y + 2,
        };
    else
        ctx.action_popup_pos = nil;
    end
    ctx.open_action_popup = true;
end

local function action_popup_count()
    return ctx.action_destination ~= nil and 2 or 0;
end

local function action_popup_label(index)
    if (index == 1) then
        if (is_favorite(ctx.action_destination)) then
            return 'Remove from favorites';
        end
        return 'Add to favorites';
    end
    return 'Warp';
end

local function activate_action_popup(index)
    local destination = ctx.action_destination;
    if (destination == nil) then
        return;
    end

    if (index == 1) then
        if (is_favorite(destination)) then
            remove_favorite(destination);
        else
            add_favorite(destination);
        end
    elseif (index == 2 and ctx.warp ~= nil) then
        ctx.warp(destination);
    end
    ctx.action_popup_close = true;
end

local function draw_controller_action_popup()
    if (ctx.open_action_popup) then
        if (ctx.action_popup_pos ~= nil) then
            imgui.SetNextWindowPos(ctx.action_popup_pos, ImGuiCond_Always);
        end
        imgui.OpenPopup('##ug_controller_action');
        ctx.open_action_popup = false;
    end

    if (ctx.action_popup_pos ~= nil) then
        imgui.SetNextWindowPos(ctx.action_popup_pos, ImGuiCond_Appearing);
    end
    if (imgui.BeginPopup('##ug_controller_action')) then
        ctx.action_popup_visible = true;
        local destination = ctx.action_destination;
        if (destination ~= nil) then
            imgui.Text(destination.alias);
            imgui.TextDisabled(destination.system_label or destination.system);
            imgui.Separator();

            for index = 1, action_popup_count() do
                local selected = ctx.action_popup_index == index;
                if (selected) then
                    imgui.PushStyleColor(ImGuiCol_Header, { 0.22, 0.48, 0.62, 0.98 });
                    imgui.PushStyleColor(ImGuiCol_HeaderHovered, { 0.30, 0.58, 0.74, 1.00 });
                    imgui.PushStyleColor(ImGuiCol_HeaderActive, { 0.38, 0.66, 0.82, 1.00 });
                end

                if (imgui.Selectable(action_popup_label(index) .. '##ug_action_' .. tostring(index), selected, ImGuiSelectableFlags_DontClosePopups)) then
                    activate_action_popup(index);
                end
                if (selected) then
                    imgui.SetItemDefaultFocus();
                    imgui.PopStyleColor(3);
                end
            end
        end

        if (ctx.action_popup_close) then
            ctx.action_popup_close = false;
            imgui.CloseCurrentPopup();
            ctx.action_popup_visible = false;
        end
        imgui.EndPopup();
    else
        ctx.action_popup_visible = false;
        ctx.action_popup_close = false;
    end
end

local function set_active_tab(index)
    if (index < 1) then
        index = #TABS;
    elseif (index > #TABS) then
        index = 1;
    end
    if (ctx.active_tab ~= index) then
        ctx.active_tab = index;
        ctx.nav_focus = active_tab_is_grouped() and 'groups' or 'rows';
        ctx.nav_index = 1;
        ctx.nav_group_index = 1;
        ctx.nav_changed = true;
    end
end

local function draw_tabs()
    local focused = ctx.nav_focus == 'tabs';

    local tab_style_count = push_style_var(STYLE_ITEM_SPACING, { 5, 6 });

    for index, tab in ipairs(TABS) do
        local active = ctx.active_tab == index;
        local pushed = 0;
        if (active) then
            if (focused) then
                imgui.PushStyleColor(ImGuiCol_Button, { 0.22, 0.48, 0.62, 0.98 });
                imgui.PushStyleColor(ImGuiCol_ButtonHovered, { 0.30, 0.58, 0.74, 1.00 });
                imgui.PushStyleColor(ImGuiCol_ButtonActive, { 0.38, 0.66, 0.82, 1.00 });
            else
                imgui.PushStyleColor(ImGuiCol_Button, { 0.30, 0.30, 0.30, 1.00 });
                imgui.PushStyleColor(ImGuiCol_ButtonHovered, { 0.38, 0.38, 0.38, 1.00 });
                imgui.PushStyleColor(ImGuiCol_ButtonActive, { 0.46, 0.46, 0.46, 1.00 });
            end
            pushed = 3;
        elseif (focused) then
            imgui.PushStyleColor(ImGuiCol_Button, { 0.19, 0.23, 0.26, 0.95 });
            imgui.PushStyleColor(ImGuiCol_ButtonHovered, { 0.28, 0.34, 0.38, 1.00 });
            imgui.PushStyleColor(ImGuiCol_ButtonActive, { 0.34, 0.42, 0.48, 1.00 });
            pushed = 3;
        end

        local width = TAB_WIDTHS[tab.id] or 96;
        if (imgui.Button(tab.label .. '##ug_tab_' .. tab.id, { width, 28 })) then
            set_active_tab(index);
        end

        if (pushed > 0) then
            imgui.PopStyleColor(pushed);
        end

        if (index < #TABS) then
            imgui.SameLine();
        end
    end

    if (tab_style_count > 0) then
        imgui.PopStyleVar(tab_style_count);
    end
end

function ui.handle_controller_button(button)
    if (ctx.settings == nil or not ctx.settings.window.visible[1]) then
        return false;
    end

    if (ctx.action_popup_visible or ctx.open_action_popup) then
        local max_index = action_popup_count();
        if (button == 'UP') then
            ctx.action_popup_index = math.max(1, ctx.action_popup_index - 1);
        elseif (button == 'DOWN') then
            ctx.action_popup_index = math.min(math.max(1, max_index), ctx.action_popup_index + 1);
        elseif (button == 'CONFIRM') then
            activate_action_popup(ctx.action_popup_index);
        elseif (button == 'BACK' or button == 'MENU') then
            ctx.action_popup_close = true;
        end
        return true;
    end

    if (button == 'UP') then
        if (ctx.nav_focus == 'rows' and ctx.nav_index <= 1) then
            ctx.nav_focus = 'tabs';
        elseif (ctx.nav_focus == 'rows') then
            ctx.nav_index = math.max(1, ctx.nav_index - 1);
            ctx.nav_changed = true;
        elseif (ctx.nav_focus == 'groups') then
            if (ctx.nav_group_index <= 1) then
                ctx.nav_focus = 'tabs';
            else
                select_nav_group(ctx.nav_group_index - 1);
            end
        end
    elseif (button == 'DOWN') then
        if (ctx.nav_focus == 'tabs') then
            ctx.nav_focus = active_tab_is_grouped() and 'groups' or 'rows';
            ctx.nav_changed = true;
        elseif (ctx.nav_focus == 'groups') then
            select_nav_group(ctx.nav_group_index + 1);
        else
            local max_index = math.max(1, #ctx.nav_rows);
            ctx.nav_index = math.min(max_index, ctx.nav_index + 1);
            ctx.nav_changed = true;
        end
    elseif (button == 'LEFT') then
        if (ctx.nav_focus == 'rows' and active_tab_is_grouped()) then
            ctx.nav_focus = 'groups';
        else
            set_active_tab(ctx.active_tab - 1);
        end
    elseif (button == 'RIGHT') then
        if (ctx.nav_focus == 'groups') then
            ctx.nav_focus = 'rows';
            ctx.nav_changed = true;
        else
            set_active_tab(ctx.active_tab + 1);
        end
    elseif (button == 'CONFIRM') then
        if (ctx.nav_focus == 'groups') then
            ctx.nav_focus = 'rows';
            ctx.nav_changed = true;
        else
            local destination = current_nav_destination();
            if (destination ~= nil and ctx.warp ~= nil) then
                ctx.warp(destination);
            end
        end
    elseif (button == 'MENU') then
        if (ctx.nav_focus == 'rows') then
            open_action_popup(current_nav_destination());
        end
    elseif (button == 'BACK') then
        ctx.settings.window.visible[1] = false;
        save_settings();
    end

    return true;
end

local function ensure_selected(groups, field_name)
    if (#groups == 0) then
        ctx[field_name] = nil;
        return nil;
    end

    for _, group in ipairs(groups) do
        if (ctx[field_name] == group.key) then
            return group;
        end
    end

    ctx[field_name] = groups[1].key;
    return groups[1];
end

local function draw_grouped(id, groups, field_name)
    local visible_groups = T{};
    for _, group in ipairs(groups) do
        local count = #filtered(group.items);
        if (count > 0) then
            group.filtered_count = count;
            table.insert(visible_groups, group);
        end
    end

    ctx.nav_groups = visible_groups;
    ctx.nav_group_field = field_name;
    local selected = ensure_selected(visible_groups, field_name);
    if (selected ~= nil) then
        for index, group in ipairs(visible_groups) do
            if (group.key == selected.key) then
                ctx.nav_group_index = index;
                break;
            end
        end
    end

    begin_child(id .. '_groups', { 238, 460 }, true);
    if (#visible_groups == 0) then
        imgui.TextDisabled('No destinations for this view.');
    end
    for index, group in ipairs(visible_groups) do
        local pushed = 0;
        local selected_group = ctx[field_name] == group.key;
        local focused = ctx.nav_focus == 'groups' and ctx.nav_group_index == index;
        if (focused) then
            imgui.PushStyleColor(ImGuiCol_Header, { 0.22, 0.48, 0.62, 0.98 });
            imgui.PushStyleColor(ImGuiCol_HeaderHovered, { 0.30, 0.58, 0.74, 1.00 });
            imgui.PushStyleColor(ImGuiCol_HeaderActive, { 0.38, 0.66, 0.82, 1.00 });
            pushed = 3;
        end

        local label = string.format('%s (%d)##%s_%s', group.label, group.filtered_count or 0, id, tostring(group.key));
        if (imgui.Selectable(label, ctx[field_name] == group.key)) then
            ctx[field_name] = group.key;
            selected = group;
            ctx.nav_group_index = index;
            ctx.nav_focus = 'groups';
            ctx.nav_index = 1;
        end
        if (selected_group and ctx.nav_focus == 'groups' and ctx.nav_changed) then
            imgui.SetScrollHereY(0.5);
            ctx.nav_changed = false;
        end
        if (pushed > 0) then
            imgui.PopStyleColor(pushed);
        end
    end
    imgui.EndChild();

    imgui.SameLine();

    begin_child(id .. '_content', { 0, 460 }, false);
    if (selected ~= nil) then
        draw_destination_table(id .. '_destinations', selected.items, T{ height = 430 });
    else
        begin_child(id .. '_destinations', { 0, 430 }, true);
        imgui.TextDisabled('No destinations for this view.');
        imgui.EndChild();
    end
    imgui.EndChild();
end

local function draw_current_tab()
    local current = data.get_current_context();
    local items = data.filter_current_area(ctx.destinations, current);
    local header = current.region_name or current.zone_name or 'Current area';

    imgui.Text(header);
    imgui.SameLine();
    imgui.TextDisabled(string.format('Zone %d', current.zone or 0));
    draw_destination_table('##ug_current', items);
end

local function draw_favorites_tab()
    local items = favorite_destinations();
    if (#items == 0) then
        ctx.nav_rows = T{};
        begin_child('##ug_favorites_empty', { 0, 430 }, true);
        imgui.TextDisabled('No favorites yet.');
        imgui.TextDisabled('Right-click a destination and choose Add to favorites.');
        imgui.EndChild();
        return;
    end

    imgui.TextDisabled('Drag a favorite up or down to reorder it.');
    draw_destination_table('##ug_favorites', items, T{ favorite_order = true, height = 410 });
end

function ui.initialize(settings, destinations, warp_callback, save_callback)
    ctx.settings = settings;
    ctx.destinations = destinations or T{};
    ctx.warp = warp_callback;
    ctx.save = save_callback;
    rebuild_destination_index();
end

function ui.set_destinations(destinations)
    ctx.destinations = destinations or T{};
    rebuild_destination_index();
    ctx.selected_region = nil;
    ctx.selected_expansion = nil;
end

function ui.set_nearby_target(text)
    ctx.nearby_target = text;
end

function ui.set_system_filter(system_id)
    if (system_id == nil or system_id == '' or system_id == 'all') then
        ctx.system_filter = 'all';
    else
        ctx.system_filter = system_id;
    end

    ctx.nav_focus = active_tab_is_grouped() and 'groups' or 'rows';
    ctx.nav_index = 1;
    ctx.nav_group_index = 1;
    ctx.nav_changed = true;
end

function ui.set_uberwarp_loaded(loaded)
    ctx.uberwarp_loaded = loaded == true;
end

function ui.render()
    if (ctx.settings == nil or not ctx.settings.window.visible[1]) then
        return;
    end

    local color_count, var_count = push_theme();
    local window = ctx.settings.window;
    imgui.SetNextWindowPos({ window.x[1] or 120, window.y[1] or 120 }, ImGuiCond_FirstUseEver);
    imgui.SetNextWindowSize({ window.width[1] or 650, window.height[1] or 610 }, ImGuiCond_FirstUseEver);

    local flags = bit.bor(ImGuiWindowFlags_NoCollapse, ImGuiWindowFlags_NoSavedSettings);
    if (imgui.Begin('UberGuide', ctx.settings.window.visible, flags)) then
        local wx, wy = imgui.GetWindowPos();
        local ww, wh = imgui.GetWindowSize();
        if (wx ~= nil and wy ~= nil and ww ~= nil and wh ~= nil) then
            local changed = math.abs((window.x[1] or 0) - wx) > 0.5 or
                math.abs((window.y[1] or 0) - wy) > 0.5 or
                math.abs((window.width[1] or 0) - ww) > 0.5 or
                math.abs((window.height[1] or 0) - wh) > 0.5;
            window.x[1], window.y[1], window.width[1], window.height[1] = wx, wy, ww, wh;
            if (changed and (os.clock() - ctx.last_geometry_save) > 0.75) then
                ctx.last_geometry_save = os.clock();
                save_settings();
            end
        end

        imgui.Text('UberGuide');
        imgui.SameLine();
        local unlocked = data.unlocked_count(ctx.destinations);
        imgui.TextDisabled(string.format('%d unlocked routes', unlocked or 0));
        if (ctx.nearby_target ~= nil) then
            imgui.SameLine();
            imgui.TextDisabled('Nearby: ' .. ctx.nearby_target);
        end
        if (not ctx.uberwarp_loaded) then
            imgui.PushStyleColor(ImGuiCol_Text, { 0.95, 0.74, 0.28, 1.00 });
            imgui.TextWrapped('UberWarp is not loaded. Load UberWarp before selecting a route.');
            imgui.PopStyleColor();
        end

        draw_toolbar();

        draw_tabs();
        imgui.Spacing();

        if (ctx.active_tab == 1) then
            draw_favorites_tab();
        elseif (ctx.active_tab == 2) then
            draw_current_tab();
        elseif (ctx.active_tab == 3) then
            draw_grouped('##ug_regions', data.group_by_region(ctx.destinations), 'selected_region');
        elseif (ctx.active_tab == 4) then
            draw_grouped('##ug_expansions', data.group_by_expansion(ctx.destinations), 'selected_expansion');
        elseif (ctx.active_tab == 5) then
            draw_destination_table('##ug_all', ctx.destinations);
        elseif (ctx.active_tab == 6) then
            ctx.nav_rows = T{};
            ctx.selected_row_rect = nil;
            draw_config_tab();
        end

        draw_controller_action_popup();
    end

    imgui.End();
    pop_theme(color_count, var_count);
end

return ui;
