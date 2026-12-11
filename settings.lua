local DEFAULT_SETTINGS = {
	bg_color = "#000000aa",
	text_color = "#ffffff",
	user_color = "#a9c9a4",
	max_messages = 12,
	wrap_width = 45,
	font_scale = 1.0,
}

-- Number bounds {min, max, whole}; tiny or fractional wrap widths stall word wrapping
local LIMITS = {
	max_messages = {1, 50, true},
	wrap_width = {25, 200, true},
	font_scale = {0.5, 3, false},
}

local COLOR_SETTINGS = {
	bg_color = true,
	text_color = false,
	user_color = false,
}

modernchat.DEFAULT_SETTINGS = DEFAULT_SETTINGS

local cache = {}

local function check_number(key, label, n)
	local limit = LIMITS[key]
	if type(n) ~= "number" or n ~= n or n < limit[1] or n > limit[2] or (limit[3] and n % 1 ~= 0) then
		return nil, ("%s must be a %s from %s to %s."):format(label, limit[3] and "whole number" or "number",
			limit[1], limit[2])
	end
	return n
end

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
	if type(raw) ~= "string" or raw == "" then
		return nil, label .. " cannot be empty."
	end
	return raw
end

-- TODO: load persisted settings for player_name
local function read_settings(player_name)
	local _ = player_name
	return {}
end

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

function modernchat.reset_settings(player_name)
	local settings = modernchat.get_settings(player_name)
	for k, v in pairs(DEFAULT_SETTINGS) do
		settings[k] = v
	end
	modernchat.save_settings(player_name)
	return settings
end

function modernchat.forget_settings(player_name)
	cache[player_name] = nil
end
