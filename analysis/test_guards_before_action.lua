-- GUARDS BEFORE ACTION: THE GUARD ACTION ANSWERS THE Nth GUARD IN A ROW
-- (guardCancel.lua, gc_guards; user, 2026-12-28).
--
-- The whole tool (whole_tool.lua) against a match of this file's own: guards,
-- hits and throws at chosen Ticks, moved the way the game moves them. What is
-- asked is always the same - after which contact does the dummy start something.
--
--   [1] every kind of guard action, at 1, 2 and 3, for every way the frames can
--       fall on the Ticks (turbo 3 repeats after four); the takes start when the
--       guard is over, not at the next hit of the string (v11.7.43 did)
--   [2] a string without gaps, and a move that is guarded several times
--   [3] what starts the count over: a hit, a throw, its own action, a pause -
--       and what does not: an attack already on its way
--   [4] a hit is a chance of its own, inside the stun of a guard held back too,
--       and the last Tick of a guard's stun is no hit. THE ONE THAT WENT WRONG:
--       $54 is cleared one step before $05, and a frame that ended there read
--       "in stun, not guarding", so the dummy answered the first guard of three
--   [5] a refused roll leaves the count standing; an action waiting out its
--       Random Start Wait has not come out yet
--   [6] Guard = Push Block pushes whatever the count, the roll and the kind of
--       guard action, and no guard action follows where the first two say no
--       (v11.7.43 answered at 0%, and did not push with two of the recordings)
--   [7] a restored state goes on counting from where it was saved
--   [8] the readout, the setting, the menu row, the 12 Ticks
--   [9] a take that is called off before the dummy acts in it does not use up
--       the count: the next guard is a chance again
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_guards_before_action.lua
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

local P1, P2, wb = T.P1, T.P2, T.wb
local THROW = T.EXCHANGES[9]
local runner = package.loaded["./scripts/actionSequenceRunner"]
local JUMP = { { action = "jump.n", wait = 0 } }
local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end

-- THE MATCH: { Tick of the contact, "guard" / "hit" / "throw" }. A normal is up
-- to its contact five Ticks before it, and its stun ends 25 after it, unless the
-- next contact comes first. also(n): anything more a scene wants to move.
local list, now, also = {}, 0, nil
T.script = function(n)
	now = n
	if also ~= nil then also(n) end
	for i, c in ipairs(list) do
		local k, nxt = n - c[1] + 5, list[i + 1]
		if k >= 0 and k < 90 and not (nxt ~= nil and n >= nxt[1]) then
			if c[2] == "throw" then THROW(k) elseif k < 45 then T.hit(P1, P2, k, c[2] == "guard") end
		end
	end
end
-- What the game's own update leaves at the end of a guard's last Tick of stun.
T.late = function(n)
	for i, c in ipairs(list) do
		if c[2] == "guard" and n == c[1] + 24 and not (list[i + 1] ~= nil and n >= list[i + 1][1]) then wb(P2 + 0x54, 0) end
	end
end

T.match(0x01, 0x05)
T.step()
menuModule.guiRegister()      -- the drawing hands dummyState.lua the move list

local poked
T.on_write = function(_, a, v) if a == P2 + 6 and v ~= 0 then poked = true end end
-- The dummy has started something: an input list, steps, a recording, or the
-- move a Character Specific action writes.
local function busy()
	local m = globals.macroLua
	return player_objects[2].pending_input_sequence ~= nil or runner.pending_count() > 0
	       or poked or (m ~= nil and (m.playing == true or m.starting == true))
end
-- Guards at `every` Ticks, `count` of them.
local function guards(count, every)
	local t = {}
	for i = 1, count do t[i] = { 30 + (i - 1) * every, "guard" } end
	return t
end
local function fresh(set, contacts, shift)
	list, also = {}, nil
	for i, c in ipairs(contacts) do list[i] = { c[1] + (shift or 0), c[2] } end
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	if globals.macroLua ~= nil then
		globals.macroLua.stop_all_playback()      -- a take of the scene before may still be on its way
		globals.macroLua.playing, globals.macroLua.starting = false, false
	end
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance, training_settings.gc_freq = 4, 5, 5
	training_settings.counter_attack_stick, training_settings.counter_attack_button = 11, 6
	training_settings.p2_reversal_list, training_settings.gc_button, training_settings.pb_type = 2, 2, 2
	training_settings.action_sequences = { reversal = { ["5"] = { version = 1, steps = JUMP } } }
	training_settings.action_patterns = { reversal = { ["5"] = { version = 1, items = { { name = "a", use = true, steps = JUMP } } } } }
	for k, v in pairs(set) do training_settings[k] = v end
	poked, now = false, 0
	T.match(0x01, 0x05)
end
-- Plays to `past` Ticks after the last contact. Returns the numbers of the
-- contacts after which something was started, "2 4 6". began: P2's $05 when the
-- last of them was.
local began
local function play(past)
	local out, was, last = {}, busy(), list[#list][1] + (past or 60)
	while now < last do
		poked = false
		T.step()
		local is = busy()
		if is and not was then
			local n = 0
			for i, c in ipairs(list) do if now >= c[1] then n = i end end
			if out[#out] ~= n then out[#out + 1] = n end
			began = memory.readbyte(P2 + 5)
		end
		was = is
	end
	return table.concat(out, " ")
end
local function run(set, contacts, shift, past)
	fresh(set, contacts, shift)
	return play(past)
end

local print = T.print       -- the tool's own stays quiet
print("[1] 種類ごとに、決めた数のガードで動く")
-- Guards 33 Ticks apart are one step further round the frames each, so these
-- shifts are enough to put the guard that is answered on every one of the four.
local COUNTS = { { "1 2 3 4 5 6", { 0 } }, { "2 4 6", { 0, 1 } }, { "3 6", { 0, 2 } } }
for _, a in ipairs({ { 2, "ガードキャンセル" }, { 3, "AG" }, { 4, "リバーサル・必殺技" }, { 6, "リバーサル・入力指定" },
	{ 7, "カウンター・必殺技" }, { 8, "カウンター・入力指定" }, { 11, "アクションステップ" }, { 12, "アクションパターン" } }) do
	for n, c in ipairs(COUNTS) do
		local got, want = {}, {}
		for i, shift in ipairs(c[2]) do got[i], want[i] = run({ guard_action = a[1], guards_before_action = n }, guards(6, 33), shift), c[1] end
		eq(a[2] .. "、" .. n .. " 回", table.concat(got, " / "), table.concat(want, " / "))
	end
end
-- The takes, in a string: $164 goes back to 0 at every hit of it, which is what
-- Counter Attack - Recording listens for, and the dummy is still in stun there.
for _, a in ipairs({ { 5, "リバーサル・録画を再生", "4 / 4 / 4" }, { 9, "カウンター・録画を再生", "4 / 4 / 4" }, { 10, "AGの後に録画を再生", "1 4 / 2 4 / 3 4" } }) do
	local got, free = {}, true
	for n = 1, 3 do
		got[#got + 1] = run({ guard_action = a[1], guards_before_action = n, pb_type_rec = 2 }, guards(4, 17), 0, 120)
		free = free and began == 0
	end
	eq(a[2] .. "、4 発の連続ガードで 1 回・2 回・3 回", table.concat(got, " / "), a[3])
	eq("  始まったとき、もう動ける", free, true)
end
do
	-- One Tick free after the first guard. A frame that did not get to see it
	-- finds $164 at 0 in the stun of the second: that is no end of a guard.
	local started, free = 0, 0
	for shift = 0, 3 do
		if run({ guard_action = 9 }, { { 30, "guard" }, { 56, "guard" } }, shift, 120):find("2$") then started = started + 1 end
		if began == 0 then free = free + 1 end
	end
	eq("カウンター・録画を再生、1 Tick だけの隙間、ずれ 4 通り: 2 発目の後に始まる", started, 4)
	eq("  始まるのは、どれも動けるとき", free, 4)
end

local REV = { guard_action = 6, guards_before_action = 3 }
local function rev(n, more)
	local t = { guard_action = 6, guards_before_action = n }
	for k, v in pairs(more or {}) do t[k] = v end
	return t
end
print("[2] 隙間のない連係")
eq("4 発の連続ガード、4 回", run(rev(4), guards(4, 17)), "4")
eq("  5 回: 届かない", run(rev(5), guards(4, 17)), "")
eq("4 Tick おきの 4 ヒット、3 回: 終わってから", run(rev(3), guards(4, 4)), "4")
eq("GC は 3 発目のガードで", run({ guard_action = 2, guards_before_action = 3 }, guards(4, 17)), "3")
eq("AG も", run({ guard_action = 3, guards_before_action = 3 }, guards(4, 17)), "3")

print("[3] 数え直し")
local function seq(...)
	local t, at = {}, 30
	for _, c in ipairs({ ... }) do t[#t + 1] = { at + (c[2] or 0), c[1] } at = at + (c[2] or 0) + (c[3] or 33) end
	return t
end
local G, X = { "guard" }, { "hit" }
eq("食らうと 1 から", run(REV, seq(G, G, X, G, G, G)), "3 6")
eq("投げられると 1 から", run({ guard_action = 8, guards_before_action = 3 }, seq(G, G, { "throw", 0, 120 }, G, G, G)), "6")
-- A normal is up 5 Ticks before its contact, so a contact 17 Ticks after the
-- dummy is free comes from one that started on the twelfth.
eq("動けてから 12 Tick 目に出た攻撃は続き", run(rev(2), guards(3, 25 + 17)), "2")
eq("13 Tick 目なら 1 から", run(rev(2), guards(3, 25 + 18)), "")
eq("行動した後は 1 から", run(rev(2), guards(5, 33)), "2 4")
do
	-- Held for 20 Ticks and let go, with no knockdown behind it.
	fresh(REV, { { 30, "guard" }, { 63, "guard" }, { 123, "guard" }, { 156, "guard" }, { 189, "guard" } })
	also = function(n) if n == 95 then T.wd(P2 + 4, 0x02060000) elseif n == 115 then T.wd(P2 + 4, 0x02000000) end end
	eq("つかまれて放されても 1 から", play(), "5")
	-- In an attack of its own it cannot guard, so that is no pause.
	fresh(rev(2), { { 30, "guard" }, { 90, "guard" } })
	also = function(n) if n >= 56 and n <= 76 then wb(P2 + 0x105, n < 76 and 1 or 0) end end
	eq("ダミー自身の攻撃は区切りにしない", play(), "2")
end

print("[4] 食らいは回数に関係なく")
eq("食らうだけ、3 回", run(REV, { { 30, "hit" }, { 80, "hit" } }), "1 2")
do
	local got = {}
	for shift = 0, 3 do got[#got + 1] = run(REV, { { 30, "guard" }, { 47, "hit" } }, shift) end
	eq("ガード硬直の中で食らう", table.concat(got, " / "), "2 / 2 / 2 / 2")
	got = {}
	for shift = 0, 3 do got[#got + 1] = run(REV, guards(2, 60), shift) end
	eq("ガードだけ: 硬直の最後の Tick を食らいと読まない", table.concat(got, " / "), " /  /  / ")
	-- One Tick free between them, which not every frame gets to see.
	got = {}
	for shift = 0, 3 do got[#got + 1] = run(REV, { { 30, "hit" }, { 56, "guard" } }, shift) end
	eq("食らいの直後のガードは、ガードとして数える", table.concat(got, " / "), "1 / 1 / 1 / 1")
end

print("[5] 確率と待ち")
do
	local real, answers = math.random, {}
	math.random = function(a, b)
		if a == nil then return table.remove(answers, 1) or 0 end
		return b or a                       -- the longest wait
	end
	local at50 = {}
	for _, draws in ipairs({ { 0.99, 0, 0 }, { 0, 0.99, 0 } }) do
		answers = draws
		at50[#at50 + 1] = run(rev(2, { gc_freq = 3 }), guards(4, 33))
	end
	eq("50%: 外れたら次のガードで引き直す", at50[1], "3")
	eq("  当たれば 1 から", at50[2], "2")
	fresh(rev(2, { random_start_wait = 40 }), guards(3, 33))
	local seen = {}
	while now < 30 + 2 * 33 + 6 do
		T.step()
		if now == 30 + 33 + 32 or now == 30 + 33 + 33 then seen.waiting = seen.waiting or gc_guards.waiting() end
	end
	eq("待っている間は、まだ出ていない", seen.waiting, true)
	eq("  次のガードは 3 回目で、機会になる", gc_guards.n .. " " .. tostring(gc_held), "3 false")
	math.random = real
end

print("[6] ガードのAG")
do
	local function pushes(set)
		fresh(set, guards(3, 33))
		local out, was = {}, ""
		while now < 30 + 3 * 33 + 30 do
			T.step()
			local p = player_objects[2].pending_input_sequence
			local kind = p ~= nil and p.pb_tick and "AG" or busy() and "反撃" or ""
			if kind ~= was and kind ~= "" then out[#out + 1] = kind .. math.floor((now - 30) / 33) + 1 end
			was = kind
			poked = false
		end
		return table.concat(out, " ")
	end
	eq("3 回: AG は毎回、反撃は 3 回目だけ", pushes(rev(3, { guard = 5 })), "AG1 AG2 AG3 反撃3")
	for _, a in ipairs({ { 4, "リバーサル・必殺技" }, { 5, "リバーサル・録画を再生" }, { 9, "カウンター・録画を再生" }, { 10, "AGの後に録画を再生" }, { 11, "アクションステップ" } }) do
		eq(a[2] .. ": 毎回 AG、その後に反撃", pushes({ guard = 5, guard_action = a[1], pb_type_rec = 2 }), "AG1 反撃1 AG2 反撃2 AG3 反撃3")
	end
	do
		-- What the recordings clear the queue for: a motion still held for the
		-- setting before must not go in under the take.
		fresh({ guard_action = 6 }, guards(1, 33))
		while player_objects[2].pending_input_sequence == nil and now < 60 do T.step() end
		local held = player_objects[2].pending_input_sequence ~= nil
		training_settings.guard_action = 9
		T.step() T.step()
		eq("硬直中に種類を録画へ変えると、前の種類の入力は消える", tostring(held) .. " " .. tostring(player_objects[2].pending_input_sequence), "true nil")
	end
	-- A chance the roll refused is over for the guard action, whatever its kind.
	for ga = 2, 12 do
		eq("0%、反撃の種類 " .. ga .. ": AG だけ", pushes({ guard = 5, guard_action = ga, gc_freq = 1, pb_type_rec = 2 }), "AG1 AG2 AG3")
	end
	local real, answers = math.random, { 0.99, 0, 0.99 }
	math.random = function(a, b) if a == nil then return table.remove(answers, 1) or 0 end return b or a end
	eq("50%: 当たった 2 回目だけ", pushes(rev(1, { guard = 5, gc_freq = 3 })), "AG1 AG2 反撃2 AG3")
	math.random = real
end

print("[7] 状態の保存と復元")
for _, c in ipairs({ { 40, "1 回ガードした硬直の途中", "2" }, { 57, "その後、動ける間", "2" }, { 70, "2 回目の硬直の途中", "2" }, { 20, "ガードの前", "2" } }) do
	fresh(rev(2), guards(3, 33))
	while now < c[1] do T.step() end
	savestate.save(7)
	local first = play()
	list = { { now + 20, "hit" }, { now + 60, "guard" } }
	play(20)
	list = guards(3, 33)
	savestate.load(7)
	poked, now = false, 0
	T.step()
	eq(c[2] .. ": 1 回目 / 復元後", first .. " / " .. play(), c[3] .. " / " .. c[3])
end

print("[8] 表示・設定・メニュー")
do
	local opp, held, yes = gc_opportunity, gc_held_n, gc_rolls_true
	run(rev(3), guards(6, 33))
	eq("機会は 6 回のうち 2 回", (gc_opportunity - gc_held_n) - (opp - held), 2)
	eq("  抽選も 2 回", gc_rolls_true - yes, 2)
	local needs = {}
	for _, v in ipairs({ 1, 3, 0, -2, 2.9, "4", "x", false }) do
		globals.options.guards_before_action = v
		needs[#needs + 1] = gc_guards.need()
	end
	eq("数として読めない値は 1", table.concat(needs, " "), "1 3 1 1 2 4 1 1")
	eq("初期値", shipped.guards_before_action, 1)
	local row
	menuModule.guiRegister()                 -- the first drawing builds the menu
	for _, tab in ipairs(menu) do for _, e in ipairs(tab.entries) do if e.name == "Guards Before Action" then row = e end end end
	training_settings.guard_action = 1
	local off = row.is_disabled()
	training_settings.guard_action = 6
	eq("行は 1 から 20、反撃なしでは出ない", table.concat({ row.min, row.max, tostring(off), tostring(row.is_disabled()) }, " "), "1 20 true false")
	-- autoguard.lua keeps its own: the user's rule for After Hit Guard.
	local fh = assert(io.open("autoguard.lua"))
	local idle = fh:read("*a"):match("GUARD_HITS_IDLE%s*=%s*(%d+)")
	fh:close()
	eq("区切りの Tick 数は「2発目からガード」と同じ", tostring(gc_guards.IDLE), idle)
end

print("[9] 録画の反撃: ダミーが動き出す前に次の攻撃が来た回は、使ったことにしない")
-- The take these scenes play: walk back, then stand. Written over the shipped one, which
-- a match of this file's own does not act on anyway, so that whatever is on disk does not count.
local store = package.loaded["./scripts/recordingStore"]
local kept = store.read("Morrigan/slot_1.mis")
store.write("Morrigan/slot_1.mis", "# walk back\n\n< # Player 1\nW80\n\n/ # Player 2\nL.L.L.L.W70,\n\n>\n")
-- Which contacts the take drove the dummy behind, after their stun was over. The take's own
-- action - an attack, as $105 and $06 show one - comes `acts` Ticks into it.
local function ran_behind(set, contacts, shift, acts)
	fresh(set, contacts, shift)
	local out, seen, frames, driven, attacking = {}, {}, 0, 0, false
	also = function(n)
		-- The game takes $174 down on every Tick (0x02247E); this file's match
		-- only while the dummy is free, and a Reversal waits for it to rise.
		local w = memory.readbyte(P2 + 0x174)
		if w > 0 and memory.readbyte(P2 + 5) == 2 then wb(P2 + 0x174, w - 1) end
		for _, c in ipairs(list) do
			if n == c[1] and attacking then attacking = false wb(P2 + 0x105, 0) end
		end
		local m = globals.macroLua
		if m == nil or m.playing ~= true or globals.rec_counter_cut then driven = 0 return end
		frames = frames + 1
		if memory.readbyte(P2 + 5) == 0 then
			driven = driven + 1
			if driven == acts then attacking = true wb(P2 + 0x105, 1) wb(P2 + 6, 0x0A) end
		end
		for i, c in ipairs(list) do
			local nxt = list[i + 1]
			if n >= c[1] + 25 and not (nxt ~= nil and n >= nxt[1]) and not seen[i] then seen[i] = true; out[#out + 1] = i end
		end
	end
	play(120)
	if attacking then wb(P2 + 0x105, 0) end
	return table.concat(out, " "), frames
end
for _, a in ipairs({ { 5, "リバーサル・録画を再生" }, { 9, "カウンター・録画を再生" } }) do
	local short, long, idle = {}, {}, {}
	for shift = 0, 3 do
		-- One free Tick behind the second guard: no time for the take there.
		short[#short + 1] = ran_behind({ guard_action = a[1], guards_before_action = 2 },
			{ { 30, "guard" }, { 47, "guard" }, { 73, "guard" } }, shift, 3)
		-- Eight free Ticks: it acts, and the next guard is the first again.
		long[#long + 1] = ran_behind({ guard_action = a[1], guards_before_action = 2 },
			{ { 30, "guard" }, { 47, "guard" }, { 80, "guard" }, { 113, "guard" } }, shift, 3)
		-- The same, but the take has only walked when the next attack comes.
		idle[#idle + 1] = ran_behind({ guard_action = a[1], guards_before_action = 2 },
			{ { 30, "guard" }, { 47, "guard" }, { 80, "guard" }, { 113, "guard" } }, shift, 30)
	end
	T.print("     隙間 1 Tick: " .. table.concat(short, " / "))
	local after_third = 0
	for _, v in ipairs(short) do if v:find("3$") then after_third = after_third + 1 end end
	eq(a[2] .. "、隙間 1 Tick、ずれ 4 通り: 3 発目の後に流れる", after_third, 4)
	eq("  隙間 8 Tick、技を出した: 2 発目の後に流れ、次は 1 から", table.concat(long, " / "), "2 4 / 2 4 / 2 4 / 2 4")
	eq("  隙間 8 Tick、歩いただけ: 3 発目の後も流れる", table.concat(idle, " / "), "2 3 4 / 2 3 4 / 2 3 4 / 2 3 4")
end
do
	-- Waiting out a Random Start Wait, the take has not gone out either.
	local real = math.random
	math.random = function(a, b) if a == nil then return 0 end return b or a end   -- the longest wait
	local out = {}
	for shift = 0, 3 do
		out[#out + 1] = ran_behind({ guard_action = 9, guards_before_action = 2, random_start_wait = 40 },
			{ { 30, "guard" }, { 63, "guard" }, { 96, "guard" } }, shift, 3)
	end
	math.random = real
	eq("カウンター・録画を再生、待ちの間に 3 発目: 3 発目の後に流れる", table.concat(out, " / "), "3 / 3 / 3 / 3")
end
do
	-- The AG of an AG Recording went out on the guard itself: that used the count.
	local got = {}
	for shift = 0, 3 do
		fresh({ guard_action = 10, pb_type_rec = 2, guards_before_action = 2 },
			{ { 30, "guard" }, { 47, "guard" }, { 73, "guard" } }, shift)
		local out, was = {}, false
		while now < 73 + 40 do
			T.step()
			local q = player_objects[2].pending_input_sequence
			local ag = q ~= nil and q.pb_tick ~= nil
			if ag and not was then
				local k = 0
				for i, c in ipairs(list) do if now >= c[1] then k = i end end
				out[#out + 1] = k
			end
			was = ag
		end
		got[#got + 1] = table.concat(out, " ")
	end
	eq("AGの後に録画を再生は、AGを出した時点で使う (3 発目では出さない)", table.concat(got, " / "), "2 / 2 / 2 / 2")
	-- A take of one frame has run out, so it went.
	store.write("Morrigan/slot_1.mis", "# one frame\n\n< # Player 1\n.\n\n/ # Player 2\n1.\n\n>\n")
	local out, frames = {}, {}
	for shift = 0, 3 do
		out[#out + 1], frames[#frames + 1] = ran_behind({ guard_action = 9, guards_before_action = 2 },
			{ { 30, "guard" }, { 47, "guard" }, { 80, "guard" }, { 113, "guard" } }, shift, 30)
	end
	T.print("     1 フレームの録画: " .. table.concat(out, " / ") .. "  流れた回数 " .. table.concat(frames, " "))
	eq("1 フレームだけの録画も、流れ切れば使う", table.concat(out, " / "), "2 4 / 2 4 / 2 4 / 2 4")
end
store.write("Morrigan/slot_1.mis", kept)

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
