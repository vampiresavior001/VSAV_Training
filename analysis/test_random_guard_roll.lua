-- RANDOM GUARD %: ONE ROLL FOR ONE STRING, GUARDED OR NOT (autoguard.lua
-- roll_is_over).
--
-- The roll was taken back only when a guard ended ($164 back to 0). A "no"
-- never guards, so after an attack that ran no such script the same "no"
-- answered the next attack as well: at 50% the dummy could stop guarding.
--
-- The real module is driven frame by frame with math.random answering from a
-- list, so every roll and which attack it was for can be read back.
--
--   [1] a "no", the hit, and then 12 Ticks in which the dummy can act: the next
--       attack is rolled for again
--   [2] inside the string - gaps under 12 Ticks - the first answer stands, and
--       the dummy that guards goes on guarding
--   [3] an attack that came in reach and missed counts as a string of its own
--   [4] 11 Ticks is not 12, turbo's two Ticks a frame are two, and the counter
--       going round 256 does not matter
--   [5] a guard that ends ($164) still takes the roll back at once, as before
--   [6] 50% over 4000 attacks that all knock the dummy down comes out near 50%
--       (with the old rule: whatever the first roll was, for all 4000)
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_random_guard_roll.lua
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
local now = 1000
emu = { framecount = function() return now end }
package.loaded["./scripts/debugKnockdown"] = {}
dofile("autoguard.lua")
local A = autoguardModule

local ME, FOE, TICK = 0xFF8800, 0xFF8400, 0xFF8081
globals = {
	options = { guard = 4, p2_block_chance = 3 },     -- All Guard, 50%
	controlling_p1 = true,
	dummy = { p1_attack_flag = false, p2_away_btn = "P2 Right", p1_away_btn = "P1 Left" },
}
player_objects = { {}, { guard_ended = false } }

-- The attack's cel (its box 1) and the box table: half width 0x20 at 0, so it
-- reaches a dummy 0x40 away and not one 0x400 away.
local CEL, TBL = 0x100000, 0x200000
ram[FOE + 0x1C], ram[FOE + 0x8C] = CEL, TBL
ram[CEL + 0x17], ram[CEL + 0x0A], ram[CEL + 0x01] = 0, 1, 0x80
ram[TBL + 32], ram[TBL + 32 + 4] = 0, 0x20
ram[ME + 0x70] = 1
ram[FOE + 0x10], ram[ME + 0x10] = 0x200, 0x240

local real_random = math.random
local answers, rolls = nil, 0
math.random = function(...)
	if answers == nil then return real_random(...) end
	rolls = rolls + 1
	return table.remove(answers, 1) or 0
end
local YES, NO = 0.1, 0.9

-- One frame of `step` Ticks. Returns whether the dummy holds back.
local function frame(step)
	now = now + 1
	ram[TICK] = ((ram[TICK] or 0) + (step or 1)) % 256
	local keys = {}
	A.registerBefore(keys, player_objects)
	return keys["P2 Right"] == true
end
local function attack(on) ram[FOE + 0x105] = on and 1 or 0 end
local function stun(on) ram[ME + 0x05] = on and 2 or 0 end
local function idle(ticks, step)
	attack(false) stun(false)
	local n = 0
	while n < ticks do frame(step) n = n + (step or 1) end
end
-- An attack that connects: out for 5 frames, then the dummy in stun for 20.
-- Returns whether it held back while the attack was coming.
local function hit()
	attack(true)
	local held = false
	for _ = 1, 5 do held = frame() end
	stun(true)
	for _ = 1, 10 do frame() end
	attack(false)
	for _ = 1, 10 do frame() end
	stun(false)
	return held
end

print("[1] ガードしない抽選のあと、12 Tick 空けば次は引き直す")
idle(40)
answers, rolls = { NO, YES, NO }, 0
eq("1 回目 (しない)", hit(), false)
idle(12)
eq("2 回目 (引き直してガードする)", hit(), true)
idle(12)
eq("3 回目 (引き直してガードしない)", hit(), false)
eq("  抽選は攻撃ごとに 1 回", rolls, 3)

print("[2] 連係の中では最初の答えのまま")
idle(40)
answers, rolls = { YES, NO, NO, NO }, 0
local all = true
for _ = 1, 4 do all = hit() and all idle(8) end
eq("8 Tick の隙間をはさむ 4 発を全部ガード", all, true)
eq("  抽選は 1 回", rolls, 1)

print("[3] 届く所で空振りした攻撃も、それで 1 回ぶん")
idle(40)
answers, rolls = { NO, YES }, 0
attack(true)
for _ = 1, 8 do frame() end
idle(12)
eq("次の攻撃は引き直す", hit(), true)
eq("  抽選は 2 回", rolls, 2)

print("[4] 数えるのは Tick")
idle(40)
answers, rolls = { NO, YES, YES }, 0
hit()
attack(false) stun(false)
for _ = 1, 11 do frame() end
eq("11 Tick ではまだ同じ連係", A._roll(), false)
frame()
eq("12 Tick で取り消す", A._roll(), nil)
answers, rolls = { NO }, 0
hit()
attack(false) stun(false)
for _ = 1, 5 do frame(2) end
eq("1 フレーム 2 Tick: 10 Tick ではまだ", A._roll(), false)
frame(2)
eq("  12 Tick で取り消す", A._roll(), nil)
answers, rolls = { NO }, 0
hit()
attack(false) stun(false)
ram[TICK] = 250
frame() ; frame()
eq("(カウンタを 250 に置き直す)", ram[TICK], 252)
for _ = 1, 12 do frame() end
eq("256 で一周しても数えられる", A._roll(), nil)

print("[5] ガードが終わったとき ($164) は、これまでどおりすぐ取り消す")
idle(40)
answers, rolls = { YES, NO }, 0
eq("ガードする", hit(), true)
player_objects[2].guard_ended = true
frame()
player_objects[2].guard_ended = false
eq("  すぐ取り消す", A._roll(), nil)

print("[6] 50% の割合")
answers = nil
math.randomseed(1)
idle(40)
local n = 0
for _ = 1, 4000 do if hit() then n = n + 1 end idle(12) end
print(("  -- 4000 回中 %d 回ガード (%.1f%%)"):format(n, n / 40))
eq("45〜55% に入る", n > 1800 and n < 2200, true)

math.random = real_random
print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
