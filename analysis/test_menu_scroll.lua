-- THE MENU'S LIST SCROLLS, AND THE STICK STILL DOES WHAT IT DID
-- (menu.lua menu_layout, menu_scrolled_to; user, 2026-12-24).
--
-- Two fixed columns of eleven became one column of sixteen that scrolls, with
-- the help beside it. Only the drawing changed: up and down still step through
-- the rows in their order, skipping the hidden ones, and come out on the tab bar
-- past either end.
--
-- The real menu is built and driven here with a pad, frame by frame, and what it
-- hands gui.text and gui.box is read back.
--
--   [1] menu_scrolled_to on its own, for lists of 1 to 40 rows
--   [2] down through every row of every tab and up again: the cursor is always
--       drawn, two more rows are in sight ahead of it, no line is left blank
--   [3] the list keeps still until it has to move
--   [4] rows that come and go while the list is scrolled
--   [5] the scroll bar: only when there is something to scroll, at the top at the
--       top and at the bottom at the bottom
--   [6] the help stands beside the rows, and no popup covers it
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_menu_scroll.lua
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
gui = { text = function() end, box = function() end }
training_settings = {}
globals = { macroLua = {}, getCharacter = function() return "Demitri" end }
dofile("menu.lua")
for k, v in pairs(dofile("config.lua").default_training_settings) do training_settings[k] = v end
function mark_training_settings_dirty() end

local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end
local L = menu_layout

-- The pad, as playerObject.lua keeps it.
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
local texts, boxes = {}, {}
local function frame(key)
	now = now + 1
	for _, k in ipairs(KEYS) do
		local on, i = k == key, P1.input
		i.pressed[k] = on and not i.down[k]
		if i.down[k] == on then i.state_time[k] = i.state_time[k] + 1 else i.state_time[k] = 0 end
		i.down[k] = on
	end
	texts, boxes = {}, {}
	gui.text = function(x, y, t, c) texts[#texts + 1] = { x = x, y = y, t = tostring(t), c = c } end
	gui.box = function(x1, y1, x2, y2, c) boxes[#boxes + 1] = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, c = c } end
	menuModule.guiRegister()
end
local function press(key) frame(key) frame() end

-- What the last frame drew in the list: the rows by line, and the cursor's.
local function list()
	local rows, cursor = {}, nil
	for _, d in ipairs(texts) do
		if d.y >= L.y and d.y < L.y + L.row_height * L.rows and d.x < L.bar_x then
			local line = (d.y - L.y) / L.row_height + 1
			rows[line] = d.t
			if d.c == text_selected_color then cursor = line end
		end
	end
	return rows, cursor
end
-- Whether a line drawn is this row's: "Tick Data" is not "Tick Data Side".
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
local function bar()
	local track, thumb = nil, nil
	for _, b in ipairs(boxes) do
		if b.x1 == L.bar_x then if track == nil then track = b else thumb = b end end
	end
	return track, thumb
end

-- ---------------------------------------------------------------------------
print("[1] 窓の位置")
do
	local ok, ahead_ok, moves_ok = true, true, true
	for count = 1, 40 do
		local first = 0
		local path = {}
		for i = 1, count do path[#path + 1] = i end
		for i = count, 1, -1 do path[#path + 1] = i end
		for _, cur in ipairs(path) do
			local was = first
			first = menu_scrolled_to(first, cur, count)
			if first < 0 or (first > 0 and first + L.rows > count) then ok = false end
			if cur <= first or cur > first + L.rows then ok = false end
			-- Two rows in sight on either side, or the end of the list is.
			if first > 0 and cur - first < 3 then ahead_ok = false end
			if first + L.rows < count and first + L.rows - cur < 2 then ahead_ok = false end
			if math.abs(first - was) > 1 then moves_ok = false end
		end
	end
	eq("1〜40 行を往復: カーソルは窓の中、窓は一覧の中", ok, true)
	eq("  先の 2 行が見えている (端は除く)", ahead_ok, true)
	eq("  1 回に動くのは 1 行まで", moves_ok, true)
	eq("タブの行では先頭から", menu_scrolled_to(7, nil, 23), 0)
	eq("最後の行へ飛んだら末尾まで", menu_scrolled_to(0, 23, 23), 23 - L.rows)
	eq("行が減ったら詰める", menu_scrolled_to(7, 10, 18), 2)
end

-- ---------------------------------------------------------------------------
print("[2] 全タブの全行を、下と上で一周")
-- More rows than a fresh install shows, so there is something to scroll.
training_settings.mo_enable_frame_data = true
training_settings.random_playback = true
training_settings.display_frame_meter = true
training_settings.guard = 4
training_settings.guard_action = 6
globals.show_menu = true
frame()
local longest = 0
for ti, tab in ipairs(menu) do
	local names = shown_names(tab)
	if #names > longest then longest = #names end
	for _, way in ipairs({ "down", "up" }) do
		local wrong, blank, unseen = nil, nil, nil
		for step = 1, #names do
			press(way)
			local at = way == "down" and step or #names + 1 - step
			local rows, cursor = list()
			local want_rows = math.min(L.rows, #names)
			for line = 1, want_rows do if rows[line] == nil then blank = blank or step end end
			if #rows > L.rows then blank = blank or step end
			if cursor == nil then unseen = unseen or step
			else
				-- The row under the cursor is the one the stick is on.
				local t = rows[cursor]
				if not is_row(t, names[at]) then wrong = wrong or (names[at] .. " / " .. t) end
				if want_rows == L.rows and at + 2 <= #names and cursor + 2 > L.rows then unseen = unseen or step end
				if want_rows == L.rows and at > 2 and cursor < 3 then unseen = unseen or step end
			end
		end
		eq(tab.name .. " (" .. #names .. " 行) " .. way .. ": 順に全部の行へ", wrong, nil)
		eq("  カーソルと先の 2 行がいつも見える", unseen, nil)
		eq("  空いた行が無い", blank, nil)
		press(way)
		local _, cursor = list()
		eq("  端を越えるとタブの行", cursor, nil)
		eq("  一覧は先頭から", is_row((list())[1], names[1]), true)
	end
	press("right")
end
eq("スクロールするタブがある", longest > L.rows, true)

-- ---------------------------------------------------------------------------
-- The tab bar is on Recording again. To a tab, and down to a row of it.
local function open_tab(name)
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

print("[3] 動かさずに済む間は動かない")
do
	local tab = open_tab("Trainer")
	local names = shown_names(tab)
	-- Which row is drawn on the first line.
	local function top()
		local t = (list())[1]
		for i, n in ipairs(names) do if is_row(t, n) then return i end end
	end
	local still, up_still = 0, 0
	for i = 1, #names do press("down") if top() == 1 then still = i end end
	eq("下へ: 14 行目までは動かない", still, L.rows - 2)
	local last = top()
	eq("  末尾では残りが収まる", last, #names - L.rows + 1)
	for i = 1, #names - 1 do press("up") if top() == last then up_still = i end end
	eq("上へ: 末尾から 13 行戻るまで動かない", up_still, L.rows - 3)
	press("up")
end

print("[4] スクロール中に行が増減する")
do
	local tab = open_tab("Trainer")
	down_to(tab, "Reset This Tab")
	local before = #shown_names(menu[main_menu_selected_index])
	training_settings.mo_enable_frame_data = false
	frame()
	local after = #shown_names(menu[main_menu_selected_index])
	local rows, cursor = list()
	eq("行が減った", before - after, 4)
	eq("  空いた行が無い", #rows, math.min(L.rows, after))
	eq("  カーソルは同じ行", cursor ~= nil and rows[cursor], "< Reset This Tab >")
	training_settings.mo_enable_frame_data = true
	frame()
	rows, cursor = list()
	eq("増えても同じ行", cursor ~= nil and rows[cursor], "< Reset This Tab >")
	press("down")
	-- A row can go while the cursor is on it: Lilith's, when P1 changes.
	local dummy = open_tab("Dummy")
	globals.getCharacter = function() return "Lilith" end
	frame()
	down_to(dummy, "Gloomy Puppet Show")
	globals.getCharacter = function() return "Demitri" end
	frame()
	rows, cursor = list()
	eq("カーソルの行が消えても一覧は描く", #rows, math.min(L.rows, #shown_names(menu[main_menu_selected_index])))
	eq("  選ばれた行は無い", cursor, nil)
	press("down")
	rows, cursor = list()
	eq("  次の下で隣の行へ", cursor ~= nil and is_row(rows[cursor], "Random Throw Tech %"), true)
end

print("[5] スクロールバー")
do
	globals.show_menu = false
	frame()
	globals.show_menu = true
	frame()
	while (select(2, list())) ~= nil do press("up") end
	open_tab("Game")
	eq("収まるタブには出ない", (bar()), nil)
	open_tab("Trainer")
	local track, thumb = bar()
	eq("収まらないタブには出る", track ~= nil and thumb ~= nil, true)
	eq("  先頭では上端", thumb.y1, track.y1)
	eq("  上端は 1 行目と同じ", track.y1, L.y)
	eq("  下端は凡例より上", track.y2 < L.bottom - 8, true)
	press("up")
	local _, low = bar()
	eq("  末尾では下端", low.y2, track.y2)
	press("down")
end

print("[6] 説明は行の右、ポップアップは重ならない")
do
	local function help()
		for _, d in ipairs(texts) do if d.x == L.help_x then return d end end
		return nil
	end
	local rec = open_tab("Recording")
	eq("タブの行では説明が無い", help(), nil)
	for _, name in ipairs({ "Copy to Slot", "Save State", "Loop Interval (Frames)", "Reset This Tab" }) do
		local tab = name == "Reset This Tab" and "Trainer" or "Recording"
		while (select(2, list())) ~= nil do press("up") end
		rec = open_tab(tab)
		down_to(rec, name)
		eq(name .. ": 説明は 1 行目の高さから", help() ~= nil and help().y, L.y)
		globals.macroLua = { quick_file_exists = function() return true end }
		press("right")
		eq("  ポップアップが開く", current_popup ~= nil, true)
		eq("  一覧の上に収まる", current_popup ~= nil and current_popup.left > L.left
			and current_popup.right < L.help_x, true)
		eq("  親の行の説明が出たまま", help() ~= nil, true)
		current_popup = nil
		for _ = 1, 20 do frame() end
	end
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
