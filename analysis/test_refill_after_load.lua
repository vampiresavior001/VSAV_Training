-- THE LIFE REFILL AND A STATE LOAD (healthAndMeter.lua registerSave /
-- registerLoad, called by the master's two savestate callbacks).
--
-- The refill counts its seconds from the frame a character comes out of a hit
-- or a block. A load takes the frame count and the character back, not what the
-- refill kept, so after a restore:
--
--   * made while the dummy was being hit, it read "came out of it just now" and
--     filled the life a second later, in the middle of the next combo - and the
--     damage readout, taken from the life at the end of a combo, was short by
--     what had been filled
--   * a wait begun after the state was saved went off at that count in the new
--     pass, whatever was going on there
--   * the wait the state was saved in was gone
--
-- Since 2026-12-25 nothing is filled in the middle of a combo at all
-- (test_refill_mid_combo.lua); a stray wait would fill it the moment it ends.
--
--   [1] restored in the middle of a combo: nothing is filled during the next
--       one or as it ends, and the readout has all of its damage
--   [2] a wait from the pass before does not go off in this one
--   [3] a state saved during a wait fills on the same frame in every pass
--   [4] and one saved on the very frame a hit ends, before the wait has begun
--   [5] a slot this session has not saved (a state from another day): no wait
--   [6] without a load, as it was
--   [7] the master calls both
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_refill_after_load.lua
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
local function boot()
	ram, frame = {}, 1000
	for _, b in ipairs({ 0xFF8400, 0xFF8800 }) do ram[b + 0x50], ram[b + 0x52] = MAX, MAX end
	p1_last_hurt = nil
	globals = { dmg_calc = {}, options = {
		p1_max_life = MAX, p2_max_life = MAX, p1_refill_timer = 1, p2_refill_timer = 1,
		show_damage_calc = true, p1_infinite_df = false, p2_infinite_df = false } }
	return dofile("healthAndMeter.lua")
end
local P2 = 0xFF8800

-- One frame. hit: the dummy is in stun; dmg: what this frame takes off it.
local M
local function step(hit, dmg)
	frame = frame + 1
	ram[P2 + 0x05] = hit and 2 or 0
	if dmg then for _, o in ipairs({ 0x50, 0x52 }) do ram[P2 + o] = ram[P2 + o] - dmg end end
	local before = ram[P2 + 0x52]
	M.registerBefore()
	return ram[P2 + 0x52] ~= before
end
local function run(n, hit) local at = nil for i = 1, n do if step(hit) and at == nil then at = i end end return at end
-- A combo: hits of 10 every 10 frames, in stun throughout. Whether it was filled.
local function combo(hits)
	local filled = false
	for _ = 1, hits do
		if step(true, 10) then filled = true end
		if run(9, true) ~= nil then filled = true end
	end
	return filled
end
local states = {}
local function save(slot)
	local c = {} for a, v in pairs(ram) do c[a] = v end
	states[slot] = { ram = c, frame = frame }
	if M.registerSave ~= nil then M.registerSave(slot) end
end
local function load(slot)
	ram = {} for a, v in pairs(states[slot].ram) do ram[a] = v end
	frame = states[slot].frame
	if M.registerLoad ~= nil then M.registerLoad(slot) end
end

print("[1] コンボの途中で復元する")
M = boot()
run(100)
save("training_state")
run(20)
combo(3)                                  -- 30 dealt, still in stun
load("training_state")
run(30)
eq("次のコンボの途中で回復しない", combo(6), false)
eq("硬直が解けたフレームでも回復しない", step(false), false)
step(false)
eq("ダメージ表示 (10 x 6 ヒット)", globals.dmg_calc.p2_red_life, 60)
eq("硬直が解けてから 60 フレームで回復", run(120), 59)

print("[2] 前の回の待ち")
M = boot()
run(100)
save("training_state")
run(20) combo(1) run(20)                  -- out of it at +30: due at +91
load("training_state")
run(60)
eq("コンボの途中で回復しない", combo(6), false)
eq("硬直が解けたフレームでも回復しない", step(false), false)
eq("  このコンボの待ちどおり、60 フレーム後", run(120), 60)

print("[3] 回復を待っている途中の状態")
M = boot()
run(10) combo(2) run(30)
save("training_state")
local first = run(100)
eq("1 回目に回復する", first ~= nil, true)
run(200) combo(2) run(10)
load("training_state")
eq("復元しても、同じフレームで回復する", run(100), first)

print("[4] 硬直が解けたフレームの状態")
M = boot()
run(10) combo(2)
ram[P2 + 0x05] = 0                        -- free in the game, not seen by the tool yet
save("training_state")
first = run(100)
eq("1 回目に回復する", first ~= nil, true)
run(50) combo(1) run(5)
load("training_state")
eq("復元しても、同じフレームで回復する", run(100), first)

print("[5] 保存した控えの無い状態")
M = boot()
run(10) combo(2) run(5)
states["3"] = { ram = { [P2 + 0x50] = 100, [P2 + 0x52] = 100 }, frame = frame - 5 }
load("3")
eq("勝手に回復しない", run(300), nil)
combo(1) step(false)
eq("次に当てれば、いつもどおり", run(120), 60)

print("[6] 読み込みの無いとき")
M = boot()
run(10) combo(2) step(false)
eq("硬直が解けてから 60 フレーム", run(120), 60)

print("[7] master")
do
	local fh = assert(io.open("vsav_training_master_script.lua"))
	local ms = fh:read("*a"):gsub("\r\n", "\n")
	fh:close()
	local s = assert(ms:find("savestate.registersave(function(slot)", 1, true))
	local l = assert(ms:find("savestate.registerload(function(slot)", 1, true))
	local e = assert(ms:find("\n\tend)", l, true))
	eq("保存のとき", ms:sub(s, l):find("healthAndMeter.registerSave(slot)", 1, true) ~= nil, true)
	eq("読み込みのとき", ms:sub(l, e):find("healthAndMeter.registerLoad(slot)", 1, true) ~= nil, true)
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
