--- Validate a #rrggbb (or #rrggbbaa when allow_alpha is true) hex color string
--- @param label string
--- @param value string
--- @param allow_alpha boolean
--- @return string|nil value, string|nil error
function modernchat.check_hex_color(label, value, allow_alpha)
	if type(value) == "string" then
		if value:match("^#%x%x%x%x%x%x$") or (allow_alpha and value:match("^#%x%x%x%x%x%x%x%x$")) then
			return value
		end
	end
	local fmt = allow_alpha and "#rrggbb or #rrggbbaa" or "#rrggbb"
	return nil, ("%s must be a hex color like %s."):format(label, fmt)
end

--- Convert #rrggbb (or #rrggbbaa, ignoring alpha) to a 24-bit RGB integer for HUD text
--- @param hex string
--- @return number RGB
function modernchat.hex_to_int(hex)
	if type(hex) ~= "string" then
		return 0xFFFFFF
	end
	return tonumber(hex:sub(2, 7), 16) or 0xFFFFFF
end
