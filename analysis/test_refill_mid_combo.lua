-- THE LIFE DOES NOT COME BACK IN THE MIDDLE OF A COMBO (healthAndMeter.lua;
-- user, 2026-12-25).
--
-- The refill counts its seconds from the frame a hit ends, and a new hit did not
-- stop it. Attacked as it got up, the dummy was full again one second after the
-- wake-up, in the middle of the combo: 10 of 19 restores in the logs of
-- 2026-12-24. The damage readout, taken from the life at the end of a combo,
-- lost what had been dealt before that.
--
--   [1] a combo begun inside the second: nothing during it, the refill on the
--       frame it ends, and all of its damage in the readout
--   [2] nothing more inside the second: on its frame, as before
--   [3] a hit over again inside the second: the wait starts over, as before
--   [4] the same attack on every wake-up: full for each, and it never runs out
--   [5] held in a throw as the second is up, then knocked down by it
--   [6] P1 in a block string: the same
--   [7] a state saved with a refill owed, and one saved without
--   [8] the menu opened over it: nothing while the game stands
--   [9] a wait of 0 seconds
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_refill_mid_combo.lua
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

local ram, frame = {}, 0
memory = {
	readbyte = function(a) return ram[a] or 0 end,
	readword = function(a) return ram[a] or 0 end,
	writeword = function(a, v) ram[a] = v end,
}
emu = { framecount = function() return frame end }
gui = { text = function() end }
local MAX = 288
local P1, P2 = 0xFF8400, 0xFF8800
local FREE, HIT, HELD = 0x00, 0x02, 0x06
local M, lowest
local function boot()
	ram, frame, lowest = {}, 1000, MAX
	for _, b in ipairs({ P1, P2 }) do ram[b + 0x50], ram[b + 0x52] = MAX, MAX end
	p1_last_hurt = nil
	globals = { dmg_calc = {}, options = {
		p1_max_life = MAX, p2_max_life = MAX, p1_refill_timer = 1, p2_refill_timer = 1,
		show_damage_calc = true, p1_infinite_df = false, p2_infinite_df = false } }
	M = dofile("healthAndMeter.lua")
end
-- One frame of a character in a state, dmg taken off its life. True when the
-- script filled it on that frame.
local function step(state, dmg, base)
	base = base or P2
	frame = frame + 1
	ram[base + 0x05] = state
	for _, o in ipairs({ 0x50, 0x52 }) do ram[base + o] = ram[base + o] - (dmg or 0) end
	local before = ram[base + 0x52]
	if before < lowest then lowest = before end
	M.registerBefore()
	return ram[base + 0x52] ~= before
end
-- n frames in a state: the first of them that filled, or nil.
local function run(n, state, base)
	local at = nil
	for i = 1, n do if step(state, 0, base) and at == nil then at = i end end
	return at
end
-- 10 off every 10 frames, in a hit throughout. Whether it was filled meanwhile.
local function combo(hits, base)
	local filled = false
	for _ = 1, hits do
		if step(HIT, 10, base) then filled = true end
		if run(9, HIT, base) ~= nil then filled = true end
	end
	return filled
end
local states = {}
local function save(slot)
	local c = {} for a, v in pairs(ram) do c[a] = v end
	states[slot] = { ram = c, frame = frame }
	M.registerSave(slot)
end
local function load(slot)
	ram = {} for a, v in pairs(states[slot].ram) do ram[a] = v end
	frame = states[slot].frame
	M.registerLoad(slot)
end

print("[1] 起き上がりから 1 秒以内に始まったコンボ")
boot()
run(40, HIT)                              -- getting up, at full life
eq("起き上がり", step(FREE), false)
eq("  10 フレーム後まで何も起きない", run(10, FREE), nil)
eq("コンボの途中 (100 フレーム) では戻らない", combo(10), false)
eq("  体力は減ったまま", ram[P2 + 0x52], MAX - 100)
eq("終わったフレームで戻る", step(FREE), true)
eq("  満タン", ram[P2 + 0x52] == MAX and ram[P2 + 0x50] == MAX, true)
step(FREE)
eq("ダメージ表示 (10 x 10 ヒット)", globals.dmg_calc.p2_red_life, 100)

print("[2] 1 秒以内に何も当たらないとき")
boot()
combo(3)
eq("終わったフレームでは戻らない", step(FREE), false)
eq("60 フレーム後", run(200, FREE), 60)
globals.options.p2_refill_timer = 3
combo(3) step(FREE)
eq("3 秒の設定: 180 フレーム後", run(300, FREE), 180)

print("[3] 1 秒以内に当たって、1 秒以内に終わったとき")
boot()
combo(3) step(FREE) run(20, FREE)
eq("2 回目の途中では戻らない", combo(2), false)
eq("  終わったフレームでも戻らない (番がまだ来ていない)", step(FREE), false)
eq("  2 回目の終わりから 60 フレーム後", run(200, FREE), 60)

print("[4] 起き上がるたびに同じ攻めを 40 回 (合計 2400 ダメージ)")
boot()
run(40, HIT) step(FREE)
do
	local early, short = nil, nil
	for lap = 1, 40 do
		if run(5, FREE) ~= nil then early = early or lap end
		if combo(6) or run(30, HIT) ~= nil then early = early or lap end   -- 6 hits, then down
		step(FREE)
		if ram[P2 + 0x52] ~= MAX then short = short or lap end
	end
	eq("途中で戻った回", early, nil)
	eq("起き上がったときに満タンでなかった回", short, nil)
	eq("いちばん減ったとき", lowest, MAX - 60)
end

print("[5] つかまれている間に番が来る")
boot()
combo(3) step(FREE) run(50, FREE)
eq("つかまれている間 ($05 = 06) は戻らない", run(30, HELD), nil)
eq("投げの後のダウン中も戻らない", run(40, HIT), nil)
eq("起き上がったフレームで戻る", step(FREE), true)

print("[6] P1: 固められているとき")
boot()
ram[P2 + 0x50], ram[P2 + 0x52] = 200, 200
run(20, HIT, P1) step(FREE, 0, P1) run(30, FREE, P1)
eq("連続ガードの途中では戻らない", combo(5, P1), false)
eq("終わったフレームで戻る", step(FREE, 0, P1), true)
eq("  満タン", ram[P1 + 0x52] == MAX and ram[P1 + 0x50] == MAX, true)
eq("  P2 の体力はそのまま", ram[P2 + 0x52], 200)

print("[7] 保存と復元")
boot()
step(HIT, 50) run(39, HIT) step(FREE)
save("before")                            -- 50 off, the wait has begun, nothing owed
run(20, FREE) combo(5)
save("owed")                              -- the turn came inside this combo
eq("戻す番を持った状態: 終わったフレームで戻る", step(FREE), true)
run(200, FREE) combo(2)
load("owed")
eq("  復元して続き: 途中では戻らない", combo(2), false)
eq("  終わったフレームで戻る", step(FREE), true)
load("owed")
load("before")
eq("持っていない状態へ戻す: 前の回の番は残らない", step(FREE), false)
eq("  保存したときの待ちどおり", run(200, FREE), 59)
load("owed")
states["3"] = { ram = { [P2 + 0x50] = 100, [P2 + 0x52] = 100 }, frame = frame }
load("3")
eq("控えの無い状態: 勝手に戻らない", run(300, FREE), nil)

print("[8] メニューで止まっている間")
boot()
run(40, HIT) step(FREE) run(20, FREE) combo(5)
globals.game_frozen = true
eq("番が来ていても、止まっている間は戻らない", run(100, FREE), nil)
globals.game_frozen = false
eq("動き出してもコンボの途中では戻らない", run(10, HIT), nil)
eq("終わったフレームで戻る", step(FREE), true)

print("[9] 0 秒の設定")
boot()
globals.options.p2_refill_timer = 0
eq("途中では戻らない", combo(3), false)
eq("終わったフレームで戻る", step(FREE), true)

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
