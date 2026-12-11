local FORMNAME = "modernchat:config"
local FORM_W, FORM_H = 9.4, 9.35
local CONTENT_Y = 1.3
local FIELD_H = 0.75
local ROW_H = 1.0

local COLOR_OK = "#a9c9a4"
local COLOR_ERR = "#e0584a"

local CONFIG_FIELDS = {
	{key = "bg_color", label = "Background color", color = true},
	{key = "text_color", label = "Text color", color = true},
	{key = "user_color", label = "Username color", color = true},
	{key = "max_messages", label = "Max messages"},
	{key = "wrap_width", label = "Wrap width"},
	{key = "font_scale", label = "Font scale"},
}

local function build_config_formspec(settings, status_text, status_color)
	local esc = core.formspec_escape
	local fs = {
		"formspec_version[8]",
		("size[%g,%g]"):format(FORM_W, FORM_H),
		"label[0.5,0.65;Chat Settings]",
		"style_type[label;valign=center]",
	}
	for i, spec in ipairs(CONFIG_FIELDS) do
		local y = CONTENT_Y + (i - 1) * ROW_H
		local val = tostring(settings[spec.key])
		fs[#fs + 1] = ("label[0.5,%g;3.6,%g;%s]"):format(y, FIELD_H, esc(spec.label))
		fs[#fs + 1] = ("field[4.3,%g;3.6,%g;%s;;%s]"):format(y, FIELD_H, spec.key, esc(val))
		fs[#fs + 1] = ("field_close_on_enter[%s;false]"):format(spec.key)
		if spec.color then
			fs[#fs + 1] = ("box[8.1,%g;0.8,%g;%s]"):format(y, FIELD_H, esc(val))
		end
	end
	if status_text then
		fs[#fs + 1] = ("label[0.5,7.35;8.4,0.55;%s]"):format(esc(core.colorize(status_color, status_text)))
	end
	fs[#fs + 1] = "style_type[label;valign=top]"
	fs[#fs + 1] = "button[0.5,8.0;2.6,0.85;save;Save]"
	fs[#fs + 1] = "button[3.4,8.0;2.6,0.85;reset;Reset]"
	fs[#fs + 1] = "button_exit[6.3,8.0;2.6,0.85;close;Close]"
	return table.concat(fs)
end

local function show_config_gui(name, status_text, status_color)
	local fs = build_config_formspec(modernchat.get_settings(name), status_text, status_color)
	core.show_formspec(name, FORMNAME, fs)
end

core.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= FORMNAME then
		return
	end
	local name = player:get_player_name()
	if fields.reset then
		modernchat.reset_settings(name)
		modernchat.refresh_player(player)
		show_config_gui(name, "Reset to defaults.", COLOR_OK)
		return true
	end
	if fields.save or fields.key_enter then
		local settings = modernchat.get_settings(name)
		local updated = {}
		for _, spec in ipairs(CONFIG_FIELDS) do
			local raw = (fields[spec.key] or ""):trim()
			local val, problem = modernchat.validate_setting(spec.key, spec.label, raw)
			if val == nil then
				show_config_gui(name, problem, COLOR_ERR)
				return true
			end
			updated[spec.key] = val
		end
		for k, v in pairs(updated) do
			settings[k] = v
		end
		modernchat.save_settings(name)
		modernchat.refresh_player(player)
		show_config_gui(name, "Saved.", COLOR_OK)
		return true
	end
	return true
end)

core.register_chatcommand("config", {
	params = "[<key> <value> | list]",
	description = "Open chat settings GUI, or view/change settings from chat",
	func = function(name, param)
		local settings = modernchat.get_settings(name)
		param = param:trim()
		if param == "" then
			show_config_gui(name)
			return true
		end
		if param == "list" then
			local lines = {"Chat settings:"}
			for _, spec in ipairs(CONFIG_FIELDS) do
				lines[#lines + 1] = "  " .. spec.key .. " = " .. tostring(settings[spec.key])
			end
			lines[#lines + 1] = "Use /config to open the GUI, or /config <key> <value> to change one."
			return true, table.concat(lines, "\n")
		end
		local key, value = param:match("^(%S+)%s*(.*)$")
		key = key:lower()
		value = value:trim()
		if modernchat.DEFAULT_SETTINGS[key] == nil then
			return false, "Unknown setting '" .. key
				.. "'. Try: bg_color, text_color, user_color, max_messages, wrap_width, font_scale"
		end
		if value == "" then
			return false, "Usage: /config " .. key .. " <value>"
		end
		local val, problem = modernchat.validate_setting(key, key, value)
		if val == nil then
			return false, problem
		end
		settings[key] = val
		modernchat.save_settings(name)
		local player = core.get_player_by_name(name)
		if player then
			modernchat.refresh_player(player)
		end
		return true, "Chat setting " .. key .. " set to " .. tostring(settings[key])
	end,
})
