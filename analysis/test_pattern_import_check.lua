-- WHAT IMPORT LETS IN FROM SOMEONE ELSE'S FILE (review, 2026-12-22, B7).
--
-- A move that does not exist, a table where a button belongs, a wait of 1e308:
-- all of it used to be "added", and sat in the list doing nothing. And the
-- other half, which matters more: everything an export really contains still
-- comes in, for every character, including the lever a step keeps from before
-- it was changed to a special.
--
-- The real import, the real compile, the real move table.
--
--   cd scripts && lua5.1 ../analysis/test_pattern_import_check.lua
local ram = {}
memory = setmetatable({ readbyte = function(a) return ram[a] or 0 end },
	{ __index = function() return function() return 0 end end })
emu = setmetatable({}, { __index = function() return function() return 0 end end })
local FC = 0
emu.framecount = function() FC = FC + 1 return FC end
gui = { text = function() end, box = function() end }
input, joypad, savestate = emu, emu, emu
function mark_training_settings_dirty() end
panel_fill_color, panel_outline_color = 0, 0
text_selected_color, text_default_color = 0, 0
text_default_border_color, text_disabled_color = 0, 0

local function source(name)
	local f = assert(io.open(name, "rb"))
	local t = f:read("*a") f:close()
	return t
end
local c = source("controller.lua")
local a = c:find("function make_input_sequence", 1, true)
local z = select(2, c:find("\nend", c:find("return _sequence", a, true), true))
assert(loadstring(c:sub(a, z)))()

globals = { options = {} }
package.path = "./?.lua;" .. package.path
dofile("charMoves.lua")
assert(seq_special_command, "charMoves.lua が seq_special_command を出していない")

local P1 = { input = { pressed = {}, down = {} } }
player_objects = { P1 }
function check_input_down_autofire(p, name) return p.input.down[name] == true end
local R = dofile("actionSequenceRunner.lua")
seq_auto_ticks, seq_auto_needs_number = R.auto_ticks_for, R.auto_needs_number
seq_compile = R.compile
training_settings = { action_sequences = {}, action_patterns = {} }
local E = dofile("actionSequenceEditor.lua")

local fails, oks = 0, 0
local function eq(what, got, want, quiet)
	if got == want then
		oks = oks + 1
		if not quiet then print("  ok  " .. what) end
		return
	end
	fails = fails + 1
	print(("  NG  %s: [%s] (期待 [%s])"):format(what, tostring(got), tostring(want)))
end

local CHAR = 0x05
local file
E.transfer_file = function() return "OK", nil end
function read_object_from_json_file() return file end
local function tap(n)
	P1.input.pressed, P1.input.down = {}, {} E.registerBefore()
	P1.input.pressed, P1.input.down = { [n] = true }, { [n] = true } E.registerBefore()
	P1.input.pressed, P1.input.down = {}, {}
end
local function rows()
	local out = {}
	gui.text = function(x, y, t) if x == 33 and y >= 37 and y <= 160 then out[#out + 1] = t end end
	E.guiRegister()
	gui.text = function() end
	return out
end
-- 1 本だけ入ったファイルを、本物の画面から取り込む。届いた項目か nil。
local function import(steps, cid)
	ram[0xFF8B82] = cid or CHAR
	training_settings.action_patterns = {}
	file = { version = 1, items = { { name = "x", use = true, steps = steps } } }
	E.open_patterns("reversal")
	for _ = 1, 20 do
		local on = false
		for _, r in ipairs(rows()) do
			if r:sub(1, 1) == ">" and r:find("Import from a File", 1, true) then on = true end
		end
		if on then break end
		tap("down")
	end
	tap("LP") rows() E.registerBefore() rows()
	local by = training_settings.action_patterns.reversal
	local row = by and by[tostring(cid or CHAR)]
	return row and row.items and row.items[1] or nil
end
local function one(t)
	t.action = t.action or "atk"
	return { t }
end

print("[1] 使えないものは入らない")
eq("無い技", import(one{ action = "sp.No Such Move", button = "LP" }), nil)
eq("無い動作", import(one{ action = "fly" }), nil)
eq("動作が表", import(one{ action = {} }), nil)
eq("動作が無い", import({ { button = "LP" } }), nil)
eq("知らないレバー", import(one{ lever = "sideways", button = "LP" }), nil)
eq("レバーが表", import(one{ lever = {}, button = "LP" }), nil)
eq("知らないボタン", import(one{ lever = "none", button = "XX" }), nil)
eq("ボタンが数", import(one{ lever = "none", button = 5 }), nil)
eq("必殺技に知らないボタン", import(one{ action = "sp.Soul Fist", button = "XX" }), nil)
eq("wait 1e308", import(one{ button = "LP", wait = 1e308 }), nil)
eq("wait 無限大", import(one{ button = "LP", wait = math.huge }), nil)
eq("wait nan", import(one{ button = "LP", wait = 0 / 0 }), nil)
eq("wait -999", import(one{ button = "LP", wait = -999 }), nil)
eq("wait 121", import(one{ button = "LP", wait = 121 }), nil)
eq("wait 小数", import(one{ button = "LP", wait = 2.5 }), nil)
eq("wait が文字", import(one{ button = "LP", wait = "soon" }), nil)
eq("wait が表", import(one{ button = "LP", wait = {} }), nil)
eq("知らない timing", import(one{ button = "LP", timing = "whenever" }), nil)
eq("timing が表", import(one{ button = "LP", timing = {} }), nil)
eq("hold が数", import(one{ button = "LP", hold = 1 }), nil)
eq("2 歩目だけ悪くても、全体を入れない",
	import({ { action = "atk", button = "LP" }, { action = "atk", button = "XX" } }), nil)

print("[2] 書き出しにあるものは入る")
eq("wait 無しは Auto", (import(one{ button = "LP" }) or { steps = { {} } }).steps[1].wait, -1)
eq("wait 120", (import(one{ button = "LP", wait = 120 }) or { steps = { {} } }).steps[1].wait, 120)
eq("wait 0", (import(one{ button = "LP", wait = 0 }) or { steps = { {} } }).steps[1].wait, 0)
eq("古い late_chain は chain に",
	(import(one{ button = "LP", timing = "late_chain" }) or { steps = { {} } }).steps[1].timing, "chain")
eq("古い n.MP", import(one{ action = "n.MP" }) ~= nil, true)
eq("古い dash (動きがレバーにある)", import(one{ action = "dash", lever = "forward dash" }) ~= nil, true)
eq("ダッシュに残った知らないレバーは捨てて入れる",
	(import(one{ action = "dash.f", lever = "old" }) or { steps = { { lever = "?" } } }).steps[1].lever, nil)
for _, r in ipairs({ { 5, 5 }, { 0, nil }, { 999, 60 }, { -3, nil } }) do
	local it = import(one{ button = "LP", random_delay = r[1] })
	eq("Random Delay " .. r[1], it and it.steps[1].random_delay, r[2])
end
for _, t in ipairs({ "chain", "cancel", "late_cancel", "landing", "rapid" }) do
	eq("timing " .. t, import({ { action = "atk", button = "LP" },
		{ action = "atk", button = "LP", timing = t } }) ~= nil, true)
end

print("[3] 全キャラの、選べる必殺技と追い打ち")
local moves = 0
local G = { P = { "LP", "MP", "HP" }, K = { "LK", "MK", "HK" } }
for cid = 0x00, 0x18 do
	for _, get in ipairs({ seq_special_list, seq_pursuit_list }) do
		for _, m in ipairs(get(cid) or {}) do
			local cmd = m.command
			local bs = cmd.allowed_buttons or G[cmd.button_group] or { false }
			for _, b in ipairs(bs) do
				-- レバーは、攻撃から変えた歩に残る値。
				local it = import(one{ action = "sp." .. m.name, button = b or nil, lever = "down" }, cid)
				eq(("%02X %s %s"):format(cid, m.name, tostring(b)), it ~= nil, true, true)
				moves = moves + 1
			end
		end
	end
end
print("  " .. moves .. " 通り")
eq("技の表が空でない", moves > 100, true)

print("[4] 編集画面で選べるレバーとボタンは全部入る")
local src = source("actionSequenceEditor.lua")
local function ids(name)
	local body = src:match("local " .. name .. " = (%b{})")
	local out = {}
	for id in body:gmatch('{ "[^"]*", "([^"]+)"') do out[#out + 1] = id end
	return out
end
local levers, buttons = ids("CUSTOM_LEVERS"), ids("CUSTOM_BUTTONS")
eq("一覧が読めた", #levers > 10 and #buttons > 10, true)
for _, l in ipairs(ids("ATTACK_DIRS")) do
	eq("攻撃 " .. l, import(one{ lever = l, button = "LP" }) ~= nil, true, true)
end
for _, l in ipairs(levers) do
	for _, b in ipairs(buttons) do
		eq(l .. " " .. b, import(one{ action = "custom", lever = l, button = b }, 0x03) ~= nil, true, true)
	end
end
for id in src:gmatch('act%("([^"]+)"') do
	eq("動作 " .. id, import(one{ action = id }) ~= nil, true, true)
end

print("[5] 本体が compile を渡している")
eq("guardCancel.lua", source("guardCancel.lua")
	:find("\nseq_compile = actionSequenceRunnerModule.compile", 1, true) ~= nil, true)

print(("ok %d / NG %d"):format(oks, fails))
os.exit(fails == 0 and 0 or 1)
