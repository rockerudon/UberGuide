addon.name    = 'UberGuide';
addon.author  = 'rockerudon';
addon.version = '1.0';
addon.desc    = 'ImGui teleport directory for UberWarp.';
addon.link    = '';

require('common');

local chat = require('chat');
local settings = require('settings');
local data = require('uberguide_data');
local ui = require('uberguide_ui');
local config = require('uberguide_config');

local default_settings = T{
    window = T{
        visible = T{ false },
        close_on_warp = T{ true },
        open_nearby = T{ true },
        open_on_interact = T{ true },
        close_out_of_range = T{ true },
        range_yalms = T{ 6.0 },
        x = T{ 120 },
        y = T{ 120 },
        width = T{ 650 },
        height = T{ 610 },
    },
    filters = T{
        show_unlocked_only = T{ true },
    },
    controller = T{
        enabled = T{ true },
        scheme = T{ 'Xbox' },
        confirm_button = T{ 'A' },
        block_input = T{ true },
    },
    favorites = T{},
};

local app = T{
    settings = settings.load(default_settings),
    destinations = T{},
    suppress_interact_until = 0,
    last_warp_command = nil,
    last_warp_time = 0,
    uberwarp_loaded = false,
    warned_uberwarp_missing = false,
    last_uberwarp_check = 0,
};

local function clamp_range_yalms(value)
    local n = tonumber(value) or 6.0;
    if (n < 0.1) then
        return 0.1;
    elseif (n > 6.0) then
        return 6.0;
    end
    return n;
end

if (app.settings.favorites == nil) then
    app.settings.favorites = T{};
end
if (app.settings.window.close_on_warp == nil) then
    app.settings.window.close_on_warp = T{ true };
end
if (app.settings.window.open_nearby == nil) then
    app.settings.window.open_nearby = T{ true };
end
if (app.settings.window.open_on_interact == nil) then
    app.settings.window.open_on_interact = T{ true };
end
if (app.settings.window.close_out_of_range == nil) then
    app.settings.window.close_out_of_range = T{ true };
end
if (app.settings.window.range_yalms == nil) then app.settings.window.range_yalms = T{ 6.0 }; end
app.settings.window.range_yalms[1] = clamp_range_yalms(app.settings.window.range_yalms[1]);
if (app.settings.window.x == nil) then app.settings.window.x = T{ 120 }; end
if (app.settings.window.y == nil) then app.settings.window.y = T{ 120 }; end
if (app.settings.window.width == nil) then app.settings.window.width = T{ 650 }; end
if (app.settings.window.height == nil) then app.settings.window.height = T{ 610 }; end
if (app.settings.filters == nil) then
    app.settings.filters = T{};
end
if (app.settings.filters.show_unlocked_only == nil) then
    app.settings.filters.show_unlocked_only = T{ true };
end
if (app.settings.controller == nil) then
    app.settings.controller = T{};
end
if (app.settings.controller.enabled == nil) then app.settings.controller.enabled = T{ true }; end
if (app.settings.controller.scheme == nil) then app.settings.controller.scheme = T{ 'Xbox' }; end
if (app.settings.controller.confirm_button == nil) then app.settings.controller.confirm_button = T{ 'A' }; end
if (app.settings.controller.block_input == nil) then app.settings.controller.block_input = T{ true }; end

config.load(app.settings);
app.settings.window.range_yalms[1] = clamp_range_yalms(app.settings.window.range_yalms[1]);
do
    local scheme = tostring(app.settings.controller.scheme[1] or 'Xbox'):lower():gsub('%s+', ''):gsub('[^%w]', '');
    if (scheme == 'xbox' or scheme == 'xinput') then
        app.settings.controller.scheme[1] = 'Xbox';
    elseif (scheme == 'dualsense' or scheme == 'dualshock' or scheme == 'playstation') then
        app.settings.controller.scheme[1] = 'DualSense';
    elseif (scheme == 'switch' or scheme == 'switchpro') then
        app.settings.controller.scheme[1] = 'SwitchPro';
    elseif (scheme == 'stadia') then
        app.settings.controller.scheme[1] = 'Stadia';
    else
        app.settings.controller.scheme[1] = 'DirectInput';
    end
end
do
    local confirm = tostring(app.settings.controller.confirm_button[1] or 'A'):upper();
    if (confirm ~= 'A' and confirm ~= 'B') then
        confirm = 'A';
    end
    app.settings.controller.confirm_button[1] = confirm;
end
local auto_state = T{
    last_scan = 0,
    near = false,
    target_key = nil,
};

local TELEPORT_PATTERNS = T{
    '^Home Point',
    '^Survival Guide',
    '^Waypoint',
    '^Proto%-Waypoint',
    '^Geomagnetic Fount$',
    '^Runic Portal',
    '^Eschan Portal',
    '^Veridical Conflux',
    '^Cavernous Maw',
    '^Dimensional Portal',
    '^Translocator',
    '^Igsli$',
    '^Urbiolaine$',
    '^Teldro%-Kesdrodo$',
    '^Yonolala$',
    '^Nunaarl Bthtrogg$',
};

local function print_message(message)
    print(chat.header(addon.name):append(chat.message(message)));
end

local function print_warning(message)
    print(chat.header(addon.name):append(chat.error(message)));
end

local function save_all()
    settings.save();
    config.save(app.settings);
end

local function is_uberwarp_loaded()
    local ok_manager, plugin_manager = pcall(function() return AshitaCore:GetPluginManager(); end);
    if (not ok_manager or plugin_manager == nil) then
        return false;
    end

    for _, name in ipairs(T{ 'UberWarp', 'uberwarp' }) do
        local ok, plugin = pcall(function() return plugin_manager:Get(name); end);
        if (ok and plugin ~= nil) then
            return true;
        end
    end

    return false;
end

local function update_uberwarp_status(verbose, force_warning)
    local loaded = is_uberwarp_loaded();
    app.uberwarp_loaded = loaded;
    ui.set_uberwarp_loaded(loaded);

    if (loaded) then
        app.warned_uberwarp_missing = false;
    elseif (verbose and (force_warning or not app.warned_uberwarp_missing)) then
        print_warning('UberWarp is not loaded. Load UberWarp before selecting a route.');
        app.warned_uberwarp_missing = true;
    end

    return loaded;
end

local XINPUT_BUTTONS = {
    [0] = 'DPAD_UP',
    [1] = 'DPAD_DOWN',
    [2] = 'DPAD_LEFT',
    [3] = 'DPAD_RIGHT',
    [4] = 'START',
    [5] = 'BACK',
    [6] = 'L3',
    [7] = 'R3',
    [8] = 'L1',
    [9] = 'R1',
    [12] = 'A',
    [13] = 'B',
    [14] = 'X',
    [15] = 'Y',
};

local controller_state = T{
    repeat_action = nil,
    repeat_button = nil,
    repeat_next = 0,
    dinput_pov = nil,
    buttons = T{},
};

local REPEAT_DELAY = 0.32;
local REPEAT_INTERVAL = 0.075;

local NAV_ACTIONS = {
    DPAD_UP = 'UP',
    DPAD_DOWN = 'DOWN',
    DPAD_LEFT = 'LEFT',
    DPAD_RIGHT = 'RIGHT',
};

local DINPUT_POV = {
    [0] = 'DPAD_UP',
    [4500] = 'DPAD_UP',
    [9000] = 'DPAD_RIGHT',
    [13500] = 'DPAD_RIGHT',
    [18000] = 'DPAD_DOWN',
    [22500] = 'DPAD_DOWN',
    [27000] = 'DPAD_LEFT',
    [31500] = 'DPAD_LEFT',
};

local DINPUT_DPAD_BUTTON = 32;

local DINPUT_BUTTONS = {
    playstation = {
        [48] = 'X', [49] = 'A', [50] = 'B', [51] = 'Y',
        [52] = 'L1', [53] = 'R1', [56] = 'BACK', [57] = 'START',
        [58] = 'L3', [59] = 'R3',
    },
    switchpro = {
        [48] = 'A', [49] = 'B', [50] = 'X', [51] = 'Y',
        [52] = 'L1', [53] = 'R1', [56] = 'BACK', [57] = 'START',
        [58] = 'L3', [59] = 'R3',
    },
    stadia = {
        [48] = 'A', [49] = 'B', [50] = 'X', [51] = 'Y',
        [52] = 'L1', [53] = 'R1', [54] = 'L3', [55] = 'R3',
        [56] = 'BACK', [57] = 'START',
    },
    dinput = {
        [48] = 'X', [49] = 'A', [50] = 'B', [51] = 'Y',
        [52] = 'L1', [53] = 'R1', [56] = 'BACK', [57] = 'START',
        [58] = 'L3', [59] = 'R3',
    },
};

local function get_position(entity)
    if (entity == nil or entity.Movement == nil or entity.Movement.LocalPosition == nil) then
        return nil;
    end

    return entity.Movement.LocalPosition;
end

local function normalize_entity_name(name)
    if (name == nil) then
        return '';
    end

    name = tostring(name):gsub('_', ' ');
    return name:match('^%s*(.-)%s*$') or '';
end

local function is_teleport_entity(name)
    name = normalize_entity_name(name);
    if (name == '') then
        return false;
    end

    for _, pattern in ipairs(TELEPORT_PATTERNS) do
        if (name:match(pattern) ~= nil) then
            return true;
        end
    end
    return false;
end

local function system_from_entity_name(name)
    name = normalize_entity_name(name);
    if (name:match('^Home Point') ~= nil) then
        return 'hp';
    elseif (name:match('^Survival Guide') ~= nil) then
        return 'sg';
    elseif (name:match('^Waypoint') ~= nil) then
        return 'wp';
    elseif (name:match('^Proto%-Waypoint') ~= nil or name == 'Geomagnetic Fount') then
        return 'pw';
    elseif (name:match('^Runic Portal') ~= nil) then
        return 'rp';
    elseif (name:match('^Eschan Portal') ~= nil or name == 'Ethereal Ingress' or
        name == 'Undulating Confluence' or name == 'Dimensional Portal') then
        return 'ep';
    elseif (name:match('^Veridical Conflux') ~= nil or name == 'Cavernous Maw') then
        return 'ab';
    elseif (name == 'Igsli' or name == 'Urbiolaine' or name == 'Teldro-Kesdrodo' or
        name == 'Yonolala' or name == 'Nunaarl Bthtrogg') then
        return 'uc';
    end
    return nil;
end

local function system_from_menu_id(menu_id)
    menu_id = tonumber(menu_id);
    if (menu_id == nil) then
        return nil;
    end

    if (menu_id >= 8700 and menu_id <= 8704) then
        return 'hp';
    elseif (menu_id == 8500 or menu_id == 8501) then
        return 'sg';
    elseif ((menu_id >= 5000 and menu_id <= 5008) or menu_id == 10121) then
        return 'wp';
    elseif (menu_id == 10209 or menu_id == 10012 or menu_id == 345 or menu_id == 266 or menu_id == 141) then
        return 'pw';
    elseif (menu_id == 101 or (menu_id >= 120 and menu_id <= 215) or
        menu_id == 109 or menu_id == 117 or menu_id == 118) then
        return 'rp';
    elseif (menu_id == 598 or menu_id == 3529 or menu_id == 879 or menu_id == 5149) then
        return 'uc';
    elseif (menu_id == 9701 or menu_id == 9100 or menu_id == 65 or menu_id == 14 or
        menu_id == 926 or menu_id == 222 or menu_id == 4 or menu_id == 1) then
        return 'ep';
    elseif (menu_id == 404 or menu_id == 795 or menu_id == 873 or menu_id == 339 or
        menu_id == 433 or menu_id == 10185 or menu_id == 107 or menu_id == 100 or
        menu_id == 218 or menu_id == 61 or menu_id == 55 or menu_id == 47 or
        menu_id == 914 or menu_id == 204 or menu_id == 908 or menu_id == 200 or
        menu_id == 123) then
        return 'ab';
    end

    return nil;
end

local function find_nearby_teleport()
    local player = GetPlayerEntity();
    local player_pos = get_position(player);
    if (player_pos == nil) then
        return nil;
    end

    local distance = clamp_range_yalms(app.settings.window.range_yalms[1]);

    local max_sq = distance * distance;
    local nearest = nil;
    local nearest_sq = max_sq;

    for index = 0, 2303 do
        local entity = GetEntity(index);
        if (entity ~= nil and is_teleport_entity(entity.Name)) then
            local pos = get_position(entity);
            if (pos ~= nil) then
                local dx = pos.X - player_pos.X;
                local dy = pos.Y - player_pos.Y;
                local dz = pos.Z - player_pos.Z;
                local dist_sq = (dx * dx) + (dy * dy) + (dz * dz);

                if (dist_sq <= nearest_sq) then
                    nearest_sq = dist_sq;
                    nearest = T{
                        index = index,
                        name = normalize_entity_name(entity.Name),
                        system_id = system_from_entity_name(entity.Name),
                        distance = math.sqrt(dist_sq),
                    };
                end
            end
        end
    end

    return nearest;
end

local function update_auto_open()
    local should_open = app.settings.window.open_nearby[1];
    local should_close = app.settings.window.close_out_of_range[1];
    if (not should_open and not should_close) then
        auto_state.near = false;
        auto_state.target_key = nil;
        ui.set_nearby_target(nil);
        return;
    end

    local now = os.clock();
    if ((now - auto_state.last_scan) < 0.25) then
        return;
    end
    auto_state.last_scan = now;

    local target = find_nearby_teleport();
    if (target == nil) then
        if (auto_state.near and should_close) then
            app.settings.window.visible[1] = false;
        end
        auto_state.near = false;
        auto_state.target_key = nil;
        ui.set_nearby_target(nil);
        return;
    end

    local key = tostring(target.index) .. ':' .. target.name;
    ui.set_nearby_target(string.format('%s (%0.1f yalms)', target.name, target.distance));

    local entered_range = not auto_state.near or auto_state.target_key ~= key;
    auto_state.near = true;
    auto_state.target_key = key;

    if (should_open and entered_range and os.clock() >= (app.suppress_interact_until or 0)) then
        app.settings.window.visible[1] = true;
        ui.set_system_filter(target.system_id);
    end
end

local function current_target_teleport()
    local target_manager = AshitaCore:GetMemoryManager():GetTarget();
    if (target_manager == nil) then
        return nil;
    end

    local index = target_manager:GetTargetIndex(0);
    if (index == nil or index == 0) then
        return nil;
    end

    local entity = GetEntity(index);
    if (entity == nil or not is_teleport_entity(entity.Name)) then
        return nil;
    end

    local server_id = entity.ServerId;
    if (server_id == nil or server_id == 0) then
        server_id = target_manager:GetServerId(0);
    end
    local target_index = entity.TargetIndex;
    if (target_index == nil or target_index == 0) then
        target_index = index;
    end

    return T{
        index = index,
        target = server_id,
        target_index = target_index,
        zone = AshitaCore:GetMemoryManager():GetParty():GetMemberZone(0),
        name = normalize_entity_name(entity.Name),
    };
end

local function open_from_interaction()
    if (not app.settings.window.open_on_interact[1]) then
        return;
    end

    if (os.clock() < (app.suppress_interact_until or 0)) then
        return;
    end

    local target = current_target_teleport();
    if (target == nil) then
        return;
    end

    app.settings.window.visible[1] = true;
    ui.set_nearby_target(target.name .. ' (interaction)');
    ui.set_system_filter(system_from_entity_name(target.name));
end

local function open_for_current_target()
    app.settings.window.visible[1] = true;
    update_uberwarp_status(true, true);

    local target = current_target_teleport();
    if (target == nil) then
        ui.set_nearby_target(nil);
        ui.set_system_filter('all');
        return false;
    end

    ui.set_nearby_target(target.name .. ' (target)');
    ui.set_system_filter(system_from_entity_name(target.name));
    return true;
end

local function controller_active()
    return app.settings.window.visible[1] and app.settings.controller.enabled[1];
end

local function should_block_controller(button_name)
    if (button_name == nil) then
        return false;
    end

    if (not app.settings.controller.block_input[1]) then
        return false;
    end

    return controller_active();
end

local function controller_scheme()
    local scheme = tostring(app.settings.controller.scheme[1] or 'Xbox'):lower();
    scheme = scheme:gsub('%s+', ''):gsub('[^%w]', '');

    if (scheme == 'xbox' or scheme == 'xinput') then
        return 'xbox';
    elseif (scheme == 'dualsense' or scheme == 'dualshock' or scheme == 'playstation') then
        return 'dualsense';
    elseif (scheme == 'switch' or scheme == 'switchpro') then
        return 'switchpro';
    elseif (scheme == 'stadia') then
        return 'stadia';
    end

    return 'dinput';
end

local function dinput_button_name(button_id)
    local scheme = controller_scheme();
    if (scheme == 'xbox' or scheme == 'xinput') then
        return nil;
    end
    if (scheme == 'dualsense') then
        scheme = 'playstation';
    elseif (scheme == 'generic') then
        scheme = 'dinput';
    end

    local profile = DINPUT_BUTTONS[scheme] or DINPUT_BUTTONS.dinput;
    return profile[button_id];
end

local function dinput_pov_button_name(pov)
    if (pov == nil or pov == -1 or pov == 65535) then
        return nil;
    end
    return DINPUT_POV[pov];
end

local function face_button(value)
    value = tostring(value or ''):upper();
    if (value == 'A' or value == 'B') then
        return value;
    end
    return nil;
end

local function opposite_face_button(value)
    value = face_button(value);
    if (value == 'B') then
        return 'A';
    end
    return 'B';
end

local function dispatch_controller_button(button_name)
    local confirm = face_button(app.settings.controller.confirm_button[1]) or 'A';
    local back = opposite_face_button(confirm);
    if (button_name == confirm) then
        ui.handle_controller_button('CONFIRM');
    elseif (button_name == 'X' or button_name == 'Y') then
        ui.handle_controller_button('MENU');
    elseif (button_name == back) then
        ui.handle_controller_button('BACK');
    elseif (button_name == 'DPAD_UP') then
        ui.handle_controller_button('UP');
    elseif (button_name == 'DPAD_DOWN') then
        ui.handle_controller_button('DOWN');
    elseif (button_name == 'DPAD_LEFT') then
        ui.handle_controller_button('LEFT');
    elseif (button_name == 'DPAD_RIGHT') then
        ui.handle_controller_button('RIGHT');
    elseif (button_name == 'BACK') then
        ui.handle_controller_button('BACK');
    end
end

local function set_repeat_button(button_name, is_pressed)
    local action = NAV_ACTIONS[button_name];
    if (action == nil) then
        return;
    end

    if (is_pressed and controller_active()) then
        controller_state.repeat_button = button_name;
        controller_state.repeat_action = action;
        controller_state.repeat_next = os.clock() + REPEAT_DELAY;
    elseif (controller_state.repeat_button == button_name) then
        controller_state.repeat_button = nil;
        controller_state.repeat_action = nil;
        controller_state.repeat_next = 0;
    end
end

local function set_dinput_pov(button_name)
    if (button_name == controller_state.dinput_pov) then
        return;
    end

    if (controller_state.dinput_pov ~= nil) then
        set_repeat_button(controller_state.dinput_pov, false);
    end

    controller_state.dinput_pov = button_name;
    if (button_name ~= nil and controller_active()) then
        dispatch_controller_button(button_name);
        set_repeat_button(button_name, true);
    end
end

local function handle_controller_button_event(source, button_name, is_pressed, e)
    if (button_name == nil) then
        return;
    end

    local block = should_block_controller(button_name);
    if (not controller_active()) then
        if (block and e ~= nil) then
            e.blocked = true;
        end
        return;
    end

    local state_key = tostring(source) .. ':' .. tostring(button_name);
    local was_pressed = controller_state.buttons[state_key] == true;
    if (was_pressed == is_pressed) then
        if (block and e ~= nil) then
            e.blocked = true;
        end
        return;
    end
    controller_state.buttons[state_key] = is_pressed;

    if (is_pressed) then
        dispatch_controller_button(button_name);
    end
    set_repeat_button(button_name, is_pressed);

    if (block and e ~= nil) then
        e.blocked = true;
    end
end

local function update_controller_repeat()
    if (not controller_active()) then
        controller_state.repeat_button = nil;
        controller_state.repeat_action = nil;
        controller_state.repeat_next = 0;
        controller_state.buttons = T{};
        return;
    end

    if (controller_state.repeat_action == nil) then
        return;
    end

    local now = os.clock();
    if (now >= controller_state.repeat_next) then
        ui.handle_controller_button(controller_state.repeat_action);
        controller_state.repeat_next = now + REPEAT_INTERVAL;
    end
end

local function load_destinations()
    app.destinations = data.load_all();
    ui.set_destinations(app.destinations);
end

local function route_count_text()
    local unlocked = data.unlocked_count(app.destinations);
    return string.format('%d unlocked routes', unlocked or 0);
end

local function send_warp(destination)
    if (destination == nil) then
        return;
    end

    if (not update_uberwarp_status(true)) then
        return;
    end

    if (data.is_system_learned(destination.system) and not data.destination_unlocked(destination)) then
        print_warning('That destination is not learned as unlocked. Check this teleport once to refresh UberGuide.');
        return;
    end

    local now = os.clock();
    if (app.last_warp_command == destination.command_text and (now - app.last_warp_time) < 0.75) then
        return;
    end

    app.last_warp_command = destination.command_text;
    app.last_warp_time = now;
    app.suppress_interact_until = now + 4.00;

    AshitaCore:GetChatManager():QueueCommand(1, destination.command_text);

    if (app.settings.window.close_on_warp[1]) then
        app.settings.window.visible[1] = false;
    end
end

local MENU_ID_OFFSETS = T{ 0x2C, 0x0C, 0x30, 0x28, 0x2E, 0x32, 0x10, 0x12, 0x0A };

local function read_u16(packet, offset)
    if (packet == nil or #packet < offset + 2) then
        return nil;
    end

    local ok, value = pcall(struct.unpack, 'H', packet, offset + 1);
    if (ok) then
        return value;
    end
    return nil;
end

local function detect_menu_system(packet)
    for _, offset in ipairs(MENU_ID_OFFSETS) do
        local menu_id = read_u16(packet, offset);
        local system_id = system_from_menu_id(menu_id);
        if (system_id ~= nil) then
            return system_id, menu_id;
        end
    end

    return nil, nil;
end

local function packet_menu_parameters(packet_id, packet)
    if (packet == nil) then
        return nil;
    end

    local offset = nil;
    if (packet_id == 0x032 or packet_id == 0x034) then
        offset = 0x08;
    elseif (packet_id == 0x033) then
        offset = 0x50;
    else
        return nil;
    end

    if (#packet < offset + 32) then
        return nil;
    end

    return packet:sub(offset + 1, offset + 32);
end

local function update_unlocks_from_menu_packet(e)
    local packet = e.data_modified or e.data;
    if (packet == nil) then
        return;
    end

    local detected_system = detect_menu_system(packet);
    local target = current_target_teleport();
    local system_id = target ~= nil and system_from_entity_name(target.name) or detected_system;
    if (system_id == nil) then
        return;
    end

    ui.set_system_filter(system_id);

    local params = packet_menu_parameters(e.id, packet);
    local changed, known, cache_changed = data.apply_unlocks(app.destinations, system_id, params);
    if (changed) then
        ui.set_destinations(app.destinations);
    end
    if (cache_changed and known ~= nil and known > 0) then
        print_message(string.format('Learned %d %s unlock states.', known, data.system_label(system_id)));
    end
end

ashita.events.register('load', 'uberguide_load_cb', function()
    load_destinations();
    ui.initialize(app.settings, app.destinations, send_warp, save_all);
    update_uberwarp_status(true);
    save_all();
    print_message(string.format('Loaded %s. Use /ug to open.', route_count_text()));
end);

ashita.events.register('unload', 'uberguide_unload_cb', function()
    save_all();
end);

ashita.events.register('command', 'uberguide_command_cb', function(e)
    local args = e.command:args();
    if (#args == 0) then
        return;
    end

    local cmd = args[1]:lower();
    if (cmd ~= '/ug' and cmd ~= '/uberguide') then
        return;
    end

    e.blocked = true;

    if (#args == 1) then
        local visible = not app.settings.window.visible[1];
        app.settings.window.visible[1] = visible;
        if (app.settings.window.visible[1]) then
            open_for_current_target();
        end
        return;
    end

    local sub = args[2]:lower();
    if (sub == 'show' or sub == 'on') then
        open_for_current_target();
    elseif (sub == 'target') then
        open_for_current_target();
    elseif (sub == 'hide' or sub == 'off') then
        app.settings.window.visible[1] = false;
    elseif (sub == 'reload') then
        load_destinations();
        print_message(string.format('Reloaded %s.', route_count_text()));
    elseif (sub == 'nearby') then
        app.settings.window.open_nearby[1] = not app.settings.window.open_nearby[1];
        print_message('Open near teleport object: ' .. tostring(app.settings.window.open_nearby[1]));
        save_all();
    elseif (sub == 'closeonwarp') then
        app.settings.window.close_on_warp[1] = not app.settings.window.close_on_warp[1];
        print_message('Close on warp: ' .. tostring(app.settings.window.close_on_warp[1]));
        save_all();
    elseif (sub == 'interact') then
        app.settings.window.open_on_interact[1] = not app.settings.window.open_on_interact[1];
        print_message('Open on teleport interaction: ' .. tostring(app.settings.window.open_on_interact[1]));
        save_all();
    elseif (sub == 'closeoutofrange') then
        app.settings.window.close_out_of_range[1] = not app.settings.window.close_out_of_range[1];
        print_message('Close out of range: ' .. tostring(app.settings.window.close_out_of_range[1]));
        save_all();
    else
        print_message('Commands: /ug, /ug target, /ug show, /ug hide, /ug reload, /ug nearby, /ug closeonwarp, /ug interact, /ug closeoutofrange');
    end
end);

ashita.events.register('packet_out', 'uberguide_packet_out_cb', function(e)
    if (e.id == 0x01A) then
        open_from_interaction();
    end
end);

ashita.events.register('packet_in', 'uberguide_packet_in_cb', function(e)
    if (e.id == 0x032 or e.id == 0x033 or e.id == 0x034) then
        update_unlocks_from_menu_packet(e);
    end
end);

ashita.events.register('xinput_button', 'uberguide_xinput_button_cb', function(e)
    local button_name = XINPUT_BUTTONS[e.button];
    if (button_name == nil) then
        return;
    end

    local is_pressed = (e.state == 1);
    handle_controller_button_event('xinput', button_name, is_pressed, e);
end);

ashita.events.register('dinput_button', 'uberguide_dinput_button_cb', function(e)
    local scheme = controller_scheme();
    if (scheme ~= 'xbox' and scheme ~= 'xinput' and e.button == DINPUT_DPAD_BUTTON) then
        local button_name = dinput_pov_button_name(e.state);
        set_dinput_pov(button_name);
        if (controller_active() and should_block_controller(button_name)) then
            e.blocked = true;
        end
        return;
    end

    local button_name = dinput_button_name(e.button);
    if (button_name == nil) then
        return;
    end

    local is_pressed = (e.state == 128 or e.state == 1);
    handle_controller_button_event('dinput', button_name, is_pressed, e);
end);

ashita.events.register('dinput_state', 'uberguide_dinput_state_cb', function(e)
    local scheme = controller_scheme();
    if (scheme == 'xbox' or scheme == 'xinput') then
        return;
    end

    local pov = e.pov;
    if (pov == nil) then
        return;
    end

    local button_name = dinput_pov_button_name(pov);
    set_dinput_pov(button_name);
end);

ashita.events.register('d3d_present', 'uberguide_present_cb', function()
    local now = os.clock();
    if ((now - (app.last_uberwarp_check or 0)) > 1.00) then
        app.last_uberwarp_check = now;
        update_uberwarp_status(false);
    end

    update_auto_open();
    update_controller_repeat();
    ui.render();
end);
