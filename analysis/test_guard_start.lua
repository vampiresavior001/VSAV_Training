-- WHAT STARTS A PUSH BLOCK AND A GUARD CANCEL: the first frame of a guard on the
-- ground (dummyState.lua p2_guarding, playerObject.lua started_guarding).
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_guard_start.lua
--
-- The real dummyState.lua and playerObject.lua over Ticks of the game: $05-$07,
-- $140 and $54 of P2 as the Tick hook read them (Demitri against a Morrigan
-- dummy, 2026-12-29). At turbo 3 the frames see three Ticks out of four, so
-- every row is played with each of the four hidden, and once with none.
--
--   [1] a guard on the ground starts once, whichever Tick no frame saw: from
--       standing, on the very Tick P2 is up from a sweep or a throw or lands
--       from an air hit, and after an air guard. Until v11.7.44 the second kind
--       was missed when the Tick of the contact was the hidden one
--   [2] nothing else does: a hit, a sweep, a throw, an air hit, air guards one
--       jump after the other. Until v11.7.44 every one of them but the plain hit
--       did, and the push block taps after an air guard could come out as a jump
--       attack
--   [3] more hits guarded in the same stun: still one start
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

package.preload["./scripts/charMoves"] = function()
	return { get_player_movelists = function()
		return { P1 = { reversal_names = { "Stub" } }, P2 = { reversal_names = { "Stub" } } }
	end }
end
package.preload["./scripts/actionSequenceEditor"] = function() return dofile("actionSequenceEditor.lua") end
package.preload["./scripts/actionSequenceRunner"] = function() return dofile("actionSequenceRunner.lua") end
package.preload["./scripts/position"] = function() return dofile("position.lua") end
local ram, now = {}, 0
local function rb(a) return ram[a] or 0 end
local function rw(a) return rb(a) * 256 + rb(a + 1) end
memory = { readbyte = rb, readword = rw, readdword = function(a) return rw(a) * 65536 + rw(a + 2) end,
	writebyte = function() end, writeword = function() end, writedword = function() end,
	registerexec = function() end, getregister = function() return 0 end }
emu = { framecount = function() return now end }
gui = { text = function() end, box = function() end, rect = function() end }
joypad = { get = function() return {} end }
util = { tablelength = function(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end }
training_settings = {}
globals = { getCharacter = function() return "Demitri" end, options = { min_pb_inputs = 1 },
	game_state = { match_begun = false }, char_moves = { P1 = { reversals = {} }, P2 = { reversals = {} } } }
for _, k in ipairs({ "short_hop_counter", "jump_in_frames", "total_pb_attempt_counter", "successful_pb_counter",
	"dash_length_frames", "time_between_dashes", "airdash_heights", "time_between_dash_start_attack_start",
	"time_between_attack_end_dash_start" }) do globals[k] = {} end
Rx = { ReplaySubject = { create = function() return setmetatable({}, { __call = function() end }) end } }
dofile("menu.lua")
menuModule.guiRegister()
local D = dofile("dummyState.lua")
local P = dofile("playerObject.lua")
player_objects = { P.make_player_object(1, 0xFF8400, "P1"), P.make_player_object(2, 0xFF8800, "P2") }

-- "050607 140 54 xN", N Ticks of it. hidden: which Tick of every four no frame
-- saw (nil: none). Returns the Ticks a start was seen on, and those of a contact
-- on the ground that a guard came of.
local function play(rows, hidden)
	last_dummy_dict = {}
	local t, at, contacts, last = 0, {}, {}, ""
	for st, k, h, n in rows:gmatch("(%x+) (%x+) (%x+) x(%d+)") do
		for _ = 1, tonumber(n) do
			t = t + 1
			ram[0xFF8804] = 2
			for i = 0, 2 do ram[0xFF8805 + i] = tonumber(st:sub(i * 2 + 1, i * 2 + 2), 16) end
			ram[0xFF8940], ram[0xFF8854] = tonumber(k, 16), tonumber(h, 16)
			if st == "020000" and h == "FF" then contacts[#contacts + 1] = t end
			if hidden == nil or t % 4 ~= hidden then
				now = now + 1
				globals.current_frame = now
				last_dummy_dict[now] = D.registerBefore().get_dummy_state()
				P.read_player_vars(player_objects[1], player_objects[2])
				if player_objects[2].started_guarding then at[#at + 1] = t end
			end
		end
	end
	return at, contacts
end
-- How many starts, with no Tick hidden and with each of the four.
local function starts(rows)
	local s = {}
	for i = -1, 3 do s[#s + 1] = #play(rows, i >= 0 and i or nil) end
	return table.concat(s, " ")
end
-- The start is on the Tick after the contact, or on the next one when that is hidden.
local function late(rows, contact)
	local worst = 0
	for i = -1, 3 do
		local at, c = play(rows, i >= 0 and i or nil)
		worst = math.max(worst, (at[1] or 999) - c[contact])
	end
	return worst
end

local GUARD = " | 020000 00 FF x1 | 020002 02 FF x11 | 020200 02 FF x1 | 020202 02 FF x11 | 020400 02 FF x1 | 000000 00 00 x1 | 000002 00 00 x4"
local SWEEP = "000002 00 00 x3 | 020000 00 49 x1 | 020002 04 49 x11 | 020200 04 49 x1 | 020202 04 49 x33 | 020204 04 49 x7 | 020206 04 49 x11"
	.. " | 020208 04 49 x10 | 020200 0A 49 x1 | 020202 0A 49 x26 | 020400 0A 49 x1"
local THROW = "000002 00 00 x3 | 060000 00 00 x1 | 060200 00 00 x65 | 020000 00 11 x1 | 020002 0E 11 x1 | 020200 0E 11 x1 | 020202 0E 11 x33"
	.. " | 020204 0E 11 x10 | 020200 0A 11 x1 | 020202 0A 11 x26 | 020400 0A 11 x1"
local AIRHIT = "000602 00 00 x3 | 020000 00 04 x1 | 02000C 04 04 x11 | 020200 04 04 x1 | 020202 04 04 x40 | 020400 04 04 x1"
local HIT = "000002 00 00 x3 | 020000 00 01 x1 | 020002 00 01 x11 | 020200 00 01 x1 | 020202 00 01 x11 | 020204 00 01 x1 | 020400 00 01 x1"
local AIRGUARD = "000602 00 00 x3 | 020000 00 FF x1 | 020002 12 FF x11 | 020200 12 FF x1 | 000602 12 FF x21"
local UP = " | 000000 00 00 x1 | 000002 00 00 x4"

print("[1] 地上のガードは、どの Tick がコマから見えなくても 1 回だけ始まる")
for _, c in ipairs({
	{ "立っているところへ", "000002 00 00 x3 | 000C00 00 00 x2" .. GUARD },
	{ "足払いから起き上がる Tick に", SWEEP .. GUARD },
	{ "投げられて起き上がる Tick に", THROW .. GUARD },
	{ "空中で食らって着地する Tick に", AIRHIT .. GUARD },
	{ "地上で食らい、硬直が明ける Tick に", HIT .. GUARD },
	{ "空中ガードの後、着地してから", AIRGUARD .. " | 000604 12 FF x7 | 000000 00 FF x1 | 000002 00 FF x4 | 000C00 00 FF x1" .. GUARD },
}) do
	eq(c[1], starts(c[2]), "1 1 1 1 1")
	local _, contacts = play(c[2])
	eq("  当たってから 2 Tick 以内", late(c[2], #contacts) <= 2, true)
end

print("[2] ガードでなければ始まらない")
for _, c in ipairs({
	{ "地上で食らう", HIT .. UP },
	{ "足払いを食らって起き上がる", SWEEP .. UP },
	{ "投げられて起き上がる", THROW .. UP },
	{ "空中で食らって着地する", AIRHIT .. UP },
	{ "空中ガードして着地する", AIRGUARD .. " | 000604 12 FF x7 | 000000 00 FF x1 | 000002 00 FF x4" },
	{ "続けて跳び、次のジャンプでも空中ガードする", AIRGUARD .. " | 000604 12 FF x3 | 000600 12 00 x3 | 000602 12 00 x23 | 020000 12 FF x1 | 020002 12 FF x11 | 020200 12 FF x1 | 000602 12 FF x21" },
}) do eq(c[1], starts(c[2]), "0 0 0 0 0") end

print("[3] 1 回の硬直で 3 発ガードしても、始まりは 1 回")
eq("連続ガード", starts("000002 00 00 x2 | 000C00 00 00 x1 | 020000 00 FF x1 | 020002 02 FF x11 | 020200 02 FF x1 | 020202 02 FF x4"
	.. " | 020000 02 FF x1 | 020002 02 FF x11 | 020200 02 FF x1 | 020202 02 FF x6 | 020000 02 FF x1 | 020002 02 FF x11 | 020200 02 FF x1"
	.. " | 020202 02 FF x16 | 020400 02 FF x1 | 000000 00 00 x1 | 000002 00 00 x3"), "1 1 1 1 1")

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
