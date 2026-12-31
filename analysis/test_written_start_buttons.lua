-- A MOVE THAT GOES ON WHILE ITS BUTTONS ARE HELD, WRITTEN INTO THE GAME
-- (charMoves.lua start_buttons; guardCancel.lua poke_special, GA.start_buttons_tick).
--
-- Felicia's 22+KK records the kicks it was started with on its first Tick ($27 = $126 & 0x70, ROM
-- 0x03F50C) and ends when the held kicks are no longer those ($122 & 0x70, ROM 0x03F55E). Character
-- Specific writes the move and presses nothing, so it recorded nothing, nothing was held, and it
-- never ended (user report, 2026-12-31). The tool now tells the game the kicks.
--
--   [1] the real run_one_frame_special and GA.start_buttons_tick, against those two ROM steps
--   [2] the same Tick by Tick when the write was swallowed and made again
--   [3] what the tool must not touch: kicks really pressed, another move, a hit in between
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_written_start_buttons.lua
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
local ram = {}
local function rd(a, n) local v = 0 for i = 0, n - 1 do v = v * 256 + (ram[a + i] or 0) end return v end
local function wr(a, v, n) for i = n - 1, 0, -1 do ram[a + i] = v % 256 v = math.floor(v / 256) end end
memory = {
	readbyte = function(a) return rd(a, 1) end, writebyte = function(a, v) wr(a, v, 1) end,
	readword = function(a) return rd(a, 2) end, writeword = function(a, v) wr(a, v, 2) end,
	readdword = function(a) return rd(a, 4) end, writedword = function(a, v) wr(a, v, 4) end,
}
training_settings = {}
globals = { options = training_settings, getCharacter = function() return "Felicia" end }
local M = dofile("charMoves.lua")

-- The real functions, out of guardCancel.lua: the write, the write made again, and the Tick.
local src = slurp("guardCancel.lua")
guard_action_input = {}
local GA = guard_action_input
local write, again
do
	local a = assert(src:find("local function state_of_move(move_value, move_strength)", 1, true))
	local b = assert(src:find("local function retry_if_swallowed()", a, true))
	local e = assert(src:find("\nend\n", b, true))
	write, again = assert(loadstring("local debugKnockdownModule = ...\n" .. src:sub(a, e + 4)
		.. "return run_one_frame_special, retry_if_swallowed"))({ mark_write = function() end })
	local t = assert(src:find("function GA.start_buttons_tick()", 1, true))
	assert(loadstring("local GA = guard_action_input\n" .. src:sub(t, src:find("\nend\n", t, true) + 4)))()
end

ram[P1 + 0x382], ram[P2 + 0x382] = 7, 7
globals.char_moves = M.registerBefore()
local function row(name)
	for _, m in ipairs(globals.char_moves.P2.reversals) do if m.name == name then return m end end
	error(name .. " の行が無い")
end

-- The last Tick of a stun (02/04/00), where a reversal is written.
local function written(name)
	globals.current_frame = (globals.current_frame or 0) + 10
	globals.dummy = { p2_char_specific_reversal = row(name), p2_reversal_strength = 0 }
	globals.char_moves = M.get_player_movelists()
	ram[P2 + 0x181], ram[P2 + 0x27], ram[P2 + 0x122], ram[P2 + 0x126] = 1, 0, 0, 0
	ram[P2 + 0x05], ram[P2 + 0x06], ram[P2 + 0x07] = 2, 4, 0
	write()
end
-- One Tick: the tool's hook, then the move's two steps as the ROM runs them.
local function tick()
	GA.start_buttons_tick()
	if ram[P2 + 0x06] ~= 0x0E or ram[P2 + 0x106] ~= 0x02 then return end
	local s = ram[P2 + 0x07]
	if s == 0x00 then
		ram[P2 + 0x07], ram[P2 + 0x27] = 0x02, ram[P2 + 0x126] % 0x80 - ram[P2 + 0x126] % 0x10
	elseif s == 0x02 then
		if ram[P2 + 0x122] % 0x80 - ram[P2 + 0x122] % 0x10 ~= ram[P2 + 0x27] then ram[P2 + 0x07] = 0x04 end
	end
end
-- The Tick the move ended on, counted from the write, or "never".
local function ends_on(n)
	for k = 1, n or 600 do
		tick()
		if ram[P2 + 0x07] == 0x04 then return k end
	end
	return "never"
end

print("[1] 書いた 22+KK は、ちょん押しと同じく 2 Tick 目で終わる")
written("22+KK")
eq("書いた直後は 22+KK", string.format("%02X %02X %02X", ram[P2 + 0x06], ram[P2 + 0x07], ram[P2 + 0x106]), "0E 00 02")
eq("終わる Tick", ends_on(), 2)
eq("  ゲームに伝えたのは 弱K と 中K", string.format("%02X", ram[P2 + 0x27]), "30")
eq("  伝えるのは 1 回だけ", GA.start_buttons, nil)

print("[2] 書き込みが飲まれて、次のフレームに書き直したとき")
written("22+KK")
ram[P2 + 0x05], ram[P2 + 0x06], ram[P2 + 0x174] = 0, 0, 5
globals.current_frame = globals.current_frame + 1
GA.start_buttons_tick()
eq("飲まれた書き込みの分は捨てる", GA.start_buttons, nil)
again()
eq("書き直した分も伝える", ends_on(), 2)

print("[3] 触らないもの")
written("22+KK")
ram[P2 + 0x126] = 0x60     -- kicks really pressed on the first Tick (MK + HK)
ram[P2 + 0x122] = 0x60
eq("自分で押した蹴りは上書きしない。押している間は続く", ends_on(30), "never")
eq("  $27 はゲームが書いたまま", string.format("%02X", ram[P2 + 0x27]), "60")
ram[P2 + 0x122] = 0
eq("  離せば終わる", ends_on(), 1)

written("Rolling Buckler")
eq("ほかの技には何も伝えない", GA.start_buttons, nil)
ram[P2 + 0x07] = 2
tick()
eq("  $27 は変えない", ram[P2 + 0x27], 0)

written("22+KK")
ram[P2 + 0x05], ram[P2 + 0x06], ram[P2 + 0x07], ram[P2 + 0x27] = 2, 2, 0, 0x55     -- hit before it began
tick()
eq("始まる前に食らったら捨てる", tostring(GA.start_buttons) .. " " .. ram[P2 + 0x27], "nil 85")

eq("毎 Tick のフックが呼んでいる", src:find("\n\tGA.start_buttons_tick()\n", 1, true) ~= nil, true)

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
