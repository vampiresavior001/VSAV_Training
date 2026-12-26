-- THE GUARD'S COUNT AND ROLL ACROSS A STATE LOAD (autoguard.lua registerSave /
-- registerLoad, called by the master's two savestate callbacks).
--
-- After Hit Guard and First Guard Only go by whether an attack has connected,
-- and that is let go 12 Ticks after the dummy can act again. A load does not
-- wait for those: restored in the middle of a combo, the dummy guarded a first
-- hit that came within 12 Ticks (After Hit Guard) or let it through (First
-- Guard Only), and on the next restore it could be the other way round. The
-- same for a Random Guard % answer made in the pass that was left.
--
--   [1] saved standing, restored after a hit: as at the first pass
--   [2] saved inside a string: still inside it, with the Ticks it had
--   [3] a state saved under another Guard, or in another session: from the
--       start - and in stun the contact is seen on the next frame
--   [4] the Random Guard % roll is drawn again
--   [5] the master calls both, after after_load
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_guard_after_load.lua
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

local ram = {}
memory = {
	readbyte = function(a) return ram[a] or 0 end,
	readword = function(a) return ram[a] or 0 end,
	readdword = function(a) return ram[a] or 0 end,
	writebyte = function(a, v) ram[a] = v end,
}
emu = { framecount = function() return 1000 end }
globals = { options = { guard = 8, p2_block_chance = 5 }, controlling_p1 = true,
            dummy = { p1_attack_flag = false, p2_away_btn = "P2 Right", p1_away_btn = "P1 Left" } }
player_objects = { {}, { guard_ended = false } }
package.loaded["./scripts/debugKnockdown"] = {}
dofile("autoguard.lua")
local A = autoguardModule
local ME, FOE, TICK = 0xFF8800, 0xFF8400, 0xFF8081

-- One frame of one Tick: the dummy standing, or in stun.
local function frame(stun)
	ram[TICK] = ((ram[TICK] or 0) + 1) % 256
	ram[ME + 0x05] = stun and 2 or 0
	A._gh_update(ME, FOE)
end
local function frames(n, stun) for _ = 1, n do frame(stun) end end
local states = {}
local function save(slot)
	local c = {} for a, v in pairs(ram) do c[a] = v end
	states[slot] = c
	A.registerSave(slot)
end
local function load(slot)
	ram = {} for a, v in pairs(states[slot]) do ram[a] = v end
	A.after_load()
	A.registerLoad(slot)
end

print("[1] 立っているときの状態を、当たった後に復元する")
for _, g in ipairs({ { 8, "After Hit Guard", false }, { 9, "First Guard Only", true } }) do
	globals.options.guard = g[1]
	frames(20)
	save("training_state")
	frames(3)
	eq(g[2] .. ": 1 回目、1 発目の前", A._gh_allow(), g[3])
	frames(5, true)
	eq("  当たった後", A._gh_allow(), not g[3])
	load("training_state")
	frames(3)
	eq("  復元した後、1 発目の前", A._gh_allow(), g[3])
end

print("[2] 連係の途中の状態")
globals.options.guard = 8
frames(20)
frames(4, true)
frames(7)                                 -- 7 of the 12 Ticks gone
save("1")
eq("保存したとき", A._gh_allow(), true)
frames(30)
eq("しばらくすると数え直す", A._gh_allow(), false)
load("1")
eq("復元すると、連係の途中のまま", A._gh_allow(), true)
frames(4)
eq("  あと 4 Tick ではまだ", A._gh_allow(), true)
frames(1)
eq("  5 Tick で数え直す (7 + 5 = 12)", A._gh_allow(), false)

print("[3] 控えの無い状態")
frames(4, true)
states["3"] = { [ME + 0x05] = 0, [TICK] = 7 }
load("3")
eq("別の日の状態: 最初から", A._gh_allow(), false)
states["3"][ME + 0x05] = 2
load("3")
frame(true)
eq("  やられ中なら、次のフレームで当たった後になる", A._gh_allow(), true)
globals.options.guard = 4
save("4")
globals.options.guard = 8
load("4")
eq("別の Guard で保存した状態: 最初から", A._gh_allow(), false)

print("[4] Random Guard % は引き直す")
globals.options.guard = 4
ram = {}
-- The attack's cel (its box 1) and the box table: in reach of the dummy.
local CEL, TBL = 0x100000, 0x200000
local function in_reach()
	ram[FOE + 0x1C], ram[FOE + 0x8C] = CEL, TBL
	ram[CEL + 0x17], ram[CEL + 0x0A], ram[CEL + 0x01] = 0, 1, 0x80
	ram[TBL + 32], ram[TBL + 32 + 4], ram[ME + 0x70] = 0, 0x20, 1
	ram[FOE + 0x10], ram[ME + 0x10], ram[FOE + 0x105] = 0x200, 0x240, 1
end
in_reach()
save("5")
A.registerBefore({}, player_objects)
eq("攻撃が届いた: 引いてある", A._roll() ~= nil, true)
load("5")
eq("復元した後: 引く前に戻る", A._roll(), nil)

print("[5] master")
do
	local fh = assert(io.open("vsav_training_master_script.lua"))
	local ms = fh:read("*a"):gsub("\r\n", "\n")
	fh:close()
	local s = assert(ms:find("savestate.registersave(function(slot)", 1, true))
	local l = assert(ms:find("savestate.registerload(function(slot)", 1, true))
	local e = assert(ms:find("\n\tend)", l, true))
	eq("保存のとき", ms:sub(s, l):find("autoguardModule.registerSave(slot)", 1, true) ~= nil, true)
	eq("読み込みのとき", ms:sub(l, e):find("autoguardModule.registerLoad(slot)", 1, true) ~= nil, true)
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
