-- AFTER AIR GUARD: GUARD ACTION TYPE ANSWERS A GUARD IN THE AIR AS WELL
-- (scripts/guardCancel.lua GA.air_*, actionSequenceRunner.lua start_at), v11.7.45.
--
-- The user, 2026-12-30: a counter after a guard in the air. Until then no kind of
-- guard action answered one: such a guard opens none of the windows the arms read.
--
-- The whole tool (whole_tool.lua) with the parts of the game that decide the Tick:
-- the guard in the air as it was measured (VSAV_MEMORY_NOTES, "空中ガード"), the
-- fall, the landing, the pad into P2's input word, the two dash recognisers and the
-- command matcher.
-- Measured in the game before it was written here: 15 characters at two speeds,
-- the press on the first Tick the dummy can act, or the landing's.
--
--   [1] In the Air: the button goes in on the first Tick the dummy can act, for a
--       normal, a command, steps and patterns, on all four ways the frames of
--       turbo 3 fall on the Ticks; a projectile's guard is over five Ticks in
--   [2] On Landing: on the Tick the dummy is back on the ground
--   [3] No Action (the default), a guard cancel and the push blocks: nothing
--   [4] recordings and Character Specific, which are no input list
--   [5] Guards Before Action, the chance, Random Start Wait, Button Wait
--   [6] another contact while the answer waits; the action switched, a state loaded
--   [7] the Pose while it waits, and a first direction that is down already
--   [8] a guard on the ground is answered as before, whatever the row says
--   [9] the row
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_after_air_guard.lua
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
local FLOOR, AY = 0x28, -0x6800 / 0x10000
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08,
	["P2 Weak Punch"] = 0x0100, ["P2 Medium Punch"] = 0x0200, ["P2 Strong Punch"] = 0x0400,
	["P2 Weak Kick"] = 0x1000, ["P2 Medium Kick"] = 0x2000, ["P2 Strong Kick"] = 0x4000 }
local now, pad, scene, p2, log, was, also = 0, {}, nil, nil, {}, 0, nil
local dashes = {}
T.on_joypad = function(t) pad = t end
local function state(a, b, c) wb(P2 + 5, a) ; wb(P2 + 6, b) ; wb(P2 + 7, c) end
local function place()
	wd(P2 + 0x14, floor(p2.y * 0x10000)) ; wd(P2 + 0x44, floor(p2.vy * 0x10000)) ; wd(P2 + 0x4C, floor(AY * 0x10000))
end
-- scene: { { Tick, hitstop, "guard" / "hit" }, ..., y = height of the contacts, vy = the
--          jump's speed at them, which stands in memory until the stun ends,
--          up, over = the Ticks of P1's normal before the contact (5) and after it (19),
--          p1 = false for a projectile: nothing of P1's to guard is left standing,
--          ground_at = the Tick of a normal guarded on the ground, after the landing }
local function air(n)
	if n == 0 then wb(P2 + 0x38, 1) ; state(0, 6, 2) ; place() end
	if scene.ground_at ~= nil and n >= scene.ground_at then return T.hit(P1, P2, n - scene.ground_at, true) end
	for _, c in ipairs(scene) do
		if scene.p1 ~= false then                -- P1's normal: Back is held for it
			if n == c[1] - (scene.up or 5) then wb(P1 + 6, 0x0A) ; wb(P1 + 7, 2) ; wb(P1 + 0x105, 1) ; T.ROM[CEL1 + 0x17] = 0
			elseif n == c[1] + (scene.over or 19) then wb(P1 + 6, 0) ; wb(P1 + 7, 0) ; wb(P1 + 0x105, 0) ; T.ROM[CEL1 + 0x17] = 0xFF end
		end
		if n == c[1] then
			p2.k, p2.stop, p2.hit, p2.at = 0, c[2], c[3] == "hit", "stun"
			p2.contact, p2.free, p2.land = n, nil, nil
			state(2, 0, 0)
			wb(P2 + 0x5C, c[2]) ; wb(P2 + 0x54, p2.hit and 0x40 or 0xFF) ; wb(P2 + 0x140, p2.hit and 0 or 0x12)
			return
		end
	end
	if p2.at == "stun" then
		p2.k = p2.k + 1
		if p2.k == 1 then wb(P2 + 7, 2) return end     -- $5C reads the same here as at the contact
		if p2.k <= p2.stop + 1 then
			wb(P2 + 0x5C, p2.stop + 1 - p2.k)
			if p2.k == p2.stop + 1 then state(2, 2, 0) end
			return
		end
		p2.at, p2.vy = "fall", 1
		if not p2.hit then p2.free = n ; state(0, 6, 2) ; wb(P2 + 0x54, 0) ; wb(P2 + 0x140, 0) end
		place()
	elseif p2.at == "fall" then
		p2.vy = p2.vy + AY
		p2.y = p2.y + p2.vy
		if p2.vy < 0 and p2.y < FLOOR then
			p2.y, p2.vy, p2.at, p2.land = FLOOR, 0, "land", n
			wb(P2 + 0x38, 0)
			if p2.hit then state(2, 2, 6) ; wb(P2 + 0x140, 0x0A) ; wb(P2 + 0x1A7, 1) else state(0, 6, 4) end
		end
		place()
	elseif p2.at == "land" then
		if p2.hit then
			if n < p2.land + 27 then wb(P2 + 0x1A7, n - p2.land + 1)
			else p2.at = "stand" ; state(0, 0, 0) ; wb(P2 + 0x1A7, 0) ; wb(P2 + 0x140, 0) ; wb(P2 + 0x54, 0) ; wb(P2 + 0x174, 6) end
		elseif n == p2.land + 8 then p2.at = "stand" ; state(0, 0, 0) end
	end
end
T.script = function(n)
	now = n
	if scene.ground then scene.ground(n) else air(n) end
	if also ~= nil then also(n) end
	local word = 0
	for k, b in pairs(BITS) do if pad[k] then word = word + b end end
	ww(0xFF8B94, word)
end
local function has(v, b) return floor(v / b) % 2 == 1 end
-- The command matcher (ROM 0x029F4A) for the same directions with a punch and with a kick,
-- each in a block of its own: +0 what it waits for (0 the first direction, 2 the next, 4
-- the button), +1 twice the directions taken, +4 the Ticks left, 14 to 19 of them drawn at
-- every direction (all by cmd.draw, if a test sets it). A direction counts held or pressed,
-- one out of turn is let pass. On the last Tick nothing is read, and the command starts over.
local CMD = { P2 + 0x318, P2 + 0x328 }
local cmd = {}
local function matcher(n)
	for i, b in ipairs(CMD) do
		local st, at = rb(b), rb(b + 1) / 2
		if st ~= 0 then wb(b + 4, rb(b + 4) - 1) end
		if st ~= 0 and rb(b + 4) == 0 then wb(b, 0)
		else
			if st == 0 then at = 0 end
			if st ~= 4 and log[n].lev == cmd.steps[at + 1] then
				st = (at + 1 == #cmd.steps) and 4 or 2
				wb(b, st) ; wb(b + 1, 2 * (at + 1)) ; wb(b + 4, 14 + (cmd.draw or (n + 3 * i) % 6))
			end
			if st == 4 and floor(log[n].new / ((i == 1) and 1 or 0x10)) % 8 ~= 0 then cmd[i] = n ; wb(b, 0) end
		end
	end
end
-- What goes in on the Tick is what the hook leaves in the word: the held word and
-- the edges, then the dash recognisers (ROM 0x02A4C8).
T.late = function(n)
	local word, edge = rb(0xFF8B94) * 0x100 + rb(0xFF8B95), 0
	for i = 0, 15 do if has(word, 2 ^ i) and not has(was, 2 ^ i) then edge = edge + 2 ^ i end end
	local right = rb(P2 + 0x0B) ~= 0             -- facing right: forward is the right
	-- The held lever as the game keeps it, turned to the facing: 1 Back, 2 Forward (ROM 0x02218E).
	ww(P2 + 0x122, (right and has(word, 1) ~= has(word, 2)) and word + (has(word, 1) and 1 or -1) or word)
	ww(P2 + 0x126, edge)
	was = word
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
			elseif has(edge, b) then dashes[#dashes + 1] = n ; wb(r, 0)
			elseif edge % 16 ~= 0 then wb(r, 0) end
		end
	end
	-- The lever as a number pad reads it, facing right.
	local x = (has(word, 1) and 1 or 0) - (has(word, 2) and 1 or 0)
	if not right then x = -x end
	log[n] = { lev = 5 + x + 3 * ((has(word, 8) and 1 or 0) - (has(word, 4) and 1 or 0)), btn = floor(word / 0x100),
	           new = floor(edge / 0x100), can = rb(P2 + 5) == 0 }
	if cmd.steps ~= nil then matcher(n) end
	if cmd.over == nil and now > 30 and player_objects[2].pending_input_sequence ~= nil then cmd.over = n end
end

T.match(0x01, 0x05)
scene, p2 = { ground = function() end }, {}
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

-- The move Character Specific writes, and the state it was written over.
local pokes = {}
T.on_write = function(_, a, v)
	if a == P2 + 6 and v ~= 0 then
		pokes[#pokes + 1] = { at = now, stands = rb(P2 + 5) == 0 and rb(P2 + 0x38) == 0 and (rb(P2 + 6) == 0 or rb(P2 + 6) == 4) }
	end
end
local STEP = { { action = "atk", lever = "none", button = "LP", wait = -1 } }
local takes                                      -- the takes begun: the last Tick before the frame, and before the one ahead of it
local function fresh(set, sc)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	GA.csp_due, GA.air_run, GA.air_take = nil, false, false
	globals.macroLua.stop_all_playback()
	globals.macroLua.playing, globals.macroLua.starting = false, false
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = 4, 5, 5
	training_settings.guard_action, training_settings.after_air_guard, training_settings.dummy_neutral = 6, 2, 1
	training_settings.counter_attack_stick, training_settings.counter_attack_button = 1, 2       -- LP
	training_settings.p2_reversal_list, training_settings.gc_button, training_settings.pb_type = 2, 2, 2
	training_settings.pb_type_rec = 2
	training_settings.action_sequences = { reversal = { ["5"] = { version = 1, steps = STEP } } }
	training_settings.action_patterns = { reversal = { ["5"] = { version = 1, items = { { name = "a", use = true, steps = STEP } } } } }
	for k, v in pairs(set or {}) do training_settings[k] = v end
	T.match(0x01, 0x05)
	scene, now, pad, was, also, log, pokes, takes, dashes = sc, 0, {}, 0, nil, {}, {}, {}, {}
	cmd = {}
	for _, r in ipairs({ 0xFF89F0, 0xFF89F8, CMD[1], CMD[2] }) do wb(r, 0) ; wb(r + 4, 0) end
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0)
	if sc.ground == nil then
		p2 = { y = sc.y or 0x28 + 70, vy = sc.vy or 2, at = "jump" }
	end
end
local function run(to)
	local a, b = now, now
	while now < to do
		local c = now
		T.step()
		-- macro.lua hands its state out at the top of a frame: a take shows in the one after.
		local m = globals.macroLua
		if m.playing == true or m.starting == true then
			if not takes.on then takes[#takes + 1] = { at = b, prev = a } end
			takes.on = true
		else takes.on = false end
		a, b = b, c
	end
end
-- One take, begun in the first frame that finds Tick n's state.
local function took(n) return #takes == 1 and takes[1].prev < n and takes[1].at >= n end
-- The Ticks a punch or kick was newly pressed on, counted from `from`.
local function presses(from)
	local t = {}
	for n = 0, now do if log[n] ~= nil and log[n].new ~= 0 then t[#t + 1] = n - (from or 0) end end
	return table.concat(t, " ")
end
-- The directions of the Ticks before n, each once, up to the last neutral.
local function motion(n)
	local t, last = {}, nil
	for k = n, 0, -1 do
		local l = log[k] ~= nil and log[k].lev or 5
		if l == 5 then break end
		if l ~= last then table.insert(t, 1, l) ; last = l end
	end
	return table.concat(t)
end
local AIR, LAND = 2, 3
-- One guard at Tick 30 with the hitstop given, on the four shifts. what: "free" or
-- "land", the Tick the presses are counted from.
local function four(set, stop, what, more)
	local t = {}
	for shift = 0, 3 do
		local sc = { { 30 + shift, stop or 11, "guard" } }
		for k, v in pairs(more or {}) do sc[k] = v end
		fresh(set, sc)
		run(130)
		t[#t + 1] = "+" .. presses(p2[what])
	end
	return table.concat(t, " ")
end
local ZERO = "+0 +0 +0 +0"
local function with(a, b) local t = {} for k, v in pairs(a) do t[k] = v end for k, v in pairs(b or {}) do t[k] = v end return t end

local LP, QCF, DP = { counter_attack_stick = 1 }, { counter_attack_stick = 7 }, { counter_attack_stick = 11 }

-- ---------------------------------------------------------------------------
T.print("[1] 空中で反撃: 動ける最初の Tick に押す")
fresh(LP, { { 30, 11, "guard" } })
run(100)
eq("模擬のゲーム: 動けるのは接触の 13 Tick 後", p2.free - 30, 13)
for _, s in ipairs({ { 11, "ジャンプ攻撃" }, { 5, "硬直が短い攻撃" } }) do
	eq(s[2] .. "、弱P", four(LP, s[1], "free"), ZERO)
	eq(s[2] .. "、236+弱P", four(QCF, s[1], "free"), ZERO)
	eq("  押すまでの方向", motion(p2.free):sub(-3), "236")
	eq(s[2] .. "、623+弱P", four(DP, s[1], "free"), ZERO)
	eq("  押すまでの方向", motion(p2.free):sub(-3), "623")
end
eq("飛び道具 (5 Tick で動ける)、弱P", four(LP, 3, "free", { p1 = false }), ZERO)
eq("カウンター・入力指定", four(with(LP, { guard_action = 8 }), 11, "free"), ZERO)
eq("アクションステップ", four({ guard_action = 11 }, 11, "free"), ZERO)
eq("アクションパターン", four({ guard_action = 12 }, 11, "free"), ZERO)

-- ---------------------------------------------------------------------------
T.print("[2] 着地で反撃: 地上に戻った Tick に押す")
for _, y in ipairs({ 70, 20 }) do
	local h = { y = FLOOR + y }
	eq("高さ " .. y .. "、弱P", four(with(LP, { after_air_guard = LAND }), 11, "land", h), ZERO)
	eq("高さ " .. y .. "、236+弱P", four(with(QCF, { after_air_guard = LAND }), 11, "land", h), ZERO)
	eq("  押すまでの方向", motion(p2.land), "236")
end
-- Guarded low, the dummy lands a few Ticks after the stun and a command starts inside it.
-- The ES Soul Fist, three hits on the way down, was answered in the air by Bishamon.
do
	local n, bad = 0, {}
	for _, y in ipairs({ 0, 8, 30 }) do for _, m in ipairs({ { 7, "236" }, { 9, "4123" } }) do for _, vy in ipairs({ -6, 5 }) do
		local got = four({ counter_attack_stick = m[1], after_air_guard = LAND }, 11, "land", { y = FLOOR + y, vy = vy })
		if got == ZERO and motion(p2.land):sub(-#m[2]) == m[2] then n = n + 1
		else bad[#bad + 1] = y .. "/" .. vy .. " " .. m[2] .. ": " .. got .. " " .. motion(p2.land) end
	end end end
	eq("低い位置でガード、コマンド: 硬直の中から入れ始める", n .. (n < 12 and "  " .. table.concat(bad, " | "):sub(1, 300) or ""), "12")
end
-- The command begins with the Back the guard holds, on either side of P1.
for _, side in ipairs({ "右", "左" }) do
	local ok, all = 0, 0
	for draw = 0, 5 do for shift = 0, 3 do
		fresh({ counter_attack_stick = 9, after_air_guard = LAND }, { { 30 + shift, 11, "guard" } })
		cmd.steps, cmd.draw = { 4, 1, 2, 3 }, draw
		if side == "左" then                     -- the two change places
			for i, b in ipairs({ P2, P1 }) do ww(b + 0x10, i == 1 and 0x250 or 0x2B0) ; wb(b + 0x0B, 2 - i) ; wb(b + 0x120, 2 - i) end
		end
		run(96)
		all = all + 1
		if cmd[1] == p2.land then ok = ok + 1 end
	end end
	eq("41236、ダミーが" .. side .. "側", ok .. "/" .. all, "24/24")
end
eq("カウンター・入力指定", four(with(LP, { guard_action = 8, after_air_guard = LAND }), 11, "land"), ZERO)
eq("アクションステップ", four({ guard_action = 11, after_air_guard = LAND }, 11, "land"), ZERO)
eq("アクションパターン", four({ guard_action = 12, after_air_guard = LAND }, 11, "land"), ZERO)
-- Button Wait is the button's: with none, nothing waits. The shipped setting is Auto,
-- when to attack out of the dash, and Morrigan's began 12 Ticks after the landing.
for _, m in ipairs({ { 15, "Forward Dash" }, { 17, "Back Dash" } }) do for _, d in ipairs({ -1, 0, 6 }) do
	local t = {}
	for shift = 0, 3 do
		fresh({ counter_attack_stick = m[1], counter_attack_button = 1, gc_delay = d, after_air_guard = LAND }, { { 30 + shift, 11, "guard" } })
		run(130)
		t[#t + 1] = "+" .. (#dashes == 1 and dashes[1] - p2.land or "?")
	end
	eq(m[2] .. "、ボタンなし、ボタンまでの待ち " .. (d < 0 and "自動" or d), table.concat(t, " "), ZERO)
end end

-- ---------------------------------------------------------------------------
T.print("[3] 出さない設定")
do
	local n, all = 0, 0
	for ga = 1, 12 do
		fresh({ guard_action = ga, after_air_guard = 1 }, { { 30, 11, "guard" } })
		run(120)
		all = all + 1
		if presses() == "" and #pokes == 0 and #takes == 0 and runner.pending_count() == 0 then n = n + 1 end
	end
	eq("反撃しない (初期値): 何も出ない種類", n, all)
	local t = {}
	for _, ga in ipairs({ 2, 3, 10 }) do for _, v in ipairs({ AIR, LAND }) do
		fresh({ guard_action = ga, after_air_guard = v }, { { 30, 11, "guard" } })
		run(120)
		t[#t + 1] = presses() .. #pokes .. #takes
	end end
	eq("ガードキャンセル・AG・AGの後に録画を再生は、地上のガードだけ", table.concat(t, " "), "00 00 00 00 00 00")
	eq("0%: 何も出ない", four(with(LP, { gc_freq = 1 }), 11, "free"), "+ + + +")
end

-- ---------------------------------------------------------------------------
T.print("[4] 録画と、必殺技")
for _, ga in ipairs({ { 5, "リバーサル・録画を再生" }, { 9, "カウンター・録画を再生" } }) do
	local a, l = {}, {}
	for shift = 0, 3 do
		fresh({ guard_action = ga[1] }, { { 30 + shift, 11, "guard" } })
		run(60)
		a[#a + 1] = took(p2.free) and "空中" or "NG"
		fresh({ guard_action = ga[1], after_air_guard = LAND }, { { 30 + shift, 11, "guard" } })
		run(130)
		l[#l + 1] = took(p2.land) and "着地" or "NG"
	end
	eq(ga[2] .. ": 動けるようになった次のフレームに始まる", table.concat(a, " ") .. " / " .. table.concat(l, " "), "空中 空中 空中 空中 / 着地 着地 着地 着地")
end
for _, ga in ipairs({ { 4, "リバーサル・必殺技" }, { 7, "カウンター・必殺技" } }) do
	local t = {}
	for _, v in ipairs({ AIR, LAND }) do for shift = 0, 3, 3 do
		fresh({ guard_action = ga[1], after_air_guard = v }, { { 30 + shift, 11, "guard" } })
		run(130)
		t[#t + 1] = (pokes[1] ~= nil and pokes[1].stands) and "+" .. pokes[1].at - p2.land or "NG"
	end end
	eq(ga[2] .. ": 着地して立った Tick (着地の 8 Tick 後)", table.concat(t, " "), "+8 +8 +8 +8")
end

-- ---------------------------------------------------------------------------
T.print("[5] ほかの設定との組み合わせ")
do
	local two = { { 30, 11, "guard" }, { 60, 11, "guard" }, y = FLOOR + 200 }
	fresh(with(LP, { guards_before_action = 2 }), two)
	run(140)
	eq("反撃までのガード数 2: 2 回目のガードの後だけ", presses(60), "13")
	fresh(with(LP, { guards_before_action = 3 }), two)
	run(140)
	eq("  3 なら出ない", presses(), "")
	-- A hit guarded inside the stun of the one before it is a chance of its own.
	local t = {}
	for gap = 4, 11, 7 do
		fresh(with(LP, { guards_before_action = 2 }), { { 30, 11, "guard" }, { 30 + gap, 11, "guard" } })
		run(120)
		t[#t + 1] = "+" .. presses(p2.free)
	end
	eq("  2 回目が 1 回目の硬直の中でも、2 なら出る", table.concat(t, " "), "+0 +0")
	local real = math.random
	math.random = function(_, b) return b == nil and 0 or 9 end
	eq("開始前のランダム待ち 9: 空中", four(with(LP, { random_start_wait = 20 }), 11, "free"), "+9 +9 +9 +9")
	eq("  着地", four(with(QCF, { random_start_wait = 20, after_air_guard = LAND }), 11, "land"), "+9 +9 +9 +9")
	math.random = real
	for _, m in ipairs({ { LP, "弱P" }, { QCF, "236+弱P" } }) do
		eq("ボタンまでの待ち 6、" .. m[2] .. ": 空中", four(with(m[1], { gc_delay = 6 }), 11, "free"), "+6 +6 +6 +6")
		eq("  着地", four(with(m[1], { gc_delay = 6, after_air_guard = LAND }), 11, "land"), "+6 +6 +6 +6")
	end
end

-- ---------------------------------------------------------------------------
T.print("[6] 待っている間に、ほかのことが起きる")
do
	local t = {}
	for gap = 14, 22, 4 do
		fresh(with(LP, { after_air_guard = LAND }), { { 30, 11, "guard" }, { 30 + gap, 11, "guard" } })
		run(140)
		t[#t + 1] = "+" .. presses(p2.land)
	end
	eq("着地前にもう一度ガード: 2 回目の着地に 1 回だけ", table.concat(t, " "), "+0 +0 +0")
	t = {}
	-- 11 and 12: the command of the first is half in.
	for _, gap in ipairs({ 11, 12 }) do
		fresh(QCF, { { 30, 11, "guard" }, { 30 + gap, 11, "guard" } })
		run(140)
		-- A frame that saw the second contact late lets the last entry go in, into its stun.
		local n = 0
		for _, l in pairs(log) do if l.new ~= 0 and l.can then n = n + 1 end end
		t[#t + 1] = n .. (log[p2.free].new ~= 0 and " +0 " or " - ") .. motion(p2.free):sub(-3)
	end
	eq("コマンドの途中でもう一度ガード: 2 回目の後に、最初から入れ直す", table.concat(t, " / "), "1 +0 236 / 1 +0 236")
	-- To the game, the command that was broken into is still waiting for its next direction. In
	-- the game that wait ended on the Tick the next answer pressed, after guards 12 Ticks apart.
	local ok, bad = 0, {}
	for _, m in ipairs({ { 7, { 2, 3, 6 }, "236" }, { 9, { 4, 1, 2, 3 }, "41236" } }) do
		for _, c in ipairs({ { AIR, 11 }, { AIR, 12 }, { AIR, 13 }, { LAND, 27 } }) do for _, draw in ipairs({ 0, 1, 4 }) do for shift = 0, 3 do
			fresh({ counter_attack_stick = m[1], after_air_guard = c[1] }, { { 30 + shift, 11, "guard" }, { 30 + shift + c[2], 11, "guard" }, y = FLOOR + 30 })
			cmd.steps, cmd.draw = m[2], draw
			run(c[1] == AIR and 64 or 96)
			local at = p2[c[1] == AIR and "free" or "land"]
			if cmd[1] == at and presses(at):match("(%S+)$") == "0" then ok = ok + 1 else bad[#bad + 1] = m[3] .. (c[1] == AIR and " 空中 " or " 着地 ") .. c[2] .. "/" .. 14 + draw end
		end end end
	end
	eq("  1 回目のコマンドの待ちが残っていても、成立する", ok .. (#bad > 0 and "  " .. table.concat(bad, ", "):sub(1, 200) or ""), "96")
	-- Not at the price of the next answer: a projectile's stun, 5 Ticks, is short for its command.
	t = {}
	for shift = 0, 3 do
		fresh({ counter_attack_stick = 11, after_air_guard = AIR }, { { 30 + shift, 3, "guard" }, { 34 + shift, 3, "guard" }, y = FLOOR + 30 })
		run(60)
		local n = p2.free
		while n < 60 and log[n].new == 0 do n = n + 1 end
		t[#t + 1] = "+" .. n - p2.free
	end
	eq("  飛び道具の短い硬直では、そのために遅らせない", table.concat(t, " "), "+1 +0 +0 +0")
	t = {}
	for _, v in ipairs({ AIR, LAND }) do for _, m in ipairs({ LP, QCF }) do
		fresh(with(m, { guard_action = 8, after_air_guard = v }), { { 30, 11, "guard" }, { v == AIR and 40 or 46, 11, "hit" } })
		run(140)
		t[#t + 1] = "[" .. presses() .. "]"
	end end
	eq("食らったら取りやめる", table.concat(t, " "), "[] [] [] []")
	t = {}
	for _, ga in ipairs({ 1, 9, 4 }) do
		fresh(with(LP, { after_air_guard = LAND }), { { 30, 11, "guard" } })
		run(46)
		training_settings.guard_action = ga
		run(140)
		t[#t + 1] = presses() .. "[" .. #takes .. #pokes .. "]"
	end
	for _, ga in ipairs({ 9, 4 }) do
		fresh({ guard_action = ga, after_air_guard = LAND }, { { 30, 11, "guard" } })
		run(46)
		training_settings.guard_action = 6
		run(140)
		t[#t + 1] = presses() .. "[" .. #takes .. #pokes .. "]"
	end
	eq("反撃の種類を変えたら、前の種類の分は出ない", table.concat(t, " "), "[00] [00] [00] [00] [00]")
	t = {}
	for _, ga in ipairs({ 9, 4 }) do
		fresh({ guard_action = ga, after_air_guard = LAND }, { { 30, 11, "guard" } })
		run(46)
		training_settings.guard_action = 6
		run(50)
		training_settings.guard_action = ga
		run(140)
		t[#t + 1] = "[" .. #takes .. #pokes .. "]"
	end
	eq("  元の種類に戻しても、出ない", table.concat(t, " "), "[00] [00]")
	-- Once the answer is in, the rest of its list is a run like any other: a guard on
	-- the ground in the middle of a later step's command leaves that command alone.
	t = {}
	for _, at in ipairs({ 75, 77 }) do                   -- the contact is five Ticks on
		fresh({ guard_action = 11, after_air_guard = LAND, action_sequences = { reversal = { ["5"] = { version = 1, steps = {
			{ action = "atk", lever = "none", button = "LP", wait = -1 }, { action = "sp.Soul Fist", button = "HP", wait = 20 } } } } } },
			{ { 30, 11, "guard" }, ground_at = at })
		run(70)
		training_settings.gc_freq = 1
		run(115)
		t[#t + 1] = presses(p2.land)
	end
	eq("1 ステップ目が出た後、地上でガード: 入力の途中のステップは最後まで", table.concat(t, " / "), "0 20 / 0 20")
	t = {}
	for _, ga in ipairs({ 6, 9, 4 }) do
		fresh(with(LP, { guard_action = ga, after_air_guard = LAND }), { { 60, 11, "guard" } })
		run(20)
		savestate.save(7)
		run(80)                                      -- guarded, and waiting for the landing
		local keep = now
		savestate.load(7)
		-- The state is from before the guard; P2 stands in it, and no attack comes.
		scene, p2, log, pokes, takes = { ground = function() end }, {}, {}, {}, {}
		wb(P2 + 0x38, 0) ; state(0, 0, 0)
		now = 0
		run(keep + 40)
		t[#t + 1] = presses() .. "[" .. #takes .. #pokes .. "]"
	end
	eq("待っている間に状態を復元したら、何も残らない", table.concat(t, " "), "[00] [00] [00]")
end

-- ---------------------------------------------------------------------------
T.print("[7] レバー方向")
do
	-- Up or Back on the Ticks between the landing's and the press, and Up again after it.
	local function held(pose, v)
		fresh(with(LP, { after_air_guard = v, gc_delay = 6, dummy_neutral = pose }), { { 30, 11, "guard" } })
		run(130)
		local up, back = 0, 0
		for n = p2.land + 1, p2.land + 5 do
			if log[n].lev > 6 then up = up + 1 end
			if log[n].lev % 3 == 1 then back = back + 1 end
		end
		local after = 0
		for n = p2.land + 12, p2.land + 30 do if log[n].lev > 6 then after = after + 1 end end
		return up .. " " .. back .. " " .. (after > 10 and "上" or "-")
	end
	eq("上: ボタンまで地上で待つ (上・後ろの Tick 数、その後)", held(8, LAND), "0 0 上")
	eq("斜め後ろ上: 上だけを抜く", held(7, LAND), "0 5 上")
	eq("  反撃しないときは、いつもどおり跳ぶ", held(7, 1), "5 5 上")
	-- A first direction that is held already, or was a moment ago - Back by the guard - is
	-- the command's first to the game, which lets go of it 14 to 19 Ticks later. Whatever
	-- is left of the two waits when the command goes in (0: it starts over just then), the
	-- command is taken on the first Tick, and Down is pressed once: twice is a command too.
	for _, m in ipairs({ { "41236+弱P、空中、後ろを入れたまま", 9, { 4, 1, 2, 3 }, AIR, 8 },
	                     { "41236+弱P、空中、後ろを離した後", 9, { 4, 1, 2, 3 }, AIR, 8, 3 },
	                     { "41236+弱P、着地、後ろを入れたまま", 9, { 4, 1, 2, 3 }, LAND, 7 },
	                     { "236+弱P、空中、下を入れたまま", 7, { 2, 3, 6 }, AIR, 3 } }) do
		local at, n, lost, downs = nil, 0, {}, 0
		for x = -1, 6 do for y = 0, (x < 0) and 0 or 6 do
			fresh({ counter_attack_stick = m[2], after_air_guard = m[4], dummy_neutral = m[5] }, { { 40, 11, "guard" }, over = m[6] })
			cmd.steps = m[3]
			also = function(t)
				if t ~= at then return end
				for i, left in ipairs({ x, y }) do wb(CMD[i], left > 0 and 2 or 0) ; wb(CMD[i] + 1, 2) ; wb(CMD[i] + 4, left) end
			end
			run(m[4] == AIR and 56 or 90)
			local free = p2[(m[4] == AIR) and "free" or "land"]
			if x < 0 then at = cmd.over          -- the Tick it goes in on
			else
				if cmd[1] == free then n = n + 1 else lost[#lost + 1] = x .. "/" .. y end
				local k = 0
				for t = at, free do if log[t].lev < 4 and log[t - 1].lev > 3 then k = k + 1 end end
				downs = math.max(downs, k)
			end
		end end
		eq(m[1] .. ": 待ちが残り何 Tick でも成立する", n .. (n < 49 and " " .. table.concat(lost, " "):sub(1, 90) or ""), "49")
		eq("  下を押す回数", downs, m[5] == 3 and 0 or 1)
	end
	-- Free five Ticks after the contact, there is no Tick to give away: two directions
	-- of two Ticks each, and the frame has to see the contact on the Tick after it.
	fresh(QCF, { { 31, 3, "guard" }, p1 = false })
	run(100)
	eq("飛び道具、236+弱P: 離すものが無いので、最初の Tick に間に合う", presses(p2.free) .. " " .. motion(p2.free), "0 236")
end

-- ---------------------------------------------------------------------------
T.print("[8] 地上のガードは、これまでどおり")
do
	local same, all, some = 0, 0, 0
	for _, ga in ipairs({ 2, 3, 4, 5, 6, 8, 11 }) do
		local ref
		for v = 1, 3 do
			fresh(with(QCF, { guard_action = ga, after_air_guard = v }),
				{ ground = function(n) if n >= 25 and n < 70 then T.hit(P1, P2, n - 25, true) end end })
			run(110)
			local t = {}
			for n = 0, 105 do t[#t + 1] = log[n].lev .. "." .. log[n].btn end
			t[#t + 1] = #takes .. " " .. #pokes
			local s = table.concat(t, " ")
			if v == 1 then ref = s ; if presses() ~= "" or #takes + #pokes > 0 then some = some + 1 end
			else all = all + 1 ; if s == ref then same = same + 1 end end
		end
	end
	eq("7 種類とも、何かが出る", some, 7)
	eq("  設定を変えても入力は同じ", same, all)
end

-- ---------------------------------------------------------------------------
T.print("[9] メニュー")
do
	local row, before, after
	menuModule.guiRegister()
	for _, tab in ipairs(menu) do for i, e in ipairs(tab.entries) do
		if e.name == "After Air Guard" then row, before, after = e, tab.entries[i - 1], tab.entries[i + 1] end
	end end
	eq("行の位置", before.name .. " / " .. after.name, "Guards Before Action / Random Start Wait")
	local shown = {}
	for ga = 1, 12 do
		training_settings.guard_action = ga
		if not row.is_disabled() then shown[#shown + 1] = ga end
	end
	eq("行を出す種類", table.concat(shown, " "), "4 5 6 7 8 9 11 12")
	eq("初期値は「反撃しない」", shipped.after_air_guard, 1)
	eq("値", table.concat(row.list, " / "), "No Action / In the Air / On Landing")
end

T.print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
