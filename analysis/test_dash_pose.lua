-- A DASH FROM A POSE ON ITS OWN DIRECTION (scripts/guardCancel.lua GA.pose_out,
-- scripts/actionSequenceRunner.lua lets_go and first_dash, scripts/dummyNeutral.lua), v11.7.46.
--
-- A dash is two new presses of its direction (ROM 0x02A4C8). With the Pose on that direction
-- the first tap was not new, or the game counted the press the Pose made in the stun as it and
-- the dash was through before the dummy could act: nothing came of it. In the stun the Pose
-- leaves the dash's direction out where one is to come (in a guard only Forward, Back may be
-- what guards), and a dash from the runner (Action Steps, Random Start Wait, a Loop) waits
-- for its direction to be let go of first.
--
-- The whole tool (whole_tool.lua) with the game's side of a dash, as in
-- test_dash_no_button.lua.
--
--   [1] after a guard of each strength, after a hit, on a wake-up: the dash on the first Tick
--       the dummy can act, as with no Pose
--   [2] Action Steps and Random Start Wait, with the Pose on the direction
--   [3] the next lap of a Loop: it comes out
--   [4] with no dash to come the Pose stays, and so does its Back in a guard
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_dash_pose.lua
local T = dofile("../analysis/whole_tool.lua")
T.draw = false
T.load()

local fails = 0
local function eq(what, got, want)
	if got == want then T.print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		T.print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

local floor = math.floor
local P1, P2, rb, wb, ww, wd = T.P1, T.P2, T.rb, T.wb, T.ww, T.wd
local runner = package.loaded["./scripts/actionSequenceRunner"]
local GA = guard_action_input

-- ---------------------------------------------------------------------------
-- The game's side. The guard's script, one byte a Tick up to a negative one, by $59.
local LENGTH = { [0] = 11, 16, 20 }
for s, n in pairs(LENGTH) do
	local at = 0x100 + s * 0x40
	T.ROM[0x0285DE + s * 2], T.ROM[0x0285DF + s * 2] = floor(at / 0x100), at % 0x100
	for i = 0, n - 1 do T.ROM[0x0285DE + at + i] = 1 end
	T.ROM[0x0285DE + at + n] = 0xFF
end
local CEL1, STOP = 0x100000 + 0x100, 11
local function guarded(s)
	return function(k)
		k = k - 5
		if k == -5 then wb(P1 + 6, 0x0A) ; wb(P1 + 7, 2) ; wb(P1 + 0x105, 1) ; T.ROM[CEL1 + 0x17] = 0
		elseif k == 14 then wb(P1 + 6, 0) ; wb(P1 + 7, 0) ; wb(P1 + 0x105, 0) ; T.ROM[CEL1 + 0x17] = 0xFF end
		if k == 0 then
			wd(P2 + 4, 0x02020000) ; wb(P2 + 0x54, 0xFF) ; wb(P2 + 0x59, s) ; wb(P2 + 0x140, 2) ; ww(P2 + 0x164, 0)
			wb(P2 + 0x158, 14) ; wb(P2 + 0x1AB, 14) ; wb(P2 + 0x170, 0) ; wb(P2 + 0x5C, STOP)
		end
		if k <= 0 then return end
		for _, o in ipairs({ 0x158, 0x1AB }) do if rb(P2 + o) > 0 then wb(P2 + o, rb(P2 + o) - 1) end end
		local i, last = k - STOP - 1, LENGTH[s]
		if i <= 0 then
			if k == 1 then wb(P2 + 7, 2) end
			wb(P2 + 0x5C, STOP + 1 - k)
		elseif i <= last then wb(P2 + 6, 2) ; ww(P2 + 0x164, i)
		elseif i == last + 1 then wb(P2 + 6, 4) ; wb(P2 + 7, 0)
		elseif i == last + 2 then
			wd(P2 + 4, 0x02000000) ; wb(P2 + 0x140, 0) ; wb(P2 + 0x54, 0) ; ww(P2 + 0x164, 0) ; wb(P2 + 0x174, 5)
		elseif rb(P2 + 0x174) > 0 then wb(P2 + 0x174, rb(P2 + 0x174) - 1) end
	end
end

local DASH = 24                                  -- Ticks a dash lasts here
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08,
	["P2 Weak Punch"] = 0x0100, ["P2 Medium Punch"] = 0x0200, ["P2 Strong Punch"] = 0x0400,
	["P2 Weak Kick"] = 0x1000, ["P2 Medium Kick"] = 0x2000, ["P2 Strong Kick"] = 0x4000 }
local now, pad, scene, was = 0, {}, nil, 0
local dashes, free, over, stunned, held = {}, {}, nil, false, {}
T.on_joypad = function(t) pad = t end
T.script = function(n)
	now = n
	if over ~= nil and n >= over then
		over = nil
		if rb(P2 + 5) == 0 then wb(P2 + 6, 0) end
	end
	scene(n)
	if rb(P2 + 5) ~= 0 then stunned = true
	elseif stunned then stunned = false ; free[#free + 1] = n end
	local word = 0
	for k, b in pairs(BITS) do if pad[k] then word = word + b end end
	ww(0xFF8B94, word)
end
local function has(v, b) return floor(v / b) % 2 == 1 end
-- What the hook leaves in the word is what goes in on the Tick.
T.late = function(n)
	local word, edge = rb(0xFF8B94) * 0x100 + rb(0xFF8B95), 0
	for i = 0, 15 do if has(word, 2 ^ i) and not has(was, 2 ^ i) then edge = edge + 2 ^ i end end
	-- The game has turned the lever to the facing where it reads it: forward 2, back 1.
	local right = rb(P2 + 0x0B) ~= 0
	local way = word % 16
	if right then way = way - way % 4 + (way % 2) * 2 + floor(way / 2) % 2 end
	ww(P2 + 0x122, word) ; ww(P2 + 0x126, edge) ; wb(P2 + 0x123, way)
	was = word
	held[n] = way
	for i, r in ipairs({ 0xFF89F0, 0xFF89F8 }) do
		local b = ((i == 1) == right) and 1 or 2
		local st, left, lev = rb(r), rb(r + 4) - 1, word % 16
		if st == 0 then
			if has(edge, b) then wb(r, 2) ; wb(r + 4, 12) end
		elseif left <= 0 then wb(r, 0)
		else
			wb(r + 4, left)
			if st == 2 then
				if lev == 0 then wb(r, 4) ; wb(r + 4, 12) elseif not has(lev, b) then wb(r, 0) end
			elseif has(edge, b) then
				wb(r, 0)
				-- A dash comes of it only where the dummy can act.
				if rb(P2 + 5) == 0 and rb(P2 + 6) <= 4 then
					dashes[#dashes + 1] = { at = n, way = i == 1 and "f" or "b" }
					wb(P2 + 6, 0x14) ; wb(P2 + 7, 0)
					over = n + 1 + DASH
				end
			elseif edge % 16 ~= 0 then wb(r, 0) end
		end
	end
end

T.match(0x01, 0x05)
scene = function() end
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

-- P1's attack begins on Tick `at`, the contact five Ticks on. `free_at`: from there until the
-- dummy can act.
local SCENES = {
	{ "弱攻撃のガードの後", guarded(0), 30, 4 }, { "中攻撃のガードの後", guarded(1), 35, 4 },
	{ "強攻撃のガードの後", guarded(2), 39, 4 },
	{ "攻撃を受けた後", function(k) if k < 45 then T.hit(P1, P2, k, false) end end, 30, 1 },
	{ "起き上がり", function(k)
		if k < 90 then T.EXCHANGES[5](k) end
		if k == 71 then wb(P2 + 6, 4) ; wb(P2 + 7, 0) end
	end, 72, 1 },
}
local FWD, BACK = 15, 17
local POSE = { [FWD] = 6, [BACK] = 5 }          -- Forward, Back
local act
local function play(which, set, shift, ticks)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	GA.csp_due, GA.air_run, GA.air_take = nil, false, false
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = SCENES[which][4], 5, 5
	training_settings.guard_action, training_settings.dummy_neutral = 6, 1
	training_settings.counter_attack_button = 1                                                  -- None
	for k, v in pairs(set) do training_settings[k] = v end
	T.match(0x01, 0x05)
	now, pad, was, dashes, free, over, stunned, held = 0, {}, 0, {}, {}, nil, false, {}
	for _, r in ipairs({ 0xFF89F0, 0xFF89F8 }) do wb(r, 0) ; wb(r + 4, 0) end
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0)
	local at, run = 20 + shift, SCENES[which][2]
	act = at + SCENES[which][3]
	scene = function(n) if n >= at then run(n - at) end end
	while now < act + (ticks or DASH + 30) do T.step() end
end
-- "f+0": one forward dash, on the first Tick the dummy can act.
local function came()
	local t = {}
	for _, h in ipairs(dashes) do t[#t + 1] = h.way .. "+" .. h.at - act end
	return #t == 0 and "-" or table.concat(t, ",")
end
local function same(t)                           -- "x" where every entry is x
	for _, v in ipairs(t) do if v ~= t[1] then return table.concat(t, " ") end end
	return t[1]
end
-- "出る" where every entry is one dash of this way, at most `late` Ticks behind the first the
-- dummy can act on.
local function within(t, way, late)
	for _, v in ipairs(t) do
		local n = tonumber(v:match("^" .. way .. "%+(%d+)$"))
		if n == nil or n > late then return table.concat(t, " ") end
	end
	return "出る"
end
local function with(a, b) local t = {} for k, v in pairs(a) do t[k] = v end for k, v in pairs(b or {}) do t[k] = v end return t end
local function steps(id) return { reversal = { ["5"] = { version = 1, steps = { { action = id, wait = -1 } } } } } end
local real_random = math.random
math.random = function(a, b) if a == nil then return 0 end return b or a end     -- the top of every draw

local DASHES = { { FWD, "前ダッシュ", "f", "dash.f" }, { BACK, "後ろダッシュ", "b", "dash.b" } }
-- The Pose on Forward or Back, and the two diagonals next to it.
local POSES = { [FWD] = { 6, 4, 9 }, [BACK] = { 5, 2, 7 } }

-- ---------------------------------------------------------------------------
T.print("[1] レバー方向がダッシュと同じ向きでも、動ける最初の Tick に出る")
for which = 1, #SCENES do for _, m in ipairs(DASHES) do
	local t = {}
	for _, pose in ipairs(POSES[m[1]]) do for shift = 0, 3 do
		play(which, { counter_attack_stick = m[1], dummy_neutral = pose }, shift)
		t[#t + 1] = came()
	end end
	eq(SCENES[which][1] .. "、" .. m[2], same(t), m[3] .. "+0")
end end

-- ---------------------------------------------------------------------------
T.print("[2] アクションステップと、開始前のランダム待ち")
for which = 1, #SCENES do for _, m in ipairs(DASHES) do
	local t, r, rs = {}, {}, {}
	for shift = 0, 3 do
		play(which, { guard_action = 11, action_sequences = steps(m[4]), dummy_neutral = POSE[m[1]] }, shift)
		t[#t + 1] = came()
		play(which, { counter_attack_stick = m[1], random_start_wait = 9, dummy_neutral = POSE[m[1]] }, shift, DASH + 45)
		r[#r + 1] = came()
		play(which, { guard_action = 11, action_sequences = steps(m[4]), random_start_wait = 9, dummy_neutral = POSE[m[1]] },
		     shift, DASH + 45)
		rs[#rs + 1] = came()
	end
	eq(SCENES[which][1] .. "、アクションステップの" .. m[2], same(t), m[3] .. "+0")
	-- The Pose walks on through the wait, and the game may count its press as the first tap:
	-- the dash then comes out inside the wait.
	eq("  開始前のランダム待ち 9（入力指定 / アクションステップ）", within(r, m[3], 9) .. " / " .. within(rs, m[3], 9), "出る / 出る")
end end

-- ---------------------------------------------------------------------------
T.print("[3] ループの 2 周目から: 毎周出る")
for _, m in ipairs(DASHES) do
	for _, set in ipairs({ { counter_attack_stick = m[1], specified_loop = true },
	                       { guard_action = 11, action_sequences = steps(m[4]), action_steps_loop = true } }) do
		local t = {}
		for shift = 0, 3 do
			play(4, with(set, { dummy_neutral = POSE[m[1]] }), shift, 4 * (DASH + 14))
			t[#t + 1] = #dashes >= 3 and "3+" or tostring(#dashes)
		end
		eq((set.specified_loop and "入力指定のループ、" or "アクションステップのループ、") .. m[2], same(t), "3+")
	end
end

-- ---------------------------------------------------------------------------
T.print("[4] ダッシュが来ないとき、ガードしているときは、レバー方向はそのまま")
do
	-- The Ticks of the stun, from the contact on, with Forward down.
	local function forward_in_stun(set)
		play(4, set, 0)
		local n = 0
		for k = act - 20, act - 2 do if has(held[k] or 0, 2) then n = n + 1 end end
		-- The dash's own two taps are two Ticks each, at most.
		return n > 6 and "前あり" or "前なし"
	end
	eq("通常技の反撃", forward_in_stun({ guard_action = 6, counter_attack_stick = 1, counter_attack_button = 2, dummy_neutral = 6 }), "前あり")
	eq("前ダッシュの反撃", forward_in_stun({ counter_attack_stick = FWD, dummy_neutral = 6 }), "前なし")
	eq("後ろダッシュの反撃（前はそのまま）", forward_in_stun({ counter_attack_stick = BACK, dummy_neutral = 6 }), "前あり")
	-- Back may be what guards the next attack of a string.
	play(1, { counter_attack_stick = BACK, dummy_neutral = 5 }, 0)
	wb(P2 + 5, 2) ; wb(P2 + 0x54, 0xFF)
	eq("ガード中は後ろを残す", tostring(GA.pose_out()), "nil")
	wb(P2 + 0x54, 0x40)
	eq("食らった後は後ろを外す", GA.pose_out(), globals.dummy.p2_away_btn)
	wb(P2 + 5, 0)
end

math.random = real_random
if fails > 0 then T.print("NG " .. fails) ; os.exit(1) end
T.print("all ok")
