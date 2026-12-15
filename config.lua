local FORMNAME = "modernchat:config"
local FORM_W, FORM_H = 11.5, 6.65
local TAB_H = 0.85
local CONTENT_Y = 0.5
local FIELD_H = 0.75
local ROW_H = 1.0

local COLOR_OK = "#a9c9a4"
local COLOR_ERR = "#e0584a"

local TABS = {
	{
		title = "Appearance",
		fields = {
			{ key = "bg_color", label = "Background color", color = true },
			{ key = "text_color", label = "Text color", color = true },
			{ key = "user_color", label = "Username color", color = true },
			{ key = "font_scale", label = "Font scale" },
		},
	},
	{
		title = "Behavior",
		fields = {
			{ key = "max_messages", label = "Max messages" },
			{ key = "wrap_width", label = "Wrap width" },
		},
	},
	{
		title = "Position",
		fields = {
			{ key = "corner", label = "Corner", choices = modernchat.CORNERS },
			{ key = "offset_x", label = "Horizontal offset (px)" },
			{ key = "offset_y", label = "Vertical offset (px)" },
		},
	},
}

local ALL_FIELDS = {}
local FIELD_KEYS = {}
local TAB_TITLES = {}
for tab_idx, tab in ipairs(TABS) do
	TAB_TITLES[tab_idx] = core.formspec_escape(tab.title)
	tab.keys = {}
	for _, spec in ipairs(tab.fields) do
		tab.keys[#tab.keys + 1] = spec.key
		ALL_FIELDS[#ALL_FIELDS + 1] = spec
		FIELD_KEYS[#FIELD_KEYS + 1] = spec.key
	end
end
local TAB_HEADER_ITEMS = table.concat(TAB_TITLES, ",")

local open_state = {}

local function make_draft(settings)
	local draft = {}
	for _, spec in ipairs(ALL_FIELDS) do
		draft[spec.key] = tostring(settings[spec.key])
	end
	return draft
end

local function build_config_formspec(state, settings, status_text, status_color)
	local esc = core.formspec_escape
	local tab = TABS[state.tab] or TABS[1]
	local fs = {
		"formspec_version[8]",
		("size[%g,%g]"):format(FORM_W, FORM_H),
		("tabheader[0,0;%g,%g;tab;%s;%d;false;true]"):format(FORM_W, TAB_H, TAB_HEADER_ITEMS, state.tab),
		"style_type[label;valign=center]",
	}
	for i, spec in ipairs(tab.fields) do
		local y = CONTENT_Y + (i - 1) * ROW_H
		local val = state.draft[spec.key]
		if val == nil then
			val = tostring(settings[spec.key])
		end
		fs[#fs + 1] = ("label[0.5,%g;4.2,%g;%s]"):format(y, FIELD_H, esc(spec.label))
		if spec.choices then
			local labels = {}
			local selected = 1
			for idx, choice in ipairs(spec.choices) do
				labels[idx] = esc(choice.label)
				if choice.id == val then
					selected = idx
				end
			end
			fs[#fs + 1] = ("dropdown[4.9,%g;5.0,%g;%s;%s;%d;true]"):format(
				y,
				FIELD_H,
				spec.key,
				table.concat(labels, ","),
				selected
			)
		else
			fs[#fs + 1] = ("field[4.9,%g;5.0,%g;%s;;%s]"):format(y, FIELD_H, spec.key, esc(val))
			fs[#fs + 1] = ("field_close_on_enter[%s;false]"):format(spec.key)
			if spec.color then
				local swatch = modernchat.check_hex_color(spec.label, val, spec.key == "bg_color") or settings[spec.key]
				fs[#fs + 1] = ("box[10.1,%g;0.9,%g;%s]"):format(y, FIELD_H, esc(swatch))
			end
		end
	end
	if status_text then
		fs[#fs + 1] = ("label[0.5,4.6;10.5,0.55;%s]"):format(esc(core.colorize(status_color, status_text)))
	end
	fs[#fs + 1] = "style_type[label;valign=top]"
	fs[#fs + 1] = "button_exit[0.5,5.3;3.3,0.85;cancel;Cancel]"
	fs[#fs + 1] = "button[4.1,5.3;3.3,0.85;reset;Reset]"
	fs[#fs + 1] = "button[7.7,5.3;3.3,0.85;save;Save]"
	return table.concat(fs)
end

local function show_config_gui(name, status_text, status_color)
	local settings = modernchat.get_settings(name)
	local state = open_state[name]
	if not state then
		state = { tab = 1, draft = make_draft(settings) }
		open_state[name] = state
	end
	local fs = build_config_formspec(state, settings, status_text, status_color)
	core.show_formspec(name, FORMNAME, fs)
end

local function capture_tab_fields(state, fields)
	local tab = TABS[state.tab]
	if not tab then
		return
	end
	for _, spec in ipairs(tab.fields) do
		local raw = fields[spec.key]
		if raw ~= nil then
			if spec.choices then
				local choice = spec.choices[tonumber(raw)]
				if choice then
					state.draft[spec.key] = choice.id
				end
			else
				state.draft[spec.key] = raw
			end
		end
	end
end

core.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= FORMNAME then
		return
	end
	local name = player:get_player_name()
	if fields.quit then
		open_state[name] = nil
		return true
	end
	local settings = modernchat.get_settings(name)
	local state = open_state[name]
	if not state then
		state = { tab = 1, draft = make_draft(settings) }
		open_state[name] = state
	end
	capture_tab_fields(state, fields)
	if fields.tab then
		local next_tab = tonumber(fields.tab)
		if next_tab and TABS[next_tab] then
			state.tab = next_tab
			show_config_gui(name)
		end
		return true
	end
	if fields.reset then
		local tab = TABS[state.tab]
		modernchat.reset_settings(name, tab.keys)
		modernchat.refresh_player(player)
		for _, k in ipairs(tab.keys) do
			state.draft[k] = tostring(settings[k])
		end
		show_config_gui(name, "Reset " .. tab.title .. " to defaults.", COLOR_OK)
		return true
	end
	if fields.save or fields.key_enter then
		local updated = {}
		for tab_idx, tab in ipairs(TABS) do
			for _, spec in ipairs(tab.fields) do
				local raw = (state.draft[spec.key] or ""):trim()
				local val, problem = modernchat.validate_setting(spec.key, spec.label, raw)
				if val == nil then
					state.tab = tab_idx
					show_config_gui(name, problem, COLOR_ERR)
					return true
				end
				updated[spec.key] = val
			end
		end
		for k, v in pairs(updated) do
			settings[k] = v
		end
		modernchat.save_settings(name)
		modernchat.refresh_player(player)
		state.draft = make_draft(settings)
		show_config_gui(name, "Saved.", COLOR_OK)
		return true
	end
	return true
end)

core.register_on_leaveplayer(function(player)
	open_state[player:get_player_name()] = nil
end)

core.register_chatcommand("config", {
	params = "[<key> <value> | list]",
	description = "Open chat settings GUI, or view/change settings from chat",
	func = function(name, param)
		local settings = modernchat.get_settings(name)
		param = param:trim()
		if param == "" then
			open_state[name] = { tab = 1, draft = make_draft(settings) }
			show_config_gui(name)
			return true
		end
		if param == "list" then
			local lines = { "Chat settings:" }
			for _, spec in ipairs(ALL_FIELDS) do
				lines[#lines + 1] = "  " .. spec.key .. " = " .. tostring(settings[spec.key])
			end
			lines[#lines + 1] = "Use /config to open the GUI, or /config <key> <value> to change one."
			return true, table.concat(lines, "\n")
		end
		local key, value = param:match("^(%S+)%s*(.*)$")
		key = key:lower()
		value = value:trim()
		if modernchat.DEFAULT_SETTINGS[key] == nil then
			return false, "Unknown setting '" .. key .. "'. Try: " .. table.concat(FIELD_KEYS, ", ")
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
