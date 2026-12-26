-- DOES EVERY ROW AND EVERY HELP TEXT FIT WHERE THE MENU DRAWS IT?
--
-- The menu is one column of rows that scrolls, with the selected row's help
-- beside it (menu_layout in menu.lua, 2026-12-24), so how MANY rows a tab has is
-- no limit any more. What is left to run out of is width, and nothing on screen
-- stops either one: a row is drawn as one string and runs on into the scroll bar
-- and the help, a help text that needs too many lines runs over the legend.
--
-- Until then the panel drew two fixed columns of eleven, and this file counted
-- rows. The Display tab had grown to 25 against 22 and drew its last three over
-- the help (user, 2026-09-13); the Trainer tab went one over with Tick Data on
-- (user screenshot, 2026-11-21); the Tick Data row had twelve lines of help
-- against room for four. Each of them was silent.
--
-- What a row draws is not modelled here, it is TAKEN: the row is asked to draw
-- itself with gui.text swapped for a capture, selected (which adds "< " and
-- " >") and in every value it can hold. That way a row type nobody thought
-- about is measured the same as a checkbox. Rows a condition hides are measured
-- like the rest - each of them is on screen for somebody.
--
--   [1] the numbers of menu_layout agree with each other, and the step editor
--       draws the same frame
--   [2] every row, in every value, in 51 characters
--   [3] every help text in 36 characters by 20 lines, and what the wrapping does
--   [4] the tab bar, and the order of the tabs
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_menu_layout.lua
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

training_settings = {}
globals = {}
local cid = 0
memory = { readbyte = function(a) return (a == 0xFF8B82 or a == 0xFF8782) and cid or 0 end }
gui = { text = function() end, box = function() end }
dofile("menu.lua")

-- A fresh install, so what the rows hold is what a new user sees and not
-- whatever an empty table happens to make every gate say. Copied INTO the table
-- rather than replacing it: menu.lua captured this exact table while it loaded.
for k, v in pairs(dofile("config.lua").default_training_settings) do training_settings[k] = v end
globals.getCharacter = function() return "Demitri" end
menuModule.guiRegister()

local fails = 0
local function want(what, got, w)
	if got ~= w then
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(w) .. "]")
	else
		print("  ok " .. what)
	end
end
local L = menu_layout
local CHAR = 4

print("[1] 枠の数字")
local legend_y = L.bottom - 8
want("最後の行が凡例より上で終わる", L.y + L.row_height * L.rows <= legend_y, true)
want("説明の最後の行も凡例より上で終わる", L.y + L.help_height * L.help_lines <= legend_y, true)
want("行の右端はスクロールバーより左", L.x + L.cols * CHAR <= L.bar_x, true)
want("スクロールバーは説明より左", L.bar_x + L.bar_width < L.help_x, true)
want("説明の右端は枠の中", L.help_x + L.help_cols * CHAR < L.right, true)
want("枠は画面 (384x224) の中", L.left >= 0 and L.right <= 383 and L.top >= 0 and L.bottom <= 223, true)
do
	-- The step editor replaces this panel in place. A frame of another size
	-- would jump on the way in and out.
	local src = io.open("actionSequenceEditor.lua"):read("*a")
	local l, t, r, b = src:match("gui%.box%((%d+), (%d+), (%d+), (%d+), panel_fill_color, panel_outline_color%)")
	want("Action Steps の編集画面も同じ枠",
		table.concat({ tostring(l), tostring(t), tostring(r), tostring(b) }, ","),
		table.concat({ L.left, L.top, L.right, L.bottom }, ","))
end

-- ---------------------------------------------------------------------------
print("[2] 行の幅")
-- Every string a row hands gui.text, and the x it hands it at.
local function drawn(e, selected)
	local real, out = gui.text, {}
	gui.text = function(x, y, t) out[#out + 1] = { x = x, t = tostring(t) } end
	local ok, err = pcall(function() e:draw(menu_row_x(e, L.x), 0, selected) end)
	gui.text = real
	if not ok then error(e.name .. ": " .. tostring(err), 0) end
	return out
end
-- The values a row can hold: a list's every entry, both ends of a number.
local function values(e)
	if e.property_name == nil then return { false } end
	if e.list ~= nil then
		local v = {}
		for i = 1, #e.list do v[i] = i end
		return v
	end
	if e.max ~= nil then return { e.min, 0, e.max } end
	return { true, false }
end
local measured, widest = 0, 0
local function check(tab, e, label)
	local keep = e.property_name and training_settings[e.property_name]
	local bad = nil
	for _, v in ipairs(values(e)) do
		if e.property_name ~= nil then training_settings[e.property_name] = v end
		for _, selected in ipairs({ true, false }) do
			local got = drawn(e, selected)
			if #got == 0 then bad = "何も描かない" end
			for _, d in ipairs(got) do
				measured = measured + 1
				local cols = (d.x - L.x) / CHAR + #d.t
				if cols > widest then widest = cols end
				if cols > L.cols then bad = d.t .. " (" .. cols .. " 文字)" end
			end
		end
	end
	if e.property_name ~= nil then training_settings[e.property_name] = keep end
	if bad ~= nil then want(tab .. " > " .. (label or e.name) .. " が " .. L.cols .. " 文字に収まる", bad, nil) end
	return bad == nil
end
local rows = 0
for _, tab in ipairs(menu) do
	local fine = true
	for _, e in ipairs(tab.entries) do
		rows = rows + 1
		if not check(tab.name, e) then fine = false end
	end
	want(tab.name .. ": " .. #tab.entries .. " 行、どの値でも収まる", fine, true)
end
print(("  -- 行 %d、描いた文字列 %d、最長 %d 文字"):format(rows, measured, widest))
want("ほとんどの行を測れた", rows >= 130 and measured >= 800, true)

-- WHAT A STORE, A CLOCK OR A MOVE LIST FILLS IN. The longest name a dummy has is
-- Sasquatch's; two digits is more than anyone has saved.
do
	cid = 0x0A
	local function steps(n)
		local s = {}
		for i = 1, n do s[i] = { action = "neutral", wait = 0 } end
		return s
	end
	local items = {}
	for i = 1, 12 do items[i] = { name = "p" .. i, use = true, steps = steps(1) } end
	local keep_s, keep_p = training_settings.action_sequences, training_settings.action_patterns
	training_settings.action_sequences = { reversal = { ["10"] = { steps = steps(16) } } }
	training_settings.action_patterns = { reversal = { ["10"] = { items = items } } }
	local seen = {}
	for _, tab in ipairs(menu) do
		for _, e in ipairs(tab.entries) do
			if e.name == "Reversal Action Steps" or e.name == "Reversal Action Patterns" then
				local t = drawn(e, true)[1].t
				seen[e.name] = t
				check(tab.name, e, t)
			end
		end
	end
	want("Reversal Action Steps の行", seen["Reversal Action Steps"], "< Reversal Action Steps : Sasquatch : 16 steps  >")
	want("Reversal Action Patterns の行", seen["Reversal Action Patterns"], "< Reversal Action Patterns : Sasquatch : 12/12  >")
	training_settings.action_sequences, training_settings.action_patterns = keep_s, keep_p
	cid = 0
end
do
	-- os.date() is locale dependent. The C locale's is the longest known.
	local long = "Enable Slot 1  Tue Aug 26 21:05 2026"
	for _, tab in ipairs(menu) do
		for _, e in ipairs(tab.entries) do
			if e.name == "Enable Slot 1" then
				e.name = long
				want("日時の付いたスロットの行も収まる", check(tab.name, e), true)
				e.name = "Enable Slot 1"
			end
		end
	end
end
do
	-- Every character's own move list, as the row lists it.
	local list = nil
	for _, tab in ipairs(menu) do
		for _, e in ipairs(tab.entries) do if e.name == "P2 Reversal List" then list = e end end
	end
	local moves = dofile("charMoves.lua")
	local n = 0
	for _, c in ipairs({ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0xA, 0xB, 0xC, 0xD, 0xE, 0xF, 0x12, 0x18 }) do
		cid = c
		local names = moves.get_player_movelists().P2.reversal_names
		local keep = list.list
		list.list = names
		n = n + #names
		check("Dummy", list, "P2 Reversal List (キャラ " .. c .. ")")
		list.list = keep
	end
	cid = 0
	want("全キャラの技名を測れた", n > 150, true)
end

-- ---------------------------------------------------------------------------
print("[3] 説明文")
local function lines_of(text)
	local out = {}
	for l in (text .. "\n"):gmatch("(.-)\n") do out[#out + 1] = l end
	return out
end
local checked, most, most_of = 0, 0, ""
for _, tab in ipairs(menu) do
	local fine = true
	for _, e in ipairs(tab.entries) do
		if e.description ~= nil then
			local keep = e.property_name and training_settings[e.property_name]
			local seen = {}
			for _, v in ipairs(values(e)) do
				if e.property_name ~= nil then training_settings[e.property_name] = v end
				local d = e:description()
				-- The row that sets the language says it in Japanese too, and is drawn by
				-- jaText.lua: test_help_ja.lua measures that one.
				if not seen[d] and not d:find("[\128-\255]") then
					seen[d] = true
					checked = checked + 1
					local out = lines_of(menu_help_text(d))
					local cols = 0
					for _, l in ipairs(out) do if #l > cols then cols = #l end end
					if #out > most then most, most_of = #out, e.name end
					if #out > L.help_lines or cols > L.help_cols then
						fine = false
						want(tab.name .. " > " .. e.name .. " の説明が収まる", #out .. " 行 / " .. cols .. " 文字", nil)
					end
					-- Wrapping moves the breaks and nothing else.
					local a, b = {}, {}
					for w in d:gmatch("%S+") do a[#a + 1] = w end
					for w in menu_help_text(d):gmatch("%S+") do b[#b + 1] = w end
					if table.concat(a, " ") ~= table.concat(b, " ") then
						fine = false
						want(e.name .. " の説明の語が変わらない", false, true)
					end
				end
			end
			if e.property_name ~= nil then training_settings[e.property_name] = keep end
		end
	end
	want(tab.name .. ": 説明が " .. L.help_cols .. " 文字 x " .. L.help_lines .. " 行に収まる", fine, true)
end
print(("  -- 説明 %d 件、最長 %d 行 (%s)"):format(checked, most, most_of))
want("説明をひととおり測れた", checked >= 150, true)

want("文の途中の改行はつなぐ", menu_help_text("one two\nthree."), "one two three.")
want("文の終わりの改行は残す", menu_help_text("One.\nTwo:\nthree!\nfour?\nfive"), "One.\nTwo:\nthree!\nfour?\nfive")
want("空行は残す", menu_help_text("One.\n\nTwo."), "One.\n\nTwo.")
want("幅で折る", menu_help_text(("word "):rep(12)), ("word "):rep(7):sub(1, -2) .. "\n" .. ("word "):rep(5):sub(1, -2))
want("画面の印は次の語から離さない",
	menu_help_text("aaaaaaaaa aaaaaaaaa aaaaaaaaa aaaaa * your hit."),
	"aaaaaaaaa aaaaaaaaa aaaaaaaaa aaaaa\n* your hit.")
want("最後の印も落とさない", menu_help_text("see the *"), "see the *")
want("同じ文は同じ結果 (前回のものを返す)", menu_help_text("see the *"), "see the *")

-- ---------------------------------------------------------------------------
print("[4] タブ")
-- THE TAB BAR, WHICH RUNS OUT OF ROOM FROM THE OTHER END.
--
-- The selected tab is drawn as "< name >" from the slot's own left edge while
-- an unselected one is indented instead, so the widest thing that ever appears
-- in a slot is the name plus four characters of decoration.
do
	local x, last_end = L.left + 10, 0
	for _, tab in ipairs(menu) do
		last_end = x + (#tab.name + 4) * CHAR
		x = x + (#tab.name + 5) * CHAR
	end
	print(("  -- タブバーは x=%d まで (パネル右端 %d)"):format(last_end, L.right))
	want("タブバーがパネルに収まる", last_end <= L.right, true)
end

-- THE ORDER OF THE TABS, WHICH IS A RULE AND NOT A HABIT.
--
-- Split by what a tab acts on, there are two groups: the ones that change
-- what HAPPENS (Recording, Gauge, Dummy, Game) and the ones that change what
-- you SEE (Display, Trainer, Analysis). Game sat between Trainer and
-- Analysis, inside the second group, although not one of its four rows draws
-- anything - so the bar had no rule you could state, and which side a tab
-- was on had to be remembered one tab at a time (user, 2026-09-23).
--
-- Moved to the right of Dummy, there is exactly ONE boundary: everything
-- left of it decides what happens, everything right of it decides what is
-- drawn. That is worth pinning, because the next tab added will be dropped
-- at whichever end is convenient and the rule goes with it.
do
	local order = {}
	for _, tab in ipairs(menu) do order[#order + 1] = tab.name end
	want("並び", table.concat(order, " "),
		"Recording Gauge Dummy Game Display Trainer Analysis")
	-- 境界は 1 本だけ。左群のどれもが右群のどれより先にあること。
	local happens = { Recording = true, Gauge = true, Dummy = true, Game = true }
	local last_happens, first_seen = 0, nil
	for i, name in ipairs(order) do
		if happens[name] then
			last_happens = i
		elseif first_seen == nil then
			first_seen = i
		end
	end
	want("境界が 1 本", last_happens < (first_seen or 99), true)
end
if fails == 0 then
	print("test_menu_layout ok")
else
	print(fails .. " 件 NG")
	os.exit(1)
end
