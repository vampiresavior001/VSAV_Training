-- 41236 AFTER A GUARD ON THE GROUND (scripts/guardCancel.lua GA.walk, actionSequenceRunner.lua
-- counted, loses), v11.7.45 - and with the way v11.7.46 enters it, which is every command's whose
-- beginning the game has counted (test_command_first_held.lua).
--
-- The guard holds Back, and Back is the command's first direction. The game counts one that
-- is held, waits 14 to 19 Ticks for the second, reads nothing on the last of them and wants
-- the first again on the Tick after (ROM 0x029F4A, 0x02A55A). The tool put the second in at a
-- fixed distance from the guard, so now and then it came on one of those two Ticks and the
-- move did not come out. Counted in the game before it was written here (VSAV_MEMORY_NOTES).
--
-- The whole tool (whole_tool.lua) with the guard stun of the three strengths, the pad into
-- P2's input word and the command matcher. Whatever is left of the two waits - 41236 with a
-- punch and with a kick are two commands - when the tool enters the command:
--
--   [1] the command is taken on the Tick it always was, the one before the dummy can act,
--       also where the frames end inside a Tick
--   [2] Back stays in only where it has to: with no wait about to run out, the input is the
--       one there was before
--   [3] the other commands and the dashes go in as before, whatever the waits say
--   [4] Counter Attack, Action Steps, a guard that ends by a push block, another command that
--       begins with Back
--   [5] Random Start Wait: the same command from the runner, at most four Ticks later
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_command_after_guard.lua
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
local CEL1 = 0x100000 + 0x100                    -- P1's cel in whole_tool's match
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
local STOP = 11
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08,
	["P2 Weak Punch"] = 0x0100, ["P2 Medium Punch"] = 0x0200, ["P2 Strong Punch"] = 0x0400,
	["P2 Weak Kick"] = 0x1000, ["P2 Medium Kick"] = 0x2000, ["P2 Strong Kick"] = 0x4000 }
local now, pad, was, log, scene, due = 0, {}, 0, {}, nil, nil
T.on_joypad = function(t) pad = t end
-- What Tick n reads. scene: at = the contact's Tick, s = the strength ($59), over = the Ticks
-- of P1's normal behind the contact, for which the guard goes on holding Back,
-- push = the Tick of the guard's script on which a push block ends it: ten more, on $26,
-- edge = the frames end inside a Tick: 0xFF8081 has it, the commands have not read it yet. In
-- the game some do and some do not.
local function state(n)
	local k = n - scene.at
	if k == -5 then wb(P1 + 6, 0x0A) ; wb(P1 + 7, 2) ; wb(P1 + 0x105, 1) ; T.ROM[CEL1 + 0x17] = 0
	elseif k == scene.over then wb(P1 + 6, 0) ; wb(P1 + 7, 0) ; wb(P1 + 0x105, 0) ; T.ROM[CEL1 + 0x17] = 0xFF end
	if k < 0 then return end
	if k == 0 then
		wd(P2 + 4, 0x02020000) ; wb(P2 + 0x54, 0xFF) ; wb(P2 + 0x59, scene.s) ; wb(P2 + 0x140, 2) ; ww(P2 + 0x164, 0)
		wb(P2 + 0x158, 14) ; wb(P2 + 0x1AB, 14) ; wb(P2 + 0x170, 0) ; wb(P2 + 0x5C, STOP)
		return
	end
	for _, o in ipairs({ 0x158, 0x1AB }) do if rb(P2 + o) > 0 then wb(P2 + o, rb(P2 + o) - 1) end end
	if k <= STOP + 1 then
		if k == 1 then wb(P2 + 7, 2) end
		wb(P2 + 0x5C, STOP + 1 - k)
		return
	end
	local i = k - STOP - 1                       -- the script's Tick, from 1 on
	local last = scene.push ~= nil and scene.push + 10 or LENGTH[scene.s]
	if i <= last then
		wb(P2 + 6, 2)
		if scene.push == nil or i < scene.push then ww(P2 + 0x164, i)
		else wb(P2 + 7, 6) ; wb(P2 + 0x26, last - i) end
	elseif i == last + 1 then wb(P2 + 6, 4) ; wb(P2 + 7, 0)
	elseif i == last + 2 then
		wd(P2 + 4, 0x02000000) ; wb(P2 + 0x140, 0) ; wb(P2 + 0x54, 0) ; ww(P2 + 0x164, 0) ; wb(P2 + 0x174, 5)
		scene.free = n
	elseif rb(P2 + 0x174) > 0 then wb(P2 + 0x174, rb(P2 + 0x174) - 1) end
end
local matcher
T.script = function(n)
	now = n
	if n == 0 then state(0) end
	if due ~= nil then matcher(due) ; due = nil end
	local word = 0
	for k, b in pairs(BITS) do if pad[k] then word = word + b end end
	ww(0xFF8B94, word)
end
local function has(v, b) return floor(v / b) % 2 == 1 end
-- The command matcher, as in test_after_air_guard.lua: the same directions with a punch and
-- with a kick (or cmd.other, a second command), each a block of its own: +0 what it waits for
-- (0 the first direction, 2 the next, 4 the button), +1 twice the directions taken, +4 the
-- Ticks left.
local CMD = { P2 + 0x318, P2 + 0x328 }
local cmd = {}
matcher = function(n)
	for i, b in ipairs(CMD) do
		local st, at, steps = rb(b), rb(b + 1) / 2, i == 2 and cmd.other or cmd.steps
		if st ~= 0 then wb(b + 4, rb(b + 4) - 1) end
		if st ~= 0 and rb(b + 4) == 0 then wb(b, 0)
		else
			if st == 0 then at = 0 end
			if st ~= 4 and log[n].lev == steps[at + 1] then
				st = (at + 1 == #steps) and 4 or 2
				wb(b, st) ; wb(b + 1, 2 * (at + 1)) ; wb(b + 4, 14)
			end
			if st == 4 and floor(log[n].new / ((i == 1) and 1 or 0x10)) % 8 ~= 0 then cmd[i] = n ; wb(b, 0) end
		end
	end
end
-- The Tick itself: what the hook left in the word goes in, and the state moves on to what the
-- next frame and the next Tick read.
T.late = function(n)
	local word, edge = rb(0xFF8B94) * 0x100 + rb(0xFF8B95), 0
	for i = 0, 15 do if has(word, 2 ^ i) and not has(was, 2 ^ i) then edge = edge + 2 ^ i end end
	ww(P2 + 0x122, word) ; ww(P2 + 0x126, edge) ; ww(P2 + 0x12A, word)
	was = word
	-- The lever as a number pad reads it. P2 is on the right and stays there: Back is the right.
	local x = (has(word, 2) and 1 or 0) - (has(word, 1) and 1 or 0)
	log[n] = { lev = 5 + x + 3 * ((has(word, 8) and 1 or 0) - (has(word, 4) and 1 or 0)), new = floor(edge / 0x100), btn = floor(word / 0x100) }
	if scene.edge then due = n else matcher(n) end
	state(n + 1)
end

T.match(0x01, 0x0C)
scene, cmd.steps = { at = 999, over = 9, s = 0 }, { 4, 1, 2, 3 }
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

local COMMAND = { counter_attack_stick = 9 }     -- 41236
-- One guard, up to a few Ticks behind it.
local function play(set, sc, shift)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	GA.csp_due, GA.air_run, GA.air_take = nil, false, false
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = 4, 5, 5
	training_settings.guard_action, training_settings.dummy_neutral = 6, 1
	training_settings.counter_attack_button = 2                                                  -- LP
	for k, v in pairs(set) do training_settings[k] = v end
	T.match(0x01, 0x0C)                            -- Q-Bee: C>R, +B
	scene = { at = 12 + shift, s = sc.s, over = sc.over or 14, push = sc.push, edge = sc.edge }
	now, pad, was, log, cmd, due = 0, {}, 0, {}, { steps = { 4, 1, 2, 3 }, other = sc.other }, nil
	for _, b in ipairs(CMD) do wb(b, 0) ; wb(b + 1, 0) ; wb(b + 4, 0) end
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0) ; ww(P2 + 0x12A, 0)
	while scene.free == nil or now < scene.free + (sc.after or 3) do
		T.step()
		assert(now < 200, "the guard does not end")
	end
end
-- The last Tick before the frame that arms, and the same guard with x and y Ticks left of the
-- two waits there; 0 is a command that waits for its first direction.
local function start_of(set, sc, shift)
	local real, first = GA.af_queue, nil
	GA.af_queue = function(...) first = first or now ; return real(...) end
	play(set, sc, shift)
	GA.af_queue = real
	return first
end
local function with_waits(set, sc, shift, at, x, y)
	local real = T.late
	T.late = function(n)
		real(n)
		if n == at - 1 then for i, left in ipairs({ x, y }) do
			if rb(CMD[i]) == 2 and rb(CMD[i] + 1) == 2 then wb(CMD[i] + 4, left + 1) end
		end end
	end
	play(set, sc, shift)
	T.late = real
end
-- The directions from the Tick `from` to the button, each once, and the Ticks of the first.
local function motion(from, to)
	local t, n = {}, 0
	for k = from, to do
		local l = log[k].lev
		if l ~= t[#t] then t[#t + 1] = l end
		if #t == 1 then n = n + 1 end
	end
	return table.concat(t), n
end
local function lines(from, to)
	local t = {}
	for k = from, to do t[#t + 1] = log[k].lev .. "." .. log[k].btn end
	return table.concat(t, " ")
end
local function with(a, b) local t = {} for k, v in pairs(a) do t[k] = v end for k, v in pairs(b or {}) do t[k] = v end return t end

-- The second wait idle, ending with the first, and one, two and three Ticks behind it: two
-- behind, they spoil four Ticks in a row.
local PAIRS, seen = {}, {}
for x = 0, 6 do for _, y in ipairs({ 0, x, x + 1, x + 2, x + 3 }) do for _, p in ipairs({ { x, y }, { y, x } }) do
	local k = p[1] * 100 + p[2]
	if not seen[k] then seen[k] = true ; PAIRS[#PAIRS + 1] = p end
end end end
-- Up to the Tick of the button.
local LONG = {}
for x = 0, 14 do LONG[#LONG + 1] = { x, 0 } ; LONG[#LONG + 1] = { x, x + 2 } end
local STRENGTH = { [0] = "弱", "中", "強" }
-- How many of them were taken on the Tick before the dummy can act, and the first few that were not.
local function every(set, sc, step)
	local ok, all, lost, list = 0, 0, {}, sc.list or PAIRS
	for shift = 0, 3 do
		local at = start_of(set, sc, shift)
		for i = 1, #list, step or 1 do
			local x, y = list[i][1], list[i][2]
			with_waits(set, sc, shift, at, x, y)
			local m = motion(at, scene.free - 1):gsub("^5", "")
			all = all + 1
			if cmd[1] == scene.free - 1 and m == table.concat(cmd.steps) then ok = ok + 1
			elseif #lost < 4 then lost[#lost + 1] = shift .. ":" .. x .. "/" .. y .. " " .. m .. " " .. tostring(cmd[1] and cmd[1] - scene.free) end
		end
	end
	return ok .. "/" .. all .. (#lost > 0 and "  " .. table.concat(lost, ", ") or "")
end
local function full(step, list) local n = 4 * floor((#(list or PAIRS) - 1) / (step or 1) + 1) return n .. "/" .. n end

-- ---------------------------------------------------------------------------
T.print("[1] ガードの後の 41236+弱P: 待ちが残り何 Tick でも、動ける 1 つ前の Tick に成立する")
for s = 0, 2 do eq(STRENGTH[s] .. "攻撃", every(COMMAND, { s = s }, 2), full(2)) end
eq("中攻撃、フレームの境目が Tick の途中", every(COMMAND, { s = 1, edge = true }), full())

-- ---------------------------------------------------------------------------
T.print("[2] 後ろを長く入れるのは、要るときだけ")
do
	local t = {}
	for s = 0, 2, 2 do for shift = 0, 3 do
		local at = start_of(COMMAND, { s = s }, shift)
		with_waits(COMMAND, { s = s }, shift, at, 0, 0)
		local _, idle = motion(at + 1, scene.free - 1)
		with_waits(COMMAND, { s = s }, shift, at, 12, 0)
		local _, long = motion(at + 1, scene.free - 1)
		local more = {}
		for x = 1, 5 do
			with_waits(COMMAND, { s = s }, shift, at, x, 0)
			local _, n = motion(at + 1, scene.free - 1)
			if n > idle then more[#more + 1] = x end
		end
		t[idle .. " " .. long .. " [" .. table.concat(more, " ") .. "]"] = true
	end end
	local u = {}
	for k in pairs(t) do u[#u + 1] = k end
	table.sort(u)
	eq("待ち無し / 残り 12 のときの後ろの Tick 数 [長くなる残り]", table.concat(u, " | "), "1 1 [1 2]")
end

-- ---------------------------------------------------------------------------
T.print("[3] ほかのコマンドとダッシュは、待ちが何でもこれまでと同じ入力")
-- 1 to 16 Ticks left: past the last direction of each. 360 has Back in the middle of it.
for _, m in ipairs({ { 7, "236" }, { 8, "214" }, { 10, "63214" }, { 11, "623" }, { 13, "360" }, { 1, "方向なし" }, { 15, "前ダッシュ" }, { 17, "後ろダッシュ" } }) do
	local same, all = 0, 0
	local set = { counter_attack_stick = m[1], counter_attack_button = m[1] >= 15 and 1 or 2 }
	for shift = 0, 3 do
		local at = start_of(set, { s = 2 }, shift)
		with_waits(set, { s = 2 }, shift, at, 0, 0)
		local ref = lines(at + 1, scene.free + 2)
		for x = 1 + shift, 16, 4 do
			with_waits(set, { s = 2 }, shift, at, x, x + 2)
			all = all + 1
			if lines(at + 1, scene.free + 2) == ref then same = same + 1 end
		end
	end
	eq(m[2], same, all)
end

-- ---------------------------------------------------------------------------
T.print("[4] ほかの種類の反撃と、AG で終わるガード")
eq("カウンター・入力指定", every(with(COMMAND, { guard_action = 8 }), { s = 2 }, 3), full(3))
eq("アクションステップ", every({ guard_action = 11, action_sequences = { reversal = { ["12"] = { version = 1, steps = {
	{ action = "sp.C>R", button = "LP", wait = -1 } } } } } }, { s = 2 }, 3), full(3))
-- 46 as a second motion command is made up: once the second direction is in, the waits are
-- not asked any more.
eq("後ろから始まる別のコマンドの待ちが、途中で切れる", every(COMMAND, { s = 2, other = { 4, 6 }, list = LONG }), full(1, LONG))
eq("AG で終わるガード", every(COMMAND, { s = 2, push = 4, over = 20 }, 3), full(3))
for _, over in ipairs({ 6, 12, 16, 20, 22 }) do
	eq("P1 の攻撃が先に終わり、後ろを離した後 " .. over, every(COMMAND, { s = 2, over = over }, 3), full(3))
end

-- ---------------------------------------------------------------------------
T.print("[5] 開始前のランダム待ち")
do
	local real = math.random
	math.random = function(_, b) return b == nil and 0 or 9 end
	local set, sc = with(COMMAND, { random_start_wait = 20 }), { s = 0, after = 16 }
	local ok, all, late, lost = 0, 0, {}, {}
	play(set, sc, 0)
	local at = scene.free
	for _, p in ipairs(PAIRS) do
		with_waits(set, sc, 0, at, p[1], p[2])
		all = all + 1
		if cmd[1] ~= nil then ok = ok + 1 ; late[cmd[1] - scene.free] = true
		elseif #lost < 4 then lost[#lost + 1] = p[1] .. "/" .. p[2] end
	end
	math.random = real
	local u = {}
	for k in pairs(late) do u[#u + 1] = k end
	table.sort(u)
	eq("待ちが残り何 Tick でも成立する", ok .. (#lost > 0 and "  " .. table.concat(lost, ", ") or ""), tostring(all))
	eq("  ボタンの Tick (引いた待ちは 9)", table.concat(u, " "), "8 9 10 11 12")
end

T.print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
