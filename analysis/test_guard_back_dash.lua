-- THE GUARD'S BACK IS NO BACK DASH, AND THE POSE'S BACK IS NOT THE GUARD'S
-- (scripts/autoguard.lua, controller.lua, guardCancel.lua GA.ag_reaim), v11.7.45.
--
-- The user, 2026-12-30: two light attacks whiffed in front of an All Guard dummy
-- and it dashed back; with Pose on up-back the dummy walked back instead of
-- jumping, under every guard but Auto Guard.
--
-- The whole tool (whole_tool.lua) with two things of the game's added: the pad
-- goes into P2's input word, and the back dash recogniser (ROM 0x02A4C8, stage
-- and timer at P2+$1F8 / $1FC) runs on what the Tick hook leaves there. The
-- same scenes in the game, 15 dummies: 109 dashes in 540 pairs of whiffs before
-- the change, none in 540 after it.
--
--   [1] two whiffed attacks in a row, 0 to 8 Ticks apart, under every guard that
--       holds the lever: Back is held for both, and no dash comes of it
--   [2] Pose = up-back: up-back on every Tick with nothing to guard, and the
--       guard's own Back when there is
--   [3] a told dash (Action Steps, Back Dash after a guard) still comes out once,
--       and a told walk back does not become a dash
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_guard_back_dash.lua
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

local P1, P2, rb, wb, ww = T.P1, T.P2, T.rb, T.wb, T.ww
local STAGE, TIMER = 0xFF89F8, 0xFF89FC
local CEL1 = 0x100000 + 0x100                    -- P1's cel in whole_tool's match
local runner = package.loaded["./scripts/actionSequenceRunner"]

-- ---------------------------------------------------------------------------
-- The game's side: the pad into P2's word, the recogniser on the way out.
local now, pad, prev_pad, moves = 0, {}, {}, nil
local lag, first = false, false                  -- lag: a frame's first Tick reads the pad of the frame before
T.on_joypad = function(t) pad = t end
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08 }
T.script = function(n)
	now = n
	if moves ~= nil then moves(n) end
	local lev = 0
	for k, b in pairs(BITS) do if ((lag and first) and prev_pad or pad)[k] then lev = lev + b end end
	first = false
	ww(0xFF8B94, lev)
end
local was, dashes, levers = 0, 0, {}
local told = false                               -- queue the three entries before the next frame
T.late = function(n)
	local raw = rb(0xFF8B95) % 16
	local lev = raw - raw % 4 + (rb(P2 + 0x0B) == 0 and raw % 4 or (raw % 2) * 2 + math.floor(raw / 2) % 2)
	local edge = 0
	for _, b in ipairs({ 1, 2, 4, 8 }) do
		if math.floor(lev / b) % 2 == 1 and math.floor(was / b) % 2 == 0 then edge = edge + b end
	end
	local st, left = rb(STAGE), rb(TIMER)
	if st == 0 then
		if edge % 2 == 1 then wb(STAGE, 2) ; wb(TIMER, 12) end
	else
		left = left - 1
		wb(TIMER, left)
		if left <= 0 then wb(STAGE, 0)
		elseif st == 2 then
			if lev == 0 then wb(STAGE, 4) ; wb(TIMER, 12)
			elseif lev % 2 == 0 then wb(STAGE, 0) end
		elseif edge % 2 == 1 then dashes = dashes + 1 ; wb(STAGE, 0)
		elseif edge ~= 0 then wb(STAGE, 0) end
	end
	was = lev
	levers[n] = lev
end

T.match(0x01, 0x05)
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

local function whiff(n, from, len)
	if n == from then wb(P1 + 6, 0x0A) ; wb(P1 + 7, 2) ; wb(P1 + 0x105, 1) ; T.ROM[CEL1 + 0x17] = 0
	elseif n == from + len then wb(P1 + 6, 0) ; wb(P1 + 7, 0) ; wb(P1 + 0x105, 0) ; T.ROM[CEL1 + 0x17] = 0xFF end
end
-- shift: which Tick of turbo 3's four a scene begins on.
local function play(set, script, ticks)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = 4, 5, 5
	training_settings.guard_action, training_settings.dummy_neutral = 1, 1
	for k, v in pairs(set) do training_settings[k] = v end
	moves, now, pad, prev_pad = script, 0, {}, {}
	T.match(0x01, 0x05)
	wb(STAGE, 0) ; wb(TIMER, 0)
	was, dashes, levers = 0, 0, {}
	told = false
	while now < ticks do
		prev_pad, first = pad, true
		if told then
			told = false
			queue_input_sequence(player_objects[2], { { "back" }, {}, { "back" } })
		end
		T.step()
	end
	return dashes
end
local function held(from, to)                    -- the Ticks with Back in the lever
	local c = 0
	for n = from, to do if (levers[n] or 0) % 2 == 1 then c = c + 1 end end
	return c
end

-- ---------------------------------------------------------------------------
T.print("[1] 目の前で 2 回空振りしても、バックダッシュにならない")
-- A light attack's: held longer than 12 Ticks, the first Back is no tap any more.
local LEN = 8
for _, g in ipairs({ { 2, "Stand Block" }, { 4, "All Guard" }, { 5, "Push Block" }, { 9, "First Guard Only" } }) do
	local n, both, all = 0, 0, 0
	for _, l in ipairs({ false, true }) do
		lag = l
		for gap = 0, 8, 4 do for shift = 0, 3 do
			local a, b = 20 + shift, 20 + shift + LEN + gap
			n = n + play({ guard = g[1] }, function(k) whiff(k, a, LEN) ; whiff(k, b, LEN) end, 70)
			all = all + 1
			if held(a, a + LEN) >= 5 and held(b, b + LEN) >= 5 then both = both + 1 end
		end end
	end
	eq(g[2] .. ": 2 回とも後ろを入れた組", both, all)
	eq("  バックダッシュの回数", n, 0)
end

-- ---------------------------------------------------------------------------
T.print("[2] Pose = 斜め後ろ上: ガードするものが無い間は、斜め後ろ上のまま")
for _, g in ipairs({ { 2, "Stand Block" }, { 4, "All Guard" }, { 5, "Push Block" }, { 8, "After Hit Guard" }, { 9, "First Guard Only" }, { 3, "Auto Guard" } }) do
	lag = false
	play({ guard = g[1], dummy_neutral = 7 }, function(k) whiff(k, 60, 14) end, 100)
	local c = 0
	for n = 10, 55 do if levers[n] == 0x09 then c = c + 1 end end
	eq(g[2] .. ": 斜め後ろ上だった Tick (46 のうち)", c, 46)
	if g[1] ~= 3 and g[1] ~= 8 then eq("  攻撃が来たら後ろを入れる", held(62, 72), 11) end
end

-- ---------------------------------------------------------------------------
T.print("[3] 指示した入力は、これまでどおり数える")
do
	local function steps(...)
		local list = {}
		for i, id in ipairs({ ... }) do list[i] = { action = id, wait = (i - 1) * 4 } end
		return { guard_action = 11, action_sequences = { reversal = { ["5"] = { version = 1, steps = list } } } }
	end
	local once, sure, later, bad, all = 0, 0, 0, 0, 0
	local pads, done = 0, 0
	for _, l in ipairs({ false, true }) do
		lag = l
		for shift = 0, 3 do
			local at = 30 + shift
			local function guarded(k) if k >= at - 5 and k < at + 40 then T.hit(P1, P2, k - at + 5, true) end end
			if play(steps("dash.b"), guarded, 100) == 1 then once = once + 1 end
			-- The attacker already in the next attack, so the guard holds Back as well.
			for from = 14, 32, 6 do
				local function next_attack(k) guarded(k) if k >= at + 20 or k >= at + from then whiff(k, at + from, 14) end end
				all = all + 1
				if play(steps("dash.b"), next_attack, 100) == 1 then sure = sure + 1 end
				-- As a later step it is put in Tick by Tick over a pad that holds the guard's Back.
				if play(steps("walk.f", "dash.b"), next_attack, 100) == 1 then later = later + 1 end
				bad = bad + play(steps("walk.b"), next_attack, 100)
			end
			-- A sequence that goes out on the pad, one entry a frame (controller.lua).
			for from = 0, 8, 4 do
				local sent = false
				local d = play({}, function(k)
					whiff(k, 30 + from, 14)
					if k >= 30 + shift and not sent then sent = true ; told = true end
				end, 70)
				pads = pads + 1
				if d == 1 then done = done + 1 end
			end
		end
	end
	eq("ガードの後の Back Dash: 1 回だけ成立した組", once, 8)
	eq("  次の攻撃が来ている組 (" .. all .. ")", sure, all)
	eq("  2 つ目のステップで、ガードも後ろを入れている組 (" .. all .. ")", later, all)
	eq("フレームごとに入れる後ろ・離す・後ろ: 1 回だけ成立した組", done, pads)
	eq("後ろ歩きの指示がダッシュになった回数 (" .. all .. " 組)", bad, 0)
end

T.print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
