local CORNERS = {
	{ id = "bottom_left", label = "Bottom left", pos = { x = 0, y = 1 }, align = { x = 1, y = -1 } },
	{ id = "top_left", label = "Top left", pos = { x = 0, y = 0 }, align = { x = 1, y = 1 } },
	{ id = "bottom_right", label = "Bottom right", pos = { x = 1, y = 1 }, align = { x = -1, y = -1 } },
	{ id = "top_right", label = "Top right", pos = { x = 1, y = 0 }, align = { x = -1, y = 1 } },
}

local CORNER_BY_ID = {}
local CORNER_IDS = {}
for _, c in ipairs(CORNERS) do
	CORNER_BY_ID[c.id] = c
	CORNER_IDS[#CORNER_IDS + 1] = c.id
end

local DEFAULT_SETTINGS = {
	bg_color = "#000000aa",
	text_color = "#ffffff",
	user_color = "#a9c9a4",
	max_messages = 12,
	wrap_width = 45,
	font_scale = 1.0,
	corner = "bottom_left",
	offset_x = 10,
	offset_y = 10,
}

-- Number bounds {min, max, whole}; tiny or fractional wrap widths stall word wrapping
local LIMITS = {
	max_messages = { 1, 50, true },
	wrap_width = { 25, 200, true },
	font_scale = { 0.5, 3, false },
	offset_x = { -1000, 1000, true },
	offset_y = { -1000, 1000, true },
}

local COLOR_SETTINGS = {
	bg_color = true,
	text_color = false,
	user_color = false,
}

modernchat.CORNERS = CORNERS
modernchat.CORNER_BY_ID = CORNER_BY_ID
modernchat.DEFAULT_SETTINGS = DEFAULT_SETTINGS

local cache = {}

--- Checks if a number is within limits
--- @param key string
--- @param label string
--- @param n number
--- @return number|nil n, string|nil error
local function check_number(key, label, n)
	local limit = LIMITS[key]
	if type(n) ~= "number" or n ~= n or n < limit[1] or n > limit[2] or (limit[3] and n % 1 ~= 0) then
		return nil,
			("%s must be a %s from %s to %s."):format(
				label,
				limit[3] and "whole number" or "number",
				limit[1],
				limit[2]
			)
	end
	return n
end

--- Ensure a setting is valid
--- @param key string The key to validate
--- @param label string The setting's label
--- @param raw any The setting
--- @return any|nil result, string|nil error
function modernchat.validate_setting(key, label, raw)
	local default = DEFAULT_SETTINGS[key]
	if default == nil then
		return nil, "Unknown setting '" .. tostring(key) .. "'."
	end
	if type(default) == "number" then
		return check_number(key, label, tonumber(raw))
	end
	if COLOR_SETTINGS[key] ~= nil then
		return modernchat.check_hex_color(label, raw, COLOR_SETTINGS[key])
	end
	if key == "corner" then
		local id = type(raw) == "string" and raw:lower() or ""
		if CORNER_BY_ID[id] then
			return id
		end
		return nil, ("%s must be one of: %s."):format(label, table.concat(CORNER_IDS, ", "))
	end
	if type(raw) ~= "string" or raw == "" then
		return nil, label .. " cannot be empty."
	end
	return raw
end

-- TODO: load persisted settings for player_name
--- Retrieve settings from storage
--- @param player_name string A player's name
--- @return table settings The player's stored settings
local function read_settings(player_name)
	local _ = player_name
	return {}
end

--- Grab a player's current settings
--- @param player_name string A player's name
--- @return table settings The player's saved settings
function modernchat.get_settings(player_name)
	if not cache[player_name] then
		local stored = read_settings(player_name)
		local settings = {}
		for k, v in pairs(DEFAULT_SETTINGS) do
			local val = stored[k]
			if val == nil or type(val) ~= type(v) then
				settings[k] = v
			elseif LIMITS[k] then
				local limit = LIMITS[k]
				local n = math.max(limit[1], math.min(limit[2], val))
				settings[k] = (n ~= n or limit[3] and n % 1 ~= 0) and v or n
			elseif COLOR_SETTINGS[k] ~= nil then
				settings[k] = modernchat.check_hex_color(k, val, COLOR_SETTINGS[k]) or v
			elseif k == "corner" then
				settings[k] = CORNER_BY_ID[val] and val or v
			else
				settings[k] = val
			end
		end
		cache[player_name] = settings
	end
	return cache[player_name]
end

-- TODO: persist settings for player_name
function modernchat.save_settings(player_name)
	local _ = cache[player_name]
end

--- Resets a player's settings to defaults
--- @param player_name string Name of a player
--- @param keys table An array of keys to reset
--- @return table settings The current settings for the player
function modernchat.reset_settings(player_name, keys)
	local settings = modernchat.get_settings(player_name)
	if keys then
		for _, k in ipairs(keys) do
			if DEFAULT_SETTINGS[k] ~= nil then
				settings[k] = DEFAULT_SETTINGS[k]
			end
		end
	else
		for k, v in pairs(DEFAULT_SETTINGS) do
			settings[k] = v
		end
	end
	modernchat.save_settings(player_name)
	return settings
end

--- Removes the player's settings completely
--- @param player_name string Name of a player
function modernchat.forget_settings(player_name)
	cache[player_name] = nil
end
