-- THE TICK A SPECIFIED SPECIAL IS PRESSED ON (scripts/guardCancel.lua counter_is_special).
--
-- A special goes in one Tick before the dummy can act, a normal on the Tick it can.
-- Bishamon's Kienzan (623 + punch) goes in like a normal: the game takes it only while the
-- reversal window is open ($174, ROM 0x041800), and the window opens behind that early Tick.
--
-- The tool used to ask the Char. Specific row whether the move is Kienzan - a setting that
-- Specified does not use. With Kienzan there, as it is by default, all of his specials came
-- out a Tick late; with another move there, Kienzan did not come out at all.
--
-- The whole tool (whole_tool.lua), with the pad into P2's input word: the Tick the button
-- goes in on, counted from the first one the dummy can act on. What the game did with it is
-- in VSAV_MEMORY_NOTES, section 9.
--
--   [1] Bishamon, after a guard, after a hit, on a wake-up, whatever the row says
--   [2] Counter Attack, Random Start Wait
--   [3] the other characters have no such move, with the same command
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_specified_press_tick.lua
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
local BITS = { ["P2 Right"] = 0x01, ["P2 Left"] = 0x02, ["P2 Down"] = 0x04, ["P2 Up"] = 0x08,
	["P2 Weak Punch"] = 0x0100, ["P2 Medium Punch"] = 0x0200, ["P2 Strong Punch"] = 0x0400,
	["P2 Weak Kick"] = 0x1000, ["P2 Medium Kick"] = 0x2000, ["P2 Strong Kick"] = 0x4000 }
local now, pad, scene, was, pressed = 0, {}, function() end, 0, {}
T.on_joypad = function(t) pad = t end
T.script = function(n)
	now = n
	scene(n)
	local word = 0
	for k, b in pairs(BITS) do if pad[k] then word = word + b end end
	ww(0xFF8B94, word)
end
-- What the hook leaves in the word is what goes in on the Tick.
T.late = function(n)
	local word, edge = rb(0xFF8B94) * 0x100 + rb(0xFF8B95), 0
	for i = 0, 15 do
		if floor(word / 2 ^ i) % 2 == 1 and floor(was / 2 ^ i) % 2 == 0 then edge = edge + 2 ^ i end
	end
	ww(P2 + 0x122, word) ; ww(P2 + 0x126, edge)
	was = word
	if edge >= 0x100 then pressed[#pressed + 1] = n end
end
T.match(0x01, 0x08)
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

-- P1's attack begins on Tick `at`. The last number: the Ticks from there until the dummy can act.
local SCENES = {
	{ "ガードの後", function(k) if k < 45 then T.hit(P1, P2, k, true) end end, 30 },
	{ "攻撃を受けた後", function(k) if k < 45 then T.hit(P1, P2, k, false) end end, 30 },
	{ "起き上がり", function(k)
		if k < 90 then T.EXCHANGES[5](k) end
		if k == 71 then wb(P2 + 6, 4) ; wb(P2 + 7, 0) end          -- its last Tick, 02 04 00 like any stun's
	end, 72 },
}
-- The Ticks a button went in on, from the first one the dummy could act on. Not looked at:
-- the motion's last entry, which service_held_reversal lets go once more when the dummy has
-- been free for 8 frames after a hit ("RELEASE, not drop").
local function press(who, which, set, shift)
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = which == 1 and 4 or 1, 5, 5
	training_settings.guard_action, training_settings.dummy_neutral = 6, 1
	training_settings.counter_attack_button = 2                                                  -- LP
	for k, v in pairs(set) do training_settings[k] = v end
	T.match(0x01, who)
	now, pad, was, pressed = 0, {}, 0, {}
	ww(P2 + 0x122, 0) ; ww(P2 + 0x126, 0)
	local at, run, t = 20 + shift, SCENES[which][2], {}
	local act = at + SCENES[which][3]
	scene = function(n) if n >= at then run(n - at) end end
	while now < act + 12 do T.step() end
	for _, n in ipairs(pressed) do if n >= act - 3 and n <= act + 10 then t[#t + 1] = string.format("%+d", n - act) end end
	return #t == 0 and "-" or table.concat(t, ",")
end
local function all(who, which, set, rows)
	local seen, out = {}, {}
	for _, row in ipairs(rows) do for shift = 0, 3 do          -- all four ways the frames fall on the Ticks
		set.p2_reversal_list = row
		local v = press(who, which, set, shift)
		if not seen[v] then seen[v] = true ; out[#out + 1] = v end
	end end
	return table.concat(out, " / ")
end
local NONE, QCF, HCF, HCB, DPF = 1, 7, 9, 10, 11
local PP = 8

-- ---------------------------------------------------------------------------
local BISHAMON, ROWS = 0x08, {}
T.match(0x01, BISHAMON)
T.step()
local list = globals.char_moves.P2.reversals
for i in ipairs(list) do ROWS[i] = i end
eq("「出す技」の一覧の 1 つ目 (出荷時の選択)", list[shipped.p2_reversal_list].name, "Kienzan")
T.print("[1] ビシャモン: 「出す技」が何でも、必殺技は 1 つ前の Tick、鬼炎斬は動ける最初の Tick")
for which = 1, 3 do
	eq(SCENES[which][1] .. "、41236+弱P", all(BISHAMON, which, { counter_attack_stick = HCF }, ROWS), "-1")
	eq(SCENES[which][1] .. "、623+弱P (鬼炎斬)", all(BISHAMON, which, { counter_attack_stick = DPF }, ROWS), "+0")
end
eq("63214+PP", all(BISHAMON, 1, { counter_attack_stick = HCB, counter_attack_button = PP }, { 1, 3 }), "-1")
eq("623+PP", all(BISHAMON, 1, { counter_attack_stick = DPF, counter_attack_button = PP }, { 1, 3 }), "+0")
eq("通常技", all(BISHAMON, 1, { counter_attack_stick = NONE }, { 1, 3 }), "+0")

-- ---------------------------------------------------------------------------
T.print("[2] カウンターと、開始前のランダム待ち")
eq("カウンター、41236", all(BISHAMON, 1, { guard_action = 8, counter_attack_stick = HCF }, { 1, 3 }), "-1")
eq("カウンター、623", all(BISHAMON, 1, { guard_action = 8, counter_attack_stick = DPF }, { 1, 3 }), "+0")
do
	-- The runner takes over and counts the draw from the same Tick: 623 one behind 214.
	local real = math.random
	math.random = function(a, b) if a == nil then return 0 end return b or a end     -- the top of the draw
	local QCB = 8
	local a = all(BISHAMON, 1, { random_start_wait = 9, counter_attack_stick = QCB }, { 1, 3 })
	local b = all(BISHAMON, 1, { random_start_wait = 9, counter_attack_stick = DPF }, { 1, 3 })
	math.random = real
	eq("ランダム待ち 9、214 と 623", a .. " " .. b, "+8 +9")
end

-- ---------------------------------------------------------------------------
T.print("[3] ほかのキャラクターの 623 は、ほかの必殺技と同じ")
for _, c in ipairs({ { 0x01, "デミトリ" }, { 0x05, "モリガン" }, { 0x09, "オルバス" }, { 0x0A, "サスカッチ" } }) do
	eq(c[2] .. "、236 と 623", all(c[1], 1, { counter_attack_stick = QCF }, { 1, 2 }) .. " "
		.. all(c[1], 1, { counter_attack_stick = DPF }, { 1, 2 }), "-1 -1")
end

T.print(fails == 0 and "ALL OK" or (fails .. " NG"))
os.exit(fails == 0 and 0 or 1)
