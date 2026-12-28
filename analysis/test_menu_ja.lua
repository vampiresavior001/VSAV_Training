-- THE MENU IN JAPANESE (Display > Language), AS IT IS DRAWN.
--
-- menu.lua, the step editor and the recording wizard put their lines together in
-- English, and menuJa.lua takes each of them apart again. So a row that gets another
-- name, or a value menuJa.lua was not told about, is drawn in English without a
-- word. This is what says so: every screen is drawn in Japanese, and what came out
-- is read.
--
--   [1] the tabs: every row in every value, for each of the 18 dummies
--   [2] the panel: tabs, thirteen rows, the name in English, the bottom line
--   [3] the boxes
--   [4] Action Steps: every step there is, on every screen
--   [5] Action Patterns, and its windows
--   [6] steps that hardly fit, and headings that do not
--   [7] the recording wizard
--   [8] nothing in menuJa.lua that no screen shows
--   [9] English, and what has no Japanese, as it always was
--   [10] the table of names in the Japanese manual (section 16) says the same
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_menu_ja.lua
for _, name in ipairs({ "actionSequenceEditor", "actionSequenceRunner", "position", "jaFont", "charMoves" }) do
	package.preload["./scripts/" .. name] = function() return dofile(name .. ".lua") end
end
local function source(name)
	local f = assert(io.open(name, "rb"))
	local s = f:read("*a")
	f:close()
	return s
end

local CID, FRAME = 0, 1000
memory = {
	readbyte = function(a)
		if a == 0xFF88A6 then return 0xFF end -- Anakaris has taken no projectile in
		return (a == 0xFF8B82 or a == 0xFF8782) and CID or 0
	end,
	readword = function() return 0 end, readdword = function() return 0 end,
	readbytesigned = function() return 0 end, readwordsigned = function() return 0 end,
}
emu = { framecount = function() return FRAME end, message = function() end }
training_settings, globals = {}, {}
function mark_training_settings_dirty() end
frame_number = 0

-- What is drawn: the text, where, how wide, in which of the two ways.
local drawn = {}
gui = {
	text = function(x, y, s, c, b) drawn[#drawn + 1] = { x = x, y = y, s = tostring(s), w = #tostring(s) * 4, c = c, b = b } end,
	image = function(x, y) drawn[#drawn + 1] = { x = x, y = y, s = "", w = 0, image = true } end,
	box = function() end, line = function() end,
}
dofile("menu.lua")
for k, v in pairs(dofile("config.lua").default_training_settings) do training_settings[k] = v end
globals.getCharacter = function() return "Demitri" end
local T, J = dofile("jaText.lua"), dofile("menuJa.lua")
globals.jaText, globals.menuJa, globals.helpJa = T, J, dofile("helpJa.lua")
training_settings.help_language = 2
local E, L = actionSequenceEditorModule, menu_layout_ja
globals.controllerModule = { disable_both_players = function() end, enable_both_players = function() end }

-- The pads, and one frame of the open menu: it makes its rows anew on each.
local key = { pressed = {}, down = {}, state_time = {}, released = {} }
player_objects = { { input = key }, { input = key } }
P1, P2 = player_objects[1], player_objects[2]
local function frame()
	FRAME = FRAME + 1
	drawn = {}
	menuModule.guiRegister()
end
local function press(k)
	key.pressed[k] = true
	frame()
	key.pressed[k] = nil
	frame()
end

-- One picture for each colour is made for real; the rest would only take time.
local put, colours, glyphs = T.put, {}, {}
T.put = function(x, y, s, c, b)
	local key = tostring(c) .. " " .. tostring(b)
	if not colours[key] then
		colours[key] = true
		put(x, y, s, c, b)
		drawn[#drawn] = nil
	end
	for _, miss in ipairs(T.missing(s)) do glyphs[miss] = true end
	drawn[#drawn + 1] = { x = x, y = y, s = s, w = T.width(s), ja = true, c = c }
end

-- Which entries of menuJa.lua were asked for and found.
local used, tables = {}, { "names", "values", "moves", "characters", "lines", "groups", "parts" }
local entries = {}
local function watch(of, name)
	local real = of[name]
	entries[#entries + 1] = { name = name, real = real }
	used[name] = {}
	of[name] = setmetatable({}, { __index = function(_, k)
		if k ~= nil and real[k] ~= nil then used[name][k] = true end
		return k ~= nil and real[k] or nil
	end })
end
for _, name in ipairs(tables) do watch(J, name) end
for row in pairs(J.values_of) do
	watch(J.values_of, row)
end
for _, p in ipairs(J.patterns) do
	local make, key = p[2], p[1]
	p[2] = function(...) local s = make(...) if s then p.used = true end return s end
	p.key = key
end

local fails = 0
local function want(what, got, w)
	if got ~= w then
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(w) .. "]")
	else
		print("  ok " .. what)
	end
end
-- A short list of what is wrong, each once.
local function report(what, list)
	local seen, out = {}, {}
	for _, x in ipairs(list) do
		if not seen[x] then seen[x] = true out[#out + 1] = x end
	end
	local n = #out
	while #out > 40 do table.remove(out) end
	want(what, table.concat(out, "\n        ") .. (n > 40 and "\n        ... " .. n or ""), "")
end

-- Words that are the same in Japanese: buttons, terms, what the keyboard and the
-- emulator call things.
local SAME = {}
for w in ([[LP MP HP LK MK HK P K PP KK PPP KKK ES EX AG GC HUD BGM OK ON OFF Coin Tick Lua Hotkey t
	Q Bee O M R B A C Sxp Qj Language English Cancel Tue Aug]]):gmatch("%S+") do SAME[w] = true end
local ENGLISH_NAME = 0x6890B0FF
local function foreign(s)
	for w in s:gmatch("%a+") do if not SAME[w] then return true end end
	return false
end
-- The names of the patterns are what the player typed, and stay in gui.text's font.
local TYPED = "^%[[x ]%] %d+  "
local function english(list, where)
	for _, d in ipairs(drawn) do
		if d.ja then
			if foreign(d.s) then list[#list + 1] = where .. ": " .. d.s end
		elseif d.s:find("%a") and d.c ~= ENGLISH_NAME and not d.s:find(TYPED) then
			list[#list + 1] = where .. " (gui.text): " .. d.s
		end
	end
end
local function past(list, where, right)
	for _, d in ipairs(drawn) do
		if d.x + d.w > right then list[#list + 1] = where .. ": " .. d.s .. "  +" .. (d.x + d.w - right) end
	end
end
-- Two texts on one line, one over the other. The heading of the wizard is struck
-- once in Japanese, so there is nothing that means to be.
local function over(list, where)
	for i, a in ipairs(drawn) do
		for k = i + 1, #drawn do
			local b = drawn[k]
			if a.w > 0 and b.w > 0 and math.abs(a.y - b.y) < 11 and a.x < b.x + b.w and b.x < a.x + a.w then
				list[#list + 1] = where .. ": " .. a.s .. " | " .. b.s
			end
		end
	end
end

local IDS = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0xA, 0xB, 0xC, 0xD, 0xE, 0xF, 0x12, 0x18 }
local function row_named(name)
	for _, tab in ipairs(menu) do
		for _, e in ipairs(tab.entries) do if e.name == name then return e, tab.name end end
	end
end
local function steps_of(n)
	local s = {}
	for i = 1, n do s[i] = { action = "neutral", wait = 0 } end
	return { version = 1, steps = s }
end
local function patterns_of(n, on, name)
	local a = {}
	for i = 1, n do a[i] = { name = name or "Pattern " .. i, use = i <= on, steps = steps_of(1).steps } end
	return { version = 1, items = a }
end

-- What the menu asks about a recording that runs.
local PLAYING = {
	quick_playing = function() return true end,
	get_recording_status = function() return { playing = true } end,
}

print("[1] 行と値")
do
	globals.recordingWizard = { slot_stamp = function(i)
		return i == 1 and "Empty" or i == 2 and "Tue Aug 26 21:05:00 2026" or "2026/08/26 21:05:49"
	end }
	local left, wide, texts, widest = {}, {}, 0, 0
	local function draw(e, where)
		for _, selected in ipairs({ true, false }) do
			drawn = {}
			e:draw(menu_row_x(e, L.x), 0, selected)
			texts = texts + #drawn
			english(left, where)
			past(wide, where, L.bar_x - 1)
			for _, d in ipairs(drawn) do widest = math.max(widest, d.x + d.w) end
		end
	end
	togglemenu() -- opens it, and puts the times on the rows of the slots
	for _, id in ipairs(IDS) do
		CID = id
		local dummy = tostring(id)
		frame()
		for _, tab in ipairs(menu) do
			for _, e in ipairs(tab.entries) do
				local values, prop = { false }, e.property_name
				if prop ~= nil then
					if e.list ~= nil then
						values = {}
						-- Language set to English is [9]'s: nothing is in Japanese then.
						for i = e.name == "Language" and 2 or 1, #e.list do values[#values + 1] = i end
					elseif e.max ~= nil then
						values = { e.min, 0, e.max }
					else
						values = { true, false }
					end
				elseif e.name == "Reversal Action Steps" or e.name == "Reversal Action Patterns" then
					values = { 0, 1, 5, 16, 100, 4096 }
				end
				local keep = prop and training_settings[prop]
				for _, v in ipairs(values) do
					if prop ~= nil then
						training_settings[prop] = v
					elseif v then
						training_settings.action_sequences = { reversal = v > 0 and { [dummy] = steps_of(v) } or nil }
						training_settings.action_patterns = { reversal = v > 0 and { [dummy] = patterns_of(v, math.min(v, 12)) } or nil }
					end
					draw(e, tab.name)
				end
				if prop ~= nil then training_settings[prop] = keep end
			end
		end
	end
	training_settings.action_sequences, training_settings.action_patterns = nil, nil
	CID = 1
	frame()
	-- What a row says only while something else is so.
	globals.macroLua = PLAYING
	draw(row_named("Play Quick Recording"), "再生中")
	draw(row_named("Play Recording"), "再生中")
	globals.macroLua = nil
	local loop_auto_ticks = actionSequenceRunnerModule.loop_auto_ticks
	training_settings.action_steps_loop_wait = -1
	for _, n in ipairs({ false, 11 }) do
		actionSequenceRunnerModule.loop_auto_ticks = function() return n or nil end
		draw(row_named("Loop Wait"), "ループの待ち")
	end
	actionSequenceRunnerModule.loop_auto_ticks = loop_auto_ticks
	for i, name in ipairs(row_named("Input Motion").list) do
		if name == "Forward Dash" then training_settings.counter_attack_stick = i end
	end
	training_settings.gc_delay = -1
	draw(row_named("Button Wait"), "ボタンまでの待ち")
	want("ダッシュのときの待ちは自動", drawn[1].s, "ボタンまでの待ち：自動")
	training_settings.counter_attack_stick = 1
	print(("  -- 描いた文字列 %d、右端の最大 %d (スクロールバー %d)"):format(texts, widest, L.bar_x))
	want("ひととおり描いた", texts > 15000, true)
	report("英語のまま出る行や値", left)
	report("スクロールバーに届く行", wide)
end

print("[2] 画面の組み立て")
do
	training_settings.guard_action, training_settings.gc_freq = 4, 1
	local left, wide, on, few, names, warnings = {}, {}, {}, {}, 0, {}
	local helps = {}
	-- Down through the tab the cursor is on.
	local function walk(tab)
		for _ = 1, #tab.entries do
			press("down")
			local at = tab.name
			english(left, at)
			past(wide, at, L.right - 2)
			over(on, at)
			local rows, name = 0, false
			for _, d in ipairs(drawn) do
				if d.x < L.bar_x and d.y >= L.y and d.y < L.legend_y then
					rows = rows + 1
					if (d.y - L.y) % L.row_height ~= 0 or d.y + 11 > L.legend_y - 1 then few[#few + 1] = at .. " y " .. d.y end
				end
				if d.c == ENGLISH_NAME then name = true end
				if d.c == ZERO_RATE_COLOR and d.y == L.legend_y then
					warnings[d.s] = true
					if d.x + d.w ~= L.right - 10 then few[#few + 1] = "右寄せ " .. d.s end
				end
				if d.image then helps[d.x .. "," .. d.y] = true end
			end
			if rows > L.rows then few[#few + 1] = at .. " " .. rows .. " 行" end
			if name then names = names + 1 end
		end
	end
	local dummy
	for t = 1, #menu do
		press("HP")
		if t > 1 then press("right") end
		local tab, bar = menu[t], 0
		if tab.name == "Dummy" then dummy = t end
		for _, d in ipairs(drawn) do if d.y == L.tabs_y then bar = bar + 1 end end
		want(J.of(tab.name) .. ": タブが 7 つ並ぶ", bar, 7)
		walk(tab)
	end
	-- The Dummy tab once more for each thing that stops what it is set to, and for the
	-- two rows that open a screen of their own.
	press("HP")
	while main_menu_selected_index ~= dummy do press("right") end
	local function dummy_tab(settings, cid)
		local keep = {}
		for k, v in pairs(settings) do keep[k], training_settings[k] = training_settings[k], v end
		CID = cid or 1
		frame()
		walk(menu[dummy])
		for k in pairs(settings) do training_settings[k] = keep[k] end
		CID = 1
		press("HP")
	end
	dummy_tab({ guard = 2, p2_block_chance = 1 })
	dummy_tab({ guard_action = 0xA, gc_freq = 5 })
	dummy_tab({ guard_action = 0xB })
	dummy_tab({ guard_action = 0xC })
	CID = 6
	frame()
	local out
	for i, name in ipairs(row_named("P2 Reversal List").list) do if name == "Spell of Turn - OUT" then out = i end end
	dummy_tab({ guard_action = 4, p2_reversal_list = out }, 6)
	report("英語のまま出るもの", left)
	report("枠の右にはみ出すもの", wide)
	report("重なるもの", on)
	report("行の並びと警告の位置", few)
	local said = {}
	for w in pairs(warnings) do said[#said + 1] = w end
	table.sort(said)
	want("動かないわけが下の行に出る", table.concat(said, "\n"),
		"AGの押し方が「なし」：AGをしない\nガードの確率が0%：ガードしない\n反撃の確率が0%：反撃しない\n飛び道具を吸っていない：出ない")
	want("行の英語名が説明の上に出る", names > 100, true)
	local at = {}
	for k in pairs(helps) do at[#at + 1] = k end
	want("説明はいつも同じ場所", table.concat(at, " "), (L.help_x - 1) .. "," .. (L.y - 1))
	want("13 行が下の行の上で終わる", L.y + L.row_height * L.rows <= L.legend_y, true)
	want("英語の配置は変わらない", menu_layout.rows .. " " .. menu_layout.row_height .. " " .. menu_layout.legend_y, "16 10 199")
	training_settings.guard_action, training_settings.gc_freq = 1, 1
end

print("[3] 箱")
do
	globals.macroLua = { quick_file_exists = function() return true end, copy_quick_to_slot = function() return true, "slot 1" end }
	globals.trainingState = { save = function() end }
	local left, wide, on, opened = {}, {}, {}, {}
	for _, name in ipairs({ "Loop Interval (Frames)", "Copy to Slot", "Save State", "Display", "Trainer", "Analysis" }) do
		current_popup = nil
		FRAME = FRAME + 100
		local row = row_named(name)
		if row == nil then
			for _, tab in ipairs(menu) do if tab.name == name then row = tab.entries[#tab.entries] end end
		end
		row:validate()
		local box = current_popup
		opened[#opened + 1] = box ~= nil and #box.entries or 0
		for i = 1, #box.entries do
			box.selected_index = i
			frame()
			-- Of the box alone: what is behind it is [2]'s.
			local own = {}
			for _, d in ipairs(drawn) do
				if d.x == box.left + 10 and d.y >= box.top and d.y < box.bottom and not d.image then own[#own + 1] = d end
			end
			drawn = own
			english(left, name)
			past(wide, name, box.right - 2)
			over(on, name)
			for _, d in ipairs(own) do if d.y + 11 > box.bottom then wide[#wide + 1] = name .. " 下 " .. d.s end end
		end
		current_popup = nil
	end
	want("6 つとも開く", table.concat(opened, " "), "3 6 2 2 2 2")
	report("英語のまま出るもの", left)
	report("箱からはみ出すもの", wide)
	report("重なるもの", on)
end

-- ---------------------------------------------------------------------------
-- The editor's own tables and functions, to put any screen up without walking to it.
local function upvalue(name)
	local seen = {}
	local function look(f)
		if seen[f] then return nil end
		seen[f] = true
		for i = 1, 200 do
			local n, v = debug.getupvalue(f, i)
			if n == nil then return nil end
			if n == name then return v, f, i end
			if type(v) == "function" and debug.getinfo(v, "S").source:find("actionSequenceEditor", 1, true) then
				local r, g, k = look(v)
				if g ~= nil then return r, g, k end
			end
		end
	end
	for _, f in pairs(E) do
		if type(f) == "function" then
			local v, g, k = look(f)
			if g ~= nil then return v, g, k end
		end
	end
	error("actionSequenceEditor.lua に " .. name .. " が無い", 0)
end
local build, groups = upvalue("build"), upvalue("groups")
local ATTACK, CUSTOM, BUTTONS = upvalue("ATTACK_DIRS"), upvalue("CUSTOM_LEVERS"), upvalue("CUSTOM_BUTTONS")
local button_row = upvalue("special_button_row")
local function stack() return (upvalue("stack")) end

-- The real make_input_sequence decides which step can hold, and the runner's
-- which wait has a number (as test_editor_rows.lua).
do
	local s = source("controller.lua")
	local a = s:find("function make_input_sequence", 1, true)
	assert(loadstring(s:sub(a, s:find("\nend", s:find("return _sequence", a, true), true) + 4)))()
end
seq_auto_ticks = function(_, s) return s.auto end
seq_auto_needs_number = function(prev) return prev ~= nil and prev.unknown == true end

local PANEL_RIGHT = menu_layout.right - 3
local screens = 0
local bad = { left = {}, wide = {}, over = {}, tall = {} }
-- The screen on top, with the cursor on each of its rows.
local function look(where, rows)
	local s = stack()[#stack()]
	for c = 1, rows or math.max(1, #build(s)) do
		s.cursor = c
		drawn = {}
		E.guiRegister()
		screens = screens + 1
		english(bad.left, where)
		past(bad.wide, where, PANEL_RIGHT)
		over(bad.over, where)
		for _, d in ipairs(drawn) do
			if d.y + 11 > menu_layout.bottom then bad.tall[#bad.tall + 1] = where .. " y " .. d.y .. " " .. d.s end
			if d.ja and d.y < 169 and d.y + 11 > 169 then bad.tall[#bad.tall + 1] = where .. " が説明に届く " .. d.s end
		end
	end
end
local function on_top(s, where, rows)
	local all = stack()
	all[#all + 1] = s
	look(where, rows)
	all[#all] = nil
end
local function verdict(what)
	report(what .. ": 英語のまま出るもの", bad.left)
	report(what .. ": 右にはみ出すもの", bad.wide)
	report(what .. ": 重なるもの", bad.over)
	report(what .. ": 下にはみ出すもの", bad.tall)
	bad = { left = {}, wide = {}, over = {}, tall = {} }
end
-- Each way a step can start. The one after "unknown" is Auto (Not Measured).
local WAITS = {
	{ wait = -1 }, { wait = -1, auto = 8, unknown = true }, { wait = -1 }, { wait = -1, timing = "landing" },
	{ wait = -1, timing = "rapid" }, { wait = -1, timing = "chain" }, { wait = -1, timing = "cancel" },
	{ wait = -1, timing = "late_cancel" }, { wait = 5 }, { wait = 30, random_delay = 60 },
}
local function every_step()
	local steps = {}
	local function add(s)
		for k, v in pairs(WAITS[#steps % #WAITS + 1]) do s[k] = v end
		steps[#steps + 1] = s
	end
	for _, d in ipairs(ATTACK) do add({ action = "atk", lever = d[2], button = "LP", hold = true }) end
	add({ action = "atk", lever = "down", button = "none" })
	add({ action = "atk", lever = "none", button = "none" })
	for _, d in ipairs(CUSTOM) do add({ action = "custom", lever = d[2], button = "LK+MK", hold = true }) end
	for _, b in ipairs(BUTTONS) do add({ action = "custom", lever = "none", button = b[2] }) end
	for _, g in ipairs(groups()) do
		for _, x in ipairs(g.list or {}) do
			local s = { action = x.id, hold = true }
			local row = button_row(s)
			if row ~= nil then s.button = row[#row][2] end
			add(s)
		end
	end
	return steps
end

print("[4] アクションステップ")
do
	local most = 0
	for _, id in ipairs(IDS) do
		CID = id
		local steps = every_step()
		most = math.max(most, #steps)
		training_settings.action_sequences = { reversal = { [tostring(id)] = { version = 1, steps = steps } } }
		E.open("reversal")
		look("一覧 " .. id)
		for _, g in ipairs(groups()) do
			if g.list ~= nil then
				on_top({ type = "actions", list = g.list, index = 2, crumb = g.label }, "行動 " .. g.label)
			end
		end
		for i = 1, #steps do on_top({ type = "detail", index = i }, "ステップ " .. id, id > 0 and 1 or nil) end
	end
	CID = 1
	local steps = every_step()
	training_settings.action_sequences = { reversal = { ["1"] = { version = 1, steps = steps } } }
	E.open("reversal")
	on_top({ type = "groups", index = 2, crumb = "Action" }, "行動の種類")
	on_top({ type = "pick", list = ATTACK, field = "lever", index = 1, crumb = "Direction" }, "方向")
	on_top({ type = "pick", list = CUSTOM, field = "lever", index = 1, crumb = "Motion" }, "コマンド")
	on_top({ type = "pick", list = BUTTONS, field = "button", index = 1, crumb = "Button" }, "ボタン")
	for i = 1, 11 do on_top({ type = "wait", index = i, crumb = "Wait" }, "待ち " .. i) end
	on_top({ type = "fixed_wait", index = 9, crumb = "Fixed Ticks" }, "Tick数")
	on_top({ type = "random_delay", index = 10, crumb = "Random Delay" }, "ランダムな遅れ")
	on_top({ type = "order", index = 9, crumb = "Move Step" }, "順番")
	on_top({ type = "confirm", index = 9, crumb = "Remove" }, "消す")
	on_top({ type = "clear", crumb = "Clear All" }, "全部消す")
	on_top({ type = "close", crumb = "Close" }, "閉じる")
	training_settings.action_sequences = nil
	E.open("reversal")
	look("はじめの一覧")
	on_top({ type = "detail", index = 1 }, "ただ 1 つのステップ")
	-- With the rate above 0 there is no warning under the keys.
	training_settings.gc_freq = 5
	look("警告なし")
	training_settings.gc_freq = 1
	print(("  -- 画面 %d、いちばん多い相手で %d ステップ"):format(screens, most))
	want("どの行動も通った", most >= 70, true)
	verdict("アクションステップ")
end

print("[5] アクションパターン")
do
	training_settings.action_patterns = nil
	E.open_patterns("reversal")
	look("空の一覧")
	-- As long as one can be. No letters, so that it is not taken for English.
	local name = ("236 > 5 : (2) - "):rep(5):sub(1, 66)
	training_settings.action_patterns = { reversal = { ["1"] = patterns_of(120, 3, name) } }
	E.open_patterns("reversal")
	local typed, all = 0, stack()
	all[1].cursor = 7
	drawn = {}
	E.guiRegister()
	for _, d in ipairs(drawn) do if not d.ja and d.s:find(name, 1, true) then typed = typed + 1 end end
	want("入力した名前は、そのままの字で出る", typed, 10)
	look("一覧")
	all = stack()
	all[#all + 1] = { type = "pattern", index = 120 }
	look("パターン")
	on_top({ type = "pattern_order", index = 120, crumb = "Move" }, "順番")
	on_top({ type = "pattern_delete", index = 120, crumb = "Delete" }, "削除")
	for _, p in ipairs({ "new", "import", "rename" }) do
		on_top({ type = "naming", crumb = "Rename", purpose = p, index = 1 }, "名前", 1)
	end
	for _, p in ipairs({ "export", "import", "export_one", "import_file" }) do
		on_top({ type = "transfer", crumb = "Export", purpose = p }, "ファイル", 1)
	end
	-- Every answer a window can end with, the ones of the source included. What only
	-- helps whoever looks into it is told as it is.
	local results = { "OK", "OK  12 added", "OK  12 added, 3 skipped", "CANCELLED",
		"ERROR: could not read the chosen file (no such file)",
		"ERROR: that file is for Dark Gallon, not Sasquatch. Nothing was added." }
	local inner = { ["no io.popen"] = true, ["pattern_file.ps1 not found"] = true, ["io.popen returned nil"] = true,
		["nothing came back"] = true, ["the script did not run"] = true, ["no status"] = true,
		["no json writer"] = true, ["no json reader"] = true }
	local plain = {}
	for r, more in source("actionSequenceEditor.lua"):gmatch('return "ERROR: ([^"]+)"([^\n]*)') do
		if inner[r] then
			if J.of("ERROR: " .. r) ~= "エラー：" .. r then plain[#plain + 1] = r end
		elseif not more:find("..", 1, true) then
			results[#results + 1] = "ERROR: " .. r
		end
	end
	report("内部の失敗は英語の理由つきで出る", plain)
	want("エラーの文を拾えた", #results >= 11, true)
	for _, r in ipairs(results) do
		on_top({ type = "transfer", crumb = "Import", purpose = "import_file", result = r }, "結果", 1)
	end
	all[#all + 1] = { type = "root" }
	local _, holder, at = upvalue("draft")
	debug.setupvalue(holder, at, { version = 1, steps = every_step() })
	look("パターンのステップ")
	on_top({ type = "detail", index = 9 }, "パターンのステップ 1 つ")
	on_top({ type = "pattern_close", crumb = "Close" }, "閉じる")
	verdict("アクションパターン")
	training_settings.action_patterns = nil
	E.abort("test")
	-- A crumb is the row that opened the screen; each one there is.
	local none = {}
	for crumb in source("actionSequenceEditor.lua"):gmatch('crumb = "([^"]+)"') do
		if foreign(J.title({ what = "ACTION STEPS", who = "Demitri", crumbs = { crumb } }, 352)) then none[#none + 1] = crumb end
	end
	report("見出しに英語で出る画面", none)
end

print("[6] 幅の限り")
do
	-- The longest there can be: a held charge motion, the longest move, a wait with
	-- its random extra, two digits of steps.
	local long = {}
	for i = 1, 12 do
		long[i] = { action = "custom", lever = "HCharge", button = "LP+LK", hold = true, wait = i % 2 == 0 and 60 or -1,
			timing = i % 2 == 1 and "late_cancel" or nil, random_delay = 60 }
	end
	for _, id in ipairs(IDS) do
		CID = id
		local worst, w = nil, 0
		for _, g in ipairs(groups()) do
			for _, x in ipairs(g.list or {}) do
				local ja = J.cells("1  After  " .. g.label .. " : " .. x.label, "step")[3]
				if T.width(ja) > w then worst, w = x, T.width(ja) end
			end
		end
		local s = { action = worst.id, hold = true, wait = 60, random_delay = 60 }
		local row = button_row(s)
		if row ~= nil then s.button = row[#row][2] end
		long[2], long[3] = s, { action = worst.id, hold = true, wait = -1, timing = "late_cancel", random_delay = 60, button = s.button }
		training_settings.action_sequences = { reversal = { [tostring(id)] = { version = 1, steps = long } } }
		E.open("reversal")
		look("長い行 " .. id)
	end
	verdict("いちばん長い一覧")
	CID = 1
	training_settings.action_sequences = nil
	E.abort("test")

	local function title(who, what, number, name, ...)
		return J.title({ what = what, who = who, number = number, name = name, crumbs = { ... } }, 352)
	end
	local over_wide = {}
	for _, name in ipairs(entries) do
		if name.name == "characters" then
			for who in pairs(name.real) do
				for _, t in ipairs({ title(who, "ACTION PATTERNS", "120", ("x"):rep(66), "Rename"),
					title(who, "ACTION STEPS", "120", ("x"):rep(66), "STEP 4096", "Action", "Super Jump"),
					title(who, "ACTION STEPS", nil, nil, "STEP 4096", "Action", "Super Jump") }) do
					if 22 + T.width(t) > PANEL_RIGHT then over_wide[#over_wide + 1] = t end
				end
			end
		end
	end
	report("見出しが枠に収まる", over_wide)
end

print("[7] 録画ウィザード")
do
	recording_store = { read = function() return nil end }
	local W = dofile("recordingWizard.lua")
	local function set(name, value)
		for _, f in ipairs({ W.guiRegister, W.draw_flash }) do
			for i = 1, 60 do
				local n = debug.getupvalue(f, i)
				if n == name then debug.setupvalue(f, i, value) return end
			end
		end
		error("recordingWizard.lua に " .. name .. " が無い", 0)
	end
	globals.macroLua = { get_recording_status = function() return { recording = true } end }
	globals._input = {}
	player_objects = { { input = { pressed = {}, down = {} } } }
	local left, wide, on, times = {}, {}, {}, {}
	local function show(where, state, more)
		set("state", state)
		for k, v in pairs(more or {}) do set(k, v) end
		drawn = {}
		W.guiRegister()
		english(left, where)
		past(wide, where, 383)
		over(on, where)
		times[where] = #drawn
	end
	set("slot_labels", { "Empty", "Saved", "2026/08/26 21:05:49", "Tue Aug 26 21:05:00 2026", "Empty" })
	for i = 1, 6 do show("スロット選び", "SELECT_SLOT", { slot_cursor = i, grace_frames = 3 }) end
	set("chosen_slot", 3)
	show("開始前", "ARMED", { grace_frames = 30 })
	globals._input = { ["P2 Down"] = true, ["P2 Right"] = true, ["P2 Weak Punch"] = true }
	show("レバーを離していない", "ARMED", { grace_frames = 1 })
	globals._input = {}
	show("待っている", "ARMED", { grace_frames = 0, arm_settled = true })
	show("録画中", "RECORDING")
	globals._input = { ["P2 Up"] = true, ["P2 Left"] = true, ["P2 Strong Kick"] = true }
	show("録画中の入力", "RECORDING")
	globals._input = {}
	globals.macroLua = { get_recording_status = function() return { playing = true } end }
	set("rec_facing", 1)
	show("再生中", "PREVIEW", { preview_started = true })
	globals.macroLua = nil
	for slot = 1, 3 do
		for i = 1, 3 do show("保存の確認", "CONFIRM", { chosen_slot = slot, confirm_cursor = i, grace_frames = 3 }) end
	end
	local old = memory.readbyte
	memory.readbyte = function() return 1 end
	for i = 1, 3 do show("まだ動作中", "CONFIRM", { confirm_cursor = i, grace_frames = 3 }) end
	memory.readbyte = old
	for m in source("recordingWizard.lua"):gmatch('flash%("([^"]+)"') do
		m = m:find(" $") and m .. "3" or m
		set("flash_msg", m)
		set("flash_timer", 5)
		drawn = {}
		W.draw_flash()
		english(left, "結果")
		times["結果"] = (times["結果"] or 0) + #drawn
	end
	report("英語のまま出るもの", left)
	report("画面の右にはみ出すもの", wide)
	report("重なるもの", on)
	local _, flashes = source("recordingWizard.lua"):gsub('flash%("', "")
	want("結果の文は全部出た", times["結果"], flashes)
	want("画面を描いた", (times["スロット選び"] or 0) >= 9 and (times["録画中"] or 0) >= 7 and (times["再生中"] or 0) >= 4, true)
	set("state", "IDLE")
end

print("[8] 使われていない訳")
do
	local left = {}
	for _, t in ipairs(entries) do
		for k in pairs(t.real) do if not used[t.name][k] then left[#left + 1] = t.name .. ": " .. k end end
	end
	for _, p in ipairs(J.patterns) do if not p.used then left[#left + 1] = "patterns: " .. p.key end end
	table.sort(left)
	report("どの画面にも出ない訳", left)
	local none = {}
	for c in pairs(glyphs) do none[#none + 1] = c end
	want("文字データに無い文字", table.concat(none), "")
	local n = 0
	for _ in pairs(colours) do n = n + 1 end
	want("使われた色のどれでも描ける", n >= 8, true)
end

print("[9] 英語と、訳の無いもの")
do
	-- A name nobody translated: the line as it came, colours and all.
	drawn = {}
	J.text(5, 6, "< No such row : yes >", 0x11223344, 0x55667788)
	local d = drawn[1]
	want("訳の無い行はそのまま英語で出る", #drawn .. " " .. d.s .. " " .. d.x .. "," .. d.y .. " " .. d.c .. " " .. d.b,
		"1 < No such row : yes > 5,6 " .. 0x11223344 .. " " .. 0x55667788)
	want("値だけ訳が無くても英語", J.of("Guard : No such value"), nil)
	want("訳のある行", J.of("< Auto Mash : Fast >"), "< 自動レバガチャ：速い >")
	want("行ごとに違う意味の値", J.of("Pit of Blame : Normal") .. " " .. J.of("Auto Mash : Normal"), "咎めの穴：通常 自動レバガチャ：普通")
	want("相手と数", J.of("< Reversal Action Steps : Demitri : 5 steps  >"), "< アクションステップ：デミトリ 5個 >")
	-- In English nothing goes the other way.
	training_settings.help_language = 1
	local ja = 0
	player_objects = { { input = key }, { input = key } }
	for _ = 1, #menu do
		press("HP")
		press("right")
		for _ = 1, 8 do
			press("down")
			for _, x in ipairs(drawn) do if x.ja then ja = ja + 1 end end
		end
	end
	E.open("reversal")
	drawn = {}
	E.guiRegister()
	for _, x in ipairs(drawn) do if x.ja then ja = ja + 1 end end
	want("編集画面の見出しは英語", drawn[1].s, "REVERSAL ACTION STEPS: Demitri")
	E.abort("test")
	want("英語のときは日本語を描かない", ja, 0)

	-- The row that sets it.
	local first = nil
	for _, tab in ipairs(menu) do if tab.name == "Display" then first = tab.entries[1] end end
	want("言語の行は表示タブの一番上", first.name, "Language")
	want("初期設定は英語", first.default_value .. " " .. dofile("config.lua").default_training_settings.help_language, "1 1")
	first:right()
	want("右で日本語になる", training_settings.help_language .. " " .. tostring(menu_ja() == J), "2 true")
	first:left()
	want("左で英語に戻る", training_settings.help_language .. " " .. tostring(menu_ja()), "1 nil")

	-- Loaded at start-up: a first require while the game runs does not find its file
	-- in FBNeo.
	local master = source("vsav_training_master_script.lua")
	want("master が起動時に読む", master:find('\nlocal menuJaModule%s+= require "./scripts/menuJa"') ~= nil, true)
	want("メニューへ渡している", master:find("globals.menuJa = menuJaModule", 1, true) ~= nil, true)
end

print("[10] 説明書の対応表")
do
	-- | `Japanese` | `English` |, several of either with "、", a run of them with "〜".
	local at, tab, there, wrong, lost = nil, nil, {}, {}, {}
	local function names(cell)
		local a = {}
		for x in cell:gmatch("`([^`]+)`") do a[#a + 1] = x end
		if not cell:find("〜", 1, true) then return a end
		local all, from, to = {}, a[1]:match("%d+"), a[2]:match("%d+")
		for n = from, to do all[#all + 1] = (a[1]:gsub("%d+", tostring(math.floor(n)), 1)) end
		return all
	end
	for line in (source("../docs/PLAYER_MANUAL.ja.md") .. "\n"):gmatch("(.-)\n") do
		if line:find('^<a id="16%-names">') then at = true end
		if at and line:find("^### ") then tab = line:match("タブ（(%a+)）$") end
		local ja, en = line:match("^| (`.+`) | (`.+`) |$")
		if at and ja then
			ja, en = names(ja), names(en)
			for i, e in ipairs(en) do
				local j = ja[i] or ja[1] -- two English names for one in Japanese
				if tab ~= nil then there[tab .. " > " .. e] = j end
				local known = tab == nil and { J.values[e], J.groups[e], J.parts[e] } or { J.of(e) }
				local same = false
				for k = 1, 3 do same = same or known[k] == j end
				if not same then wrong[#wrong + 1] = e .. " = " .. j end
			end
		end
	end
	local rows = 0
	for _, id in ipairs(IDS) do
		CID = id
		frame()
		for _, t in ipairs(menu) do
			for _, e in ipairs(t.entries) do
				-- A slot's row has the time of its recording behind its name.
				local name = e.name:match("^Enable Slot %d") or e.name
				rows = rows + 1
				if there[t.name .. " > " .. name] == nil then lost[#lost + 1] = t.name .. " > " .. name end
			end
		end
	end
	want("行をひととおり見た", rows > 100 * #IDS, true)
	report("対応表に無い行", lost)
	report("画面と違う名前", wrong)
end

print(fails == 0 and "\nすべて OK" or ("\nNG: " .. fails))
os.exit(fails == 0 and 0 or 1)
