local MAX_HISTORY = 100
local CHAT_TIMEOUT = 30

local CHAR_WIDTH = 9
local LINE_HEIGHT = 20
local PADDING = { x = 8, y = 6 }

local messages = {}
local text_huds = {}
local bg_huds = {}
local visible = {}
local hide_gen = {}

local function wrap_paragraph(text, width)
	local lines = {}
	local line = ""
	for word in text:gmatch("%S+") do
		if #word > width then
			if line ~= "" then
				lines[#lines + 1] = line
				line = ""
			end
			for i = 1, #word, width do
				lines[#lines + 1] = word:sub(i, i + width - 1)
			end
		elseif line == "" then
			line = word
		elseif #line + 1 + #word <= width then
			line = line .. " " .. word
		else
			lines[#lines + 1] = line
			line = word
		end
	end
	if line ~= "" then
		lines[#lines + 1] = line
	end
	if #lines == 0 then
		lines[1] = ""
	end
	return lines
end

local function wrap_text(text, width)
	width = width or modernchat.DEFAULT_SETTINGS.wrap_width
	local lines = {}
	for paragraph in (text .. "\n"):gmatch("(.-)\n") do
		for _, line in ipairs(wrap_paragraph(paragraph, width)) do
			lines[#lines + 1] = line
		end
	end
	return lines
end

-- Color escapes are inserted after wrapping so they do not count toward line width
local function format_message(entry, settings)
	local text = entry.text or ""
	if not entry.name or entry.name == "" then
		return wrap_text(text, settings.wrap_width)
	end
	local lines = wrap_text(entry.name .. ": " .. text, settings.wrap_width)
	if lines[1]:sub(1, #entry.name) == entry.name then
		lines[1] = core.get_color_escape_sequence(settings.user_color)
			.. entry.name
			.. core.get_color_escape_sequence(settings.text_color)
			.. lines[1]:sub(#entry.name + 1)
	end
	return lines
end

local function build_label(player)
	local name = player:get_player_name()
	local settings = modernchat.get_settings(name)
	local shown = {}
	for i = #messages, 1, -1 do
		if #shown >= settings.max_messages then
			break
		end
		local to = messages[i].to
		if not to or to == name then
			table.insert(shown, 1, messages[i])
		end
	end
	local parts = {}
	for _, entry in ipairs(shown) do
		for _, line in ipairs(format_message(entry, settings)) do
			parts[#parts + 1] = line
		end
	end
	return table.concat(parts, "\n")
end

local function bg_size(settings, label)
	local scale = settings.font_scale or modernchat.DEFAULT_SETTINGS.font_scale
	local longest, lines = 0, 0
	for line in (core.strip_colors(label) .. "\n"):gmatch("(.-)\n") do
		longest = math.max(longest, #line)
		lines = lines + 1
	end
	return {
		w = math.max(math.ceil(longest * CHAR_WIDTH * scale) + 2 * PADDING.x, 40),
		h = math.ceil(lines * LINE_HEIGHT * scale) + 2 * PADDING.y,
	}
end

local function hide_player(player)
	local name = player:get_player_name()
	local tid = text_huds[name]
	if tid then
		player:hud_remove(tid)
		text_huds[name] = nil
	end
	local bid = bg_huds[name]
	if bid then
		player:hud_remove(bid)
		bg_huds[name] = nil
	end
end

function modernchat.refresh_player(player)
	local name = player:get_player_name()
	if not visible[name] then
		hide_player(player)
		return
	end
	local settings = modernchat.get_settings(name)
	local scale = settings.font_scale or modernchat.DEFAULT_SETTINGS.font_scale
	local label = build_label(player)
	local s = bg_size(settings, label)
	local text_color = modernchat.hex_to_int(settings.text_color)
	local corner = modernchat.CORNER_BY_ID[settings.corner]
		or modernchat.CORNER_BY_ID[modernchat.DEFAULT_SETTINGS.corner]
	local pos = { x = corner.pos.x, y = corner.pos.y }
	local align = { x = corner.align.x, y = corner.align.y }
	local bg_offset = {
		x = align.x * settings.offset_x,
		y = align.y * settings.offset_y,
	}
	local text_offset = {
		x = bg_offset.x + align.x * PADDING.x,
		y = bg_offset.y + align.y * PADDING.y,
	}

	local tid = text_huds[name]
	if not tid then
		tid = player:hud_add({
			type = "text",
			position = pos,
			z_index = 3,
			offset = text_offset,
			alignment = align,
			text = label,
			number = text_color,
			size = { x = scale, y = 0 },
			style = 0,
		})
		text_huds[name] = tid
	else
		player:hud_change(tid, "position", pos)
		player:hud_change(tid, "alignment", align)
		player:hud_change(tid, "offset", text_offset)
		player:hud_change(tid, "text", label)
		player:hud_change(tid, "number", text_color)
		player:hud_change(tid, "size", { x = scale, y = 0 })
	end

	local bid = bg_huds[name]
	local bg_tex = "[fill:" .. s.w .. "x" .. s.h .. ":" .. settings.bg_color
	if not bid then
		bid = player:hud_add({
			type = "image",
			position = pos,
			z_index = 0,
			offset = bg_offset,
			alignment = align,
			text = bg_tex,
			scale = { x = 1, y = 1 },
		})
		bg_huds[name] = bid
	else
		player:hud_change(bid, "position", pos)
		player:hud_change(bid, "alignment", align)
		player:hud_change(bid, "offset", bg_offset)
		player:hud_change(bid, "text", bg_tex)
	end
end

local function show_recent(player)
	local name = player:get_player_name()
	visible[name] = true
	hide_gen[name] = (hide_gen[name] or 0) + 1
	local gen = hide_gen[name]
	modernchat.refresh_player(player)
	core.after(CHAT_TIMEOUT, function()
		local p = core.get_player_by_name(name)
		if p and hide_gen[name] == gen then
			visible[name] = nil
			modernchat.refresh_player(p)
		end
	end)
end

local function add_message(name, message, to)
	messages[#messages + 1] = { name = name or "", text = message or "", to = to }
	while #messages > MAX_HISTORY do
		table.remove(messages, 1)
	end
	if to then
		local player = core.get_player_by_name(to)
		if player then
			show_recent(player)
		end
	else
		for _, player in ipairs(core.get_connected_players()) do
			show_recent(player)
		end
	end
end

-- Resolve server-side English so translation escapes are not split by wrapping
local function plain(text)
	return core.get_translated_string("en", tostring(text or ""))
end

local engine_send_all, engine_send_player = core.chat_send_all, core.chat_send_player

function core.chat_send_all(text, ...)
	engine_send_all(text, ...)
	add_message("", plain(text))
end

function core.chat_send_player(name, text, ...)
	engine_send_player(name, text, ...)
	add_message("", plain(text), name)
end

-- Do not return true so the engine still relays chat to other clients and logs it
core.register_on_chat_message(function(name, message)
	add_message(name, message)
end)

core.register_on_joinplayer(function(player)
	player:hud_set_flags({ chat = false })
	modernchat.refresh_player(player)
end)

core.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	hide_player(player)
	visible[name], hide_gen[name] = nil, nil
	modernchat.forget_settings(name)
end)

function modernchat.send(name, text)
	add_message(name, text)
end

function modernchat.send_all(text)
	add_message("", text)
end
