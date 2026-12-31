-- A SPECIFIED DASH WITH NO BUTTON COMES OUT ON THE FIRST TICK
-- (scripts/guardCancel.lua GA.dash_alone / rev_alone, actionSequenceRunner.lua
-- park_rev), v11.7.45.
--
-- Input Motion = a dash, Button = None. Button Wait and Random Delay are the button's,
-- but with none chosen they moved the dash's own second tap, by the Auto number on the
-- shipped setting: after a hit, on a wake-up, and for a back dash after a guard too,
-- the dash came out late or not at all. A dash cancel never did: its reverse direction
-- went in where the second tap belongs.
--
-- The whole tool (whole_tool.lua) with the game's side of a dash added: the pad into
-- P2's input word, the two dash recognisers (ROM 0x02A4C8), and the dash itself, a
-- stretch of state $06 = 14. The same scenes in the game, 15 characters, are in
-- VSAV_MEMORY_NOTES.
--
--   [1] a dash with no button, after a guard, after a hit, on a wake-up: on the first
--       Tick the dummy can act, whatever Button Wait and Random Delay say
--   [2] a dash cancel with no button: the same dash, then the reverse direction until
--       the dash is over, and not a Tick longer
--   [3] the same through the paths that start later: Random Start Wait, Loop
--   [4] the dash is cut short, the action is switched: nothing is left down
--   [5] with a button nothing changes: the dash first, the button after its wait
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_dash_no_button.lua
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
local P1, P2, rb, wb, ww = T.P1, T.P2, T.rb, T.wb, T.ww
local runner = package.loaded["./scripts/actionSequenceRunner"]
local GA = guard_action_input

-- ---------------------------------------------------------------------------
-- The game's side.
local DASH = 24                                  -- Ticks a dash lasts here
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08,
	["P2 Weak Punch"] = 0x0100, ["P2 Medium Punch"] = 0x0200, ["P2 Strong Punch"] = 0x0400,
	["P2 Weak Kick"] = 0x1000, ["P2 Medium Kick"] = 0x2000, ["P2 Strong Kick"] = 0x4000 }
local now, pad, scene, was = 0, {}, nil, 0
local log, dashes, free, over, stunned = {}, {}, {}, nil, false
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
	ww(P2 + 0x122, word) ; ww(P2 + 0x126, edge)
	was = word
	local right = rb(P2 + 0x0B) ~= 0             -- facing right: forward is the right
	local x = (has(word, 1) and 1 or 0) - (has(word, 2) and 1 or 0)
	if not right then x = -x end
	log[n] = { way = x > 0 and "f" or x < 0 and "b" or ".", btn = floor(edge / 0x100), dash = rb(P2 + 6) == 0x14 }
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

-- P1's attack of the scene begins on Tick `at`; the contact is five Ticks on. The last
-- number: the Ticks from there until the dummy can act.
local GUARD, HIT, WAKE, QBEE = 1, 2, 3, 4
local SCENES = {
	{ "ガードの後", function(k) if k < 45 then T.hit(P1, P2, k, true) end end, 30 },
	{ "攻撃を受けた後", function(k) if k < 45 then T.hit(P1, P2, k, false) end end, 30 },
	{ "起き上がり", function(k)
		if k < 90 then T.EXCHANGES[5](k) end
		if k == 71 then wb(P2 + 6, 4) ; wb(P2 + 7, 0) end          -- its last Tick, 02 04 00 like any stun's
	end, 72 },
	-- Hers has no such Tick: 15 Ticks of $1A7, and the next one reads 00 00 02.
	{ "Q-Bee の起き上がり", function(k)
		if k < 25 then T.hit(P1, P2, k, false)
		elseif k == 25 then T.wd(P2 + 4, 0x02020602) ; wb(P2 + 0x140, 0x0A) ; wb(P2 + 0x0A, 0) ; wb(P2 + 0x1A7, 1)
		elseif k < 40 then wb(P2 + 7, 2) ; wb(P2 + 0x1A7, k - 24)
		elseif k == 40 then T.wd(P2 + 4, 0x02000002) ; wb(P2 + 0x140, 0) ; wb(P2 + 0x1A7, 0) ; wb(P2 + 0x174, 5) end
	end, 40, 0x0C },
}
local FWD, BACK, FWD_CANCEL, BACK_CANCEL = 15, 17, 16, 18
local also, act
local function play(which, set, shift, ticks)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	GA.csp_due, GA.air_run, GA.air_take = nil, false, false
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = 4, 5, 5
	training_settings.guard_action, training_settings.dummy_neutral = 6, 1
	training_settings.counter_attack_button = 1                                                  -- None
	for k, v in pairs(set) do training_settings[k] = v end
	if which ~= GUARD then training_settings.guard = 1 end
	T.match(0x01, SCENES[which][4] or 0x05)
	now, pad, was, log, dashes, free, over, stunned = 0, {}, 0, {}, {}, {}, nil, false
	for _, r in ipairs({ 0xFF89F0, 0xFF89F8 }) do wb(r, 0) ; wb(r + 4, 0) end
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0)
	local at, run = 20 + shift, SCENES[which][2]
	act = at + SCENES[which][3]
	scene = function(n)
		if n >= at then run(n - at) end
		if also ~= nil then also(n) end
	end
	while now < act + (ticks or DASH + 30) do T.step() end
end
-- "f+0": one forward dash, on the first Tick the dummy can act.
local function came()
	local t = {}
	for _, h in ipairs(dashes) do t[#t + 1] = h.way .. "+" .. h.at - act end
	return #t == 0 and "-" or table.concat(t, ",")
end
-- The direction opposite to the i-th dash: the Tick of the dash it goes down on, the gaps
-- from there to the last of the dash, and the Ticks it is left down for behind it.
local function lean(i)
	local h, nxt = dashes[i or 1], dashes[(i or 1) + 1]
	if h == nil then return "-" end
	local rev, from, gap, after = h.way == "f" and "b" or "f", nil, 0, 0
	for n = h.at + 1, h.at + DASH do
		if log[n].way == rev then from = from or n - h.at elseif from ~= nil then gap = gap + 1 end
	end
	for n = h.at + DASH + 1, math.min(h.at + DASH + 12, nxt and nxt.at or now) do
		if log[n].way == rev then after = after + 1 end
	end
	return (from or "-") .. "/" .. gap .. "/" .. after
end
local function same(t)                           -- "x" where every entry is x
	for _, v in ipairs(t) do if v ~= t[1] then return table.concat(t, " ") end end
	return t[1]
end
local function with(a, b) local t = {} for k, v in pairs(a) do t[k] = v end for k, v in pairs(b or {}) do t[k] = v end return t end
local WAITS = { { gc_delay = -1 }, { gc_delay = 0 }, { gc_delay = 20 }, { gc_delay = -1, button_random_delay = 9 },
                { gc_delay = 5, button_random_delay = 9 } }
local real_random = math.random
math.random = function(a, b) if a == nil then return 0 end return b or a end     -- the top of every draw

-- ---------------------------------------------------------------------------
eq("模擬のゲーム: 出荷時の「ボタンまでの待ち」は自動", shipped.gc_delay, -1)
T.print("[1] ボタンなしのダッシュは、待ちの設定が何でも、動ける最初の Tick に出る")
for which = GUARD, QBEE do for _, m in ipairs({ { FWD, "前ダッシュ", "f+0" }, { BACK, "後ろダッシュ", "b+0" } }) do
	local t = {}
	for i, w in ipairs(WAITS) do for shift = i % 2, 3, 2 do          -- all four ways the frames fall on the Ticks
		play(which, with(w, { counter_attack_stick = m[1] }), shift)
		t[#t + 1] = came()
	end end
	eq(SCENES[which][1] .. "、" .. m[2], same(t), m[3])
end end
do
	local t = {}
	for _, which in ipairs({ GUARD, HIT }) do for _, m in ipairs({ FWD, BACK }) do
		play(which, { guard_action = 8, counter_attack_stick = m, gc_delay = -1 }, 1)
		t[#t + 1] = came()
	end end
	eq("カウンター・入力指定も", table.concat(t, " "), "f+0 b+0 f+0 b+0")
end
-- THE SAME DASHES AS ACTION STEPS (the first step of a list). Q-Bee's wake-up has no Tick the
-- game takes the second tap on before she can act, and it went in one Tick early (v11.7.46).
for which = GUARD, QBEE do for _, m in ipairs({ { "dash.f", "前ダッシュ", "f+0" }, { "dash.b", "後ろダッシュ", "b+0" },
	{ "dashc.f", "前ダッシュキャンセル", "f+0" }, { "dashc.b", "後ろダッシュキャンセル", "b+0" } }) do
	local t = {}
	for i, w in ipairs(WAITS) do for shift = i % 2, 3, 2 do
		local who = tostring(SCENES[which][4] or 0x05)
		play(which, with(w, { guard_action = 11,
			action_sequences = { reversal = { [who] = { version = 1, steps = { { action = m[1] } } } } } }), shift)
		t[#t + 1] = came()
	end end
	eq("アクションステップ、" .. SCENES[which][1] .. "、" .. m[2], same(t), m[3])
end end
-- Q-Bee after a guard and a hit too, and the step behind her wake-up dash: it stands where it does
-- behind the same dash after a guard.
do
	local function lp()                          -- the first Weak Punch from the dash on
		local d = dashes[1]
		if d == nil then return "-" end
		for n = d.at, now do if log[n] ~= nil and log[n].btn % 2 == 1 then return "dash+" .. n - d.at end end
		return "no LP"
	end
	local function list(steps) return { guard_action = 11, gc_delay = -1, action_sequences = { reversal = { ["12"] = { version = 1, steps = steps } } } } end
	SCENES[GUARD][4], SCENES[HIT][4] = 0x0C, 0x0C
	for _, which in ipairs({ GUARD, HIT }) do for _, m in ipairs({ { "dash.f", "f+0" }, { "dash.b", "b+0" } }) do
		local t = {}
		for shift = 0, 3 do play(which, list({ { action = m[1] } }), shift) ; t[#t + 1] = came() end
		eq("Q-Bee、" .. SCENES[which][1] .. "、アクションステップ " .. m[1], same(t), m[2])
	end end
	for _, wait in ipairs({ -1, 3 }) do
		local got = {}
		for _, which in ipairs({ GUARD, QBEE }) do
			local t = {}
			for shift = 0, 3 do
				play(which, list({ { action = "dash.f" }, { action = "atk", lever = "none", button = "LP", wait = wait } }), shift, 90)
				t[#t + 1] = came() .. " " .. lp()
			end
			got[#got + 1] = same(t)
		end
		eq("Q-Bee の起き上がり、ダッシュの次の行動 (Wait " .. wait .. ") はガードの後と同じ位置", got[2], got[1])
	end
	SCENES[GUARD][4], SCENES[HIT][4] = nil, nil
	-- Action Patterns run through the same guard action.
	local t = {}
	for shift = 0, 3 do
		play(QBEE, { guard_action = 0xC, action_patterns = { reversal = { ["12"] = { items = {
			{ use = true, name = "d", steps = { { action = "dash.f" } } } } } } } }, shift)
		t[#t + 1] = came()
	end
	eq("アクションパターン、Q-Bee の起き上がり、前ダッシュ", same(t), "f+0")
end

-- ---------------------------------------------------------------------------
T.print("[2] ボタンなしのダッシュキャンセル: ダッシュの後、終わるまで逆方向を入れる")
for which = GUARD, QBEE do for _, m in ipairs({ { FWD_CANCEL, "前ダッシュキャンセル", "f+0" }, { BACK_CANCEL, "後ろダッシュキャンセル", "b+0" } }) do
	local t, r = {}, {}
	for i, w in ipairs(WAITS) do for shift = i % 2, 3, 2 do          -- all four ways the frames fall on the Ticks
		play(which, with(w, { counter_attack_stick = m[1] }), shift)
		t[#t + 1] = came()
		r[#r + 1] = lean()
	end end
	eq(SCENES[which][1] .. "、" .. m[2], same(t), m[3])
	eq("  逆方向の始まり / 途切れ / ダッシュの後まで残った Tick", same(r), "3/0/0")
end end
do
	play(GUARD, { counter_attack_stick = FWD, gc_delay = -1 }, 0)
	eq("キャンセルでないダッシュには、逆方向を入れない", lean(), "-/0/0")
end

-- THE SAME CANCEL AS THE LAST ACTION STEP. It stayed a plain dash: the reverse was
-- compiled only where a step followed (v11.7.47). A list's cancel takes the reverse from
-- Tick 4 of the dash, one later than Specified, with or without a step behind it; in the
-- game the dash ends on the same Tick either way (measured, Sasquatch).
local function list_for(which, steps)
	return { reversal = { [tostring(SCENES[which][4] or 0x05)] = { version = 1, steps = steps } } }
end
for which = GUARD, QBEE do for _, m in ipairs({ { "dashc.f", "前ダッシュキャンセル", "f+0" }, { "dashc.b", "後ろダッシュキャンセル", "b+0" } }) do
	local t, r = {}, {}
	for i, w in ipairs(WAITS) do for shift = i % 2, 3, 2 do
		play(which, with(w, { guard_action = 11, action_sequences = list_for(which, { { action = m[1] } }) }), shift)
		t[#t + 1] = came()
		r[#r + 1] = lean()
	end end
	eq("アクションステップの最後の行、" .. SCENES[which][1] .. "、" .. m[2], same(t), m[3])
	eq("  逆方向の始まり / 途切れ / ダッシュの後まで残った Tick", same(r), "4/0/0")
end end
do
	local t = {}
	for shift = 0, 3 do
		play(GUARD, { guard_action = 11, gc_delay = -1, action_sequences = list_for(GUARD,
			{ { action = "atk", lever = "none", button = "LP", wait = -1 }, { action = "dashc.f" } }) }, shift, 90)
		t[#t + 1] = lean()
	end
	eq("2 行目 (最後の行) のダッシュキャンセルにも逆方向が入る", same(t), "4/0/0")
end

-- ---------------------------------------------------------------------------
T.print("[3] 遅れて始まる経路でも同じ (逆方向は 1 Tick 後から)")
for _, m in ipairs({ { FWD, "前ダッシュ", "f", "-/0/0" }, { BACK, "後ろダッシュ", "b", "-/0/0" },
                     { FWD_CANCEL, "前ダッシュキャンセル", "f", "4/0/0" }, { BACK_CANCEL, "後ろダッシュキャンセル", "b", "4/0/0" } }) do
	local t, r, laps = {}, {}, {}
	for _, w in ipairs(WAITS) do
		play(HIT, with(w, { counter_attack_stick = m[1], random_start_wait = 9 }), 1, DASH + 45)
		t[#t + 1] = came()
		r[#r + 1] = lean()
		-- Every lap once the one before it is over: two taps and the Tick between them.
		play(GUARD, with(w, { counter_attack_stick = m[1], specified_loop = true }), 1, 4 * (DASH + 12))
		local l = {}
		for i = 2, 4 do
			l[#l + 1] = dashes[i] == nil and "-" or dashes[i].way .. "+" .. dashes[i].at - dashes[i - 1].at - DASH - 1 .. " " .. lean(i)
		end
		laps[#laps + 1] = same(l)
	end
	eq("開始前のランダム待ち 9、" .. m[2], same(t) .. " " .. same(r), m[3] .. "+9 " .. m[4])
	eq("反撃をループ、" .. m[2] .. "、2～4 周目", same(laps), m[3] .. "+3 " .. m[4])
end

for _, m in ipairs({ { "dashc.f", "前ダッシュキャンセル", "f" }, { "dashc.b", "後ろダッシュキャンセル", "b" } }) do
	local t, r, laps = {}, {}, {}
	for _, w in ipairs(WAITS) do
		play(HIT, with(w, { guard_action = 11, random_start_wait = 9, action_sequences = list_for(HIT, { { action = m[1] } }) }), 1, DASH + 45)
		t[#t + 1] = came()
		r[#r + 1] = lean()
		play(GUARD, with(w, { guard_action = 11, action_steps_loop = true, action_sequences = list_for(GUARD, { { action = m[1] } }) }), 1, 4 * (DASH + 12))
		local l = {}
		for i = 2, 4 do l[#l + 1] = dashes[i] == nil and "-" or dashes[i].way .. " " .. lean(i) end
		laps[#laps + 1] = same(l)
	end
	eq("開始前のランダム待ち 9、アクションステップの " .. m[2], same(t) .. " " .. same(r), m[3] .. "+9 4/0/0")
	eq("ループ、アクションステップの " .. m[2] .. "、2～4 周目", same(laps), m[3] .. " 4/0/0")
end

-- ---------------------------------------------------------------------------
T.print("[4] 途中で終わったとき: 逆方向を残さない")
do
	-- The Ticks with the reverse direction down from n on.
	local function left(from, to)
		local c = 0
		for n = from, to do if log[n] ~= nil and log[n].way == "b" then c = c + 1 end end
		return c
	end
	local set = { counter_attack_stick = FWD_CANCEL, gc_delay = -1 }
	-- Hit out of the dash: the contact is on its Tick 10.
	also = function(n) if n >= act + 5 and n < act + 40 then T.hit(P1, P2, n - act - 5, false) end end
	play(HIT, set, 0)
	also = nil
	eq("ダッシュの途中で攻撃を受けた: それまで / その後", left(act + 3, act + 9) .. " / " .. left(act + 10, act + 20), "7 / 0")
	local function cut(what, f)
		local t = {}
		for shift = 0, 3 do
			local done = false
			play(GUARD, set, shift, 8)
			f()
			while now < act + DASH + 30 do T.step() end
			t[#t + 1] = left(act + 3, act + 6) .. " / " .. left(act + 11, act + DASH + 25)
		end
		eq(what, same(t), "4 / 0")
	end
	cut("反撃の種類を変えた", function() training_settings.guard_action = 1 end)
	cut("メニューを開いて閉じた", function()
		globals.show_menu = true
		T.step() ; T.step()
		globals.show_menu = false
	end)
	play(GUARD, { counter_attack_stick = 1 }, 0)
	savestate.save(7)                            -- P2 standing, and nothing on its way
	play(GUARD, set, 0, 8)
	local held = left(act + 3, act + 6)
	savestate.load(7)
	scene, over, now, log = function() end, nil, 0, {}
	while now < 40 do T.step() end
	eq("状態を復元した", held .. " / " .. left(0, 40), "4 / 0")
end

-- ---------------------------------------------------------------------------
T.print("[5] ボタンありは、これまでどおり: ダッシュが先、ボタンは待ちの分だけ後")
do
	local function press()                       -- the first HP, from the dash
		for n = act - 5, now do if log[n] ~= nil and has(log[n].btn, 0x04) and dashes[1] ~= nil then return n - dashes[1].at end end
	end
	-- A cancel's button waits for its reverse as well, two Ticks.
	for _, m in ipairs({ { FWD, "前ダッシュ", "forward dash", 0 }, { BACK, "後ろダッシュ", "back dash", 0 },
	                     { FWD_CANCEL, "前ダッシュキャンセル", "forward dash cancel", 2 }, { BACK_CANCEL, "後ろダッシュキャンセル", "back dash cancel", 2 } }) do
		local auto = dash_attack_ticks_for(m[3])
		for _, d in ipairs({ -1, 3, 9 }) do
			local t = {}
			for which = GUARD, WAKE do
				play(which, { counter_attack_stick = m[1], counter_attack_button = 6, gc_delay = d }, 1)
				t[#t + 1] = came() .. " " .. tostring(press())
			end
			eq(m[2] .. "＋強P、待ち " .. (d < 0 and "自動" or d), same(t), m[3]:sub(1, 1) .. "+0 " .. (d < 0 and auto or d) + m[4])
		end
	end
end

math.random = real_random
T.print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
