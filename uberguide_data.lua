require('common');

local data = T{};

local SYSTEMS = T{
    { id = 'hp', file = 'homepoint.xml', label = 'Home Point', short = 'HP' },
    { id = 'sg', file = 'survivalguide.xml', label = 'Survival Guide', short = 'SG' },
    { id = 'wp', file = 'waypoint.xml', label = 'Waypoint', short = 'WP' },
    { id = 'pw', file = 'protowaypoint.xml', label = 'Proto-Waypoint', short = 'PW' },
    { id = 'uc', file = 'unitywarp.xml', label = 'Unity Warp', short = 'UC' },
    { id = 'aw', file = 'abysseawarp.xml', label = 'Abyssea Warp', short = 'AW' },
    { id = 'ab', file = 'abysseaconflux.xml', label = 'Abyssea Conflux', short = 'AB' },
    { id = 'ep', file = 'eschanportal.xml', label = 'Escha Portal', short = 'EP' },
    { id = 'rp', file = 'runicportal.xml', label = 'Runic Portal', short = 'RP' },
};

local unlock_cache = T{ known_systems = T{}, states = T{} };
local unlock_cache_owner = nil;

local REGION_NAMES = {
    [0] = "Kingdom of San d'Oria",
    [1] = 'Republic of Bastok',
    [2] = 'Federation of Windurst',
    [3] = 'Grand Duchy of Jeuno',
    [4] = 'Ronfaure',
    [5] = 'Zulkheim',
    [6] = 'Norvallen',
    [7] = 'Gustaberg',
    [8] = 'Derfland',
    [9] = 'Sarutabaruta',
    [10] = 'Kolshushu',
    [11] = 'Aragoneu',
    [12] = 'Fauregandi',
    [13] = 'Valdeaunia',
    [14] = 'Qufim',
    [15] = "Li'Telor",
    [16] = 'Kuzotz',
    [17] = 'Vollbow',
    [18] = 'Elshimo Lowlands',
    [19] = 'Elshimo Uplands',
    [20] = "Tu'Lia",
    [21] = 'Dynamis',
    [22] = 'Movalpolos',
    [23] = 'Tavnazian Marquisate',
    [24] = 'Tavnazian Archipelago',
    [25] = 'Promyvion',
    [26] = 'Lumoria',
    [27] = 'Limbus',
    [28] = 'Western Aradjiah',
    [29] = 'West Aht Urhgan',
    [30] = 'Mamool Ja Savagelands',
    [31] = 'Halvung Territory',
    [32] = 'Arrapago Islands',
    [33] = 'Ruins of Alzadaal',
    [34] = 'Ronfaure Front',
    [35] = 'Norvallen Front',
    [36] = 'Gustaberg Front',
    [37] = 'Derfland Front',
    [38] = 'Sarutabaruta Front',
    [39] = 'Aragoneu Front',
    [40] = 'Fauregandi Front',
    [41] = 'Valdeaunia Front',
    [42] = 'Orcish Hosts',
    [43] = 'Quadav Shieldwarriors',
    [44] = 'Yagudo Theomilitary',
    [45] = 'Dark Kindred',
    [46] = 'Abyssea',
    [47] = 'The Threshold',
    [48] = 'Abdhaljs',
    [49] = 'Sacred City of Adoulin',
    [50] = 'Adoulin Isles',
    [51] = 'East Ulbuka Territory',
    [52] = "Ra'Kaznar",
    [53] = 'Escha',
    [54] = 'The Far East',
    [55] = 'Unknown',
    [56] = 'Mog Garden',
    [57] = 'Reisenjima',
    [58] = 'Reisenjima Henge',
    [59] = 'Divergence',
    [60] = 'Odyssey',
    [61] = 'Walk of Echoes',
};

local REGION_ZONES = {
    [0] = { 230, 231, 232, 233 },
    [1] = { 234, 235, 236, 237 },
    [2] = { 238, 239, 240, 241, 242 },
    [3] = { 243, 244, 245, 246 },
    [4] = { 100, 101, 139, 140, 141, 142, 167, 190 },
    [5] = { 102, 103, 108, 193, 196, 248 },
    [6] = { 1, 2, 104, 105, 149, 150, 195 },
    [7] = { 106, 107, 143, 144, 172, 173, 191 },
    [8] = { 109, 110, 147, 148, 197 },
    [9] = { 70, 115, 116, 145, 146, 169, 170, 192, 194 },
    [10] = { 3, 4, 117, 118, 198, 213, 249 },
    [11] = { 7, 8, 119, 120, 151, 152, 200 },
    [12] = { 9, 10, 111, 166, 203, 204, 206 },
    [13] = { 5, 6, 112, 161, 162, 165 },
    [14] = { 126, 127, 157, 158, 179, 184 },
    [15] = { 121, 122, 153, 154, 202, 251 },
    [16] = { 114, 125, 168, 208, 209, 247 },
    [17] = { 113, 128, 174, 201, 212 },
    [18] = { 123, 176, 250, 252 },
    [19] = { 124, 159, 160, 163, 205, 207, 211 },
    [20] = { 130, 177, 178, 180, 181 },
    [21] = { 39, 40, 41, 42, 134, 135, 185, 186, 187, 188, 294, 295, 296, 297 },
    [22] = { 11, 12, 13 },
    [23] = { 26 },
    [24] = { 24, 25, 27, 28, 29, 30, 31, 32 },
    [25] = { 14, 16, 17, 18, 19, 20, 21, 22, 23 },
    [26] = { 33, 34, 35, 36 },
    [27] = { 37, 38 },
    [28] = { 58, 59 },
    [29] = { 48, 50, 52, 71 },
    [30] = { 51, 65, 66, 67, 68 },
    [31] = { 61, 62, 63, 64 },
    [32] = { 53, 54, 55, 56, 57, 60, 69, 78, 79 },
    [33] = { 72, 73, 74, 75, 76, 77 },
    [34] = { 80, 81, 86 },
    [35] = { 82, 84, 175 },
    [36] = { 87, 88, 89, 93 },
    [37] = { 83, 90, 91, 171 },
    [38] = { 94, 95, 96, 129 },
    [39] = { 97, 98, 164 },
    [40] = { 136 },
    [41] = { 137 },
    [42] = { 85 },
    [43] = { 92 },
    [44] = { 99 },
    [45] = { 138, 155, 156, 229 },
    [46] = { 15, 45, 132, 215, 216, 217, 218, 253, 254, 255 },
    [47] = { 182, 222, 279, 290, 298 },
    [48] = { 43, 44, 183, 287 },
    [49] = { 256, 257, 258, 259, 283, 284 },
    [50] = { 280, 285 },
    [51] = { 260, 261, 262, 263, 264, 265, 266, 267, 268, 269, 270, 271, 272, 273, 281, 282 },
    [52] = { 133, 189, 274, 275, 276, 277 },
    [53] = { 288, 289 },
    [54] = { 291, 292, 293 },
    [55] = { 278, 299 },
    [56] = { 46, 47 },
    [57] = { 220, 221, 227, 228 },
    [58] = { 223, 224 },
    [59] = { 225 },
    [60] = { 226 },
    [61] = { 131 },
};

local ZONE_TO_REGION = nil;
local ZONE_NAME_LOOKUP = nil;

local function normalize(text)
    text = tostring(text or ''):lower();
    text = text:gsub('^the%s+', '');
    text = text:gsub('[^%w]', '');
    return text;
end

local function ensure_zone_maps()
    if (ZONE_TO_REGION ~= nil and ZONE_NAME_LOOKUP ~= nil) then
        return;
    end

    ZONE_TO_REGION = {};
    for region, zones in pairs(REGION_ZONES) do
        for _, zone in ipairs(zones) do
            ZONE_TO_REGION[zone] = region;
        end
    end

    ZONE_NAME_LOOKUP = {};
    local res = AshitaCore:GetResourceManager();
    for id = 0, 350 do
        local name = res:GetString('zones.names', id);
        if (name ~= nil and name ~= '') then
            ZONE_NAME_LOOKUP[normalize(name)] = id;
        end
    end
end

local function zone_name(zone)
    if (zone == nil) then
        return 'Unknown';
    end

    local name = AshitaCore:GetResourceManager():GetString('zones.names', zone);
    if (name ~= nil and name ~= '') then
        return name;
    end
    return string.format('Zone %d', zone);
end

local function infer_zone(alias)
    ensure_zone_maps();
    return ZONE_NAME_LOOKUP[normalize(alias)];
end

local function get_region(zone)
    ensure_zone_maps();
    return zone and ZONE_TO_REGION[zone] or nil;
end

local function get_expansion(region, system_id)
    if (system_id == 'aw' or system_id == 'ab') then
        return 'Abyssea';
    elseif (system_id == 'ep') then
        return 'Escha';
    elseif (system_id == 'rp') then
        return 'Treasures of Aht Urhgan';
    end

    if (region == nil) then
        return 'Other';
    elseif (region >= 49 and region <= 52) then
        return 'Seekers of Adoulin';
    elseif (region >= 34 and region <= 45) then
        return 'Wings of the Goddess';
    elseif (region >= 28 and region <= 33) then
        return 'Treasures of Aht Urhgan';
    elseif (region >= 22 and region <= 27) then
        return 'Chains of Promathia';
    elseif (region >= 14 and region <= 20) then
        return 'Rise of the Zilart';
    elseif (region == 46) then
        return 'Abyssea';
    elseif (region == 53) then
        return 'Escha';
    elseif (region >= 0 and region <= 13) then
        return 'Original Areas';
    end

    return 'Other';
end

local function install_path()
    local root = AshitaCore:GetInstallPath();
    if (root:sub(-1) ~= '\\' and root:sub(-1) ~= '/') then
        root = root .. '\\';
    end
    return root;
end

local function ensure_config_dir()
    local root = install_path() .. 'config';
    pcall(function() if (not ashita.fs.exists(root)) then ashita.fs.create_directory(root); end end);
    root = root .. '\\addons';
    pcall(function() if (not ashita.fs.exists(root)) then ashita.fs.create_directory(root); end end);
    root = root .. '\\uberguide';
    pcall(function() if (not ashita.fs.exists(root)) then ashita.fs.create_directory(root); end end);
    return root;
end

local function safe_file_name(value)
    value = tostring(value or 'unknown'):gsub('[^%w%-_]', '_');
    if (value == '') then
        value = 'unknown';
    end
    return value;
end

local function current_player_name()
    local party = AshitaCore:GetMemoryManager():GetParty();
    if (party ~= nil) then
        local ok, value = pcall(function() return party:GetMemberName(0); end);
        if (ok and value ~= nil and value ~= '') then
            return tostring(value);
        end
    end

    local player = GetPlayerEntity();
    if (player ~= nil and player.Name ~= nil and player.Name ~= '') then
        return tostring(player.Name);
    end

    return 'unknown';
end

local function current_player_id()
    local party = AshitaCore:GetMemoryManager():GetParty();
    if (party ~= nil) then
        local ok, value = pcall(function() return party:GetMemberServerId(0); end);
        if (ok and tonumber(value) ~= nil and tonumber(value) > 0) then
            return tonumber(value);
        end
    end

    local player = GetPlayerEntity();
    if (player ~= nil) then
        local value = player.ServerId or player.ServerID;
        if (tonumber(value) ~= nil and tonumber(value) > 0) then
            return tonumber(value);
        end
    end

    return nil;
end

local function current_player_key()
    local name = safe_file_name(current_player_name());
    local server_id = current_player_id();
    if (server_id ~= nil) then
        return name .. '_' .. tostring(server_id);
    end
    return name;
end

local function unlock_cache_path(owner)
    local root = ensure_config_dir() .. '\\' .. safe_file_name(owner);
    pcall(function() if (not ashita.fs.exists(root)) then ashita.fs.create_directory(root); end end);
    return root .. '\\unlocks.ini';
end

local function trim(value)
    value = tostring(value or '');
    return value:match('^%s*(.-)%s*$') or '';
end

local function bool_value(value)
    value = tostring(value or ''):lower();
    return value == 'true' or value == '1' or value == 'yes' or value == 'on';
end

local function load_unlock_cache()
    local owner = current_player_key();
    unlock_cache_owner = owner;
    unlock_cache = T{ known_systems = T{}, states = T{} };

    local file = io.open(unlock_cache_path(owner), 'r');
    if (file == nil) then
        return false;
    end

    local section = '';
    for line in file:lines() do
        line = trim(line:gsub('[;#].*$', ''));
        local new_section = line:match('^%[([^%]]+)%]$');
        if (new_section ~= nil) then
            section = new_section:lower();
        else
            local key, value = line:match('^([^=]+)=(.*)$');
            if (key ~= nil and value ~= nil) then
                key = trim(key);
                value = trim(value);
                if (section == 'known') then
                    unlock_cache.known_systems[key] = bool_value(value);
                elseif (section == 'unlocks') then
                    unlock_cache.states[key] = bool_value(value);
                end
            end
        end
    end

    file:close();
    return true;
end

local function ensure_unlock_cache()
    local owner = current_player_key();
    if (unlock_cache_owner ~= owner) then
        load_unlock_cache();
    end
end

local function save_unlock_cache()
    ensure_unlock_cache();

    local file = io.open(unlock_cache_path(unlock_cache_owner or current_player_key()), 'w+');
    if (file == nil) then
        return false;
    end

    file:write('[known]\n');
    for _, system in ipairs(SYSTEMS) do
        file:write(string.format('%s=%s\n', system.id, unlock_cache.known_systems[system.id] == true));
    end

    file:write('\n[unlocks]\n');
    local keys = T{};
    for key, _ in pairs(unlock_cache.states) do
        table.insert(keys, key);
    end
    table.sort(keys);
    for _, key in ipairs(keys) do
        file:write(string.format('%s=%s\n', key, unlock_cache.states[key] == true));
    end

    file:close();
    return true;
end

local function apply_cached_unlocks(destinations)
    ensure_unlock_cache();
    for _, destination in ipairs(destinations or T{}) do
        local unlocked = unlock_cache.states[destination.id];
        if (unlocked ~= nil) then
            destination.unlocked = unlocked;
        end
    end
end

local function parse_attributes(entry)
    local result = {};
    for key, value in entry:gmatch('([%w_]+)%s*=%s*"([^"]*)"') do
        result[key] = value;
    end
    return result;
end

local function parse_entries(path)
    local file = io.open(path, 'r');
    if (file == nil) then
        return T{};
    end

    local content = file:read('*all');
    file:close();

    local entries = T{};
    for tag in content:gmatch('<entry[^>]+>') do
        local attrs = parse_attributes(tag);
        if (attrs.alias ~= nil and attrs.alias ~= '') then
            attrs.param = tonumber(attrs.param);
            attrs.zone = tonumber(attrs.zone);
            attrs.bitflag = tonumber(attrs.bitflag);
            attrs.posx = tonumber(attrs.posx);
            attrs.posy = tonumber(attrs.posy);
            attrs.posz = tonumber(attrs.posz);
            table.insert(entries, attrs);
        end
    end
    return entries;
end

local function alias_score(alias)
    local score = #alias;
    if (alias:find(' ', 1, true) ~= nil) then score = score + 40; end
    if (alias:match('%d$') == nil) then score = score + 10; end
    if (alias:match('^[%w]+$') ~= nil and #alias > 10) then score = score - 20; end
    return score;
end

local function destination_key(system_id, entry)
    if (entry.param ~= nil) then
        return string.format('%s|p:%s|z:%s', system_id, tostring(entry.param), tostring(entry.zone or ''));
    end
    return string.format('%s|a:%s|z:%s', system_id, normalize(entry.alias), tostring(entry.zone or ''));
end

local function sort_destinations(a, b)
    local ar = a.region_name or 'zz';
    local br = b.region_name or 'zz';
    if (ar ~= br) then return ar < br; end
    local az = a.zone_name or 'zz';
    local bz = b.zone_name or 'zz';
    if (az ~= bz) then return az < bz; end
    if (a.system ~= b.system) then return a.system < b.system; end
    return a.alias < b.alias;
end

function data.systems()
    return SYSTEMS;
end

function data.system_label(system_id)
    for _, system in ipairs(SYSTEMS) do
        if (system.id == system_id) then
            return system.label;
        end
    end
    return tostring(system_id or 'teleport object');
end

function data.is_system_learned(system_id)
    ensure_unlock_cache();
    return unlock_cache.known_systems[system_id] == true;
end

function data.destination_unlocked(destination)
    if (destination == nil) then
        return false;
    end

    ensure_unlock_cache();
    local cached = unlock_cache.states[destination.id];
    if (cached ~= nil) then
        return cached;
    end
    return destination.unlocked == true;
end

function data.unlocked_count(destinations)
    local unlocked = 0;
    local total = 0;

    for _, destination in ipairs(destinations or T{}) do
        total = total + 1;
        if (data.is_system_learned(destination.system) and data.destination_unlocked(destination)) then
            unlocked = unlocked + 1;
        end
    end

    return unlocked, total;
end

function data.unlock_cache_path()
    ensure_unlock_cache();
    return unlock_cache_path(unlock_cache_owner or current_player_key());
end

function data.get_current_context()
    local zone = AshitaCore:GetMemoryManager():GetParty():GetMemberZone(0);
    local region = get_region(zone);

    return T{
        zone = zone,
        zone_name = zone_name(zone),
        region = region,
        region_name = region and REGION_NAMES[region] or nil,
    };
end

function data.load_all()
    ensure_zone_maps();

    local by_key = {};
    local root = install_path() .. 'resources\\ashitahelper\\uberwarp\\';

    for _, system in ipairs(SYSTEMS) do
        local path = root .. system.file;
        local entries = parse_entries(path);

        for _, entry in ipairs(entries) do
            local zone = entry.zone or infer_zone(entry.alias);
            local region = get_region(zone);
            local key = destination_key(system.id, entry);
            local existing = by_key[key];

            if (existing == nil or alias_score(entry.alias) > alias_score(existing.alias)) then
                by_key[key] = T{
                    id = key,
                    system = system.id,
                    system_label = system.label,
                    system_short = system.short,
                    alias = entry.alias,
                    command = system.id,
                    command_text = string.format('/uw %s %s', system.id, entry.alias),
                    param = entry.param,
                    bitflag = entry.bitflag,
                    zone = zone,
                    zone_name = zone and zone_name(zone) or 'Unknown',
                    region = region,
                    region_name = region and REGION_NAMES[region] or 'Other',
                    expansion = get_expansion(region, system.id),
                };
            end
        end
    end

    local destinations = T{};
    for _, destination in pairs(by_key) do
        table.insert(destinations, destination);
    end
    table.sort(destinations, sort_destinations);
    apply_cached_unlocks(destinations);
    return destinations;
end

function data.filter_current_area(destinations, context)
    local result = T{};
    if (context == nil) then
        return result;
    end

    for _, destination in ipairs(destinations) do
        if (context.region ~= nil and destination.region == context.region) then
            table.insert(result, destination);
        elseif (context.region == nil and context.zone ~= nil and destination.zone == context.zone) then
            table.insert(result, destination);
        end
    end
    return result;
end

local function grouped(destinations, key_name, label_name)
    local groups_by_key = {};
    for _, destination in ipairs(destinations) do
        local key = destination[key_name] or 'Other';
        local label = destination[label_name] or tostring(key);
        if (groups_by_key[key] == nil) then
            groups_by_key[key] = T{ key = key, label = label, items = T{} };
        end
        table.insert(groups_by_key[key].items, destination);
    end

    local groups = T{};
    for _, group in pairs(groups_by_key) do
        table.sort(group.items, sort_destinations);
        table.insert(groups, group);
    end
    table.sort(groups, function(a, b)
        return tostring(a.label) < tostring(b.label);
    end);
    return groups;
end

function data.group_by_region(destinations)
    return grouped(destinations, 'region', 'region_name');
end

function data.group_by_expansion(destinations)
    return grouped(destinations, 'expansion', 'expansion');
end

local function has_bit(bytes, bit_index)
    if (bytes == nil or bit_index == nil) then
        return nil;
    end

    bit_index = tonumber(bit_index);
    if (bit_index == nil or bit_index < 0) then
        return nil;
    end

    local byte_index = math.floor(bit_index / 8) + 1;
    if (byte_index < 1 or byte_index > #bytes) then
        return nil;
    end

    local ok, value = pcall(struct.unpack, 'B', bytes, byte_index);
    if (not ok or value == nil) then
        return nil;
    end

    return bit.band(value, 2 ^ (bit_index % 8)) ~= 0;
end

local function decode_bitflag(bitflag)
    bitflag = tonumber(bitflag);
    if (bitflag == nil or bit.band(bitflag, 0x8000) ~= 0) then
        return nil, false;
    end

    return bit.band(bitflag, 0x3FFF), bit.band(bitflag, 0x4000) ~= 0;
end

local function unlock_bit_index(destination, system_id)
    if (destination == nil) then
        return nil, false;
    end

    if (system_id == 'hp') then
        local param = tonumber(destination.param);
        if (param ~= nil) then
            return 32 + param, false;
        end
    elseif (system_id == 'sg') then
        local bit_index, reversed = decode_bitflag(destination.bitflag);
        if (bit_index ~= nil) then
            return bit_index - 64, reversed;
        end
    elseif (system_id == 'pw') then
        local bit_index, reversed = decode_bitflag(destination.bitflag);
        if (bit_index ~= nil) then
            return bit_index - 64, reversed;
        end
    end

    return decode_bitflag(destination.bitflag);
end

function data.apply_unlocks(destinations, system_id, menu_parameters)
    if (destinations == nil or system_id == nil or menu_parameters == nil) then
        return false, 0, false;
    end

    ensure_unlock_cache();

    local changed = false;
    local cache_changed = false;
    local known = 0;

    for _, destination in ipairs(destinations) do
        if (destination.system == system_id) then
            local bit_index, reversed = unlock_bit_index(destination, system_id);
            if (bit_index ~= nil) then
                local unlocked = has_bit(menu_parameters, bit_index);
                if (unlocked ~= nil) then
                    if (reversed) then
                        unlocked = not unlocked;
                    end

                    known = known + 1;
                    if (destination.unlocked ~= unlocked) then
                        destination.unlocked = unlocked;
                        changed = true;
                    end
                    if (unlock_cache.states[destination.id] ~= unlocked) then
                        unlock_cache.states[destination.id] = unlocked;
                        cache_changed = true;
                    end
                end
            end
        end
    end

    if (known > 0 and unlock_cache.known_systems[system_id] ~= true) then
        unlock_cache.known_systems[system_id] = true;
        cache_changed = true;
    end
    if (cache_changed) then
        save_unlock_cache();
    end

    return changed, known, cache_changed;
end

return data;
