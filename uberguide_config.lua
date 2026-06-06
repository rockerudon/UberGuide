require('common');

local config = T{};

local FILE_PATH = nil;

local function install_path()
    local root = AshitaCore:GetInstallPath();
    if (root:sub(-1) ~= '\\' and root:sub(-1) ~= '/') then
        root = root .. '\\';
    end
    return root;
end

local function path()
    if (FILE_PATH == nil) then
        FILE_PATH = install_path() .. 'config\\addons\\uberguide\\settings.ini';
    end
    return FILE_PATH;
end

local function trim(value)
    value = tostring(value or '');
    return value:match('^%s*(.-)%s*$') or '';
end

local function split(value, sep)
    local result = T{};
    value = tostring(value or '');
    sep = sep or ',';
    if (value == '') then
        return result;
    end

    for part in string.gmatch(value .. sep, '(.-)' .. sep) do
        part = trim(part);
        if (part ~= '') then
            table.insert(result, part);
        end
    end
    return result;
end

local function bool_value(value, fallback)
    value = tostring(value or ''):lower();
    if (value == 'true' or value == '1' or value == 'yes' or value == 'on') then
        return true;
    elseif (value == 'false' or value == '0' or value == 'no' or value == 'off') then
        return false;
    end
    return fallback;
end

local function number_value(value, fallback)
    local n = tonumber(value);
    if (n == nil) then
        return fallback;
    end
    return n;
end

local function range_value(value, fallback)
    local n = number_value(value, fallback);
    if (n < 0.1) then
        return 0.1;
    elseif (n > 6.0) then
        return 6.0;
    end
    return n;
end

local function set_box(box, value)
    if (box ~= nil) then
        box[1] = value;
    end
end

local function ensure_dir()
    local root = install_path() .. 'config';
    pcall(function() if (not ashita.fs.exists(root)) then ashita.fs.create_directory(root); end end);
    root = root .. '\\addons';
    pcall(function() if (not ashita.fs.exists(root)) then ashita.fs.create_directory(root); end end);
    root = root .. '\\uberguide';
    pcall(function() if (not ashita.fs.exists(root)) then ashita.fs.create_directory(root); end end);
end

local function read_ini()
    local file = io.open(path(), 'r');
    if (file == nil) then
        return nil;
    end

    local result = T{};
    local section = '';
    for line in file:lines() do
        line = trim(line:gsub('[;#].*$', ''));
        local new_section = line:match('^%[([^%]]+)%]$');
        if (new_section ~= nil) then
            section = new_section:lower();
            result[section] = result[section] or T{};
        else
            local key, value = line:match('^([^=]+)=(.*)$');
            if (key ~= nil and value ~= nil and section ~= '') then
                result[section][trim(key):lower()] = trim(value);
            end
        end
    end

    file:close();
    return result;
end

function config.path()
    return path();
end

function config.load(settings)
    local ini = read_ini();
    if (ini == nil or settings == nil) then
        return false;
    end

    local window = ini.window or T{};
    set_box(settings.window.x, number_value(window.x, settings.window.x[1]));
    set_box(settings.window.y, number_value(window.y, settings.window.y[1]));
    set_box(settings.window.width, number_value(window.width, settings.window.width[1]));
    set_box(settings.window.height, number_value(window.height, settings.window.height[1]));
    set_box(settings.window.close_on_warp, bool_value(window.close_on_warp, settings.window.close_on_warp[1]));

    local behavior = ini.behavior or T{};
    set_box(settings.window.open_nearby, bool_value(behavior.open_nearby, settings.window.open_nearby[1]));
    set_box(settings.window.open_on_interact, bool_value(behavior.open_on_interact, settings.window.open_on_interact[1]));
    set_box(settings.window.close_out_of_range, bool_value(behavior.close_out_of_range, settings.window.close_out_of_range[1]));
    set_box(settings.window.range_yalms, range_value(behavior.range_yalms, settings.window.range_yalms[1]));

    local filters = ini.filters or T{};
    set_box(settings.filters.show_unlocked_only, bool_value(filters.show_unlocked_only, settings.filters.show_unlocked_only[1]));

    local controller = ini.controller or T{};
    set_box(settings.controller.enabled, bool_value(controller.enabled, settings.controller.enabled[1]));
    set_box(settings.controller.scheme, controller.scheme or settings.controller.scheme[1]);
    set_box(settings.controller.confirm_button, controller.confirm_button or settings.controller.confirm_button[1]);
    set_box(settings.controller.block_input, bool_value(controller.block_input, settings.controller.block_input[1]));

    if (ini.favorites ~= nil and ini.favorites.ids ~= nil) then
        settings.favorites = split(ini.favorites.ids, ',');
    end

    return true;
end

local function write_line(file, key, value)
    file:write(string.format('%s=%s\n', key, tostring(value)));
end

function config.save(settings)
    if (settings == nil) then
        return false;
    end

    ensure_dir();
    local file = io.open(path(), 'w+');
    if (file == nil) then
        return false;
    end

    file:write('[window]\n');
    write_line(file, 'x', math.floor((settings.window.x[1] or 120) + 0.5));
    write_line(file, 'y', math.floor((settings.window.y[1] or 120) + 0.5));
    write_line(file, 'width', math.floor((settings.window.width[1] or 650) + 0.5));
    write_line(file, 'height', math.floor((settings.window.height[1] or 610) + 0.5));
    write_line(file, 'close_on_warp', settings.window.close_on_warp[1] == true);
    file:write('\n[behavior]\n');
    write_line(file, 'open_nearby', settings.window.open_nearby[1] == true);
    write_line(file, 'open_on_interact', settings.window.open_on_interact[1] == true);
    write_line(file, 'close_out_of_range', settings.window.close_out_of_range[1] == true);
    write_line(file, 'range_yalms', string.format('%.1f', range_value(settings.window.range_yalms[1], 6.0)));
    file:write('\n[filters]\n');
    write_line(file, 'show_unlocked_only', settings.filters.show_unlocked_only[1] == true);
    file:write('\n[controller]\n');
    write_line(file, 'enabled', settings.controller.enabled[1] == true);
    write_line(file, 'scheme', settings.controller.scheme[1] or 'Xbox');
    write_line(file, 'confirm_button', settings.controller.confirm_button[1] or 'A');
    write_line(file, 'block_input', settings.controller.block_input[1] == true);
    file:write('\n[favorites]\n');
    write_line(file, 'ids', table.concat(settings.favorites or T{}, ','));
    file:close();
    return true;
end

return config;
