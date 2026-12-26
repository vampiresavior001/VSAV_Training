-- EVERY RESTORE OF A STATE PLAYS THE SAME.
--
-- That is what Save State is for: the same scene again. The emulator gives the
-- game back to the byte; what the tool keeps on its own side - an arming, a
-- roll, a wait, a hit counted - it has to put back itself, and each module that
-- forgot was found one bug at a time. This asks for all of them at once: the
-- whole tool (whole_tool.lua) plays on from one saved state, is left at a
-- different place each time, restored, and given the same pad again. Everything
-- it presses and every byte it writes has to be the same, frame by frame.
--
-- WHERE THE STATE IS SAVED AND WHERE THE PASS IS LEFT is what decides, so both
-- are scenes, not frame numbers: saved in stun and left with the reversal
-- armed, saved with the first hit about to land and left in the middle of the
-- combo, left between the take-off and the landing a step waits for. Taking
-- any one of the load handlers out of the master script fails this.
--
--   for each guard action and Guard:
--   * two restores, from two different places, play the same
--   * and as the first pass did, which was never restored - except where a run
--     of steps was going when the state was saved: a restore stops what runs
--     (trainingState.lua)
--   * and the dummy did press something in them
--
-- The random numbers are a function of the frame and of the line that asks, so
-- a draw made in one pass and not in another shows as itself and nothing else. A
-- restore starts the count of a frame's draws over: the frame number goes back,
-- and may land on the very one the last draw was made on.
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_restore_replay.lua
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

local hash = T.hash
local drawn = { frame = -1 }
math.random = function(a, b)
	if drawn.frame ~= T.frame then drawn = { frame = T.frame } end
	local at = debug.getinfo(2, "Sl")
	local key = at.short_src:match("[^\\/]*$") .. at.currentline
	drawn[key] = (drawn[key] or 0) + 1
	local v = T.frame * 7919 + drawn[key]
	for i = 1, #key do v = (v * 31 + key:byte(i)) % 2147483647 end
	local u = hash(v) / 2147483647
	if a == nil then return u end
	if b == nil then a, b = 1, a end
	return a + math.floor(u * (b - a + 1))
end

local log = nil
T.on_joypad = function(t)
	if log == nil then return end
	local on = {}
	for k, v in pairs(t) do if v == true then on[#on + 1] = k end end
	table.sort(on)
	log[#log + 1] = table.concat(on, "+")
end
T.on_write = function(kind, a, v)
	if log ~= nil then log[#log + 1] = string.format("%s %06X=%s", kind, a, tostring(v)) end
end

local STICK = {}
for k in pairs(T.PAD) do if k:find("^P1 ") and not k:find("Coin") and not k:find("Start") then STICK[#STICK + 1] = k end end
table.sort(STICK)
-- n frames with P1's pad drawn from `seed`. Returns what each frame put out.
local function play(n, seed)
	for k in pairs(T.PAD) do T.PAD[k] = false end
	local out = {}
	for i = 1, n do
		local d = hash(seed * 1009 + i)
		if d % 6 == 0 then local k = STICK[math.floor(d / 6) % #STICK + 1] T.PAD[k] = not T.PAD[k] end
		if d % 25 == 1 then for k in pairs(T.PAD) do T.PAD[k] = false end end
		log = {}
		T.step()
		out[i], log = table.concat(log, "\n"), nil
	end
	return out
end
local function first_difference(a, b)
	for i = 1, #a do if a[i] ~= b[i] then return i end end
	return "無し"
end

-- ---------------------------------------------------------------------------
-- The scenes. P2 is the dummy.
local P1, P2, rb = T.P1, T.P2, T.rb
local runner = package.loaded["./scripts/actionSequenceRunner"]
local function free() return rb(P2 + 0x05) == 0 and rb(P2 + 0x38) == 0 and rb(P1 + 0x105) == 0 end
local function stunned() return rb(P2 + 0x05) == 2 and rb(P2 + 0x5C) == 0 and rb(P2 + 0x06) ~= 0 end
local function waking() return rb(P2 + 0x1A7) > 8 end
local function armed() return player_objects[2].pending_input_sequence ~= nil end
local function about_to_be_hit() return rb(P1 + 0x105) ~= 0 and rb(P2 + 0x05) == 0 end
local function in_a_landing_wait() return rb(P2 + 0x38) ~= 0 and runner.pending_count() > 0 end
local function no_run() return free() and runner.pending_count() == 0 and not armed() end
-- Plays on until the scene comes.
local function until_scene(scene, seed)
	for i = 1, 40 do
		for _ = 1, 25 do
			play(1, seed + i)
			if scene() then return end
		end
	end
	error("場面が来ない")
end

local HOP = { { action = "jump.n", wait = 0 },
              { action = "atk", lever = "none", button = "MP", timing = "landing", wait = -1 } }
-- name, Guard, Guard Action Type, { saved, left, left the second time }, settings
local CASES = {
	{ "Reversal - Specified: 立ち", 4, 6, { free, stunned, armed } },
	{ "Reversal - Specified: 硬直の途中", 4, 6, { stunned, armed, free } },
	{ "Reversal - Specified: 起き上がりの途中", 1, 6, { waking, armed, free } },
	{ "Counter Attack - Specified", 4, 8, { stunned, armed, free } },
	{ "Guard Cancel", 4, 2, { free, stunned, free } },
	{ "Push Block", 4, 3, { free, stunned, free } },
	{ "Reversal - Character Specific", 4, 4, { waking, stunned, free }, { p2_reversal_list = 2 } },
	{ "Reversal - Action Steps (着地に合わせる)", 4, 11, { no_run, in_a_landing_wait, free }, { steps = HOP } },
	{ "Random Guard 50%、Random Start Wait 12", 4, 6, { about_to_be_hit, stunned, free }, { p2_block_chance = 3, random_start_wait = 12 } },
	{ "After Hit Guard: 1 発目の直前", 8, 1, { about_to_be_hit, stunned, free } },
	{ "First Guard Only: 1 発目の直前", 9, 1, { about_to_be_hit, stunned, free } },
	{ "Counter Attack - Specified、Random Delay 10", 4, 8, { stunned, armed, free }, { button_random_delay = 10 } },
}
-- Morrigan and Lilith: the match's two wake-ups are as long as theirs.
local CHARS = { 0x05, 0x0E, 0x05, 0x0E, 0x05, 0x0E, 0x05, 0x0E, 0x05, 0x0E, 0x05, 0x0E }
local PASS = 150              -- frames compared

-- The dummy did something: an input written for a Tick or put on the pad, or a
-- Character Specific move started ($06).
local function moved(pass)
	for _, f in ipairs(pass) do
		if f:find("FF8B9[45]=[^0]") or f:find("P2 ") or f:find("FF8806=[^0]") then return true end
	end
	return false
end

local shipped = {}
for k, v in pairs(training_settings) do shipped[k] = v end
for n, c in ipairs(CASES) do
	T.print("[" .. n .. "] " .. c[1])
	local dummy = CHARS[n]
	T.seed = n
	T.match(0x01, dummy)
	-- A new match comes from the character select, which drops what the last one
	-- left on its way (master script, scene 2).
	runner.cancel()
	player_objects[2].pending_input_sequence = nil
	for k, v in pairs(shipped) do training_settings[k] = v end
	training_settings.guard, training_settings.p2_block_chance = c[2], 5
	training_settings.guard_action, training_settings.gc_freq = c[3], 5
	training_settings.counter_attack_stick, training_settings.counter_attack_button = 11, 2
	for k, v in pairs(c[5] or {}) do
		if k == "steps" then
			training_settings.action_sequences = { reversal = { [tostring(dummy)] = { version = 1, steps = v } } }
		else training_settings[k] = v end
	end
	play(40, n)
	local any = false
	-- With the tool's own Restore State, then the emulator's Load State.
	for _, how in ipairs({ "Restore State", "Load State" }) do
		until_scene(c[4][1], 100 * n)
		local restore
		if how == "Restore State" then
			assert(globals.trainingState.save(), "保存できない")
			restore = function() drawn = { frame = -1 } assert(globals.trainingState.restore(), "復元できない") end
		else
			savestate.save(1)
			restore = function() drawn = { frame = -1 } savestate.load(1) end
		end
		local running = runner.pending_count() > 0
		local first = play(PASS, 77)
		until_scene(c[4][2], 200 * n)
		restore()
		local again = play(PASS, 77)
		until_scene(c[4][3], 300 * n)
		restore()
		local third = play(PASS, 77)
		eq(how .. ": 2 回の復元で違うフレーム", first_difference(again, third), "無し")
		if not running then eq("  1 回目と違うフレーム", first_difference(first, again), "無し") end
		any = any or moved(again)
	end
	eq("ダミーが動いている", any, true)
end

T.print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
