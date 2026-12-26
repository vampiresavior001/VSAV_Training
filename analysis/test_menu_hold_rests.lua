-- A HOLD COMES TO REST ON THE TAB BAR (menu.lua rest_on_tab_bar; user,
-- 2026-12-24).
--
-- Up held from the end of a tab reached the bar and was off it again four frames
-- later, on the last row: the bar could only be hit by letting go in time. It
-- stays now until the direction is let go. Pressed again it steps in from there,
-- as a press on the bar always has.
--
--   [1] up from the last row and down from the first: every tab, and the bar
--       is where the hold ends
--   [2] pressed again it goes in from the other end, and a hold goes on
--   [3] the other direction, and the other pad, are not held back; a diagonal
--       is still no direction
--   [4] presses alone go round as before
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_menu_hold_rests.lua
package.preload["./scripts/charMoves"] = function()
	return { get_player_movelists = function()
		return { P1 = { reversal_names = { "Stub" } }, P2 = { reversal_names = { "Stub" } } }
	end }
end
package.preload["./scripts/actionSequenceEditor"] = function()
	return dofile("actionSequenceEditor.lua")
end
package.preload["./scripts/actionSequenceRunner"] = function()
	return dofile("actionSequenceRunner.lua")
end
package.preload["./scripts/position"] = function()
	return dofile("position.lua")
end

local now = 1000
emu = { framecount = function() return now end, message = function() end }
memory = { readbyte = function() return 0 end }
gui = { text = function() end, box = function() end, rect = function() end, line = function() end }
training_settings = {}
local function nothing() end
globals = {
	getCharacter = function() return "Demitri" end,
	macroLua = { quick_file_exists = function() return true end, get_recording_status = function() return {} end,
		quick_playing = function() return false end },
	controllerModule = { disable_both_players = nothing, enable_both_players = nothing },
	inpHistoryModule = { reset_inp_history_scroll = nothing },
}
function save_training_data_if_dirty() end
dofile("menu.lua")
for k, v in pairs(dofile("config.lua").default_training_settings) do training_settings[k] = v end
globals.options = training_settings
local dirty = 0
function mark_training_settings_dirty() dirty = dirty + 1 end

local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end
local L = menu_layout

-- The pads, as playerObject.lua keeps them.
local KEYS = { "up", "down", "left", "right", "LP", "MP", "HP", "LK", "MK", "HK", "start" }
local function pad()
	local o = { input = { pressed = {}, released = {}, down = {}, state_time = {} } }
	for _, k in ipairs(KEYS) do
		o.input.pressed[k], o.input.released[k], o.input.down[k], o.input.state_time[k] = false, false, false, 0
	end
	return o
end
player_objects = { pad(), pad() }
P1, P2 = player_objects[1], player_objects[2]
local texts = {}
-- keys: a name or a list of them. who: which pad, 1 unless it is given.
local function frame(keys, who)
	now = now + 1
	if type(keys) == "string" then keys = { keys } end
	for n = 1, 2 do
		local i = player_objects[n].input
		for _, k in ipairs(KEYS) do
			local on = false
			if n == (who or 1) then for _, h in ipairs(keys or {}) do if h == k then on = true end end end
			i.pressed[k] = on and not i.down[k]
			if i.down[k] == on then i.state_time[k] = i.state_time[k] + 1 else i.state_time[k] = 0 end
			i.down[k] = on
		end
	end
	texts = {}
	gui.text = function(x, y, t, c) texts[#texts + 1] = { x = x, y = y, t = tostring(t), c = c } end
	menuModule.guiRegister()
end
local function press(keys, who) frame(keys, who) frame() end

-- What the last frame drew: the selected tab, the row under the cursor, the
-- first row of the list, and the bottom line.
local function tab_selected()
	for _, d in ipairs(texts) do
		if d.y == L.top + 6 and d.t:sub(1, 2) == "< " then return d.t:sub(3, -3) end
	end
	return nil
end
local function row_at(want)
	for _, d in ipairs(texts) do
		if d.y >= L.y and d.y < L.y + L.row_height * L.rows and d.x < L.bar_x and want(d) then return d.t end
	end
	return nil
end
local function cursor() return row_at(function(d) return d.c == text_selected_color end) end
local function first_row() return row_at(function(d) return d.y == L.y end) end
local function bottom_line()
	local left, right = nil, nil
	for _, d in ipairs(texts) do
		if d.y == L.bottom - 8 then if d.x == L.x then left = d else right = d end end
	end
	return left, right
end
local function is_row(t, name)
	t = (t or ""):gsub("^< ", "")
	return t:sub(1, #name) == name and (#t == #name or t:sub(#name + 1, #name + 1) == " " and not t:sub(#name + 2):find("^%a"))
end
local function shown_names(tab)
	local out = {}
	for _, e in ipairs(tab.entries) do
		if e.is_disabled == nil or not e.is_disabled() then out[#out + 1] = e.name end
	end
	return out
end
local function settings()
	local out = {}
	for k, v in pairs(training_settings) do out[#out + 1] = k .. "=" .. tostring(v) end
	table.sort(out)
	return table.concat(out, "\n")
end
local function to_bar()
	for _ = 1, 100 do
		if tab_selected() ~= nil then return end
		press("up")
	end
	error("タブの行に戻れない")
end
local function open_tab(name)
	to_bar()
	for _ = 1, #menu do
		if menu[main_menu_selected_index].name == name then return menu[main_menu_selected_index] end
		press("right")
	end
	error("タブが無い: " .. name)
end
local function down_to(tab, name)
	for i, n in ipairs(shown_names(tab)) do
		press("down")
		if n == name then return i end
	end
	error("行が無い: " .. name)
end

training_settings.mo_enable_frame_data = true
training_settings.random_playback = true
training_settings.display_frame_meter = true
training_settings.guard = 4
training_settings.guard_action = 6
globals.show_menu = true
frame()

print("[1] 入れっぱなしはタブの行で止まる")
for _ = 1, #menu do
	local tab = menu[main_menu_selected_index]
	local names = shown_names(tab)
	for _, way in ipairs({ "up", "down" }) do
		press(way)
		local far = way == "up" and names[#names] or names[1]
		eq(tab.name .. " " .. way .. ": 端の行から", is_row(cursor(), far), true)
		local n = 0
		repeat frame(way) n = n + 1 until tab_selected() ~= nil or n > 400
		-- A press, then 23 frames, then a row every 4: as before.
		eq("  着くまでのフレーム数は同じ", n, #names == 1 and 1 or 25 + 4 * (#names - 2))
		local left = nil
		for i = 1, 120 do
			frame(way)
			if tab_selected() ~= tab.name then left = left or i end
		end
		eq("  120 フレーム留まる", left, nil)
		frame()
	end
	press("right")
end

print("[2] 離して入れ直す")
do
	local names = shown_names(open_tab("Trainer"))
	press("up")
	for _ = 1, 200 do frame("up") end
	frame()
	frame("up")
	eq("上: 最後の行へ", is_row(cursor(), names[#names]), true)
	for _ = 1, 40 do frame("up") end
	eq("  そのまま進む", cursor() ~= nil and not is_row(cursor(), names[#names]), true)
	for _ = 1, 200 do frame("up") end
	eq("  一周するとまたタブの行", tab_selected(), "Trainer")
	frame()
	frame("down")
	eq("下: 先頭の行へ", is_row(cursor(), names[1]), true)
	for _ = 1, 200 do frame("down") end
	eq("  通り抜けるとタブの行", tab_selected(), "Trainer")
	frame()
end

print("[3] 反対の方向と、もう片方のレバー")
do
	local names = shown_names(open_tab("Trainer"))
	press("down")
	for _ = 1, 60 do frame("up") end
	eq("上で止まっている", tab_selected(), "Trainer")
	frame({ "up", "right" })
	eq("  離さず右も入れる: 斜めは数えない (menu_input_crossed)", tab_selected(), "Trainer")
	frame("down")
	eq("  離さず下へ: 先頭の行へ", is_row(cursor(), names[1]), true)
	for _ = 1, 60 do frame("up") end
	eq("  離さず上へ戻して入れっぱなし: タブの行", tab_selected(), "Trainer")
	press("right")
	eq("  離せば左右でタブを選べる", tab_selected(), "Analysis")
	press("left")
	press("down")
	for _ = 1, 60 do frame("up", 2) end
	eq("2P のレバーでも止まる", tab_selected(), "Trainer")
	frame()
	-- Let go, then up by way of the corner: the press was on the diagonal and did
	-- not count, so it is the repeat that steps in - as it does with no hold
	-- before it. What was held on the way here is no longer held.
	frame({ "up", "right" })
	local n = 0
	repeat frame("up") n = n + 1 until tab_selected() == nil or n > 60
	eq("離したあと角を通って上へ: 繰り返しで入る", n <= 24, true)
	frame()
end

print("[4] 1 回ずつ押すときは、これまでと同じに回る")
do
	local names = shown_names(open_tab("Game"))
	local wrong = nil
	for _, way in ipairs({ "down", "up" }) do
		for lap = 1, 3 do
			for i = 1, #names + 1 do
				press(way)
				local at = i <= #names and names[way == "down" and i or #names + 1 - i] or nil
				if at == nil then if tab_selected() ~= "Game" then wrong = wrong or (way .. lap .. " bar") end
				elseif not is_row(cursor(), at) then wrong = wrong or (way .. lap .. " " .. at) end
			end
		end
	end
	eq("上下に 3 周ずつ", wrong, nil)
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
