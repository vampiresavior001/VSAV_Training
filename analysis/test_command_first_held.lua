-- A COMMAND THE GAME HAS COUNTED THE BEGINNING OF ALREADY (scripts/guardCancel.lua GA.walk_from,
-- GA.walk, GA.forward_first, scripts/actionSequenceRunner.lua note_commands, counted, loses,
-- lets_go), v11.7.46.
--
-- The Pose holds its first direction, or the guard did. The game waits for the next one then, 14
-- to 19 Ticks at a time (drawn, ROM 0x02A55A). On the Tick a wait runs out nothing is read, on the
-- one after it the first direction is wanted again: a direction first read on either of them is
-- lost, and the command with it. Counted in the game before it was written here (VSAV_MEMORY_NOTES,
-- section 9).
--
-- The whole tool (whole_tool.lua), with the pad into P2's input word and the game's command
-- matchers. Whatever is left of the waits when the tool enters the command:
--
--   [1] the Pose on the first direction: the command is taken on the Tick before the dummy can act,
--       after a guard, after a hit, on a wake-up, and each direction goes in once - with the first
--       two twice, 623 would hold 263 and 22 as well
--   [2] Counter Attack, Action Steps, Random Start Wait
--   [3] nothing counted, no Pose or one that is not on it: the input there was before
--   [4] 46 after a guard, where the game counts from the Tick the guard lets go of Back
--   [5] the button goes in once
--   [6] 22, whose Down has to be pressed, with the Pose on it
--   [7] a string: nothing of the command goes in while the next hit is guarded
--   [8] six commands that begin with the direction held, and a wait of one or the other ending on
--       every Tick: the second one goes in all the same, on the last Tick it can. And the waits as they come
--   [9] a later step and a Loop lap: the command is taken whenever the waits run out
--   [10] a lap of a Specified Loop, aimed at a landing or handed over on the ground: the same
--   [11] a later step aimed at a landing, with its Tick of nothing in front: the same
--   [12] a long reaction ($142 = 0x0A), where a new lever press shortens it
--   [13] [14] a Forward the 623 still counts (a second guard, a lap): the 236 comes out, not the 623
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_command_first_held.lua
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
-- The guard's script, one byte a Tick up to a negative one (ROM 0x0285DE), by $59.
local LENGTH = { [0] = 11, 16, 20 }
for s, n in pairs(LENGTH) do
	local at = 0x100 + s * 0x40
	T.ROM[0x0285DE + s * 2], T.ROM[0x0285DF + s * 2] = floor(at / 0x100), at % 0x100
	for i = 0, n - 1 do T.ROM[0x0285DE + at + i] = 1 end
	T.ROM[0x0285DE + at + n] = 0xFF
end
local CEL1, STOP = 0x100000 + 0x100, 11            -- P1's cel in whole_tool's match
-- A guard of strength s from its contact on (k = 5). P1's normal goes on for `over` Ticks behind
-- it, and with it the Back the guard holds. push: the Tick of the script on which a push block
-- ends it: ten more, on $26.
local function guarded(s, over, push)
	return function(k)
		k = k - 5
		if k == -5 then wb(P1 + 6, 0x0A) ; wb(P1 + 7, 2) ; wb(P1 + 0x105, 1) ; T.ROM[CEL1 + 0x17] = 0
		elseif k == over then wb(P1 + 6, 0) ; wb(P1 + 7, 0) ; wb(P1 + 0x105, 0) ; T.ROM[CEL1 + 0x17] = 0xFF end
		if k == 0 then
			wd(P2 + 4, 0x02020000) ; wb(P2 + 0x54, 0xFF) ; wb(P2 + 0x59, s) ; wb(P2 + 0x140, 2) ; ww(P2 + 0x164, 0)
			wb(P2 + 0x158, 14) ; wb(P2 + 0x1AB, 14) ; wb(P2 + 0x170, 0) ; wb(P2 + 0x5C, STOP)
		end
		if k <= 0 then return end
		for _, o in ipairs({ 0x158, 0x1AB }) do if rb(P2 + o) > 0 then wb(P2 + o, rb(P2 + o) - 1) end end
		local i, last = k - STOP - 1, push and push + 10 or LENGTH[s]                    -- the script's Tick, from 1 on
		if i <= 0 then
			if k == 1 then wb(P2 + 7, 2) end
			wb(P2 + 0x5C, STOP + 1 - k)
		elseif i <= last then
			wb(P2 + 6, 2)
			if push and i >= push then wb(P2 + 7, 6) ; wb(P2 + 0x26, last - i) else ww(P2 + 0x164, i) end
		elseif i == last + 1 then wb(P2 + 6, 4) ; wb(P2 + 7, 0)
		elseif i == last + 2 then
			wd(P2 + 4, 0x02000000) ; wb(P2 + 0x140, 0) ; wb(P2 + 0x54, 0) ; ww(P2 + 0x164, 0) ; wb(P2 + 0x174, 5)
		elseif rb(P2 + 0x174) > 0 then wb(P2 + 0x174, rb(P2 + 0x174) - 1) end
	end
end
-- A wake-up that is told by the landing, `rest` Ticks ahead of the first the dummy can act on.
local function landing(rest)
	return function(k)
		if k >= 90 then return end
		T.EXCHANGES[5](k)
		local left = 72 - rest - k
		wb(P2 + 0x21, 0xFF) ; ww(P2 + 0x3A, 0x28)
		if k >= 25 then wd(P2 + 0x14, (0x28 + math.max(left, 0) - 1) * 0x10000) ; wd(P2 + 0x44, 0xFFFF0000) ; wd(P2 + 0x4C, 0) end
		if k == 71 then wb(P2 + 6, 4) ; wb(P2 + 7, 0) end
	end
end
-- What happens, by the Ticks from where it begins, the first Tick the dummy can act on, and who it is.
local SCENES = {
	{ "弱攻撃のガードの後", guarded(0, 14), 30 }, { "中攻撃のガードの後", guarded(1, 14), 35 },
	{ "強攻撃のガードの後", guarded(2, 14), 39 },
	{ "攻撃を受けた後", function(k)
		if k < 45 then T.hit(P1, P2, k, false) end
		if k == 28 then wb(P2 + 7, 4) end                          -- its script is at the end
	end, 30 },
	{ "起き上がり", function(k)
		if k < 90 then T.EXCHANGES[5](k) end
		if k == 71 then wb(P2 + 6, 4) ; wb(P2 + 7, 0) end          -- its last Tick, 02 04 00 like any stun's
	end, 72 },
	{ "バレッタの起き上がり", landing(7), 72, 0x00 }, { "デミトリの起き上がり", landing(1), 72, 0x01 },
}
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08,
	["P2 Weak Punch"] = 0x0100, ["P2 Medium Punch"] = 0x0200, ["P2 Strong Punch"] = 0x0400,
	["P2 Weak Kick"] = 0x1000, ["P2 Medium Kick"] = 0x2000, ["P2 Strong Kick"] = 0x4000 }
local now, pad, was, log, scene, cmd = 0, {}, 0, {}, function() end, {}
T.on_joypad = function(t) pad = t end
T.script = function(n)
	now = n
	scene(n)
	local word = 0
	for k, b in pairs(BITS) do if pad[k] then word = word + b end end
	ww(0xFF8B94, word)
end
local function has(v, b) return floor(v / b) % 2 == 1 end
-- A command block: +0 what it waits for (0 the first direction, 2 the next, 4 the button), +1 twice
-- the directions taken, +4 the Ticks left. The same directions with a punch and with a kick are two
-- of them, and cmd.other is a third command.
local PUNCH, KICK, OTHER, CHARGE, TAPS = P2 + 0x318, P2 + 0x328, P2 + 0x330, P2 + 0x320, P2 + 0x300
local MORE = { P2 + 0x338, P2 + 0x340, P2 + 0x348, P2 + 0x350 }          -- [8]: cmd.more
local function matcher(n, b, steps, shift, name)
	local st, at = rb(b), rb(b + 1) / 2
	if st ~= 0 then wb(b + 4, rb(b + 4) - 1) end
	if st ~= 0 and rb(b + 4) == 0 then return wb(b, 0) end
	if st == 0 then at = 0 end
	if st ~= 4 and log[n].lev == steps[at + 1] then
		st = (at + 1 == #steps) and 4 or 2
		-- Behind the last one the wait for the button runs from the same Tick on.
		local draw = cmd.draws and cmd.draws[b] or cmd.draw
		wb(b, st) ; wb(b + 1, 2 * (at + 1)) ; wb(b + 4, st == 4 and draw - 1 or draw)
	end
	if st == 4 and floor(log[n].new / shift) % 8 ~= 0 then cmd[name] = n ; wb(b, 0) end
end
-- 22: Down pressed, twice, then the button; 2 all the way.
local function taps(n, b)
	local st, at = rb(b), rb(b + 1) / 2
	if st ~= 0 then wb(b + 4, rb(b + 4) - 1) end
	if st ~= 0 and rb(b + 4) == 0 then return wb(b, 0) end
	if st == 0 then at = 0 end
	if at < 2 and log[n].down then wb(b, 2) ; wb(b + 1, 2 * (at + 1)) ; wb(b + 4, cmd.draw) ; at = at + 1 end
	if at == 2 and log[n].new % 8 ~= 0 then cmd.taps, cmd.laps = n, (cmd.laps or 0) + 1 ; wb(b, 0) end
end
-- 46 (ROM 0x02A2EA): 4 while Back is held, 6 from where it is let go of, 8 when Forward is in -
-- ten Ticks for the button, whatever the lever does.
local function charge(n, b)
	local st, lev = rb(b), log[n].lev
	if st == 0 or st == 4 then
		if lev == 4 then wb(b, 4) ; wb(b + 1, 2) ; wb(b + 4, 0) ; return end
		if st == 0 then return end
		st = 6
		wb(b, 6) ; wb(b + 1, 4) ; wb(b + 4, cmd.draw)
	else
		wb(b + 4, rb(b + 4) - 1)
		if rb(b + 4) == 0 then return wb(b, 0) end
	end
	if st == 6 and lev == 6 then st = 8 ; wb(b, 8) ; wb(b + 1, 6) ; wb(b + 4, 10) end
	if st == 8 and log[n].new % 8 ~= 0 then cmd.charge = n ; wb(b, 0) end
end
-- What the hook leaves in the word is what goes in on the Tick. P2 is on the right and stays there:
-- Back is the right, and the game's own turning to the facing changes nothing.
T.late = function(n)
	local word, edge = rb(0xFF8B94) * 0x100 + rb(0xFF8B95), 0
	for i = 0, 15 do if has(word, 2 ^ i) and not has(was, 2 ^ i) then edge = edge + 2 ^ i end end
	ww(P2 + 0x122, word) ; ww(P2 + 0x126, edge) ; ww(P2 + 0x12A, word)
	was = word
	local x = (has(word, 2) and 1 or 0) - (has(word, 1) and 1 or 0)
	log[n] = { lev = 5 + x + 3 * ((has(word, 8) and 1 or 0) - (has(word, 4) and 1 or 0)), new = floor(edge / 0x100), btn = floor(word / 0x100), down = has(edge, 4) }
	matcher(n, PUNCH, cmd.steps, 1, "punch") ; matcher(n, KICK, cmd.steps, 0x10, "kick")
	matcher(n, OTHER, cmd.other, 1, "other_in") ; charge(n, CHARGE) ; taps(n, TAPS)
	for i in ipairs(cmd.more or {}) do matcher(n, MORE[i], { cmd.steps[1], 9 }, 1, "more") end
	-- The waits of the two, x and y Ticks before the end when Tick cmd.at is through.
	if n == cmd.at then for i, b in ipairs({ PUNCH, KICK, unpack(cmd.more and MORE or {}) }) do
		if rb(b) == 2 and rb(b + 1) == 2 then wb(b + 4, (cmd.left[i] or cmd.more[i - 2]) + 1) end
	end end
end

T.match(0x01, 0x05)
cmd = { steps = { 6, 2, 3 }, other = { 4, 6 }, draw = 14, left = {} }
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

-- One exchange, up to `after` Ticks behind the first the dummy can act on.
local function play(which, set, c, shift, after)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	GA.csp_due, GA.air_run, GA.air_take = nil, false, false
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = which <= 3 and 4 or 1, 5, 5
	training_settings.guard_action, training_settings.dummy_neutral = 6, 1
	training_settings.counter_attack_button = 2                                                  -- LP
	for k, v in pairs(set) do training_settings[k] = v end
	T.match(0x01, c.who or SCENES[which][4] or 0x05)
	now, pad, was, log = 0, {}, 0, {}
	T.seed = 1
	cmd = { steps = c.steps, other = c.other or { 2, 6, 3 }, draw = c.draw or 14, left = c.left or { 0, 0 }, at = c.at, more = c.more, draws = c.draws }
	for b = P2 + 0x300, P2 + 0x358, 8 do wb(b, 0) ; wb(b + 1, 0) ; wb(b + 4, 0) end
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0) ; ww(P2 + 0x12A, 0)
	local at, run = 40 + shift, c.scene or SCENES[which][2]
	cmd.free = at + (c.free or SCENES[which][3])
	scene = function(n) if n >= at then run(n - at) end end
	while now < cmd.free + (after or 3) do T.step() end
end
-- The Tick before the frame that arms - the last one that does: a knockdown arms in the air first.
local function start_of(which, set, c, shift)
	local real, last = GA.af_queue, nil
	GA.af_queue = function(...) last = now ; return real(...) end
	play(which, set, c, shift)
	GA.af_queue = real
	return last
end
local function with(a, b) local t = {} for k, v in pairs(a) do t[k] = v end for k, v in pairs(b or {}) do t[k] = v end return t end
-- The directions up to the button, each once.
local function motion(from, to)
	local t = {}
	for k = from, to do if log[k].lev ~= t[#t] then t[#t + 1] = log[k].lev end end
	return table.concat(t)
end
-- The lever as a number pad reads it, + with a button, and for how many Ticks.
local function lines(from, to)
	local t, was = {}, nil
	for k = from, to do
		local l = log[k].lev .. (log[k].btn > 0 and "+" or "")
		if l == was then t[#t][2] = t[#t][2] + 1 else t[#t + 1] = { l, 1 } ; was = l end
	end
	for i, e in ipairs(t) do t[i] = e[2] == 1 and e[1] or e[1] .. "x" .. e[2] end
	return table.concat(t, " ")
end
-- The second wait ending with the first, and one, two and three Ticks behind it: two behind,
-- they spoil four Ticks in a row.
local PAIRS, seen = {}, {}
for x = 0, 13 do for _, y in ipairs({ x, x + 1, x + 2, x + 3 }) do for _, p in ipairs({ { x, y }, { y, x } }) do
	local k = p[1] * 100 + p[2]
	if not seen[k] then seen[k] = true ; PAIRS[#PAIRS + 1] = p end
end end end
-- How many of them were taken on the Tick before the dummy can act, or c.on Ticks behind it, each
-- direction in once, and the first few that were not. Every STEP-th of the pairs, from another one on each time.
local STEP, turn = 28, 0
local function every(which, set, c)
	local ok, all, lost, on = 0, 0, {}, (c.on or 0) - 1
	for shift = 0, 3 do                            -- all four ways the frames fall on the Ticks
		local at = start_of(which, set, c, shift)
		turn = turn + 5
		for i = 1 + turn % STEP, #PAIRS, STEP do
			play(which, set, with(c, { at = at - 1, left = PAIRS[i], draw = 14 + i % 6 }), shift, on + 4)
			-- From the first direction on: the guard's lever may still be in on the first Tick.
			local m = motion(at, cmd.free - 1):match(c.steps[1] .. ".*") or "-"
			all = all + 1
			if cmd.punch == cmd.free + on and m == table.concat(c.steps) and cmd.other_in ~= cmd.free + on then ok = ok + 1
			elseif #lost < 4 then lost[#lost + 1] = shift .. ":" .. PAIRS[i][1] .. "/" .. PAIRS[i][2] .. " " .. m .. " " .. tostring(cmd.punch and cmd.punch - cmd.free) end
		end
	end
	return ok == all and all > 10 and "すべて" or ok .. "/" .. all .. "  " .. table.concat(lost, ", ")
end

-- ---------------------------------------------------------------------------
local DOWN, BACK, FORWARD = 3, 5, 6                -- the Pose
local QCF, QCB, HCF, HCB, DPF, DPB = 7, 8, 9, 10, 11, 12
local HELD = {
	{ "236", QCF, DOWN, { 2, 3, 6 } }, { "623", DPF, FORWARD, { 6, 2, 3 } }, { "214", QCB, DOWN, { 2, 1, 4 } },
	{ "421", DPB, BACK, { 4, 2, 1 } }, { "41236", HCF, BACK, { 4, 1, 2, 3 } }, { "63214", HCB, FORWARD, { 6, 3, 2, 4 } },
}
T.print("[1] レバー方向がコマンドの 1 つ目: 待ちが残り何 Tick でも、動ける 1 つ前の Tick に成立する")
for which = 1, #SCENES do for _, h in ipairs(HELD) do
	eq(SCENES[which][1] .. "、" .. h[1], every(which, { counter_attack_stick = h[2], dummy_neutral = h[3] }, { steps = h[4] }), "すべて")
end end

-- ---------------------------------------------------------------------------
T.print("[2] ほかの種類の反撃")
local GUARD, HIT, WAKE = 3, 4, 5                   -- in SCENES
local SHORYU = { counter_attack_stick = DPF, dummy_neutral = FORWARD }
local STEPS = function(name, id, button) return { guard_action = 11, action_sequences = { reversal = { [id] = { version = 1, steps = {
	{ action = "sp." .. name, button = button or "LP", wait = -1 } } } } } } end
for _, which in ipairs({ GUARD, HIT, WAKE }) do
	-- A wake-up is not the Counter's.
	if which ~= WAKE then eq("カウンター・入力指定、" .. SCENES[which][1], every(which, with(SHORYU, { guard_action = 8 }), { steps = { 6, 2, 3 } }), "すべて") end
	eq("アクションステップ、" .. SCENES[which][1], every(which, with(STEPS("Shadow Blade", "5"), { dummy_neutral = FORWARD }), { steps = { 6, 2, 3 } }), "すべて")
end

for _, v in ipairs({ { 1, 6 }, { 2, 6 }, { GUARD, 1 }, { GUARD, 6 }, { GUARD, 12 }, { HIT, 6 }, { WAKE, 6 } }) do
	local which, wait = v[1], v[2]
	eq("ボタンまでの待ち " .. wait .. "、" .. SCENES[which][1], every(which, with(SHORYU, { gc_delay = wait }), { steps = { 6, 2, 3 }, on = wait }), "すべて")
end
do
	local real = math.random
	math.random = function(_, b) return b == nil and 0 or 9 end
	for _, which in ipairs({ GUARD, HIT }) do
		local set, c = with(SHORYU, { random_start_wait = 20 }), { steps = { 6, 2, 3 } }
		play(which, set, c, 0, 20)
		local at, ok, all, first, last = cmd.free, 0, 0, math.huge, -math.huge
		for i = 1, #PAIRS, 5 do
			play(which, set, with(c, { at = at - 1, left = PAIRS[i] }), 0, 20)
			all = all + 1
			if cmd.punch ~= nil then
				ok = ok + 1
				first, last = math.min(first, cmd.punch - cmd.free), math.max(last, cmd.punch - cmd.free)
			end
		end
		eq("開始前のランダム待ち、" .. SCENES[which][1] .. "、出た Tick (引いた待ちは 9)", ok .. "/" .. all .. ": " .. first .. "-" .. last, "20/20: 8-12")
	end
	math.random = real
end

-- ---------------------------------------------------------------------------
T.print("[3] 何も数えられていないときは、これまでと同じ入力")
-- As v11.7.45 has them, in the four ways the frames fall on the Ticks, up to the first the dummy can
-- act on: after a light guard, a heavy one, a hit, on a wake-up.
for _, v in ipairs({
	{ "レバー方向なし、236", QCF, 1, {
		"4x3 2 3x8 6+ 3 | 4x2 2 3x9 6+ 3 | 4x2 2 3x9 6+ 3 | 4x2 2x2 3x8 6+ 3", "5x3 2 3x8 6+ 3 | 5x3 2x2 3x7 6+ 3 | 5x4 2 3x7 6+ 3 | 5x3 2 3x8 6+ 3",
		"5x7 2 3x4 6+ 3 | 5x8 2x2 3x2 6+ 3 | 5x7 2x2 3x3 6+ 3 | 5x8 2 3x3 6+ 3", "5x10 2 3 6+ 5 | 5x10 2 3 6+ 5 | 5x10 2 3 6+ 5 | 5x10 2 3 6+ 5" } },
	{ "レバー方向なし、623", DPF, 1, {
		"4x3 6 2x8 3+ 2 | 4x2 6 2x9 3+ 2 | 4x2 6 2x9 3+ 2 | 4x2 6x2 2x8 3+ 2", "5x3 6 2x8 3+ 2 | 5x3 6x2 2x7 3+ 2 | 5x4 6 2x7 3+ 2 | 5x3 6 2x8 3+ 2",
		"5x7 6 2x4 3+ 2 | 5x8 6x2 2x2 3+ 2 | 5x7 6x2 2x3 3+ 2 | 5x8 6 2x3 3+ 2", "5x10 6 2 3+ 5 | 5x10 6 2 3+ 5 | 5x10 6 2 3+ 5 | 5x10 6 2 3+ 5" } },
	{ "レバー方向が上、236", QCF, 8, {
		"4x3 2 3x8 6+ 3 | 4x2 2 3x9 6+ 3 | 4x2 2 3x9 6+ 3 | 4x2 2x2 3x8 6+ 3", "8x3 2 3x8 6+ 3 | 8x3 2x2 3x7 6+ 3 | 8x4 2 3x7 6+ 3 | 8x3 2 3x8 6+ 3",
		"8x7 2 3x4 6+ 3 | 8x8 2x2 3x2 6+ 3 | 8x7 2x2 3x3 6+ 3 | 8x8 2 3x3 6+ 3", "8x10 2 3 6+ 8 | 8x10 2 3 6+ 8 | 8x10 2 3 6+ 8 | 8x10 2 3 6+ 8" } },
}) do for i, which in ipairs({ 1, GUARD, HIT, WAKE }) do
	local t = {}
	for shift = 0, 3 do
		play(which, { counter_attack_stick = v[2], dummy_neutral = v[3] }, { steps = { 2, 3, 6 } }, shift)
		t[#t + 1] = lines(cmd.free - 13, cmd.free)
	end
	eq(v[1] .. "、" .. SCENES[which][1], table.concat(t, " | "), v[4][i])
end end

-- ---------------------------------------------------------------------------
T.print("[4] ガードの後の 46: 後ろを離したところから数える待ちが、いつ切れても成立する")
for which = 1, 4 do
	local ok, all, lost = 0, 0, {}
	-- The fourth is a heavy one that a push block ends.
	local s, push = math.min(which, 3) - 1, which == 4 and 4 or nil
	local free = push and STOP + 1 + push + 12 or SCENES[which][3] - 5                       -- from the contact
	for shift = 0, 3 do for _, draw in ipairs({ 14, 19 }) do for d = -1, 3 do
		-- The guard lets go of Back where the wait ends d Ticks before the press.
		local over = free - 1 - draw - d
		if over > 0 then
			play(1, STEPS("Cobra Blow", "6"), { who = 0x06, steps = { 6, 2, 3 }, draw = draw, scene = guarded(s, over, push), free = free + 5 }, shift)
			all = all + 1
			if cmd.charge == cmd.free - 1 then ok = ok + 1
			elseif #lost < 4 then lost[#lost + 1] = shift .. ":" .. draw .. "/" .. d .. " " .. tostring(cmd.charge and cmd.charge - cmd.free) .. " " .. lines(cmd.free - 22, cmd.free) end
		end
	end end end
	eq(which == 4 and "AG で終わる強攻撃のガードの後" or SCENES[which][1], ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), all .. "/" .. all)
end

-- ---------------------------------------------------------------------------
T.print("[5] ボタンは 1 回だけ入る")
for _, v in ipairs({ { "236", QCF, 1 }, { "236、レバー方向も下", QCF, DOWN }, { "623", DPF, 1 } }) do for _, which in ipairs({ GUARD, HIT }) do
	local t = {}
	for shift = 0, 3 do
		play(which, { counter_attack_stick = v[2], dummy_neutral = v[3] }, { steps = { 2, 3, 6 } }, shift, 30)
		for n = 0, cmd.free + 28 do if log[n].new ~= 0 then t[#t + 1] = n - cmd.free end end
	end
	eq(v[1] .. "、" .. SCENES[which][1] .. "、押した Tick (動ける Tick が 0)", table.concat(t, " "), "-1 -1 -1 -1")
end end

-- ---------------------------------------------------------------------------
T.print("[6] 22: 下が入ったままなら、1 度離してから入れる")
for _, which in ipairs({ 1, 2, GUARD, HIT, WAKE }) do
	local ok, all, lost = 0, 0, {}
	for shift = 0, 3 do for _, draw in ipairs({ 14, 16, 19 }) do
		play(which, with(STEPS("Big Towers", "10"), { dummy_neutral = DOWN }), { who = 0x0A, steps = { 6, 2, 3 }, draw = draw }, shift)
		all = all + 1
		if cmd.taps == cmd.free - 1 then ok = ok + 1
		elseif #lost < 3 then lost[#lost + 1] = shift .. ":" .. draw .. " " .. tostring(cmd.taps and cmd.taps - cmd.free) .. " " .. lines(cmd.free - 14, cmd.free) end
	end end
	eq(SCENES[which][1], ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), all .. "/" .. all)
end
-- Down is held once more when the runner starts it: behind a Random Start Wait, and lap after lap.
for _, v in ipairs({ { "開始前のランダム待ち", { random_start_wait = 8 }, 30, 1 }, { "ループ", { action_steps_loop = true }, 130, 3 } }) do
	local least, in_vain = math.huge, 0
	for shift = 0, 3 do for _, draw in ipairs({ 14, 16, 19 }) do
		play(1, with(STEPS("Big Towers", "10"), with(v[2], { dummy_neutral = DOWN })), { who = 0x0A, steps = { 6, 2, 3 }, draw = draw, scene = function(k)
			if k <= 40 then guarded(0, 14)(k) end
			-- The move it gives: 20 Ticks of it from the one behind the button on.
			if cmd.taps == now - 1 then wd(P2 + 4, 0x02000E02) elseif cmd.taps == now - 21 then wd(P2 + 4, 0x02000000) end
		end }, shift, v[3])
		least, in_vain = math.min(least, cmd.laps or 0), in_vain - (cmd.laps or 0)
		for n = 0, now - 1 do if log[n].new ~= 0 then in_vain = in_vain + 1 end end
	end end
	eq(v[1] .. "、弱攻撃のガードの後: 出た回数の最少 / 出なかった押し", math.min(least, v[4]) .. " / " .. in_vain, v[4] .. " / 0")
end

-- ---------------------------------------------------------------------------
T.print("[7] 連続でガードしたとき、次のガードの間には入れない")
for _, v in ipairs({ { "623、レバー方向も前", SHORYU, { 6, 2, 3 } }, { "236", { counter_attack_stick = QCF }, { 2, 3, 6 } } }) do
	local t, early = {}, 0
	for shift = 0, 3 do for gap = 16, 24, 2 do
		local one, two = guarded(0, 14), guarded(1, 14)
		play(1, v[2], { steps = v[3], free = gap + 35, scene = function(k) if k < 5 + gap then one(k) else two(k - gap) end end }, shift)
		t[tostring(cmd.punch and cmd.punch - cmd.free)] = true
		for n = 0, cmd.free - 2 do if log[n].new ~= 0 then early = early + 1 end end
	end end
	local u = {}
	for k in pairs(t) do u[#u + 1] = k end
	table.sort(u)
	eq(v[1] .. "、成立した Tick / 途中のボタン", table.concat(u, " ") .. " / " .. early, "-1 / 0")
end

-- A motion the next hit breaks off is not finished inside that guard: behind a held Down, the end
-- of 236 began a 623 there, and the next answer completed it.
do
	local t, other = {}, 0
	for shift = 0, 3 do for gap = 10, 24, 2 do
		local one, two = guarded(0, 14), guarded(1, 14)
		play(1, { counter_attack_stick = QCF, dummy_neutral = DOWN }, { steps = { 2, 3, 6 }, other = { 6, 2, 3 }, free = gap + 35, scene = function(k) if k < 5 + gap then one(k) else two(k - gap) end end }, shift)
		t[tostring(cmd.punch and cmd.punch - cmd.free)] = true
		if cmd.other_in then other = other + 1 end
	end end
	local u = {}
	for k in pairs(t) do u[#u + 1] = k end
	table.sort(u)
	eq("236、レバー方向も下: 成立した Tick / 623 が出た回数", table.concat(u, " ") .. " / " .. other, "-1 / 0")
end

-- ---------------------------------------------------------------------------
T.print("[8] 同じ方向で始まるコマンドが 6 つあり、どの Tick でもどれかの待ちが切れる")
for _, which in ipairs({ 1, 2, GUARD, HIT, WAKE }) do
	local ok, all, lost = 0, 0, {}
	for shift = 0, 3 do
		local at = start_of(which, SHORYU, { steps = { 6, 2, 3 } }, shift)
		for mine = 0, 5, 2 do
			-- Six waits, two Ticks apart: the command's own is the first, the second, ...
			local w = { 1, 3, 5, 7, 9, 11 }
			local own = table.remove(w, mine + 1)
			play(which, SHORYU, { steps = { 6, 2, 3 }, at = at - 1, left = { own, table.remove(w, 1) }, more = w }, shift)
			-- Nothing to be had where the last Tick is one of its own two.
			if log[cmd.free - 2] and (cmd.free - 2 - at - own) ~= 0 and (cmd.free - 2 - at - own) ~= 1 then
				all = all + 1
				if cmd.punch == cmd.free - 1 then ok = ok + 1
				elseif #lost < 3 then lost[#lost + 1] = shift .. ":" .. own .. " " .. lines(at, cmd.free) end
			end
		end
	end
	eq(SCENES[which][1], ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), all .. "/" .. all)
end
-- And with the waits as they come. A motion that may have to wait is armed two Ticks earlier for it.
local drawn = 12345
local function draw(n) drawn = (drawn * 1103515245 + 12345) % 2147483648 ; return floor(drawn / 65536) % n end
for _, which in ipairs({ HIT, WAKE }) do
	local ok = 0
	for shift = 0, 3 do
		local at = start_of(which, SHORYU, { steps = { 6, 2, 3 } }, shift)
		for _ = 1, 40 do
			play(which, SHORYU, { steps = { 6, 2, 3 }, at = at - 1, left = { draw(18), draw(18) }, more = { draw(18), draw(18), draw(18), draw(18) }, draw = 14 + draw(6) }, shift)
			if cmd.punch == cmd.free - 1 then ok = ok + 1 end
		end
	end
	eq(SCENES[which][1] .. "、乱数の待ちで 160 回", ok, 160)
end

-- ---------------------------------------------------------------------------
T.print("[9] 2 つ目のステップとループの周: 待ちがいつ切れても成立する")
-- The game has counted the Pose's direction long before such a step is handed over, at whatever
-- phase of its waits that is.
local function behind_lk(name, id, wait) return { guard_action = 11, action_sequences = { reversal = { [id] = { version = 1, steps = {
	{ action = "atk", lever = "none", button = "LK", wait = -1 }, { action = "sp." .. name, button = "LP", wait = wait } } } } } } end
for _, v in ipairs({ { "623、レバー方向も前", "Shadow Blade", "5", 0x05, FORWARD, { 6, 2, 3 }, "punch" },
                     { "236、レバー方向も下", "Soul Fist", "5", 0x05, DOWN, { 2, 3, 6 }, "punch" },
                     { "22、レバー方向も下", "Big Towers", "10", 0x0A, DOWN, { 6, 2, 3 }, "taps" } }) do
	local ok, all, lost = 0, 0, {}
	for shift = 0, 3 do for wait = 20, 39 do for _, d in ipairs({ 14, 19 }) do
		play(GUARD, with(behind_lk(v[2], v[3], wait), { dummy_neutral = v[5] }), { who = v[4], steps = v[6], draw = d }, shift, wait + 30)
		all = all + 1
		if cmd[v[7]] ~= nil and cmd[v[7]] > cmd.free then ok = ok + 1
		elseif #lost < 3 then lost[#lost + 1] = shift .. ":" .. wait .. "/" .. d .. " " .. lines(cmd.free + wait - 6, cmd.free + wait + 20) end
	end end end
	eq("LK の後の " .. v[1], ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), all .. "/" .. all)
end
for _, v in ipairs({ { "623、レバー方向も前", "Shadow Blade", "5", 0x05, FORWARD, { 6, 2, 3 }, "punch" },
                     { "22、レバー方向も下", "Big Towers", "10", 0x0A, DOWN, { 6, 2, 3 }, "taps" } }) do
	local least, in_vain = math.huge, 0
	for shift = 0, 3 do for _, d in ipairs({ 14, 16, 19 }) do
		local laps, seen_at = 0, nil
		play(1, with(STEPS(v[2], v[3]), { dummy_neutral = v[5], action_steps_loop = true }), { who = v[4], steps = v[6], draw = d, scene = function(k)
			if k <= 40 then guarded(0, 14)(k) end
			-- The move it gives: 20 Ticks of it from the one behind the button on.
			local at = cmd[v[7]]
			if at ~= nil and at ~= seen_at then seen_at, laps = at, laps + 1 end
			if at == now - 1 then wd(P2 + 4, 0x02000E02) elseif at == now - 21 then wd(P2 + 4, 0x02000000) end
		end }, shift, 330)
		least, in_vain = math.min(least, laps), in_vain - laps
		for n = 0, now - 1 do if log[n].new ~= 0 then in_vain = in_vain + 1 end end
	end end
	eq("ループの " .. v[1] .. ": 出た回数の最少 / 出なかった押し", math.min(least, 4) .. " / " .. in_vain, "4 / 0")
end

T.print("[10] 入力指定のループの周: 期限が 2 つ目の Tick に切れても成立する")
-- The move of the command leaves the ground for `air` Ticks: the next lap goes in ahead of the
-- touchdown (Specified's Loop) and its button falls on it. Or it stays on it that long, and the lap
-- goes in once the dummy is free.
local function fly(j, air)
	if j < 1 then return end
	local left = air - j
	if j == 1 then wd(P2 + 4, 0x02000E00) ; wb(P2 + 0x105, 1) end
	if left >= 0 then
		ww(P2 + 0x3A, 0x28) ; wd(P2 + 0x14, (0x28 + math.max(left, 0) - 1) * 0x10000)
		wd(P2 + 0x44, 0xFFFF0000) ; wd(P2 + 0x4C, 0) ; wb(P2 + 0x38, left > 0 and 1 or 0)
		if left == 0 then wd(P2 + 4, 0x02000604) ; wb(P2 + 0x105, 0) ; ww(P2 + 0x14, 0x28) end
	elseif left == -5 then wd(P2 + 4, 0x02000000) end
end
local function roll(j, long)
	if j == 1 then wd(P2 + 4, 0x02000E00) ; wb(P2 + 0x105, 1)
	elseif j == long then wd(P2 + 4, 0x02000000) ; wb(P2 + 0x105, 0) end
end
-- Five commands begin with the direction the Pose holds (Demitri's Down), each with a wait of its own.
local function stagger(d)
	local t = {}
	for i, b in ipairs({ PUNCH, KICK, OTHER, MORE[1], MORE[2] }) do t[b] = 14 + (d - 14 + i - 1) % 6 end
	return t
end
for _, v in ipairs({ { "着地の周の 236、レバー方向も下", DOWN, { 2, 3, 6 }, 7, fly }, { "着地の周の 623、レバー方向も前", FORWARD, { 6, 2, 3 }, 11, fly },
                     { "地上の周の 236、レバー方向も下", DOWN, { 2, 3, 6 }, 7, roll }, { "地上の周の 623、レバー方向も前", FORWARD, { 6, 2, 3 }, 11, roll } }) do
	local least, in_vain = math.huge, 0
	for shift = 0, 3 do for _, d in ipairs({ 14, 16, 19 }) do for air = 30, 49 do
		local laps, seen_at, from = 0, nil, nil
		play(1, { dummy_neutral = v[2], counter_attack_stick = v[4], specified_loop = true }, { who = 0x05, steps = v[3], draw = d, more = { 1, 2 }, draws = stagger(d), scene = function(k)
			if k <= 40 then guarded(0, 14)(k) end
			local at = cmd.punch
			if at ~= nil and at ~= seen_at then seen_at, laps, from = at, laps + 1, at end
			if from ~= nil then v[5](now - from, air) end
		end }, shift, 260)
		least, in_vain = math.min(least, laps), in_vain - laps
		for n = 0, now - 1 do if log[n].new ~= 0 then in_vain = in_vain + 1 end end
	end end end
	eq(v[1] .. ": 出た回数の最少 / 出なかった押し", math.min(least, 3) .. " / " .. in_vain, "3 / 0")
end

T.print("[11] 後のステップを着地に合わせる (Auto (Landing)): 待ちがいつ切れても成立する")
-- A jump, then the command on its landing. The step is a later one: it has a Tick of nothing in
-- front, and the jump starts where the Up of the first step went in.
local function jumped(j, air)
	if j < 1 then return end
	local left = air - j
	if j == 1 then wd(P2 + 4, 0x02000602) end
	if left >= 0 then
		ww(P2 + 0x3A, 0x28) ; wd(P2 + 0x14, (0x28 + math.max(left, 0) - 1) * 0x10000)
		wd(P2 + 0x44, 0xFFFF0000) ; wd(P2 + 0x4C, 0) ; wb(P2 + 0x38, left > 0 and 1 or 0)
		if left == 0 then wd(P2 + 4, 0x02000604) ; ww(P2 + 0x14, 0x28) end
	elseif left == -5 then wd(P2 + 4, 0x02000000) end
end
for _, v in ipairs({ { "着地の 236、レバー方向も下", DOWN, { 2, 3, 6 }, "Soul Fist" }, { "着地の 623、レバー方向も前", FORWARD, { 6, 2, 3 }, "Shadow Blade" } }) do
	local set = { guard_action = 11, dummy_neutral = v[2], action_sequences = { reversal = { ["5"] = { version = 1, steps = {
		{ action = "jump.n", wait = 0 }, { action = "sp." .. v[4], button = "LP", timing = "landing", wait = -1 } } } } } }
	local taken, all, in_vain = 0, 0, 0
	for shift = 0, 3 do for _, d in ipairs({ 14, 16, 19 }) do for air = 30, 49 do
		local from = nil
		play(1, set, { who = 0x05, steps = v[3], draw = d, more = { 1, 2 }, draws = stagger(d), scene = function(k)
			if k <= 40 then guarded(0, 14)(k) end
			if from == nil and now > 40 + shift and log[now - 1] and log[now - 1].lev >= 7 then from = now - 1 end
			if from ~= nil then jumped(now - from, air) end
		end }, shift, 200)
		all = all + 1
		if cmd.punch ~= nil then taken = taken + 1 end
		for n = 0, now - 1 do if log[n].new ~= 0 then in_vain = in_vain + 1 end end
	end end end
	eq(v[1] .. ": 出た回数 / 回数、出なかった押し", taken .. " / " .. all .. "、" .. (in_vain - taken), all .. " / " .. all .. "、0")
end

T.print("[12] 長いやられ (カオスフレアなど): 新しいレバー入力がやられを削っても、動ける 1 つ前の Tick に成立する")
-- A reaction with $142 = 0x0A goes on into $07 = 0x0C (ROM 0x024864), where a new lever press takes
-- 1 to 32 off $15c (ROM 0x0260BC). `take` is what every press takes here. `into` is how many Ticks
-- of hit stun run before the sub-phase: 21 is what Chaos Flare does, 8 is shorter than the time the
-- tool takes to begin, so that the first direction is pressed inside it.
local rw = function(a) return rb(a) * 0x100 + rb(a + 1) end
local function long(take, into)
	local done
	return function(k)
		if k == 0 then done = nil end
		if k < 17 then
			T.hit(P1, P2, k, false)                                     -- contact and hit stop, a normal's
			if k == 5 then wb(P2 + 0x142, 0x0A) ; wb(P2 + 0x54, 0x40) end
		elseif k == 17 then wb(P2 + 6, 2) ; wb(P2 + 7, 2) ; wb(P1 + 6, 0) ; wb(P1 + 7, 0) ; wb(P1 + 0x105, 0)
		elseif k == 17 + into then wb(P2 + 7, 0x0C) ; ww(P2 + 0x15C, 0x12)
		elseif k > 17 + into and done == nil then
			-- What the Tick before pressed anew, then the Tick itself.
			local t = rw(P2 + 0x15C) - (rb(P2 + 0x127) % 16 ~= 0 and take or 0) - 1
			if t < 0 then done = k ; ww(P2 + 0x15C, 0) ; wb(P2 + 7, 4) else ww(P2 + 0x15C, t) end
		elseif done and k == done + 1 then wb(P2 + 6, 4) ; wb(P2 + 7, 0)
		elseif done and k == done + 2 then
			wd(P2 + 4, 0x02000000) ; wb(P2 + 0x54, 0) ; wb(P2 + 0x174, 5) ; cmd.free = now
		elseif done then if rb(P2 + 0x174) > 0 then wb(P2 + 0x174, rb(P2 + 0x174) - 1) end end
	end
end
for _, into in ipairs({ 21, 8 }) do for _, take in ipairs({ 0, 8, 16, 32 }) do
	for _, v in ipairs({ { "623、レバー方向も前", DPF, FORWARD, { 6, 2, 3 } }, { "623、レバー方向なし", DPF, 1, { 6, 2, 3 } },
	                     { "236、レバー方向も下", QCF, DOWN, { 2, 3, 6 } }, { "63214、レバー方向なし", HCB, 1, { 6, 3, 2, 4 } } }) do
		eq("硬直 " .. into .. " Tick で 0x0C、削る量 " .. take .. "、" .. v[1], every(HIT, { counter_attack_stick = v[2], dummy_neutral = v[3] },
			{ steps = v[4], who = 0x05, scene = long(take, into), free = 300 }), "すべて")
	end
end end

-- A charge of two directions: with Back counted the last direction is all that is awaited, and the
-- reaction is not where it goes in.
for _, take in ipairs({ 0, 16 }) do
	local ok, all, lost = 0, 0, {}
	for shift = 0, 3 do for _, draw in ipairs({ 14, 19 }) do
		play(HIT, with(STEPS("Cobra Blow", "6"), { dummy_neutral = BACK }), { who = 0x06, steps = { 6, 2, 3 }, draw = draw, scene = long(take, 21), free = 300 }, shift)
		all = all + 1
		if cmd.charge == cmd.free - 1 then ok = ok + 1
		elseif #lost < 4 then lost[#lost + 1] = shift .. ":" .. draw .. " " .. tostring(cmd.charge and cmd.charge - cmd.free) .. " " .. lines(cmd.free - 22, cmd.free) end
	end end
	eq("削る量 " .. take .. "、46、レバー方向が後ろ", ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), all .. "/" .. all)
end

T.print("[13] 2 発目のガードが反撃のボタンの Tick に当たった後: 残った方向が別のコマンドにならない")
-- Two guards of a jab, the second one's contact on the Tick the answer to the first is pressed
-- (k = 29, one before free), or one Tick either side. That answer's Forward is counted as the first
-- direction of a 623, the Pose's Down as the second, and the next answer's Down-Forward finished it:
-- the DP came out instead (in the game, 1 of 60 rounds; automated inputs, 2026-12-31).
local function cut_off(second)
	return function(k)
		if k < second then guarded(0, 14)(k) else guarded(0, 14)(k - second + 5) end
	end
end
do
	local ok, all, lost = 0, 0, {}
	for _, second in ipairs({ 28, 29, 30 }) do
		for shift = 0, 3 do for _, draw in ipairs({ 14, 17, 19 }) do
			play(1, { counter_attack_stick = QCF, dummy_neutral = DOWN }, { steps = { 2, 3, 6 }, other = { 6, 2, 3 }, draw = draw,
				scene = cut_off(second), free = second + 25 }, shift)
			all = all + 1
			if cmd.punch == cmd.free - 1 and cmd.other_in ~= cmd.punch then ok = ok + 1
			elseif #lost < 4 then lost[#lost + 1] = second .. ":" .. shift .. ":" .. draw .. " 236 " .. tostring(cmd.punch) .. " 623 " .. tostring(cmd.other_in) .. " free " .. cmd.free .. " " .. lines(40 + shift + second - 2, cmd.free - 1) end
		end end
	end
	eq("236、レバー方向も下", ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), all .. "/" .. all)
end

T.print("[14] 前の周の前方向を 623 がまだ数えている間: 次の周の 236 は昇龍にならない")
-- The lap before ends on Forward, which the game counts as the first direction of a 623, and its
-- move is short (a normal where the fireball is still out): the next lap's Down and Down-Forward
-- finished the 623 (22 of 71 Soul Fist laps in the game, automated inputs, 2026-12-31).
for _, pose in ipairs({ { 1, "Pose なし" }, { DOWN, "レバー方向が下" } }) do
	local ok, all, lost = 0, 0, {}
	for long = 8, 18, 2 do for shift = 0, 3 do for _, d in ipairs({ { 14, 19 }, { 19, 14 }, { 16, 16 } }) do
		local laps, seen_at, dp, seen_dp = 0, nil, 0, nil
		play(1, with(STEPS("Soul Fist", "5"), { dummy_neutral = pose[1], action_steps_loop = true }), { who = 0x05, steps = { 2, 3, 6 }, other = { 6, 2, 3 },
			draw = d[1], draws = { [OTHER] = d[2] }, scene = function(k)
				if k <= 40 then guarded(0, 14)(k) end
				local at = cmd.punch
				if at ~= nil and at ~= seen_at then seen_at, laps = at, laps + 1 end
				if cmd.other_in ~= nil and cmd.other_in ~= seen_dp then seen_dp, dp = cmd.other_in, dp + 1 end
				-- The move it gives: `long` Ticks of it from the one behind the button on.
				if at == now - 1 then wd(P2 + 4, 0x02000E02) elseif at == now - 1 - long then wd(P2 + 4, 0x02000000) end
			end }, shift, 250)
		all = all + 1
		if dp == 0 and laps >= 4 then ok = ok + 1
		elseif #lost < 3 then lost[#lost + 1] = long .. ":" .. shift .. ":" .. d[1] .. "/" .. d[2] .. " laps " .. laps .. " 623 " .. dp end
	end end end
	eq(pose[2] .. "、ループの 236: 4 周以上出て 623 は 0", ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), all .. "/" .. all)
end

-- Anakaris' and Jedah's 623 is the guard cancel alone, so a DP counted there gives nothing: their
-- lap does not wait (the wait held Dio Sega back 10 to 15 Ticks in the game).
do
	local without = {}
	for cid = 0, 15 do if not seq_has_dp(cid) then without[#without + 1] = string.format("%02X", cid) end end
	eq("ガードの外で 623 の技が無いのはアナカリス (06) とジェダ (0F) だけ", table.concat(without, " "), "06 0F")
	local sooner, later = 0, 0
	for long = 8, 18, 2 do for shift = 0, 3 do for _, d in ipairs({ { 14, 19 }, { 19, 14 }, { 16, 16 } }) do
		local second = {}
		for i, who in ipairs({ { "Soul Fist", "5", 0x05 }, { "Dio Sega", "15", 0x0F } }) do
			local laps, seen_at = 0, nil
			play(1, with(STEPS(who[1], who[2]), { dummy_neutral = DOWN, action_steps_loop = true }), { who = who[3], steps = { 2, 3, 6 }, other = { 6, 2, 3 },
				draw = d[1], draws = { [OTHER] = d[2] }, scene = function(k)
					if k <= 40 then guarded(0, 14)(k) end
					local at = cmd.punch
					if at ~= nil and at ~= seen_at then seen_at, laps = at, laps + 1 ; if laps == 2 then second[i] = at - cmd.free end end
					if at == now - 1 then wd(P2 + 4, 0x02000E02) elseif at == now - 1 - long then wd(P2 + 4, 0x02000000) end
				end }, shift, 250)
		end
		if second[1] and second[2] then
			if second[2] < second[1] then sooner = sooner + 1 elseif second[2] > second[1] then later = later + 1 end
		end
	end end end
	eq("ジェダの 2 周目: モリガンより遅くならず、待ちのある場面では早い", (later == 0 and sooner > 0) and "はい" or (sooner .. " 早い、" .. later .. " 遅い"), "はい")
end

T.print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
