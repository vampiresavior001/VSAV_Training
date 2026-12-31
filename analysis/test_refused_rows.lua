-- TWO OF ANAKARIS'S ROWS ARE NOT JUST WRITTEN INTO THE GAME (charMoves.lua
-- refusal; guardCancel.lua run_one_frame_special; menu.lua p2_reversal_refusal).
--
-- Character Specific writes a move's id and skips the game's command code. Two
-- rows reset the machine that way (user, 2026-12-26): Spell of Turn - OUT with
-- no projectile absorbed, and Float, which is no command of his at all.
--
--   [1] the row decides: of every character's rows only those two, OUT by the
--       kind of projectile he holds ($A6), Float always
--   [2] the real run_one_frame_special: a refused row writes nothing and leaves
--       nothing armed, every other row is written as before
--   [3] the real menu, drawn: the refused row is orange, and under the cursor
--       the bottom line says why, clear of the legend
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_refused_rows.lua
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what)
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end
local function slurp(p)
	local fh = assert(io.open(p), p .. " が読めない")
	local s = fh:read("*a"):gsub("\r\n", "\n")
	fh:close()
	return s
end

local P1, P2 = 0xFF8400, 0xFF8800
local ram, writes = {}, 0
local function rd(a, n) local v = 0 for i = 0, n - 1 do v = v * 256 + (ram[a + i] or 0) end return v end
local function wr(a, v, n)
	writes = writes + 1
	for i = n - 1, 0, -1 do ram[a + i] = v % 256 v = math.floor(v / 256) end
end
memory = {
	readbyte = function(a) return rd(a, 1) end, writebyte = function(a, v) wr(a, v, 1) end,
	readword = function(a) return rd(a, 2) end, writeword = function(a, v) wr(a, v, 2) end,
	readdword = function(a) return rd(a, 4) end, writedword = function(a, v) wr(a, v, 4) end,
}
training_settings = {}
globals = { options = training_settings, getCharacter = function() return "Anakaris" end }
local M = dofile("charMoves.lua")
local function dummy_is(cid)
	ram[P1 + 0x382], ram[P2 + 0x382] = cid, cid
	globals.char_moves = M.registerBefore()
	return globals.char_moves.P2.reversals
end
local function row(rows, name)
	for i, m in ipairs(rows) do if m.name == name then return m, i end end
	error(name .. " の行が無い")
end
local OUT, FLOAT = "Spell of Turn - OUT", "Float"
local CHARS = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0xA, 0xB, 0xC, 0xD, 0xE, 0xF, 0x12, 0x18 }

-- ---------------------------------------------------------------------------
print("[1] どの行が断るか")
-- Read off the ROM: the values of $A6 that 0x03E626 lets through.
local ROM_KINDS = "00 02 04 0B 0C 12 1E 2D 33 38"
do
	local with = {}
	for _, cid in ipairs(CHARS) do
		dummy_is(cid)
		for _, m in ipairs(globals.char_moves.P2.all) do
			if m.refusal ~= nil then with[#with + 1] = string.format("%02X %s=%02X", cid, m.name, m.value) end
		end
	end
	eq("全キャラで 2 行だけ", table.concat(with, " | "), "06 Spell of Turn - OUT=04 | 06 Float=0C")

	local rows = dummy_is(6)
	local out, float = row(rows, OUT), row(rows, FLOAT)
	local sends, float_said = {}, 0
	for kind = 0, 255 do
		ram[P2 + 0xA6] = kind
		if out.refusal() == nil then sends[#sends + 1] = string.format("%02X", kind) end
		if float.refusal() ~= nil then float_said = float_said + 1 end
	end
	eq("OUT が断らないのは、ゲームが通す 10 種類のときだけ", table.concat(sends, " "), ROM_KINDS)
	eq("Float は何を持っていても断る", float_said, 256)
	-- P1's own projectile does not count.
	ram[P1 + 0xA6], ram[P2 + 0xA6] = 0x04, 0xFF
	eq("見るのはダミー (P2) の持ち物", out.refusal() ~= nil, true)

	-- The same ten from the other side: what the tool itself can put in P1's hands.
	local src = slurp("dummyState.lua")
	local a = assert(src:find("local function get_anak_projectile()", 1, true))
	local give = assert(loadstring(src:sub(a, src:find("\nend\n", a, true) + 4) .. "return get_anak_projectile"))()
	local given = {}
	for option = 2, 11 do
		training_settings.anak_projectile = option
		ram[P1 + 0xA6] = 0xFF
		give()
		given[#given + 1] = string.format("%02X", ram[P1 + 0xA6])
	end
	table.sort(given)
	eq("メニューの Anakaris の飛び道具 10 種類と同じ", table.concat(given, " "), ROM_KINDS)
end

-- ---------------------------------------------------------------------------
print("[2] ゲームへの書き込み (guardCancel.lua の本物)")
local src = slurp("guardCancel.lua")
guard_action_input = {}     -- poke_special leaves the buttons to tell the game here
local marks = {}
local poke, retry
do
	local a = assert(src:find("local function state_of_move(move_value, move_strength)", 1, true))
	local b = assert(src:find("local function retry_if_swallowed()", a, true))
	local e = assert(src:find("\nend\n", b, true))
	poke, retry = assert(loadstring("local debugKnockdownModule = ...\n" .. src:sub(a, e + 4)
		.. "return run_one_frame_special, retry_if_swallowed"))({
			mark_write = function(what, v, w) marks[#marks + 1] = string.format("%s %02X %02X", what, v, w) end })
end
-- The last Tick of a stun (02/04/00), where a reversal is written. What was
-- written comes back as "id strength", or "-" for not a single write.
local in_state = {}
local function written(m, strength, kind)
	globals.current_frame = (globals.current_frame or 0) + 10
	globals.dummy = { p2_char_specific_reversal = m, p2_reversal_strength = strength }
	globals.char_moves = M.get_player_movelists()
	ram[P2 + 0x181] = 1
	ram[P2 + 0x05], ram[P2 + 0x06], ram[P2 + 0x07] = 2, 4, 0
	ram[P2 + 0x102], ram[P2 + 0x106], ram[P2 + 0xA6] = 0xEE, 0xEE, kind
	writes = 0
	poke()
	if writes == 0 then return "-" end
	-- An EX move goes into 0x12 and an ES special into 0x10, both with $181 at
	-- 0; everything else into 0x0E.
	local es = strength == 6 and not m.isEX and not m.noES
	if rd(P2 + 0x05, 3) ~= (m.isEX and 0x001200 or es and 0x001000 or 0x000E00) then return "途中" end
	if ram[P2 + 0x181] ~= ((m.isEX or es) and 0 or 1) then return "$181" end
	in_state[ram[P2 + 0x06]] = (in_state[ram[P2 + 0x06]] or 0) + 1
	return string.format("%02X %02X", ram[P2 + 0x106], ram[P2 + 0x102])
end
do
	local tried, wrong, silent = 0, {}, {}
	for _, cid in ipairs(CHARS) do
		for _, m in ipairs(dummy_is(cid)) do
			for _, strength in ipairs({ 0, 2, 4, 6 }) do
				tried = tried + 1
				local got = written(m, strength, 0xFF)
				if got == "-" then
					if strength == 0 then silent[#silent + 1] = string.format("%02X %s", cid, m.name) end
				elseif got ~= string.format("%02X %02X", m.value, strength == 6 and m.es_strength or strength) then
					wrong[#wrong + 1] = m.name .. " " .. got
				end
			end
		end
	end
	eq("全キャラの全行を 4 つの強さで試した", tried >= 600, true)
	eq("3 つの状態がどれも出た", (in_state[0x0E] or 0) > 0 and (in_state[0x10] or 0) > 0 and (in_state[0x12] or 0) > 0, true)
	eq("書かないのは 3 行だけ (Pit of Blame は前から別の仕組み)", table.concat(silent, " | "),
		"06 Spell of Turn - OUT | 06 Float | 06 Pit of Blame")
	eq("ほかの行は、番号も強さも選んだとおり、EX 技は EX、ES は ES の状態で", table.concat(wrong, " | "), "")

	-- Valkyrie Turn's own speed table ends at strength 4.
	local vt = row(dummy_is(5), "Valkyrie Turn")
	eq("Valkyrie Turn の ES は弱で書く。弱・中・強はそのまま", written(vt, 6, 0xFF) .. " | " .. written(vt, 0, 0xFF)
		.. " | " .. written(vt, 2, 0xFF) .. " | " .. written(vt, 4, 0xFF), "0C 00 | 0C 00 | 0C 02 | 0C 04")

	local rows = dummy_is(6)
	local out, float = row(rows, OUT), row(rows, FLOAT)
	local came, floated = {}, 0
	for kind = 0, 255 do
		if written(out, 2, kind) == "04 02" then came[#came + 1] = string.format("%02X", kind) end
		if written(float, 2, kind) ~= "-" then floated = floated + 1 end
	end
	eq("OUT は、吸い込んだ飛び道具があれば書く", table.concat(came, " "), ROM_KINDS)
	eq("Float は一度も書かない", floated, 0)

	marks = {}
	written(out, 6, 0xFF)
	written(float, 0, 0x04)
	written(out, 6, 0x04)
	eq("断ったことはログに残る", table.concat(marks, " | "), "csp_refused 04 FF | csp_refused 0C 04")

	-- The frame after: a poke the game swallowed is written again, once. A
	-- refused one was never made.
	local function next_frame()
		ram[P2 + 0x05], ram[P2 + 0x06], ram[P2 + 0x174] = 0, 0, 5
		globals.current_frame = globals.current_frame + 1
		writes = 0
		retry()
		return writes > 0
	end
	written(row(rows, "Cobra Blow"), 0, 0xFF)
	eq("次のフレームの書き直し: 出した技だけ", next_frame(), true)
	written(out, 0, 0xFF)
	eq("  断った OUT は書き直さない", next_frame(), false)
	written(float, 0, 0xFF)
	eq("  断った Float も書き直さない", next_frame(), false)

	-- And there is no other way in. Comments name both, so they are left out.
	local code = src:gsub("%-%-[^\n]*", "")
	local _, calls = code:gsub("poke_special%(", "")
	eq("poke_special は定義と、ここと、書き直しの 3 か所", calls, 3)
	local _, ids = code:gsub("writebyte%(0xFF8906", "")
	eq("技の番号を書くのは 1 か所", ids, 1)
end

-- ---------------------------------------------------------------------------
print("[3] メニュー (menu.lua の本物を描かせる)")
package.preload["./scripts/charMoves"] = function() return M end
for _, n in ipairs({ "actionSequenceEditor", "actionSequenceRunner", "position" }) do
	package.preload["./scripts/" .. n] = function() return dofile(n .. ".lua") end
end
emu = { framecount = function() return 1000 end, message = function() end }
local function nothing() end
gui = { text = nothing, box = nothing, rect = nothing, line = nothing }
globals.dummy = nil
globals.macroLua = { quick_file_exists = function() return true end, get_recording_status = function() return {} end,
	quick_playing = function() return false end }
globals.controllerModule = { disable_both_players = nothing, enable_both_players = nothing }
globals.inpHistoryModule = { reset_inp_history_scroll = nothing }
function save_training_data_if_dirty() end
function mark_training_settings_dirty() end
dofile("menu.lua")
for k, v in pairs(dofile("config.lua").default_training_settings) do training_settings[k] = v end
player_objects = {}
for n = 1, 2 do
	local function all(v) return setmetatable({}, { __index = function() return v end }) end
	player_objects[n] = { input = { pressed = all(false), released = all(false), down = all(false), state_time = all(0) } }
end
_G.P1, _G.P2 = player_objects[1], player_objects[2]
globals.show_menu = true
menuModule.guiRegister()
for t, tab in ipairs(menu) do if tab.name == "Dummy" then main_menu_selected_index = t end end
do  -- one press down, off the tab bar and into the rows
	local i = player_objects[1].input
	i.pressed.down, i.down.down = true, true
	menuModule.guiRegister()
	i.pressed.down, i.down.down = nil, nil
end

-- One drawn frame of the Dummy tab: the list's row, and the two texts of the
-- bottom line. on_row: the cursor is on that row, on another one otherwise.
local function drawn(on_row)
	for i, e in ipairs(menu[main_menu_selected_index].entries) do
		if e.name == (on_row and "P2 Reversal List" or "Guard Action Type") then sub_menu_selected_index = i end
	end
	local d = {}
	gui.text = function(x, y, t, c)
		t = tostring(t)
		if t:find("P2 Reversal List : ", 1, true) then d.row = { t = t, c = c } end
		if y == menu_layout.bottom - 8 then
			if x == menu_layout.x then d.legend = { x = x, t = t } else d.why = { x = x, t = t, c = c } end
		end
	end
	menuModule.guiRegister()
	gui.text = nothing
	return d
end
local ORANGE = "#FF7F00"
do
	training_settings.gc_freq = 5     -- 100%, so the other warning of this tab is quiet
	training_settings.p2_block_chance = 5
	-- The rows drawn orange, and those with a reason under the cursor.
	local function marked(cid, kind, action)
		training_settings.guard_action = action
		local rows = dummy_is(cid)
		ram[P2 + 0xA6] = kind
		local orange, said = {}, {}
		for i, m in ipairs(rows) do if not m.unlisted then
			training_settings.p2_reversal_list = i
			local d = drawn(false)
			assert(d.row and d.row.t:find(m.list_name or m.name, 1, true), m.name .. " の行が描かれない")
			if d.row.c == ORANGE then orange[#orange + 1] = m.name end
			if drawn(true).why ~= nil then said[#said + 1] = m.name end
		end end
		return table.concat(orange, " | "), table.concat(said, " | ")
	end
	for _, a in ipairs({ { 4, "Reversal" }, { 7, "Counter" } }) do
		local orange, said = marked(6, 0xFF, a[1])
		eq(a[2] .. " - Char. Specific: 何も持っていないとオレンジは OUT だけ", orange, OUT)
		eq("  理由が出るのも同じ行", said, orange)
		orange, said = marked(6, 0x04, a[1])
		eq("  飛び道具を持っていれば 1 行もない", orange .. " / " .. said, " / ")
	end
	local others = ""
	for _, cid in ipairs(CHARS) do
		if cid ~= 6 then
			local orange, said = marked(cid, 0xFF, 4)
			others = others .. orange .. said
		end
	end
	eq("ほかのキャラの行はどれも変わらない", others, "")

	local rows = dummy_is(6)
	ram[P2 + 0xA6] = 0xFF
	training_settings.guard_action = 4
	for _, c in ipairs({ { OUT, "No absorbed projectile: OUT does not run." } }) do
		local _, i = row(rows, c[1])
		training_settings.p2_reversal_list = i
		local d = drawn(true)
		eq(c[1] .. ": 下の行の理由", d.why and d.why.t, c[2])
		eq("  理由もオレンジ、行はカーソルの色", (d.why and d.why.c) .. "/" .. tostring(d.row.c == text_selected_color), ORANGE .. "/true")
		eq("  左の案内と重ならず、枠の中で終わる", d.legend ~= nil and d.legend.t:sub(-16) == "HP: Back to tabs"
			and d.why.x - (d.legend.x + #d.legend.t * 4) >= 8 and d.why.x + #d.why.t * 4 <= menu_layout.right - 10, true)
	end

	-- FLOAT IS STEPPED OVER, both ways, and no position moves for it.
	local _, f = row(rows, FLOAT)
	local item
	drawn(true)
	for _, e in ipairs(menu[main_menu_selected_index].entries) do
		if e.name == "P2 Reversal List" then item = e end
	end
	local function walk(from, how)
		training_settings.p2_reversal_list = from
		item[how](item)
		return training_settings.p2_reversal_list
	end
	eq("Float は 7 番目のまま", f, 7)
	eq("  右: 6 の次は 8", walk(6, "right"), 8)
	eq("  左: 8 の次は 6", walk(8, "left"), 6)
	eq("  端の回り込みは前と同じ", walk(#rows, "right") .. " " .. walk(1, "left"), "1 " .. #rows)
	training_settings.p2_reversal_list = f
	drawn(true)
	eq("  保存済みの 7 は、開くと先頭に直る", training_settings.p2_reversal_list, 1)
	local hidden = {}
	for _, cid in ipairs(CHARS) do
		for _, m in ipairs(dummy_is(cid)) do
			if m.unlisted then hidden[#hidden + 1] = string.format("%02X %s", cid, m.name) end
		end
	end
	eq("  外したのは全キャラで Float だけ", table.concat(hidden, " | "), "06 Float")
	dummy_is(6)

	training_settings.guard_action = 1
	eq("Char. Specific を選んでいなければ行も出ない", drawn(false).row, nil)
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
