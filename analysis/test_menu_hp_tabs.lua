-- HP GOES BACK TO THE TAB BAR (menu.lua menuModule.guiRegister; user,
-- 2026-12-24).
--
-- A tab can be twenty-four rows long. The way up was a press a row, or a hold
-- that ran on over the tab bar to the last row. HP is one press from any row,
-- and a shortcut only: up and down get there as they did.
--
-- The real menu is built and driven here with a pad, frame by frame, and what it
-- hands gui.text is read back.
--
--   [1] every row of every tab: one HP and the tab bar is selected, on the same
--       tab, the list from its top and no setting touched. LP and MP do not
--       reach the row it came from. Down goes to the first row from there and
--       Up to the last, as from the bar at any time
--   [2] Position, the row right under the bar, keeps the HP of its own
--   [3] on the tab bar, in a box and in the step editor HP does nothing
--   [4] another key on the same frame, HP held on, and up or down held when it
--       is pressed: the cursor stays on the bar until that is let go
--   [5] the bottom line says it on every row but Position, clear of the warning
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_menu_hp_tabs.lua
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

-- As many rows as there are: every switch that opens rows of its own is on.
training_settings.mo_enable_frame_data = true
training_settings.random_playback = true
training_settings.display_frame_meter = true
training_settings.guard = 4
training_settings.guard_action = 6
globals.show_menu = true
frame()

-- ---------------------------------------------------------------------------
print("[1] 全タブの全行から、HP 1 回でタブの行へ")
local rows_tried = 0
for _ = 1, #menu do
	local tab = menu[main_menu_selected_index]
	local names = shown_names(tab)
	local before = settings()
	local wrong_tab, changed, not_top, reached, next_down, next_up = nil, nil, nil, nil, nil, nil
	for i, name in ipairs(names) do
		if name ~= "Position" then
			rows_tried = rows_tried + 1
			-- Either pad drives the menu: the two take turns.
			local who = i % 2 + 1
			for _ = 1, i do press("down") end
			if not is_row(cursor(), name) then error(tab.name .. ": カーソルが " .. name .. " に居ない") end
			local was = dirty
			frame("HP", who)
			if tab_selected() ~= tab.name or cursor() ~= nil then wrong_tab = wrong_tab or name end
			if not is_row(first_row(), names[1]) then not_top = not_top or name end
			if settings() ~= before or dirty ~= was then changed = changed or name end
			frame()
			if tab_selected() == tab.name then
				for _, k in ipairs({ "LP", "MP", "HP" }) do press(k, who) end
				if tab_selected() ~= tab.name or current_popup or globals.show_menu ~= true
				   or actionSequenceEditorModule.is_active() or settings() ~= before then reached = reached or name end
			end
			to_bar()
			press("down")
			if not is_row(cursor(), names[1]) then next_down = next_down or name end
			press("up")
			press("up")
			if not is_row(cursor(), names[#names]) then next_up = next_up or name end
			press("down")
		end
	end
	eq(tab.name .. " (" .. #names .. " 行): 同じタブの、タブの行へ", wrong_tab, nil)
	eq("  一覧は先頭から", not_top, nil)
	eq("  設定は変わらない", changed, nil)
	eq("  続けて LP・MP・HP を押しても、元の行は動かない", reached, nil)
	eq("  続けて下で先頭の行、上で最後の行", tostring(next_down) .. "/" .. tostring(next_up), "nil/nil")
	press("right")
end
eq("行を全部試した", rows_tried >= 100, true)

-- ---------------------------------------------------------------------------
print("[2] Position の行は、これまでどおり自分の HP")
do
	local placed, answer = 0, true
	local keep = positionModule.reapply
	positionModule.reapply = function() placed = placed + 1 return answer end
	local dummy = open_tab("Dummy")
	eq("タブの行のすぐ下にある", shown_names(dummy)[1], "Position")
	press("down")
	press("HP")
	eq("配置し直す", placed, 1)
	eq("  メニューを閉じる", globals.show_menu, false)
	globals.show_menu = true
	frame()
	eq("  開き直すと同じ行に居る", is_row(cursor(), "Position"), true)
	answer = false
	press("HP")
	eq("Off なら何も起きない", globals.show_menu == true and is_row(cursor(), "Position"), true)
	positionModule.reapply = keep
	press("up")
end

-- ---------------------------------------------------------------------------
print("[3] タブの行、窓の中、Action Steps の編集画面では何もしない")
do
	open_tab("Trainer")
	press("HP")
	eq("タブの行: そのまま", tab_selected(), "Trainer")
	press("right")
	eq("  次の右で隣のタブへ", tab_selected(), "Analysis")
	for _, at in ipairs({ { "Recording", "Copy to Slot" }, { "Recording", "Save State" },
		{ "Recording", "Loop Interval (Frames)" }, { "Trainer", "Reset This Tab" } }) do
		down_to(open_tab(at[1]), at[2])
		press("right")
		local box = current_popup
		eq(at[2] .. ": 窓が開く", box ~= nil, true)
		if box ~= nil then
			local was, chosen = settings(), box.selected_index
			press("HP")
			eq("  HP で窓は閉じない", current_popup == box, true)
			eq("  選んでいる所も設定も同じ", box.selected_index == chosen and settings() == was, true)
		end
		current_popup = nil
		for _ = 1, 20 do frame() end
		eq("  窓を閉じると元の行に居る", is_row(cursor(), at[2]), true)
	end
	training_settings.guard_action = 0xB
	down_to(open_tab("Dummy"), "Reversal Action Steps")
	press("right")
	eq("Action Steps の編集画面が開く", actionSequenceEditorModule.is_active(), true)
	frame()
	local function drawn()
		local t = {}
		for _, d in ipairs(texts) do t[#t + 1] = d.x .. "," .. d.y .. "," .. d.t .. "," .. tostring(d.c) end
		return table.concat(t, "\n")
	end
	local was = drawn()
	press("HP")
	eq("  HP で画面は変わらない", actionSequenceEditorModule.is_active() and drawn() == was and #was > 100, true)
	press("left")
	eq("  左で戻ると元の行に居る", not actionSequenceEditorModule.is_active() and is_row(cursor(), "Reversal Action Steps"), true)
	training_settings.guard_action = 6
	frame()
end

-- ---------------------------------------------------------------------------
print("[4] 同じフレームのほかのボタン、押しっぱなし")
do
	local rec = open_tab("Recording")
	local names = shown_names(rec)
	press("down")
	press({ "up", "HP" })
	eq("先頭の行で上と同時: タブの行", tab_selected(), "Recording")
	press("up")
	press({ "down", "HP" })
	eq("最後の行で下と同時: タブの行", tab_selected(), "Recording")
	down_to(rec, "Save State")
	press({ "LP", "HP" })
	eq("窓を開く LP と同時: 窓が開いたまま", current_popup ~= nil, true)
	current_popup = nil
	for _ = 1, 20 do frame() end
	press("HP")
	eq("窓を閉じてからの HP: タブの行", tab_selected(), "Recording")
	for _ = 1, 5 do press("down") end
	for _ = 1, 60 do frame("HP") end
	eq("60 フレーム押し続けてもタブの行", tab_selected(), "Recording")
	frame({ "HP", "down" })
	eq("  押したままでも下で先頭の行へ", is_row(cursor(), names[1]), true)
	for _ = 1, 30 do frame("HP") end
	eq("  引き戻されない", is_row(cursor(), names[1]), true)
	frame()

	-- The way up held on, and HP because it is slow: the hold repeats, and it
	-- stepped off the bar again and into the list from the other end.
	local left, not_in = nil, nil
	for _, way in ipairs({ "up", "down" }) do
		for _, before in ipairs({ 1, 10, 30, 45 }) do
			local trainer = shown_names(open_tab("Trainer"))
			for _ = 1, 11 do press("down") end
			for _ = 1, before do frame(way) end
			frame({ way, "HP" })
			for _ = 1, 60 do
				if tab_selected() == nil then left = left or (way .. " " .. before) end
				frame(way)
			end
			frame()
			press(way)
			if not is_row(cursor(), way == "up" and trainer[#trainer] or trainer[1]) then
				not_in = not_in or (way .. " " .. before)
			end
		end
	end
	eq("上や下を入れたままの HP: タブの行に留まる", left, nil)
	eq("  離して入れ直すと一覧へ", not_in, nil)
	open_tab("Trainer")
	for _ = 1, 11 do press("down") end
	for _ = 1, 30 do frame("up") end
	frame({ "up", "HP" })
	for _ = 1, 10 do frame({ "up", "right" }) end
	for _ = 1, 60 do frame("up") end
	eq("  途中で斜めに入っても留まる", tab_selected(), "Trainer")
	frame("down")
	eq("  反対側へはそのまま入れる", is_row(cursor(), shown_names(menu[main_menu_selected_index])[1]), true)
	frame()
end

-- ---------------------------------------------------------------------------
print("[5] 下の行に出る案内")
do
	-- Both warnings at once: the guard and the counter at 0%.
	training_settings.p2_block_chance = 1
	training_settings.guard_action_frequency = 1
	local said, longest, warned, tight = 0, 0, 0, nil
	local unsaid = nil
	for _ = 1, #menu do
		to_bar()
		local tab = menu[main_menu_selected_index]
		for _, name in ipairs(shown_names(tab)) do
			press("down")
			local left, right = bottom_line()
			local ends = left ~= nil and left.t:sub(-16) == "HP: Back to tabs"
			if name == "Position" then
				eq("Position は自分の案内のまま", left ~= nil and left.t, "LP: Place again   MP: Reset   HP: Place + close")
			elseif ends then said = said + 1
			else unsaid = unsaid or name end
			if left ~= nil then
				if #left.t > longest then longest = #left.t end
				local free = (right ~= nil and right.x or L.right - 4) - (left.x + #left.t * 4)
				if right ~= nil then warned = warned + 1 end
				if free < 8 then tight = tight or (name .. ": " .. free .. "px") end
			end
		end
		to_bar()
		press("right")
	end
	eq("ほかの全部の行に出る", unsaid, nil)
	print(("  -- %d 行、最長 %d 文字、警告と並ぶ行 %d"):format(said, longest, warned))
	eq("枠にも警告にも重ならない", tight, nil)
	eq("警告と並ぶ行も測れた", warned >= 2, true)
	down_to(open_tab("Recording"), "Save State")
	press("right")
	eq("窓が開いている間は出さない", ((bottom_line()) or { t = "" }).t:find("HP:", 1, true), nil)
	current_popup = nil
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
