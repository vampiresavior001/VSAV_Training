-- AN INPUT AIMED AT A TOUCHDOWN THAT RUNS INTO A SPECIAL'S LANDING RECOVERY (scripts/
-- actionSequenceRunner.lua landing_recovery / landing_hold, guardCancel.lua's walker).
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_landing_recovery.lua
--
-- A special that comes down into a recovery of its own ($06 0x0E / 0x10 / 0x12 on the floor:
-- Felicia's Rolling Buckler 13 Ticks, Morrigan's Shadow Blade 3) takes no press before it ends.
-- A step on Auto (Landing), and every lap of a Specified Loop, was pressed on the touchdown and
-- lost; a lap of weak Rolling Buckler then read as Cat Spike. Measured in the game first
-- (VSAV_MEMORY_NOTES), 38 specials.
--
-- The whole tool (whole_tool.lua) with the game's side added: the command matchers, the two dash
-- recognisers, and a first special that goes into the air, lands and recovers for R Ticks.
--
--   [1] a command after it: taken on the first Tick the dummy can act, whatever the recovery and
--       whatever the command waits draw, and no other press
--   [2] a dash after it: the same
--   [3] no recovery (free on the landing): as before, on the touchdown
--   [4] the walk reads the dummy still in the air on the landing Tick (Hell Cat): nothing is
--       pressed there; behind a recovery the press comes once free, else on the next Tick
--   [5] the recovery's length can't be read (a jump in its animation): taken all the same
--   [6] the dummy is hit in the recovery, or while still held in the air: nothing goes in while it
--       is hit, and it answers again
--   [7] a hit stop in the air just before the touchdown (the special connects): taken all the same
--   [8] weak Rolling Buckler lap after lap (Specified Loop and an Action Steps loop): laps 2 to 4
--       are the same move on the first Tick the dummy can act (the case that was reported)
--   [9] a kick with the same motion waits in a block of its own, for a time of its own: taken
--       all the same, whichever of the two runs out first
--   [10] 22 (Big Towers) after it
--   [11] a held special that drops into a jump fall before it lands: pressed on the floor
--   [12] the reaction goes off while an input is held through the recovery: it is dropped, and
--       nothing comes out once the reaction is back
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
-- The game's side.
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08,
	["P2 Weak Punch"] = 0x0100, ["P2 Medium Punch"] = 0x0200, ["P2 Strong Punch"] = 0x0400,
	["P2 Weak Kick"] = 0x1000, ["P2 Medium Kick"] = 0x2000, ["P2 Strong Kick"] = 0x4000 }
local now, pad, was, scene, cmd = 0, {}, 0, function() end, {}
T.on_joypad = function(t) pad = t end
T.script = function(n)
	now = n
	scene(n)
	local word = 0
	for k, b in pairs(BITS) do if pad[k] then word = word + b end end
	ww(0xFF8B94, word)
end
local function has(v, b) return floor(v / b) % 2 == 1 end
local function free() return rb(P2 + 5) == 0 and rb(P2 + 6) == 0 end
-- The stun's last Tick (02 04 00): a reversal pressed on it is taken.
local function last_stun() return rb(P2 + 5) == 2 and rb(P2 + 6) == 4 end

-- A command block, as in test_command_first_held: +0 what it waits for, +1 twice the directions
-- taken, +4 the Ticks left (ROM 0x02A55A draws 14..19). A button with a full command: a special,
-- if the dummy can act (`cmd.took`); otherwise the press is lost.
local function has_taps(n, edge, new)          -- 22: +0 stays 2, +1 twice the Downs pressed (each
	local b = P2 + 0x300                       -- a new press), the button after the second
	local st = rb(b)
	if st ~= 0 then
		wb(b + 4, rb(b + 4) - 1)
		if rb(b + 4) == 0 then wb(b, 0) ; wb(b + 1, 0) ; return end
	end
	local count = st ~= 0 and rb(b + 1) / 2 or 0
	if count < 2 and has(edge, 4) then count = count + 1 ; wb(b, 2) ; wb(b + 1, 2 * count) ; wb(b + 4, cmd.draw) end
	if count == 2 and new % 8 ~= 0 then
		wb(b, 0) ; wb(b + 1, 0)
		if free() or last_stun() then cmd.took[#cmd.took + 1] = { at = n, what = "taps" } end
	end
end
local function matcher(n, b, steps, lev, new, name, draw, kick)
	draw = draw or cmd.draw
	local st, at = rb(b), rb(b + 1) / 2
	if st ~= 0 then wb(b + 4, rb(b + 4) - 1) end
	if st ~= 0 and rb(b + 4) == 0 then return wb(b, 0) end
	if st == 0 then at = 0 end
	if st ~= 4 and lev == steps[at + 1] then
		st = (at + 1 == #steps) and 4 or 2
		wb(b, st) ; wb(b + 1, 2 * (at + 1)) ; wb(b + 4, st == 4 and draw - 1 or draw)
	end
	if st == 4 and (kick and floor(new / 16) % 8 ~= 0 or not kick and new % 8 ~= 0) then
		wb(b, 0)
		if free() or last_stun() then cmd.took[#cmd.took + 1] = { at = n, what = name } end
	end
end
local DASH = 24                                  -- Ticks a dash lasts here
local function dash(n, word, edge, lev)
	local r, st = 0xFF89F0, rb(0xFF89F0)
	local left = rb(r + 4) - 1
	local press = has(edge, 2)                              -- P2 faces left: Left is forward
	if st == 0 then
		if press then wb(r, 2) ; wb(r + 4, 12) end
	elseif left <= 0 then wb(r, 0)
	else
		wb(r + 4, left)
		if st == 2 then
			if lev % 16 == 0 then wb(r, 4) ; wb(r + 4, 12) elseif not has(lev, 2) then wb(r, 0) end
		elseif press then
			wb(r, 0)
			if free() then cmd.took[#cmd.took + 1] = { at = n, what = "dash" } ; wb(P2 + 6, 0x14) ; cmd.over = n + DASH end
		elseif edge % 16 ~= 0 then wb(r, 0) end
	end
end
local pending_landing                          -- a touchdown the walk reads the Tick after ([4])
T.late = function(n)
	local word, edge = rb(0xFF8B94) * 0x100 + rb(0xFF8B95), 0
	for i = 0, 15 do if has(word, 2 ^ i) and not has(was, 2 ^ i) then edge = edge + 2 ^ i end end
	ww(P2 + 0x122, word) ; ww(P2 + 0x126, edge) ; ww(P2 + 0x12A, word)
	was = word
	if pending_landing then pending_landing() ; pending_landing = nil end
	local x = (has(word, 2) and 1 or 0) - (has(word, 1) and 1 or 0)
	local lev = 5 + x + 3 * ((has(word, 8) and 1 or 0) - (has(word, 4) and 1 or 0))
	local new = floor(edge / 0x100)
	if new % 8 ~= 0 then cmd.presses[#cmd.presses + 1] = { at = n, free = free(), stun = rb(P2 + 5) ~= 0 and not last_stun() } end
	-- One move a press: where it completes both, the game's 623 comes before the 236.
	matcher(n, P2 + 0x330, cmd.other, lev, new, "other")
	local k = #cmd.took
	matcher(n, P2 + 0x318, cmd.first, lev, new, "first")
	if #cmd.took > k and k > 0 and cmd.took[k].at == n then table.remove(cmd.took) end
	-- The kick with the same motion: a block of its own, with waits of its own.
	if cmd.twin then matcher(n, P2 + 0x348, cmd.first, lev, new, "kick", cmd.twin, true) end
	if cmd.taps then has_taps(n, edge, new) end
	dash(n, word, edge, word % 16)
	if cmd.over == n then cmd.over = nil ; if rb(P2 + 5) == 0 then wb(P2 + 6, 0) end end
end

-- THE FIRST SPECIAL, from the Tick it was taken: j Ticks on, A in the air (P2 falls 1 a Tick,
-- which the landing prediction reads), then R Ticks of recovery on the floor, $06 still 0x0E,
-- its one animation's Ticks left in $20 (anim_ticks_left); free after that, or on the landing
-- where R is 0. late: the walk reads it in the air on the landing Tick too. unknown: the
-- recovery's animation has a jump in it, and its length can't be read.
local REC, REC_JUMP = 0x100000 + 0x400, 0x100000 + 0x440
T.ROM[REC + 0x01] = 0x40                                     -- the last cel of its animation
T.ROM[REC_JUMP + 0x01] = 0x80
local function special(j, A, R, late, unknown, known_last, fall)
	if j < 1 then return end
	local left = A - j
	local function land()
		wd(P2 + 0x14, 0x27 * 0x10000) ; ww(P2 + 0x14, 0x28) ; wb(P2 + 0x38, 0)
		if R > 0 then wd(P2 + 4, 0x02000E0A) ; wd(P2 + 0x1C, unknown and REC_JUMP or REC) ; wb(P2 + 0x20, R)
		else wd(P2 + 4, 0x02000000) end
	end
	if left >= 0 then
		if j == 1 then wd(P2 + 4, 0x02000E02) end
		ww(P2 + 0x3A, 0x28) ; wd(P2 + 0x14, (0x28 + math.max(left, 1) - 1) * 0x10000)
		wd(P2 + 0x44, 0xFFFF0000) ; wd(P2 + 0x4C, 0) ; wb(P2 + 0x38, 1)
		if left == 0 then
			if late then pending_landing = land else land() end
		elseif fall ~= nil and left <= fall then wd(P2 + 4, 0x02000602) end   -- (out of the move)
	elseif R > 0 and rb(P2 + 5) == 0 then
		-- (known_last: the length is unreadable until the last Ticks, as with a chain that ends
		-- in a plain animation.)
		if known_last ~= nil and -left == R - known_last then wd(P2 + 0x1C, REC) end
		if -left < R then wb(P2 + 0x20, R + left)
		elseif -left == R then wd(P2 + 4, 0x02000000) end
	end
end

T.match(0x01, 0x07)
cmd = { first = { 2, 3, 6 }, other = { 6, 2, 3 }, draw = 14, took = {}, presses = {} }
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

-- P1 hits the dummy (from Tick `at`), which answers with the steps: Rolling Buckler, then `second`
-- on Auto (Landing). again: a second hit that many Ticks after the Buckler was taken.
local function play(second, R, draw, shift, how)
	how = how or {}
	local A, again = 30, how.again
	-- A hit stop of `how.freeze` Ticks that starts `how.before` Ticks before the touchdown: the
	-- move stays where it is in the air, $5C counts down, the command counters run on.
	local frz, frz_from = how.freeze or 0, A - (how.before or 2)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	GA.csp_due, GA.air_run, GA.air_take = nil, false, false
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = 1, 5, 5
	training_settings.guard_action, training_settings.dummy_neutral = 11, 1
	local who = how.who or 0x07
	training_settings.action_sequences = { reversal = { [tostring(who)] = { version = 1, steps = {
		{ action = how.opener or "sp.Rolling Buckler", button = "LP", wait = -1 }, second } } } }
	T.match(0x01, who)
	now, pad, was, pending_landing = 0, {}, 0, nil
	cmd = { first = { 2, 3, 6 }, other = { 6, 2, 3 }, draw = draw, twin = how.twin, taps = how.taps,
		took = {}, presses = {} }
	for b = P2 + 0x300, P2 + 0x358, 8 do wb(b, 0) ; wb(b + 1, 0) ; wb(b + 4, 0) end
	wb(0xFF89F0, 0) ; wb(0xFF89F4, 0)
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0) ; ww(P2 + 0x12A, 0)
	local at = 20 + shift
	local from = nil
	scene = function(n)
		if from == nil and cmd.took[1] ~= nil then from = cmd.took[1].at end
		if how.off ~= nil and from ~= nil then
			training_settings.guard_action = (n >= from + how.off[1] and n < from + how.off[2]) and 1 or 11
		end
		local hit_at = again and from and from + again
		-- ($07 4 on the 28th Tick: the hit's script is at its end.)
		local function struck(k)
			T.hit(P1, P2, k, false)
			if k == 0 then wb(P2 + 0x38, 0) ; wb(P2 + 0x5C, 0) end   -- (a hit taken in the air too)
			if k == 28 then wb(P2 + 7, 4) end
		end
		if hit_at ~= nil and n >= hit_at then struck(n - hit_at)
		elseif n >= at and n < at + 45 then struck(n - at) end
		if from ~= nil and (hit_at == nil or n < hit_at) then
			local j = n - from
			wb(P2 + 0x5C, (j > frz_from and j <= frz_from + frz) and frz_from + frz - j + 1 or 0)
			if frz == 0 or j <= frz_from then special(j, A, R, how.late, how.unknown, how.known_last, how.fall)
			elseif j > frz_from + frz then special(j - frz, A, R, how.late, how.unknown, how.known_last, how.fall) end
		end
	end
	local stop = at + 45 + A + R + 60 + frz + (again and 90 or 0)
	while now < stop do T.step() end
	return from, from and from + A + frz, from and from + A + R + frz
end

local BUCKLER = { action = "sp.Rolling Buckler", button = "LP", wait = -1, timing = "landing" }
local CAT = { action = "sp.Cat Spike", button = "LP", wait = -1, timing = "landing" }
local DASH_STEP = { action = "dash.f", wait = -1, timing = "landing" }
local DRAWS = { 14, 16, 19 }

-- What the second step was taken as, and how many Ticks after free; the presses lost on the way
-- (the one on the landing Tick is not counted where the walk could not know).
local function run(second, R, draw, shift, how)
	local from, land, freeat = play(second, R, draw, shift, how)
	if from == nil then return "no first" end
	local taken = cmd.took[2]
	local lost = 0
	for _, p in ipairs(cmd.presses) do
		if p.at > from and not p.free and not (how and how.late and p.at == land) then lost = lost + 1 end
	end
	if taken == nil then return "none", lost end
	return taken.what .. "+" .. (taken.at - freeat), lost
end
local function tally(second, ok, R_list, how, draws)
	local got, bad, lost_total, n = 0, {}, 0, 0
	for _, R in ipairs(R_list) do for _, draw in ipairs(draws or DRAWS) do for shift = 0, 3 do
		n = n + 1
		local res, lost = run(second, R, draw, shift, how)
		lost_total = lost_total + (lost or 0)
		if ok(res) then got = got + 1 else bad[#bad + 1] = "R" .. R .. " d" .. draw .. " s" .. shift .. " " .. res end
	end end end
	return (got == n and "すべて" or got .. "/" .. n .. "（" .. table.concat(bad, ", ", 1, math.min(#bad, 4)) .. "）")
		.. "、無駄な押し " .. lost_total
end
local function is(want) return function(res) return res == want end end
local GOOD = "すべて、無駄な押し 0"

local RECOVERIES = { 1, 3, 7, 13, 17, 26, 56 }

T.print("[1] 着地の硬直の後のコマンド: 動ける最初の Tick に成立し、無駄な押しがない")
eq("同じ弱ローリングバックラー (236)", tally(BUCKLER, is("first+0"), RECOVERIES), GOOD)
eq("キャットスパイク (623)", tally(CAT, is("other+0"), RECOVERIES), GOOD)

T.print("[2] 着地の硬直の後の前ダッシュ: 動ける最初の Tick に出る")
eq("前ダッシュ", tally(DASH_STEP, is("dash+0"), RECOVERIES), GOOD)

T.print("[3] 着地の硬直がない技の後は、これまでどおり着地の Tick")
eq("同じ弱ローリングバックラー", tally(BUCKLER, is("first+0"), { 0 }), GOOD)
eq("キャットスパイク", tally(CAT, is("other+0"), { 0 }), GOOD)
eq("前ダッシュ", tally(DASH_STEP, is("dash+0"), { 0 }), GOOD)

T.print("[4] 接地の Tick に歩進がまだ空中と読むとき (Hell Cat)")
local LATE = { late = true }
eq("硬直あり、同じ弱ローリングバックラー", tally(BUCKLER, is("first+0"), RECOVERIES, LATE), GOOD)
eq("硬直あり、キャットスパイク", tally(CAT, is("other+0"), RECOVERIES, LATE), GOOD)
eq("硬直あり、前ダッシュ", tally(DASH_STEP, is("dash+0"), RECOVERIES, LATE), GOOD)
-- Without one, the press comes a Tick behind the touchdown: whether it has a recovery behind it
-- can't be told while the walk still reads the air.
eq("硬直なし、同じ弱ローリングバックラー: 着地の次の Tick", tally(BUCKLER, is("first+1"), { 0 }, LATE), GOOD)
eq("硬直なし、キャットスパイク: 着地の次の Tick", tally(CAT, is("other+1"), { 0 }, LATE), GOOD)
eq("硬直なし、前ダッシュ: 着地の次の Tick", tally(DASH_STEP, is("dash+1"), { 0 }, LATE), GOOD)

T.print("[5] 硬直の長さが読めない技 (動きに飛び先がある): 動けるようになってから 8 Tick 以内に出る")
local UNKNOWN = { unknown = true }
local worst = 0
local function soon(name)
	return function(res)
		local what, d = res:match("^(%a+)%+(%d+)$")
		if what ~= name then return false end
		worst = math.max(worst, tonumber(d))
		return tonumber(d) <= 8
	end
end
eq("同じ弱ローリングバックラー", tally(BUCKLER, soon("first"), { 3, 7, 13, 17, 26, 56 }, UNKNOWN), GOOD)
eq("キャットスパイク", tally(CAT, soon("other"), { 3, 7, 13, 17, 26, 56 }, UNKNOWN), GOOD)
eq("前ダッシュ", tally(DASH_STEP, soon("dash"), { 3, 7, 13, 17, 26, 56 }, UNKNOWN), GOOD)
T.print("  (遅れは最大 " .. worst .. " Tick)")
-- Unreadable at first, readable at the end: what ran out again after the earlier entries is
-- entered again, and taken on the first free Tick.
for _, last in ipairs({ 9, 16 }) do
	local KNOWN = { unknown = true, known_last = last }
	eq("終わりの " .. last .. " Tick は読める、同じ弱ローリングバックラー", tally(BUCKLER, is("first+0"), { 26, 40, 56 }, KNOWN), GOOD)
	eq("終わりの " .. last .. " Tick は読める、キャットスパイク", tally(CAT, is("other+0"), { 26, 40, 56 }, KNOWN), GOOD)
	eq("終わりの " .. last .. " Tick は読める、前ダッシュ", tally(DASH_STEP, is("dash+0"), { 26, 40, 56 }, KNOWN), GOOD)
end

T.print("[6] 硬直の間に殴られたら、ダメージ中は何も入れず、次の反撃はまた出る")
do
	local in_stun, answered, n = 0, 0, 0
	for _, R in ipairs({ 26, 56 }) do for _, k in ipairs({ 1, 5, 9 }) do for shift = 0, 3 do
		n = n + 1
		local from = play(BUCKLER, R, 16, shift, { again = 30 + k })
		for _, p in ipairs(cmd.presses) do if p.stun then in_stun = in_stun + 1 end end
		if from ~= nil and cmd.took[2] ~= nil and cmd.took[2].what == "first" then answered = answered + 1 end
	end end end
	eq("ダメージ中の押し", in_stun, 0)
	eq("次の反撃の回数 / 回数", answered .. "/" .. n, n .. "/" .. n)
	-- Hit while it still waits in the air (the hit stop holds it there).
	in_stun, answered, n = 0, 0, 0
	for _, R in ipairs({ 0, 13 }) do for _, k in ipairs({ 1, 5 }) do for shift = 0, 3 do
		n = n + 1
		local from = play(BUCKLER, R, 16, shift, { freeze = 11, before = 2, again = 30 + k })
		for _, p in ipairs(cmd.presses) do if p.stun then in_stun = in_stun + 1 end end
		if from ~= nil and cmd.took[2] ~= nil and cmd.took[2].what == "first" then answered = answered + 1 end
	end end end
	eq("空中で待っている間に殴られたとき: ダメージ中の押し", in_stun, 0)
	eq("同: 次の反撃の回数 / 回数", answered .. "/" .. n, n .. "/" .. n)
end

T.print("[7] 接地の直前にヒットストップ (空中の技が相手に当たったとき): 動けるようになってから 8 Tick 以内に出る")
local worst7 = 0
local function late_by(name)
	return function(res)
		local what, d = res:match("^(%a+)%+(%d+)$")
		if what ~= name then return false end
		worst7 = math.max(worst7, tonumber(d))
		return tonumber(d) <= 8
	end
end
for _, before in ipairs({ 1, 2, 3, 5 }) do
	local FRZ = { freeze = 11, before = before }
	eq("硬直 13、同じ弱ローリングバックラー (接地の " .. before .. " Tick 前)", tally(BUCKLER, late_by("first"), { 13 }, FRZ), GOOD)
	eq("硬直 13、キャットスパイク (同)", tally(CAT, late_by("other"), { 13 }, FRZ), GOOD)
	eq("硬直 13、前ダッシュ (同)", tally(DASH_STEP, late_by("dash"), { 13 }, FRZ), GOOD)
	eq("硬直なし、同じ弱ローリングバックラー (同)", tally(BUCKLER, late_by("first"), { 0 }, FRZ), GOOD)
	eq("硬直なし、キャットスパイク (同)", tally(CAT, late_by("other"), { 0 }, FRZ), GOOD)
	eq("硬直なし、前ダッシュ (同)", tally(DASH_STEP, late_by("dash"), { 0 }, FRZ), GOOD)
end
T.print("  (遅れは最大 " .. worst7 .. " Tick)")

-- THE REPORTED CASE: weak Rolling Buckler lap after lap. Lap two on must be the Buckler again,
-- on the first Tick the dummy can act, with no press lost on the way.
local function laps(set, R, draw, shift, want)
	local A = 30
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	GA.csp_due, GA.air_run, GA.air_take = nil, false, false
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = 1, 5, 5
	training_settings.dummy_neutral = 1
	for k, v in pairs(set) do training_settings[k] = v end
	T.match(0x01, 0x07)
	now, pad, was, pending_landing = 0, {}, 0, nil
	cmd = { first = { 2, 3, 6 }, other = { 6, 2, 3 }, draw = draw, took = {}, presses = {} }
	for b = P2 + 0x300, P2 + 0x358, 8 do wb(b, 0) ; wb(b + 1, 0) ; wb(b + 4, 0) end
	wb(0xFF89F0, 0) ; wb(0xFF89F4, 0)
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0) ; ww(P2 + 0x12A, 0)
	local at, from = 20 + shift, nil
	scene = function(n)
		local took = cmd.took[#cmd.took]
		if took ~= nil then from = took.at end
		if from == nil then
			if n >= at and n < at + 45 then T.hit(P1, P2, n - at, false) ; if n - at == 28 then wb(P2 + 7, 4) end end
		else special(n - from, A, R) end
	end
	while now < at + 45 + 4 * (A + R + 30) and #cmd.took < 4 do T.step() end
	local good, seen, lost = 0, {}, 0
	for i = 2, #cmd.took do
		local late = cmd.took[i].at - (cmd.took[i - 1].at + A + R)
		seen[#seen + 1] = cmd.took[i].what .. "+" .. late
		if (want == "either" or cmd.took[i].what == want) and late == 0 then good = good + 1 end
	end
	for _, p in ipairs(cmd.presses) do if cmd.took[1] and p.at > cmd.took[1].at and not p.free then lost = lost + 1 end end
	return good, lost, table.concat(seen, " ")
end
local function lap_tally(set, R_list, want)
	local got, n, lost_total, bad = 0, 0, 0, {}
	for _, R in ipairs(R_list) do for _, draw in ipairs(DRAWS) do for shift = 0, 3 do
		n = n + 1
		local good, lost, seen = laps(set, R, draw, shift, want or "first")
		lost_total = lost_total + lost
		if good == 3 then got = got + 1 else bad[#bad + 1] = "R" .. R .. " d" .. draw .. " s" .. shift .. " " .. seen end
	end end end
	return (got == n and "すべて" or got .. "/" .. n .. "（" .. table.concat(bad, ", ", 1, math.min(#bad, 3)) .. "）")
		.. "、無駄な押し " .. lost_total
end
local SPECIFIED = { guard_action = 6, counter_attack_stick = 7, counter_attack_button = 2, specified_loop = true }
local STEPS_LOOP = { guard_action = 11, action_steps_loop = true, action_steps_loop_wait = -2,
	action_sequences = { reversal = { ["7"] = { version = 1, steps = { { action = "sp.Rolling Buckler", button = "LP", wait = -1 } } } } } }
local function merged(a, b) local t = {} for k, v in pairs(a) do t[k] = v end for k, v in pairs(b or {}) do t[k] = v end return t end

T.print("[8] 弱ローリングバックラーを周回: 2〜4周目も同じ技が、動ける最初の Tick に出る")
for _, v in ipairs({ { "入力指定のループ", SPECIFIED }, { "アクションステップのループ (Auto (Landing))", STEPS_LOOP } }) do
	eq(v[1] .. "、硬直あり", lap_tally(v[2], { 1, 7, 13, 26 }), GOOD)
	eq(v[1] .. "、硬直なし", lap_tally(v[2], { 0 }), GOOD)
	eq(v[1] .. "、レバー方向が斜め下前", lap_tally(merged(v[2], { dummy_neutral = 4 }), { 13 }), GOOD)
	-- (Forward held makes the first lap a 623, as for a player, and a later one while that is still
	-- counted at the press - the game draws how long. Either way a special, on the first Tick.)
	eq(v[1] .. "、レバー方向が前: 623 が残っていれば 623、切れていれば 236", lap_tally(merged(v[2], { dummy_neutral = 6 }), { 13 }, "either"), GOOD)
end

T.print("[9] 同じ入力のキックがある (待ちは別々に抽選、どちらが当たるかは分からない): 出る (遅れは 8 Tick 以内)")
local worst9 = 0
local function late_within(name)
	return function(res)
		local what, d = res:match("^(%a+)%+(%d+)$")
		if what ~= name then return false end
		worst9 = math.max(worst9, tonumber(d))
		return tonumber(d) <= 8
	end
end
for _, p in ipairs({ { 14, 19 }, { 19, 14 }, { 16, 18 } }) do
	local TWIN = { twin = p[2] }
	local name = "パンチの待ち " .. p[1] .. "、キックの待ち " .. p[2]
	eq(name .. "、硬直 19〜26", tally(BUCKLER, late_within("first"), { 19, 20, 21, 22, 23, 24, 25, 26 }, TWIN, { p[1] }), GOOD)
	for _, before in ipairs({ 1, 3, 5 }) do
		eq(name .. "、接地の " .. before .. " Tick 前からヒットストップ",
			tally(BUCKLER, late_within("first"), { 13 }, { twin = p[2], freeze = 11, before = before }, { p[1] }), GOOD)
	end
end

T.print("  (遅れは最大 " .. worst9 .. " Tick)")

T.print("[10] 22 (ビッグタワーズ、サスカッチ) を着地に合わせる: 硬直の後も成立する")
local TOWERS = { action = "sp.Big Towers", button = "LP", wait = -1, timing = "landing" }
local SQ = { who = 0x0A, opener = "sp.Big Blow", taps = true }
-- (Where the wait of the two Downs ends before the dummy is free, it is waited out and entered
-- again: the move comes, later.)
local worst10 = 0
local function taps_within(limit)
	return function(res)
		local d = res:match("^taps%+(%d+)$")
		if d == nil then return false end
		worst10 = math.max(worst10, tonumber(d))
		return tonumber(d) <= limit
	end
end
eq("硬直 1〜7", tally(TOWERS, is("taps+0"), { 1, 3, 7 }, SQ), GOOD)
eq("硬直 13〜56", tally(TOWERS, taps_within(12), { 13, 17, 26, 56 }, SQ), GOOD)
eq("硬直なし", tally(TOWERS, is("taps+0"), { 0 }, SQ), GOOD)
for _, before in ipairs({ 1, 3, 5 }) do
	local how = merged(SQ, { freeze = 11, before = before })
	eq("接地の " .. before .. " Tick 前からヒットストップ", tally(TOWERS, taps_within(12), { 0, 13, 26 }, how), GOOD)
end
T.print("  (遅れは最大 " .. worst10 .. " Tick)")

T.print("[11] 空中で待っている技が、着地の前にジャンプの落下になる: 地上で押す")
for _, before in ipairs({ 3, 4, 5 }) do
	eq("接地の " .. before .. " Tick 前からヒットストップ", tally(BUCKLER, is("first+0"), { 0 }, { freeze = 11, before = before, fall = 2 }), GOOD)
end

T.print("[12] 硬直で待つ間に反撃がオフになる: 待たせた入力は捨て、戻しても出さない")
for _, R in ipairs({ 13, 40 }) do
	for _, unknown in ipairs({ false, true }) do
		local how = { off = { 35, 30 + R + 20 }, unknown = unknown }
		local from = play(BUCKLER, R, 16, 0, how)
		local after = 0
		for _, p in ipairs(cmd.presses) do if from ~= nil and p.at >= from + how.off[1] then after = after + 1 end end
		eq("硬直 " .. R .. (unknown and "、長さが読めない" or "") .. ": 出た技と、オフ以降の押し",
			from ~= nil and (tostring(cmd.took[2] and cmd.took[2].what) .. " " .. after), "nil 0")
	end
end

T.print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
