-- RUNS AN ACTION SEQUENCE.
--
-- A WAIT NAMES THE TICK THE STEP COMES OUT ON.
--
--     1  Jump forward          on free+0, the first tick the dummy can act
--     2  Air dash        +5    the dash HAPPENS five ticks after the jump
--     3  Attack MP       +5    the press LANDS five ticks after the dash
--
-- Not when the step starts wiggling the stick. A forward dash is F N F, so a
-- wait of five puts its last F on tick five and the two before it earlier -
-- the list is laid backwards from the tick that was asked for. That is the
-- same shape as the arm, which places a reversal's press on free+0 and puts
-- the motion in ahead of it, and it is the only way to name the tick a move
-- actually appears on.
--
-- Step one is placed by guardCancel's arm; its wait is the press offset in
-- kd_delay_ticks, which already works this way. Everything after it is placed
-- here, on the tick clock.
--
-- ONE STEP IS ONE INPUT LIST, NEVER CONCATENATED.
--
-- The waits could in principle be blank entries inside one long list, since
-- that is how make_input_sequence's delay_before already expresses a delay.
-- That was tried and it does not work, for a reason worth keeping written
-- down:
--
--     IT DID NOT COME OUT AT ALL. queue_input_sequence refuses to hold a
--     sequence that presses a button before its last entry (controller.lua,
--     "Pre-buffering"), and a joined list does exactly that as soon as step two
--     is an attack. Without the hold there is no kd_tick and no blk_hold, the
--     free-1 signature hook skips anything that is not held, and the whole
--     reversal silently produced nothing.
--
-- Kept apart, every list is one motion with at most one button on its last
-- entry, which is the shape the hold was written for.
local M = {}
-- Auto-Flip Inputs on Side Switch: one arm or one Loop Steps lap is one run,
-- and every segment queued for it carries the run's id (inputOrientation.lua).
local _io_ok, inputOrientation = pcall(require, "./scripts/inputOrientation")
-- The offline tests run from scripts/; anything else that fails here fails loudly.
if not _io_ok then inputOrientation = require "./inputOrientation" end
-- guardCancel.lua reaches it through here (its main chunk has no local to spare).
M.orientation = inputOrientation

local WAIT_AUTO = -1
local TIMING_CHAIN = "chain"
-- LATE CHAIN IS GONE, AND THE REASON IS WORTH KEEPING.
--
-- It asked for the terminal animation cel while the gate above it required
-- contact, and those are never true together - so it never fired once. Rebuilt
-- on measurement it still could not be made honest: the window is the contact
-- flag $39, nothing on either side counts that window down (the first
-- candidate, $5C, counts ONE hit's stop and the window spans several), and
-- without a countdown "the last tick of the window" cannot be known before it
-- has passed.
--
-- The row is not offered any more. A saved step that used it is migrated to
-- Chain by the editor - see the note there. Finding the last tick is what a
-- numeric Wait is for, and it is how the value was found while investigating
-- this (user, 2026-09-05).
local TIMING_CANCEL = "cancel"
local TIMING_LATE_CANCEL = "late_cancel"
local TIMING_LANDING = "landing"
-- RAPID FIRE - 連打キャンセル - IS NOT A CHAIN, AND THE ROM SAYS SO OUTRIGHT.
--
-- The normal-attack handler at 0x028E42 calls 0x028FB0 BEFORE it tests contact
-- ($39) or the chain inhibit ($1B2), and on success branches past both. So a
-- light attack repeating into itself needs neither a hit nor a clear inhibit -
-- it comes out on whiff, which is what mashing a jab does.
--
-- 0x028FB0, condition for condition:
--
--   tst.b  ($38,A6)   bne fail      airborne - ground only
--   move.b ($111,A6) / cmp.b ($110,A6) / bne fail
--   btst   #0, ($21,A6)  beq fail   this animation cel accepts it
--   move.w ($126,A6), andi #$7700   a button edge is present
--   bit = ($102>>1)+8, +4 if $101   ... and it is THE SAME BUTTON
--   btst   bit, D0     beq fail
--   st     ($11a,A6)                 flagged, D2/D3 keep strength and family
--
-- The bit numbers are the six attack buttons: 8 LP, 9 MP, 10 HP, 12 LK, 13 MK,
-- 14 HK. Same strength ($102 = 0/2/4) and same family ($101 = 0 punch,
-- 2 kick) as the move already out, which is why this only ever repeats the
-- button that started it.
--
-- $126 is the PRESS EDGE, computed at 0x0221B4 from $122 AND NOT $124 - after
-- the tool's own hook at 0x02211A and before the state dispatch. A press put in
-- at the hook is therefore seen by the same tick's test, and $21 read there is
-- the value that tick's test uses (VSAV_MEMORY_NOTES, "ティック内の順序").
--
-- Which cels carry bit 0 is animation data, not a rule about strength: the ROM
-- never looks at $102 to decide whether rapid fire is allowed, only to work out
-- which button counts. So the gate below asks the cel, not the strength.
local TIMING_RAPID = "rapid"

-- The three that are timed off a HIT. Landing is not one of them: it is timed
-- off the floor, takes no contact, and must not eat the one a mode behind it
-- is waiting for.
local HIT_TIMED = {
	[TIMING_CHAIN] = true,
	[TIMING_CANCEL] = true, [TIMING_LATE_CANCEL] = true,
}

-- The modes that wait to CONNECT to the move in front of them, and so can be
-- missed. Landing is not one: the floor always arrives. Rapid fire is, even
-- though it needs no hit - its cel window belongs to a move that ends.
local CONNECT_TIMED = {
	[TIMING_CHAIN] = true, [TIMING_RAPID] = true,
	[TIMING_CANCEL] = true, [TIMING_LATE_CANCEL] = true,
}

-- The four motions a dash attack can come out of.
local DASH_MOTION = {
	["forward dash"] = true, ["back dash"] = true,
	["forward dash cancel"] = true, ["back dash cancel"] = true,
}

-- The action ids that are a dash ON THE GROUND, and so have a measured
-- dash-attack offset. air.f and air.b are deliberately absent: they send the
-- same input, but the number does not apply to them.
--
-- "dash" is the pre-split id. The editor rewrites it on open, but a settings
-- file that has not been opened since still runs, and it was always a ground
-- dash.
local GROUND_DASH = {
	["dash.f"] = true, ["dash.b"] = true,
	["dashc.f"] = true, ["dashc.b"] = true,
	["dash"] = true,
}

local AIR_DASH_ID = { ["air.f"] = true, ["air.b"] = true }

-- A plain jump only. A super jump goes higher and takes longer to leave the
-- ground, so its floor is a different measurement and there is not one yet.
local JUMP_ID = { ["jump.n"] = true, ["jump.f"] = true, ["jump.b"] = true }

-- MEASURED STEP FLOORS. THE WHOLE CAST, ALL FOUR DASHES.
--
-- DASH_AUTO_TICKS (guardCancel) are ARM-path press offsets. The step path is
-- not always the same distance from the move, so these were measured on their
-- own: step two's Wait walked down in the game until the move stopped coming
-- out. Same unit and same meaning as the number the menu takes.
--
-- WHY THIS IS DATA AND NOT A FORMULA.
--
-- The plain dashes very nearly are one - the arm value minus one on 25 of the
-- 28 cells - and that is the exact shape that has already cost this project
-- four wrong generalisations (see AIR_DASH_TICKS). The three cells that break
-- it are measured like the rest:
--
--   Jedah        f and b level with the arm, not one under
--   Sasquatch    f two under
--
-- The cancels have no shape at all. Against the arm table they run from
-- Aulbath's fc four under to Gallon's nine over, with Morrigan two under and
-- Anakaris level in between. The fallback in auto_ticks_for adds two for a
-- cancel, which matches no character in this table.
--
-- Every character with an arm row has a row here, so that fallback no longer
-- fires for anyone who can dash at all. It is left in place for a character
-- who has neither row.
--
-- Keyed by $382, then the same four fields DASH_AUTO_TICKS uses, so the two
-- tables can be read side by side. A hit here overrides the fallback, and a
-- 0 is a value - Zabel's whole row is zeros.
local STEP_FLOOR_FIELD = {
	["forward dash"]        = "f",
	["back dash"]           = "b",
	["forward dash cancel"] = "fc",
	["back dash cancel"]    = "bc",
}

local MEASURED_STEP_FLOORS = {
	--                      f    b    fc   bc
	[0x00] = { name = "Bulleta",   f =  4, b =  4, fc =  4, bc =  4 },
	-- Demitri, at the user's instruction. He has no row in DASH_AUTO_TICKS -
	-- both his dashes are uninterruptible, so there is no dash attack to time -
	-- and a character with no row there falls back to 0 on the arm path. Zero
	-- here keeps the two paths saying the same thing about him instead of the
	-- step path answering "Not Measured" to a question the arm path answers.
	[0x01] = { name = "Demitri",   f =  0, b =  0, fc =  0, bc =  0 },
	[0x02] = { name = "Gallon",    f =  7, b =  2, fc = 15, bc = 10 },
	[0x03] = { name = "Victor",    f =  4, b =  4, fc =  4, bc =  4 },
	[0x04] = { name = "Zabel",     f =  0, b =  0, fc =  0, bc =  0 },
	[0x05] = { name = "Morrigan",  f = 11, b = 11, fc = 11, bc = 11 },
	[0x06] = { name = "Anakaris",  f =  4, b =  4, fc =  3, bc =  3 },
	[0x07] = { name = "Felicia",   f =  7, b =  7, fc =  7, bc =  7 },
	[0x08] = { name = "Bishamon",  f =  5, b =  2, fc =  4, bc =  2 },
	[0x09] = { name = "Aulbath",   f =  5, b =  0, fc =  0, bc =  0 },
	[0x0A] = { name = "Sasquatch", f =  0, b =  0, fc =  8, bc =  8 },
	[0x0C] = { name = "Q-Bee",     f =  5, b =  5, fc =  6, bc =  6 },
	[0x0D] = { name = "Lei-Lei",   f =  0, b =  4, fc =  0, bc =  0 },
	[0x0E] = { name = "Lilith",    f =  4, b =  4, fc =  4, bc =  4 },
	[0x0F] = { name = "Jedah",     f = 10, b = 10, fc = 10, bc = 10 },
	-- Dark Gallon gets Gallon's values, the same judgement KD_END_1A7 in
	-- guardCancel.lua already made: vsavscriptv2.lua's own check says he
	-- "is exactly the same as regular Gallon". Confirmed by the user,
	-- 2026-09-19.
	--
	-- He is also the only one of the three characters that had no row here
	-- who can actually be picked (Zabel 2 and Oboro cannot), so with this
	-- the step path never answers Not Measured after a ground dash for
	-- anyone reachable.
	[0x12] = { name = "Dark Gallon", f =  7, b =  2, fc = 15, bc = 10 },
}

-- AUTO AFTER A GROUND DASH IS THE MEASURED VALUE, AS IS.
--
-- The ground Auto is "the dummy is doing nothing", and a dash is something, so
-- Auto after a dash would wait for the dash to END - not a dash attack.
--
-- The table's number and this wait share an origin, once the arm's own +1 is
-- accounted for:
--
--     arm      press at free-1 + kd_press_base() + DASH_AUTO_TICKS
--              (a dash is not in SPECIAL_MOTION, so the base is 1)
--              -> the button lands on free + DASH_AUTO_TICKS
--     here     the anchor is the tick the dash's own last tap went in, and
--              that tap IS step one's press: free-1 + kd_press_base() + 0
--              -> step two lands on anchor + WAIT = free + WAIT
--
-- The same moment therefore asks WAIT = DASH_AUTO_TICKS, with nothing
-- subtracted. An earlier reading subtracted one, on the grounds that the two
-- origins were a tick apart - but the tick it named is the one
-- kd_press_base() already adds, and subtracting it again put the attack a
-- tick early: Jedah's forward dash showed Auto (9) while Delay Auto on the
-- same dash measured 10. The table's own contract ("a value here and the
-- same number typed into the menu behave identically") is what this follows
-- now. Nothing new is estimated: DASH_AUTO_TICKS is already measured for
-- every character and all four dashes.
--
-- Folding the pair into the arm's own delay instead was tried and does not
-- produce the move, even though the logs show that machinery doing exactly
-- what it is supposed to.
local P2_BASE = 0xFF8800
-- The game's own tick counter for P2, incremented once per tick. Deltas are
-- taken mod 256 the same way the rest of guardCancel.lua does it.
local P2_TICKS = 0xFF8081

-- The action ids the editor writes, and what each one is made of. Kept here
-- rather than in the editor because this is the side that has to produce
-- input; the editor only has to name things.
local ACTIONS = {
	["neutral"]  = { motion = "none" },
	["walk.f"]   = { motion = "forward" },
	["walk.b"]   = { motion = "back" },
	["crouch.d"] = { motion = "down" },
	["crouch.f"] = { motion = "down-forward" },
	["crouch.b"] = { motion = "down-back" },
	["dash.f"]   = { motion = "forward dash" },
	["dash.b"]   = { motion = "back dash" },
	["dashc.f"]  = { motion = "forward dash cancel" },
	["dashc.b"]  = { motion = "back dash cancel" },
	-- Same input as a ground dash. The id is what keeps the ground dash-attack
	-- table off the Auto that follows it - see GROUND_DASH below.
	["air.f"]    = { motion = "forward dash" },
	["air.b"]    = { motion = "back dash" },
	["jump.n"]   = { motion = "up" },
	["jump.f"]   = { motion = "up-forward" },
	["jump.b"]   = { motion = "up-back" },
	["sj.n"]     = { motion = "super jump" },
	["sj.f"]     = { motion = "super jump forward" },
	["sj.b"]     = { motion = "super jump back" },
}
for _, b in ipairs({ "LP", "MP", "HP", "LK", "MK", "HK" }) do
	ACTIONS["n." .. b] = { motion = "none", button = b }
	ACTIONS["c." .. b] = { motion = "down", button = b }
end

-- The two strings a step is made of. Kept beside the compiled input list
-- because guardCancel does not only need the list: it asks what the motion IS
-- to decide the press tick, and which button to press when an entry carries
-- none. Those questions used to be answered by the Reversal Input rows, which
-- in sequence mode describe something else entirely.
-- A NAMED SPECIAL, AND THE TWO SHAPES ITS COMMAND COMES IN.
--
-- The registry in charMoves is the source (seq_special_command). A `motion`
-- move is an ordinary motion plus a button and goes through the same path a
-- Custom step does. A `sequence` move is a list of input steps - MP LP 4 LK MK -
-- which make_input_sequence has no name for, and which is the whole reason this
-- action exists: Custom cannot express it.
--
-- Read live rather than resolved at edit time. A saved step keeps the NAME, so
-- correcting a command in the registry corrects every list that uses it, and a
-- list saved under one dummy still names its move under another.
local SPECIAL_PREFIX = "sp."

local function special_command(step)
	local id = tostring(step.action or "")
	if id:sub(1, #SPECIAL_PREFIX) ~= SPECIAL_PREFIX then return nil end
	if seq_special_command == nil then return nil end
	return seq_special_command(id:sub(#SPECIAL_PREFIX + 1))
end

-- ELECTRIC BUTTONS ARE ORDINARY BUTTONS THAT STAY DOWN.
--
-- Victor's medium and heavy normals gain the electric property when the button
-- is kept down (Mizuumi writes them 5[MP] and 2[MP]). "Elec.MP" is that MP:
-- the input is the same, and what is different is that it is held for
-- ELEC_HOLD_TICKS afterwards. Everything below therefore sees a plain button
-- name, and compile is the only place that knows about the hold.
-- HOW LONG THE BUTTON STAYS DOWN.
--
-- Not a duration anyone measured: it is an upper bound. guardCancel drops the
-- hold the moment the next step starts delivering, so in a list this reads as
-- "until the next step", and the number only decides the LAST step - and the
-- one case with nothing after it.
--
-- Eight was tried first and was wrong for a chain. Measured, all three links of
-- a chain held for the same nine ticks and only the first came out electric
-- (user, 2026-09-05): a chained move starts inside the previous one's hit stop,
-- where the attacker's script does not advance, so nine ticks of real time
-- moved the move's own frames barely at all and the game never reached the
-- frame where it looks at the button.
--
-- Thirty ticks is about twenty-two displayed frames at turbo 3, which clears an
-- ordinary hit stop with room to spare, and every electric normal's own
-- animation is longer than that - so the bound cannot outlast the move it
-- belongs to, whatever comes after it (user, 2026-09-05).
--
-- The two cases are not the same length of hold and never were: whiffed, the
-- move runs at once and eight ticks were enough; out of a chain the hold has to
-- outlast a hit stop first. One bound covers both because the next step takes
-- the hold away as it starts.
local ELEC_HOLD_TICKS = 30
local function elec_button(b)
	if type(b) ~= "string" then return nil end
	return b:match("^Elec%.(%u%u)$")
end

local function step_parts(step)
	-- Assembled from parts: an attack is a direction and a button, a custom
	-- step the same with motions allowed in place of the direction.
	if step.action == "custom" or step.action == "atk"
	   or step.action == "dash" then
		local b = step.button or "none"
		return step.lever or "none", elec_button(b) or b
	end
	local sp = special_command(step)
	if sp ~= nil then
		-- A repeat names no motion either, but it DOES take a button - the
		-- strength is the player's. Same shape as a sequence for every other
		-- caller: not nil, so the step reads as compilable.
		if sp.type == "repeat" then return step.action, step.button or "none" end
		-- A sequence carries its own buttons, so there is no button to name and
		-- the motion is not one make_input_sequence knows. step_inputs takes it
		-- from here; what matters to every OTHER caller of step_parts is that
		-- this is not nil, which would read as "this step cannot be compiled".
		if sp.type == "sequence" then return step.action, "none" end
		return sp.motion, step.button or "none"
	end
	local a = ACTIONS[step.action]
	if a == nil then return nil end
	return a.motion, a.button or "none"
end

local function step_inputs(step, mis)
	local sp = special_command(step)
	if sp ~= nil and sp.type == "repeat" then
		-- One press, built by make_input_sequence so PPP/KKK expand the same way
		-- they do everywhere else, then repeated with a neutral between. The
		-- gap is what gives each press after the first an edge.
		local _b = step.button
		if _b == nil or _b == "none" then return nil end
		local one = mis("none", _b, "", 0)
		if one == nil or one[1] == nil then return nil end
		local out = {}
		for i = 1, (sp.count or 4) do
			local e = {}
			for j, k in ipairs(one[1]) do e[j] = k end
			out[#out + 1] = e
			if i < (sp.count or 4) then out[#out + 1] = {} end
		end
		return out
	end
	if sp ~= nil and sp.type == "sequence" then
		-- ALREADY IN THE WALKER'S OWN SHAPE. One inner table is one tick and its
		-- members are simultaneous, which is exactly what an entry is - so the
		-- list is copied, not converted. Copied because the registry is shared
		-- and a compiled schedule must not be able to write back into it.
		local out = {}
		for i, e in ipairs(sp.sequence) do
			local entry = {}
			for j, k in ipairs(e) do entry[j] = k end
			out[i] = entry
		end
		return out
	end
	local motion, button = step_parts(step)
	if motion == nil then return nil end
	return mis(motion, button, "", 0)
end
-- COMMON GROUND-NORMAL CONNECTION WINDOWS (VSAV ROM).
-- 0x028E42 handles chains.  A contact ($39), no chain inhibit ($1B2), and a
-- later button in LP,LK,MP,MK,HP,HK are required.  The final chain check is
-- made while the terminal cell has $21 bit 6 and $20 == 1.
local CHAIN_RANK = { LP = 1, LK = 2, MP = 3, MK = 4, HP = 5, HK = 6 }
-- THE RECORD THE WALKER HOLDS, NOT THE EDITOR'S STEP.
--
-- service_body walks compiled entries, and a compiled entry has no `action`:
-- compile already resolved the motion and the button through step_parts, which
-- is also where the legacy n.MP / c.HP ids are turned into a button. Reading
-- step.action here therefore always found nil, next_rank was always nil, and
-- no chain ever armed - measured by driving a two-step list with every ROM
-- condition set to its passing value and seeing step two never delivered.
local function normal_button(step)
	if step == nil then return nil end
	local b = step.button
	if b == nil or b == "none" then return nil end
	return b
end

-- ONE CONNECTION PER CONTACT.
--
-- $39 stays non-zero for the whole of a hit stop, so a mode that only asks
-- "is there contact" arms again on the very next tick - and the step after it
-- goes in during the SAME hit stop as the one before. Measured in game:
-- light -> medium chains, medium -> heavy does not, because the heavy is
-- pressed inside the medium's hit stop before the medium has connected and
-- produced a stop of its own.
--
-- The attacker's own script is frozen for that whole stop ($164 does not
-- advance during hit stop - see VSAV_MEMORY_NOTES "$158 を硬直の基準に使っては
-- いけない理由"), so nothing about the character changes to tell the two
-- moments apart. What does change is the contact itself: it ends.
--
-- So a timing-gated step consumes the contact it fired on, and the next one
-- waits for a fresh one. No count of frames anywhere - the game says when the
-- stop is over by clearing $39.
local contact_used = false
-- THE DIRECTION THE LAST TIMING STEP PRESSED, STILL DOWN.
--
-- A step in the middle of the list keeps its direction after the press without
-- anyone arranging it: the NEXT step is already waiting with the same lever.
-- The last step has nothing behind it, so the direction came off on the tick
-- after the press - and a press the game did not take as a chain is read later
-- as a fresh normal, by which time the crouch is gone. That is the standing
-- heavy at the end of a list that was crouching all the way to it.
--
-- Held to the end of the contact and no further. The schedule-empty drop that
-- guards seq_held_lever exists so the dummy is not left leaning on a direction
-- once the list is done; clearing this when $39 goes back to 0 keeps that
-- promise without needing to count anything.
local held_after = nil

-- ONE CONNECTION PER CEL WINDOW, FOR THE SAME REASON.
--
-- Rapid fire takes no contact, so contact_used cannot guard it. What it does
-- take is a cel whose flags carry bit 0, and that is equally a window with an
-- end: the animation moves on. So a rapid step consumes the window it fired
-- on, and the next one waits for the flag to drop and come back.
--
-- Without this the gate stays open for the rest of the cel and the whole list
-- goes out one tick apart - the same failure contact_used was written for.
local rapid_used = false
-- Seen busy since this step reached the head of the queue. See timing_missed.
local gate_busy_seen = false
-- And whether the dummy has been seen in the air since a landing step came up
-- (landing_ready). Declared up here with the others, not beside its reader:
-- M.cancel cleared a global of the same name there, so a run cancelled in the
-- air - a state loaded before the touchdown - left it set, and the next run's
-- landing step went out before the jump had left the ground.
local air_seen = false

-- RANDOM DELAY (v11.7.21.1): a step's own random extra on top of its Wait,
-- drawn once each time the step reaches the head of the queue. Kept here and
-- not on the step, because the compiled steps are shared by every lap and a
-- draw written onto one would come back on the next lap unchanged.
--   { step = <the record at the head>, n = <ticks drawn>, from = <tick it
--     started counting, once the step's own gate had opened> }
local rd_head = nil
-- A pattern picked ahead of the arm by M.prepick, so the arm runs the pattern
-- whose step one the Random Delay was drawn for (see M.prepick).
local prepicked = false

-- Bit 0 of the cel flags. Lua 5.1 here has no bit library, and $21 is one byte.
local function rapid_cel_open()
	return (memory.readbyte(P2_BASE + 0x21) % 2) == 1
end

-- Called every tick from service_body, before the gates are asked.
local function refresh_contact()
	if memory.readbyte(P2_BASE + 0x39) == 0 then
		contact_used = false
		held_after = nil
	end
	if not rapid_cel_open() then rapid_used = false end
end

-- True while this hit stop has already sent a step out.
local function contact_spent()
	return contact_used
end
-- WHY THE LAST GATE SAID NO, FOR THE READOUT.
--
-- A connect-timed step that misses its gate goes out on the deadline instead,
-- and the Wait number alone cannot tell that apart from a gate that opened
-- late: both are just a bigger number. So the gate names the first condition
-- it failed on, and Show Step Wait Ticks prints it next to the step
-- (user, 2026-09-24 - an air cancel that read Wait:29 with no way to see why).
--
-- Cleared on success, so a step that really did connect carries nothing.
local gate_why = nil
local function why(_t) gate_why = _t return false end

local function chain_ready(step)
	if contact_spent() then return why("spent") end
	local next_rank = CHAIN_RANK[normal_button(step)]
	if next_rank == nil then return why("btn") end
	-- $06 IS NOT A CONDITION. IT WAS AN INVENTED ONE AND IT WAS WRONG.
	--
	-- 0x028E42 tests $39, $1B2, the latched button word and the cel flags -
	-- never $06, and never $38 either. This gate stood in for "a normal is
	-- out" on the belief that a normal writes 0x0A (0x0274CE does put
	-- 02 00 0A 00 into $04..$07). Measured at the contact tick, $06 is
	-- whatever the character was already doing:
	--
	--     0x06 jump    12 of 13 air contacts
	--     0x14 dash     7 of 12 ground contacts
	--     0x00          5 of 12 ground contacts
	--     0x0A normal   1 of 13 air contacts
	--
	-- (VSAV_MEMORY_NOTES, 2026-09-09.) So 0x0A is the minority everywhere, and
	-- the gate refused air strings and dash attacks alike - reported as an air
	-- chain that never came out, then as a dash-attack cancel reading ?act14
	-- (user, 2026-09-24).
	--
	-- Dropping it costs nothing. With no attack out there is no contact, and
	-- the $39 test below already demands one.
	if memory.readbyte(P2_BASE + 0x39) == 0 then return why("hit") end
	if memory.readbyte(P2_BASE + 0x1B2) ~= 0 then return why("inhib") end
	local strength = memory.readbyte(P2_BASE + 0x102)
	local family = memory.readbyte(P2_BASE + 0x101)
	if strength ~= 0 and strength ~= 2 and strength ~= 4 then
		return why("str")
	end
	local current_rank = strength + ((family == 0) and 1 or 2)
	if next_rank <= current_rank then return why("rank") end
	gate_why = nil
	return true
end

-- WHICH BUTTON THE ROM WOULD COUNT AS A REPEAT, RIGHT NOW.
--
-- 0x028FD8 builds the bit from the move already out - ($102>>1)+8, plus 4 for
-- a kick - so the only press rapid fire accepts is the same strength and the
-- same family. Named here instead of compared as a bit so the refusal is
-- readable: LP repeats LP, nothing else does.
local RAPID_STRENGTH = { [0] = "L", [2] = "M", [4] = "H" }
local function rapid_button_now()
	local s = RAPID_STRENGTH[memory.readbyte(P2_BASE + 0x102)]
	if s == nil then return nil end
	local family = memory.readbyte(P2_BASE + 0x101)
	if family == 0 then return s .. "P" end
	if family == 2 then return s .. "K" end
	return nil
end

-- Every condition 0x028FB0 tests, and none it does not.
--
-- No contact test and no $1B2: the caller branches past both on success. No
-- test on strength either - whether this cel allows a repeat is the cel's own
-- flag, and asking "is it a light attack" here would be a second, invented
-- rule that disagrees with the game wherever the animation data does.
local function rapid_ready(step)
	if rapid_used then return false end
	local b = normal_button(step)
	if b == nil then return false end
	-- $06 STAYS HERE, UNLIKE IN chain_ready AND cancel_ready.
	--
	-- Rapid fire is a normal cancelled into the SAME normal, so "a plain
	-- normal is out" is a real condition of the thing itself (user,
	-- 2026-09-24). The two gates also ask at different moments: chain and
	-- cancel require contact, so they are asked on a contact tick, where $06
	-- is whatever the character was already doing - jump, dash, 0x00. This one
	-- takes no contact and is asked inside the move's own cel window, which is
	-- the span 0x0274CE wrote 0x0A for. Nobody has measured $06 across that
	-- window, so this is untested rather than confirmed - do not remove it by
	-- analogy with the other two.
	if memory.readbyte(P2_BASE + 0x06) ~= 0x0A then return false end
	-- $38: rapid fire is ground only. An air chain is the other routine.
	if memory.readbyte(P2_BASE + 0x38) ~= 0 then return false end
	-- The ROM wants these two equal. They are the Dark Force pair - 0x027008
	-- sets both when it starts, 0x022526 clears $110 alone when its timer runs
	-- out - so they are equal until Dark Force has been used and has ended.
	if memory.readbyte(P2_BASE + 0x110) ~= memory.readbyte(P2_BASE + 0x111) then
		return false
	end
	if b ~= rapid_button_now() then return false end
	-- NOT DURING HIT STOP, AND THIS IS WHY RAPID FIRE AND CHAIN DIFFER.
	--
	-- 0x022552 tests $5C first: non-zero decrements it and branches to
	-- 0x0225D0, jumping over the $06 dispatch at 0x0225C4. So for the whole hit
	-- stop the normal-attack handler - and 0x028FB0 with it - never runs.
	--
	-- Chain survives that because 0x028E76 reads $12E, the LATCHED button word,
	-- which keeps a press until the handler next looks. Rapid fire reads $126
	-- alone, and $126 is one tick's press edge (0x0221B4, $122 AND NOT $124).
	-- A press made during hit stop is therefore thrown away.
	--
	-- Measured by the user on Zabel's crouching LP: on whiff the repeat came
	-- out, on hit it never did. The gate had opened inside the stop, because
	-- the animation is frozen there and $21 keeps whatever flags it had.
	if memory.readbyte(P2_BASE + 0x5C) ~= 0 then return false end
	return rapid_cel_open()
end

-- Ordinary special cancels use countdown $167 (standard specials) or $168
-- (the second, mostly non-sequence EX, permission path).  Sequence-command
-- supers use another gate and are deliberately left to the game.  Auto Cancel
-- starts on contact so hit-stop receives the whole command.  Late Cancel uses
-- the last window guaranteed by both ordinary paths because a Custom action
-- does not identify a move ID before the game recognizes it.
local function ordinary_cancel_window()
	local a = memory.readbyte(P2_BASE + 0x167)
	local b = memory.readbyte(P2_BASE + 0x168)
	if a == 0 then return b end
	if b == 0 then return a end
	return math.min(a, b)
end
local function cancel_ready(step, late)
	if contact_spent() then return why("spent") end
	-- Same $06 as chain_ready, and dropped for the same reason: the ROM's
	-- cancel permission is $167 / $168 with $119, never $06. See the note
	-- there for the measured values.
	if not late then
		-- Do not reject $119 here: sequence-command supers are allowed after a
		-- chain and the game, not the runner, owns that distinction.
		if memory.readbyte(P2_BASE + 0x39) == 0 then return why("hit") end
		gate_why = nil
		return true
	end
	-- The $167/$168 ordinary gates reject chain-started normals themselves.
	if memory.readbyte(P2_BASE + 0x119) ~= 0 then return why("chain") end
	local window = ordinary_cancel_window()
	if window == 0 then return why("win0") end
	if window > (step.lead + 1) then
		return why("win" .. window)
	end
	gate_why = nil
	return true
end

-- WHAT AN Auto RESOLVES TO, IN ONE PLACE.
--
-- The editor prints this number on the row and the compiler schedules from it,
-- and they have already drifted apart once: the editor asked which MOTION came
-- before, which cannot tell an air dash from a ground one, so the row said
-- Auto (0) while the schedule used the state test. Both call this now.
--
-- nil means "no number" - Auto stays the state test, which is a real answer and
-- not a missing one.
-- prev2 is the step before prev - needed only for the attack after an air
-- dash, whose floor depends on which JUMP the dash came out of.
-- WHERE "Recovered" WOULD BE A LIE.
--
-- Auto's state test is "the dummy has finished what it was doing", and after an
-- ATTACK that is exactly the earliest - measured on Jedah's air chain at 25 and
-- 24, and confirmed again on his air dash into two attacks.
--
-- After a jump, a ground dash or an air dash it is not. The dummy is mid-arc or
-- mid-dash, and "finished" comes much later than the tick the next thing can be
-- put in. The number for those comes from a measured table, and where the table
-- has no entry the honest answer is that nobody has measured it - not a word
-- that promises the earliest.
function M.auto_needs_number(prev)
	if prev == nil then return false end
	return GROUND_DASH[prev.action] == true
	    or AIR_DASH_ID[prev.action] == true
	    or JUMP_ID[prev.action] == true
end

function M.auto_ticks_for(prev, step, prev2)
	if prev == nil or step == nil then return nil end

	-- After a ground dash, the Auto resolves to a number: how many ticks after
	-- the dash's own last tap (the anchor) the attack's press lands.
	--
	-- MEASURED STEP FLOORS COME FIRST. Walking step two's Wait down in the
	-- game until the move stops coming out is the only measurement that
	-- describes this exact path; where the character has been measured, that
	-- number is the answer and the arm-derived fallback below is not consulted
	-- (see MEASURED_STEP_FLOORS above).
	--
	-- Fallback derivation, for characters nobody has measured yet: the arm's
	-- press lands at free-1 + kd_press_base() + DASH_AUTO_TICKS, and
	-- kd_press_base() already covers the tick between the free-1 signature
	-- and the dash's own last tap - so the wait asks for DASH_AUTO_TICKS with
	-- nothing subtracted. A dash cancel adds two more: its reverse direction
	-- cannot go in before the dash exists (v207).
	if GROUND_DASH[prev.action] then
		local pm = step_parts(prev)
		if pm == nil or not DASH_MOTION[pm] then return nil end
		local _row = MEASURED_STEP_FLOORS[memory.readbyte(0xFF8B82)]
		if _row ~= nil then
			-- Long-hand because these values can be 0 - Zabel's row is all
			-- zeros - and `a and b or c` on a zero field is the shape that
			-- went wrong in v194.
			local _v = _row[STEP_FLOOR_FIELD[pm]]
			if _v ~= nil then return _v end
		end
		if dash_attack_ticks_for == nil then return nil end
		local n = dash_attack_ticks_for(pm)
		if n == nil then return nil end
		if seq_dash_cancel_reverse ~= nil and seq_dash_cancel_reverse[pm] ~= nil then
			return n + 2
		end
		return n
	end

	-- After an air dash: measured, per character.
	--
	-- This was a flat 0, argued from the ground offset only existing because the
	-- press has to land INSIDE the dash. Zabel and Q-Bee both measure 0 so the
	-- argument held up, and then Lei-Lei measured 5 - at 4 the LP does not come
	-- out. A number nobody measured is a number that happens to be right.
	if AIR_DASH_ID[prev.action] then
		if air_dash_attack_ticks_for == nil then return nil end
		if prev2 == nil or not JUMP_ID[prev2.action] then return nil end
		return air_dash_attack_ticks_for(prev2.action, prev.action)
	end

	-- Jump into air dash: measured per character AND per pair of directions.
	-- Zabel is 8 forward-into-forward and as-soon-as-possible back-into-forward,
	-- so the jump's direction is part of the question.
	if JUMP_ID[prev.action] and AIR_DASH_ID[step.action] then
		if air_dash_ticks_for == nil then return nil end
		return air_dash_ticks_for(prev.action, step.action)
	end

	-- Jump into an attack: per character and direction, from a published table
	-- rather than a measurement - see JUMP_BEFORE_ATTACK in guardCancel for
	-- where the numbers come from and how few of them are confirmed. Only an
	-- Attack step: the table's column is about normals, and a special or
	-- anything else after a jump keeps the airborne state test.
	if JUMP_ID[prev.action] and step.action == "atk" then
		if jump_attack_ticks_for == nil then return nil end
		return jump_attack_ticks_for(prev.action)
	end

	return nil
end

-- HOW MANY TICKS THE WALKER SPENDS ON ONE ENTRY.
--
-- Mirrors the pacing in guardCancel's seq_tick walker, which is v158's rule: a
-- buttonless press has to exist for two ticks or the game does not take it -
-- the second tap of a dash is exactly that case - while an entry that presses
-- a button goes in for one tick, so a chain-cancellable normal is not swung
-- twice.
local function entry_cost(e)
	if #e == 0 then return 1 end
	for _, k in ipairs(e) do
		if k ~= "forward" and k ~= "back" and k ~= "up" and k ~= "down"
		   and k ~= "h_charge" and k ~= "v_charge" then
			return 1
		end
	end
	return 2
end

-- A HELD DIRECTION HAS NO PRESS EDGE.
--
-- A forward jump ends holding forward, Pose can hold a direction on its own,
-- and a block holds back. If the next step opens with a direction that is
-- already down, the game sees no new press and the step's first tap simply
-- does not exist - which is why the air dash came out only sometimes. It is
-- the same reason the back dash and the super jump from crouch carry a leading
-- neutral in controller.lua.
--
-- So a step that opens with a direction gets one, and under a NUMBERED wait it
-- costs nothing in timing: the wait names the tick the step comes out on, lead
-- grows by one, and the list starts one tick earlier to land in the same place.
--
-- NOT WHEN THE DIRECTION ARRIVES WITH A BUTTON.
--
-- Under Auto there is nothing to start early from - the tick is a state test,
-- not a count, and the future is not visible - so every entry in front of the
-- last one pushes the press that many ticks past free+0. Measured on the case
-- that found this: dash MP, then Auto crouching LP, is a link the dummy has to
-- take on the frame it recovers, and the leading neutral made it free+1.
--
-- It also bought nothing there. The neutral exists to give a DIRECTION a press
-- edge; when the direction arrives together with a button, the edge is the
-- button's and the direction only has to be held at that instant - a level the
-- game reads from $122, not an edge from $126. A dash, a jump, a walk and a
-- command motion all open on a bare direction and still get theirs.
--
-- Step one is left alone. It is the reversal itself, placed by machinery that
-- has been measured against the trigger in a way nothing here has.
local function opens_with_direction(list)
	local e = list[1]
	if e == nil then return false end
	local dir = false
	for _, k in ipairs(e) do
		if k == "forward" or k == "back" or k == "up" or k == "down"
		   or k == "h_charge" or k == "v_charge" then
			dir = true
		else
			return false      -- a button rides along: it carries the edge
		end
	end
	return dir
end

-- The directions in a list's LAST entry, buttons stripped. This is what a Hold
-- keeps asserting once the step has been delivered.
--
-- Returned as an entry (a list of names) rather than as bits, because the bits
-- depend on which way the dummy is facing and that is only known at the tick it
-- is written - entry_to_bits in guardCancel reads the facing each time.
local DIRECTION_NAME = {
	["forward"] = true, ["back"] = true, ["up"] = true, ["down"] = true,
}

-- What goes through hit stop (see seq_through_freeze below). Special kinds from
-- charMoves' registry, and a Custom step's lever when it is a plain direction
-- (the editor's CUSTOM_LEVERS) - anything else there is a command motion.
-- Asked of the EDITOR'S step, so compile asks it and the record carries the
-- answer: the record has no action or lever, and asked there this was always
-- false (the first two builds of it did nothing on the machine).
local FREEZE_OK_SPECIAL = { motion = true, sequence = true }
local PLAIN_LEVER = {
	["none"] = true, ["forward"] = true, ["back"] = true, ["up"] = true, ["down"] = true,
	["up-forward"] = true, ["up-back"] = true, ["down-forward"] = true, ["down-back"] = true,
}
local function through_freeze(step)
	local sp = special_command(step)
	if sp ~= nil then return FREEZE_OK_SPECIAL[sp.type] == true end
	return step.action == "custom" and step.lever ~= nil and not PLAIN_LEVER[step.lever]
end
-- For analysis/test_seq_hold.lua.
M.through_freeze = through_freeze

local function hold_lever(list)
	local last = list[#list]
	if last == nil then return nil end
	local out = {}
	for _, k in ipairs(last) do
		if DIRECTION_NAME[k] then out[#out + 1] = k end
	end
	if #out == 0 then return nil end
	return out
end
-- THE LEVER GOES IN WHILE THE BUTTON IS STILL WAITING.
--
-- A chain step sits at the head of the queue for the whole of the previous
-- move's hit stop, and its lever used to arrive on the same tick as its button.
-- Auto (After) is fine that way - the dummy is free and the crouch registers -
-- but inside a hit stop the attacker's script is frozen ($164 does not advance,
-- see VSAV_MEMORY_NOTES) and the one tick is not enough: the button came out
-- standing.
--
-- So the direction is asserted for the whole wait, which is how the chain is
-- played by hand. Nothing is added to the input list, so `lead` stays 0 and the
-- button still lands on the tick the gate opens - the reason a leading entry
-- was NOT used here.
--
-- ONLY A PLAIN DIRECTIONAL ATTACK. One entry carrying a direction and a button
-- is the case that needs it. A command motion is a sequence of taps whose own
-- first entry is the start of the motion, and holding a direction in front of
-- that would corrupt it.
local function waiting_step_lever(step)
	if step == nil or step.timing == nil then return nil end
	local list = step.sequence
	if list == nil or #list ~= 1 then return nil end
	local has_button = false
	-- The LAST entry, because that is the one hold_lever reads and the one that
	-- carries the press. Asking the first entry instead made this test and the
	-- entry-count guard below overlap: every command motion opens with a
	-- neutral or a bare direction, so the count guard never did any work.
	for _, k in ipairs(list[#list]) do
		if not DIRECTION_NAME[k] then has_button = true end
	end
	if not has_button then return nil end
	return hold_lever(list)
end

-- Ticks the whole list occupies, final entry included. What the Wait is NOT:
-- a wait is the gap in front of the step, this is the step's own operation.
local function list_ticks(list)
	local n = 0
	for i = 1, #list do n = n + entry_cost(list[i]) end
	return n
end

-- Ticks spent before the FINAL entry is reached. A wait names the tick the
-- step comes out on, and the step comes out on its final entry, so this is how
-- far ahead of that tick the list has to be started.
local function lead_ticks(list)
	local n = 0
	for i = 1, #list - 1 do n = n + entry_cost(list[i]) end
	return n
end

-- Steps in, a schedule out. Each entry is
--   { sequence = <input list>,
--     wait = <ticks after the previous step, naming the tick this one lands>,
--     lead = <ticks the list needs before its final entry>,
--     auto = <true when it waits for the dummy to be able to act instead> }
--
-- mis is passed in rather than read from the global so this can be exercised
-- without the emulator.
function M.compile(seq, mis)
	mis = mis or make_input_sequence
	if type(seq) ~= "table" or type(seq.steps) ~= "table" then return nil end

	local out = {}
	for i, step in ipairs(seq.steps) do
		local inputs = step_inputs(step, mis)
		if inputs == nil then return nil end
		-- A HOLD ON A ONE-ENTRY MOTION IS A POSTURE, AND A POSTURE NEEDS NO EDGE.
		--
		-- The leading neutral exists to give a DIRECTION a press edge, because a
		-- tap that is already down is not a tap. A step that says Hold is not
		-- asking for a tap: it is asking for the lever to sit somewhere, which
		-- the game reads as a level out of $122 and not as an edge out of $126.
		--
		-- The neutral actively worked against it, twice over. It released the
		-- previous step's hold for a tick - so a charge built across several
		-- steps was broken between every one of them - and under Auto the lead
		-- it adds is never subtracted, so the direction landed on free+1.
		--
		-- Only for a ONE entry motion. A dash or a super jump is a sequence of
		-- taps, and its first one needs its edge whatever the step says about
		-- holding afterwards.
		local _posture = (step.hold == true) and (#inputs == 1)
		if i > 1 and not _posture and opens_with_direction(inputs) then
			table.insert(inputs, 1, {})
		end
		local motion, button = step_parts(step)
		local _sp_cmd = special_command(step)

		-- THE HOLD IS NOT IN THE INPUT LIST.
		--
		-- Copies of the pressed entry, appended here, cannot reach the game on
		-- step one: the arm path presses the button itself on the tick it
		-- wants and then DROPS the sequence, so that nothing is left for the
		-- frame side to swing a second time. Measured - a plain MP came out
		-- (user, 2026-09-05). An earlier attempt aimed at the last copy also
		-- broke the pre-buffer and produced two presses.
		--
		-- So the button names ride the record instead, and guardCancel keeps
		-- them down for ELEC_HOLD_TICKS after the press, the same way it keeps
		-- a held direction down. entry_to_bits already knows the buttons.
		local _hb = nil
		if elec_button(step.button) ~= nil and #inputs > 0 then
			for _, k in ipairs(inputs[#inputs]) do
				if not DIRECTION_NAME[k] then
					_hb = _hb or {}
					_hb[#_hb + 1] = k
				end
			end
		end

		-- A DASH CANCEL STEP HOLDS ITS REVERSE DIRECTION ON ITS OWN.
		--
		-- "Forward Dash Cancel" compiles to the plain dash - the reverse is not
		-- in the list, and the arm's press machinery that injects it for a
		-- single-motion reversal has nothing to ride on here (a sequence step
		-- carries no deferred button). So the runner parks it: two ticks after
		-- this step's last tap, hold the reverse direction, and merge it into
		-- the next step's button press. That is the arm's own arrangement for a
		-- dash cancel ("the reverse cannot go in before that or there is no
		-- dash to cancel"), and holding it through the gap is what makes the
		-- game's one-frame cancel window unmissable.
		--
		-- This rev is only for a step with a next step behind it: it is held until that
		-- next input, which may be long after the dash.
		local _rev = nil
		if seq.steps[i + 1] ~= nil and seq_dash_cancel_reverse ~= nil then
			_rev = seq_dash_cancel_reverse[motion]
		end
		-- A CANCEL WITH NOTHING AFTER IT AND NO BUTTON still has to stop the dash: the
		-- reverse is held until the dash is over and not a Tick longer, as under
		-- Specified (M.park_rev), so it never walks the dummy backwards.
		local _rev_alone = nil
		if seq.steps[i + 1] == nil and button == "none" and seq_dash_cancel_reverse ~= nil then
			_rev_alone = seq_dash_cancel_reverse[motion]
		end

		local wait = tonumber(step.wait) or 0
		-- A TYPED ZERO CANNOT STAND AFTER STEP ONE.
		--
		-- It put this step on the same tick as the one before, and the two went
		-- out as a single input (user, 2026-09-05). The editor no longer offers
		-- it; this catches sequences saved before that, one tick later rather
		-- than refused.
		--
		-- BEFORE the Auto resolution below, deliberately. Auto is WAIT_AUTO
		-- here, not zero, and the number it resolves to IS allowed to be zero -
		-- Demitri's measured dash floor is exactly that, and clamping it would
		-- overwrite a measurement with a rule.
		if i > 1 and wait == 0 then wait = 1 end

		-- AUTO AFTER A DASH RESOLVES TO A NUMBER, HERE AND NOWHERE ELSE.
		--
		-- Scope first, because it matters: this touches the sequence path only.
		-- DASH_AUTO_TICKS is read, never written; dash_attack_ticks(),
		-- kd_delay_ticks() and kd_press_offset() in guardCancel are untouched;
		-- Reversal - Specified with Delay = Auto still gets 12, and so does a
		-- sequence's FIRST step, which goes through kd_delay_ticks as before.
		-- Only "step two or later, previous step is a dash, this Wait is Auto"
		-- lands here.
		--
		-- The two origins share the arm's own +1: the arm's press lands at
		-- free-1 + kd_press_base() + DASH_AUTO_TICKS, and the wait is counted
		-- from the tick the dash's own last tap went in - which IS that press
		-- for step one, at free-1 + kd_press_base(). The same moment therefore
		-- asks for DASH_AUTO_TICKS with nothing subtracted. Subtracting one
		-- double-counted kd_press_base() and landed the attack a tick early
		-- (Jedah: Auto (9) against Delay Auto's measured 10).
		--
		-- Nothing new is estimated: the table is already measured for every
		-- character and all four dashes. Where it has no entry, Auto is left
		-- alone rather than given an invented number.
		-- One place decides this, and the editor's row reads the same one.
		if i > 1 and wait == WAIT_AUTO then
			local n = M.auto_ticks_for(seq.steps[i - 1], step, seq.steps[i - 2])
			if n ~= nil then wait = math.max(0, n) end
		end

		local timing = (i > 1) and step.timing or nil
		out[#out + 1] = {
			sequence = inputs,
			motion = motion,
			button = button,
			-- Air Dash uses the same motion; retain the selected action's kind.
			ground_dash = GROUND_DASH[step.action] or nil,
			timing = timing,
			-- Which row this was on screen. The queue is consumed from the
			-- front, so by the time a step fires its position in `pending` no
			-- longer says which one it is.
			index = i,
			-- A NAMED SPECIAL, FOR THE PRESS OFFSET.
			--
			-- guardCancel presses a special on free-1 and everything else on
			-- free+0 (kd_press_base, keyed on SPECIAL_MOTION). It reads the
			-- motion name, and a button-order super has none - its "motion" is
			-- the move's own id, which no table of motions can carry. So the
			-- record says it outright.
			-- press_free0 opts a move out of the early press. It is still a
			-- special in every other way; what it is not is a tick early.
			special = (_sp_cmd ~= nil and _sp_cmd.press_free0 ~= true) or nil,
			-- Carried on the record so the answer survives compilation; the
			-- step itself is gone by the time guardCancel asks.
			press_free0 = (_sp_cmd ~= nil and _sp_cmd.press_free0 == true) or nil,
			-- Walked through hit stop (seq_through_freeze). Same reason as the
			-- two above: only the step can answer it.
			through_freeze = through_freeze(step) or nil,
			-- STEP ONE'S WAIT IS NOT COUNTED HERE.
			--
			-- It is the press offset the arm already applies - kd_delay_ticks
			-- in guardCancel, the same one Guard Action Delay feeds. "Dragon
			-- punch on the fifth tick after the guard" is precisely what that
			-- does: the motion goes in at once and only the press waits, which
			-- is the only way to put a press on a named tick. Scheduling it
			-- here instead would delay the whole motion and miss the window.
			-- Auto agrees by construction: -1 in the editor, negative in
			-- kd_delay_ticks, both meaning the per-character dash value.
			wait = (i == 1) and 0 or math.max(0, wait),
			auto = (i > 1) and (wait == WAIT_AUTO) and timing == nil or false,
			-- STEP ONE NEVER SENDS A NEGATIVE.
			--
			-- kd_delay_ticks reads a negative as "use the dash-attack table".
			-- Step one no longer offers Auto, so a -1 there can only be left
			-- over from a sequence saved before that, and it would silently
			-- behave as a dash delay while the screen reads Fastest. Clamped
			-- so the two agree.
			raw_wait = (i == 1) and math.max(0, wait) or wait,
			lead = lead_ticks(inputs),
			-- RANDOM DELAY, 0 to RANDOM_DELAY_MAX Ticks; 0 or missing is off.
			rdelay = M.random_delay_of(step),
			-- For the readout: how many ticks this step spends putting its own
			-- inputs in. A bare button is 1, a command motion is several.
			op_ticks = list_ticks(inputs),
			-- Which buttons stay down after the press, and for how long.
			hold_btn = _hb,
			hold_btn_ticks = (_hb ~= nil) and ELEC_HOLD_TICKS or nil,
			-- KEEP THE DIRECTION DOWN AFTER THIS STEP.
			--
			-- A charge move is a direction held and then let go, and a step's
			-- input otherwise exists for the one tick it is written: the walker
			-- frees the slot and nothing writes 0xFF8B94 again until the next
			-- step. Nothing charges in one tick.
			--
			-- Carried as the LEVER of the last entry, with the buttons dropped -
			-- a held button gives the next attack no press edge, and the release
			-- of a charge is a direction change, not a button one.
			--
			-- NOT ON A DASH CANCEL STEP. Its own auto-held reverse (rev below)
			-- is the holding that matters; the Hold row would keep the dash's
			-- own forward down instead, which releases the cancel.
			hold = (step.hold and _rev == nil and _rev_alone == nil) and hold_lever(inputs) or nil,
			-- THE REVERSE DIRECTION THIS STEP HOLDS AFTER ITS TAPS, UNTIL THE
			-- NEXT STEP'S BUTTON. A direction NAME, not bits - which way the
			-- dummy is facing is only known at the tick it is written, the same
			-- reason hold_lever above returns names.
			rev = _rev,
			rev_alone = _rev_alone,
		}
	end

	if #out == 0 then return nil end
	return out
end

-- COMPILE ONCE, NOT ONCE PER ASK.
--
-- seq_len asks for the first step's length from five places in guardCancel,
-- several of which run every frame, and compiling builds tables. Applying in
-- the editor stores a fresh copy of the draft, so the saved table's identity is
-- all that is needed to know a cached compile is stale - no invalidate call to
-- remember, and nothing to forget.
local cache_src, cache_which, cache_cid, cache_out

-- ONE SEQUENCE PER CHARACTER.
--
-- A sequence is built for a particular dummy - its moves, its heights, its
-- animation lengths - and building one is enough work that having it replaced
-- by switching character would make the feature not worth using. Stored under
-- the dummy's id ($382), as a string key so the settings file stays a plain
-- object rather than a sparse array.
local CID = 0xFF8B82          -- P2's $382

local function dummy_cid()
	return tostring(memory.readbyte(CID))
end

-- WHERE THE STEPS COME FROM: the one Action Steps list, or one out of the
-- library. Guard Action Type is the switch, the same way it already is for
-- Action Steps - a second enable flag would only give the two a way to
-- disagree.
local picked = nil

local function patterns_mode()
	return training_settings ~= nil and training_settings.guard_action == 0xC
end

-- The ticked ones, in list order. An empty list reads as nothing to run.
local function ticked_patterns(which)
	local store = training_settings and training_settings.action_patterns
	local per = store and store[which]
	if type(per) ~= "table" then return nil end
	local row = per[dummy_cid()]
	local items = (type(row) == "table") and row.items or nil
	if type(items) ~= "table" then return nil end
	local out = {}
	for _, it in ipairs(items) do
		if it.use == true and type(it.steps) == "table" and #it.steps > 0 then
			out[#out + 1] = it
		end
	end
	if #out == 0 then return nil end
	return out
end

-- PICKED ONCE PER ARMING, NOT PER TICK.
--
-- schedule is asked many times while one reversal runs - by the arm, by the
-- loop, by the menu - and rolling again on each of them would splice two
-- patterns together one step at a time.
function M.pick_pattern(which)
	local list = ticked_patterns(which)
	if list == nil then picked = nil return nil end
	-- ONE TICKED RUNS EVERY TIME, SEVERAL PICK BETWEEN THEM. The ticks are the
	-- play mode, so there is no second row for them to disagree with
	-- (design_action_pattern_library.md).
	picked = (#list == 1) and list[1] or list[math.random(#list)]
	return picked
end

-- Exposed for the readout and the tests: which one is running right now.
function M.picked_pattern() return picked end

-- EDITING ONE DROPS THE HOLD ON IT.
--
-- The pick is a reference to the item itself, and saving replaces that table
-- so the compile cache misses. Without this the old reference would keep the
-- old steps alive until the next arming, and the menu would answer about a
-- list that no longer exists.
function M.forget_pick() picked = nil end

local function source_seq(which)
	if patterns_mode() then
		-- Still the one that was picked, so every question asked during this
		-- reversal gets the same answer. The fallback is for the menu, which
		-- asks before anything has been armed.
		if picked ~= nil and picked.use == true
		   and type(picked.steps) == "table" and #picked.steps > 0 then
			return picked
		end
		local list = ticked_patterns(which)
		return list and list[1] or nil
	end
	local store = training_settings and training_settings.action_sequences
	local per = store and store[which]
	if type(per) ~= "table" then return nil end
	-- An entry from before sequences were per character. The editor copies
	-- it into the draft on open, but migrates it only on Save - until that
	-- Save it belongs to no one and runs for no one.
	if per.steps ~= nil then return nil end
	return per[dummy_cid()]
end

-- The saved sequence for this trigger AND this character, compiled. nil when
-- there is nothing usable, which every caller treats as "behave as before".
function M.schedule(which)
	local cid = dummy_cid()
	local seq = source_seq(which)
	if seq == nil then return nil end
	if seq ~= cache_src or which ~= cache_which or cid ~= cache_cid then
		local ok, out = pcall(M.compile, seq)
		cache_src, cache_which, cache_cid = seq, which, cid
		cache_out = (ok and out) or nil
	end
	return cache_out
end

-- NO TIMEOUT ANYWHERE HERE.
--
-- A count of frames would be a lie about what is being waited for. The
-- schedule is dropped by the events that actually end it - a new arm replaces
-- it, and loading a state clears it - never by a number.
local pending = nil     -- steps still to fire, in order
local anchor = nil      -- P2 tick counter when the previous step started
-- STEP ONE'S Hold HAS TO BE HANDED OVER SEPARATELY.
--
-- Every later step is queued by service_body, which tags the delivery record
-- with the hold. Step one is not: the arm places it, through machinery in
-- guardCancel that predates all of this and only takes an input list. So a Hold
-- on step one was silently dropped - "walk twenty ticks, then throw" stood
-- still and threw at nothing.
--
-- Parked here for the tick walker to collect once step one's record is gone,
-- rather than pushed at the arm: the arm is not the tick the holding starts on,
-- and asserting a direction while the reversal itself is still being delivered
-- would fight the free-1 machinery for the input word.
local arm_hold = nil
-- ONE SHOT, LIKE arm_hold BESIDE IT.
--
-- The button hold has to be handed over once and forgotten. Asked of the
-- schedule instead, the answer is the same on every tick - so the moment the
-- deadline let go, the next tick armed it again and the attack came out over
-- and over (user, 2026-09-05). The lever hold was never exposed to that,
-- because take_arm_hold clears it as it answers.
local arm_hold_btn = nil
local arm_hold_btn_ticks = nil

-- THE DASH CANCEL'S REVERSE DIRECTION, HELD BETWEEN STEPS.
--
-- A dash-cancel step's compiled list is the plain dash; the reverse direction
-- that makes the move is parked here instead of being an entry, because the
-- tick it starts on is NOT the tick the step comes out on: it is two ticks
-- after the step's last tap (the arm's own v207 rule - the reverse cannot go
-- in before that or there is no dash to cancel), and it has to survive until
-- the next step's button presses on top of it.
--
-- Lifecycle: the walker parks it when a step carrying `rev` runs off its end
-- (park_rev, with the tick that just ended - so `at` lands two ticks past the
-- last tap); rev_lever_now answers it once that tick arrives; the walker
-- merges it into a delivered entry and clears it on the entry that carries a
-- button or its own direction. arm_rev is the same thing for STEP ONE, which
-- the arm places and the walker can only collect afterwards - the same
-- arrangement arm_hold above uses.
--
-- Cleared by a merge, by cancel(), and by the walker when the schedule is
-- spent with nothing merged - a dash cancel whose button never came leaves
-- nothing held.
local rev = nil        -- { lever = <direction name>, at = <tick to start> }
local arm_rev = nil    -- step one's reverse, waiting for its record to end
local arm_rev_alone = false -- and no button follows it (a sequence of that one step)

-- THE WHOLE SCHEDULE, KEPT SO THE LOOP CAN PUT IT BACK.
--
-- pending holds only what is still to come, and the last step takes itself out
-- of it, so by the time the loop needs the list again there is nothing left to
-- read it from. This is the compile's own output and is never mutated - the
-- loop copies step one before changing its wait, because M.schedule caches on
-- the settings table's identity and a mutated entry would be served again.
local loop_sched = nil
-- Which trigger the loop belongs to, so a restart can ask for the list again
-- rather than replay the one compiled at the arm.
local loop_which = nil
-- REVERSAL / COUNTER ATTACK - SPECIFIED CAN LOOP TOO (handoff 2026-10-14, 14).
--
-- Not an Action Steps list, so there is no `which` to ask M.schedule. The guard
-- action hands over a function that builds one lap from the settings as they
-- are now (GA.specified_lap in guardCancel), and loop_refill asks it for every
-- lap: an edit takes effect from the next one, and a setting that no longer
-- builds anything ends the loop instead of replaying the old input. Set only
-- while the Specified Loop row is on (M.specified_loop_on); nil otherwise, so
-- with the row off every path below runs exactly as it did.
local loop_build = nil
-- WHO THE QUEUE BELONGS TO WHEN IT IS NOT AN ACTION SEQUENCE.
--
-- A Random Start Wait on Reversal / Counter Attack - Specified cannot be placed
-- by the arm (see rsw_defer in guardCancel), so the queue here delivers it once
-- the dummy can act. guardCancel only runs the runner and its tick walker under
-- Action Steps / Patterns and cancels the queue under anything else; this
-- names the one other guard action that may use it, for as long as its start
-- is queued, and until the last of its input has gone out. Asked through
-- M.owns.
local oneshot_owner = nil

-- A NEW DRAW FOR EACH LOOP LAP. Looked up when it is needed rather than at load,
-- so the offline tests - which load this file on its own from scripts/ - do not
-- need the module, and read 0 (no wait) without it.
local function rsw_roll()
	local ok, m = pcall(require, "./scripts/randomStartWait")
	if ok and type(m) == "table" and type(m.roll) == "function" then
		return m.roll()
	end
	return 0
end

-- Called by the walker when a step carrying rev runs off its end. `now` is
-- the tick that just ended - the step's last tap - so the holding starts two
-- ticks past it.
--
-- `owner`: a reverse no button is to follow, a dash cancel under Specified with
-- Button None, and the guard action it belongs to. It is held until the dash is
-- over, and the guard action is the runner's until then: guardCancel clears what
-- is parked here on every frame it is not.
function M.park_rev(lever, now, owner)
	if lever == nil then return end
	rev = { lever = lever, at = (now + 2) % 256, alone = owner ~= nil }
	if owner ~= nil then oneshot_owner = owner end
end

-- The lever to assert this tick, or nil. The mod-256 half-window is the same
-- clock convention the anchor uses: a delta past 127 reads as "not yet".
function M.rev_lever_now(now)
	if rev == nil then return nil end
	if (now - rev.at) % 256 > 127 then return nil end
	if rev.alone and (memory.readbyte(P2_BASE + 0x05) ~= 0
	                  or memory.readbyte(P2_BASE + 0x06) ~= 0x14) then
		rev = nil
		return nil
	end
	return rev.lever
end

-- The merge is spent: the button pressed (or the entry's own direction took
-- the lever), so nothing is held any more.
function M.rev_clear()
	rev = nil
end

-- Step one's reverse, collected once its record is gone - the same one-shot
-- contract take_arm_hold above uses.
function M.arm_rev_due(now)
	if arm_rev == nil then return nil end
	local _l = arm_rev
	arm_rev = nil
	M.park_rev(_l, now, arm_rev_alone and "sequence" or nil)
	return _l
end


-- HOW MANY LATER STEPS HAVE GONE OUT, AND HOW MANY WERE DROPPED UNFIRED.
--
-- Steps two and later live here rather than in the game, and nothing in the
-- game can end them - see "NO TIMEOUT ANYWHERE HERE" above. That makes it easy
-- for a schedule to outlive the opportunity that created it, and impossible to
-- see from the screen: what comes out looks exactly like a fresh guard action.
-- Counted so it can be read instead of argued about.
M.steps_fired = 0
M.steps_dropped = 0

-- WHAT EACH STEP ACTUALLY WAITED, IN TICKS.
--
-- A row can say Auto (After) or Auto (Chain) without ever saying how long that
-- turned out to be, and the number is the interesting part: it is the answer
-- the tool was used to find in the first place, and by hand it costs a run per
-- guess. Recorded where the step fires, so it is measured and not predicted.
--
-- Counted the way the Wait row is defined - from the previous step's last
-- input to this step's press - so a numbered step reads back the number that
-- was typed, and an Auto reads what the number would have been.
--
-- MEASURED ONLY. What the row was set to is not carried: it is on the row, and
-- the user asked for the readout to be the half they cannot already see.
--
-- ticks is absent where there is no gap to report. Step one on the first pass
-- is the case: its wait is counted from the TRIGGER, by the arm in
-- guardCancel, not from a step before it - so it carries its Act alone.
--
-- { { index = <step number>, mode = <short name>, ticks = <measured or nil>,
--     op = <ticks this step spends on its own inputs> }, ... }
M.wait_log = {}
-- One pass of the longest list the editor allows (16), plus the Loop item in
-- front of it. The log is cleared at each restart, so it never holds more.
local WAIT_LOG_MAX = 17
local TIMING_LABEL = {
	[TIMING_CHAIN] = "Chain",
	[TIMING_RAPID] = "Rapid",
	[TIMING_CANCEL] = "Cancel",
	[TIMING_LATE_CANCEL] = "Late",
	[TIMING_LANDING] = "Land",
}
local function log_entry(e)
	M.wait_log[#M.wait_log + 1] = e
	while #M.wait_log > WAIT_LOG_MAX do table.remove(M.wait_log, 1) end
end

local function log_wait(step, ticks)
	-- A delayed step one is still step one: its item went in when it was
	-- queued, as the arm's does, and its gap is counted from the trigger.
	if step.start_part then return end
	-- A LOOP RESTART IS NOT STEP ONE'S WAIT, SO IT IS NOT ON STEP ONE'S ITEM.
	--
	-- Round two onwards, loop_refill fires step one with the Loop Wait in
	-- place of its own. Putting that number beside Step.1 would read as step
	-- one's setting, and printing both would read as two gaps added together.
	-- So the gap is its own item and step one keeps only what is still true of
	-- it on this pass: how long its input takes.
	if step.is_loop then
		-- ONE PASS AT A TIME, AND THE LOOP ITEM AT THE FRONT OF IT.
		--
		-- Kept whole, the line grew past the right edge of the screen and the
		-- Loop item - the newest, and the one being looked for - was the part
		-- that fell off. Reported: the readout "starts at Step.1" and the loop
		-- wait cannot be read (user, 2026-09-06).
		--
		-- Cleared here instead of trimming the oldest, because trimming drops
		-- the Loop item first: it is the oldest of the pass it belongs to.
		M.wait_log = {}
		log_entry({ mode = "Loop", ticks = ticks })
		log_entry({ index = step.index, op = step.op_ticks })
		return
	end
	local mode = TIMING_LABEL[step.timing]
	if mode == nil then mode = step.auto and "Auto" or "Set" end
	log_entry({
		index = step.index,
		mode  = mode,
		ticks = ticks,
		op    = step.op_ticks,
		-- Only a connect-timed step can miss a gate, and only then is there
		-- anything to name. gate_why is nil once a gate has opened.
		why   = CONNECT_TIMED[step.timing] and gate_why or nil,
	})
end

-- THE LINE THE HUD PRINTS, BUILT HERE SO IT CAN BE TESTED.
--
--   Step.1 Act:3 / Step.2 Wait:13 Act:1 / Loop Wait:11 / Step.1 Act:3
--
-- Wait is measured, in ticks, from the previous step's last input to this
-- step's press - the same thing the Wait row names. Act is what this step then
-- spends entering its own inputs: 1 for a bare button, more for a motion.
--
-- An item carries whichever of the two it has. Step one has no Wait: on the
-- first pass its gap is counted from the trigger, and on a loop pass the gap
-- belongs to the Loop item in front of it.
--
-- The setting is not repeated. It is on the row already, and a number that is
-- sometimes the setting and sometimes the result cannot be read at a glance.
local function wait_log_items()
	local out = {}
	for _, e in ipairs(M.wait_log) do
		-- "Step.2", not "Step#2". A hash next to a digit is hard to pick out
		-- at this font size (user, 2026-09-06).
		local t = (e.mode == "Loop") and "Loop"
			or ("Step." .. tostring(e.index or "?"))
		if e.ticks ~= nil then t = t .. " Wait:" .. e.ticks end
		if e.op ~= nil then t = t .. " Act:" .. e.op end
		-- The gate never opened, so the step went out on its deadline. The
		-- tag says which condition it was still waiting on.
		if e.why ~= nil then t = t .. " ?" .. e.why end
		out[#out + 1] = t
	end
	return out
end

function M.wait_log_text()
	local items = wait_log_items()
	if #items == 0 then return nil end
	return table.concat(items, " / ")
end

-- THE SAME LINE, BROKEN TO FIT.
--
-- One line ran off the right edge and took the newest items with it. Wrapped
-- on the separator, never inside an item: half of "Wait:25" at the end of a
-- line is worse than a shorter line.
--
-- A line that continues keeps its trailing "/" so the break is visibly a break
-- and not the end of the pass.
function M.wait_log_lines(cols)
	local items = wait_log_items()
	if #items == 0 then return nil end
	local lines, cur = {}, nil
	for _, it in ipairs(items) do
		if cur == nil then
			cur = it
		elseif #cur + 3 + #it <= cols then
			cur = cur .. " / " .. it
		else
			lines[#lines + 1] = cur .. " /"
			cur = it
		end
	end
	lines[#lines + 1] = cur
	return lines
end

function M.cancel()
	M.first_waiting = false
	rd_head = nil
	prepicked = false
	if pending ~= nil then
		M.steps_dropped = M.steps_dropped + #pending
	end
	pending = nil
	anchor = nil
	arm_hold = nil
	arm_hold_btn = nil
	arm_hold_btn_ticks = nil
	rev = nil
	arm_rev = nil
	loop_sched = nil
	loop_which = nil
	loop_build = nil
	-- oneshot_owner is NOT dropped here. A cancel can land while a Specified
	-- start is half delivered (a refused chance, the match ending), and the
	-- walker only runs while the guard action is owned - drop it now and the
	-- rest of that input list sits in the delivery slot for good, so nothing
	-- can arm again. M.service lets go once the slot is empty.
	air_seen = false
	contact_used = false
	rapid_used = false
	gate_busy_seen = false
	-- AND THE DIRECTION THE LAST TIMING STEP LEFT DOWN.
	--
	-- Every other piece of per-run state is dropped here; this one was missed.
	-- It is only cleared where $39 goes back to zero, and that test lives in
	-- refresh_contact, which is reached from M.service - which is not called at
	-- all once Guard Action Type is something other than Action Steps. So a run
	-- cancelled while the contact was still live left a direction latched, and
	-- the next time the mode was selected the walker asserted it before
	-- anything had been armed.
	held_after = nil
	-- Interrupted: the facing it kept goes too.
	inputOrientation.steps_end()
end

-- Steps still waiting. Zero and nil read the same to the caller.
function M.pending_count()
	return (pending ~= nil) and #pending or 0
end

-- Compiles the trigger's sequence, keeps steps 2..n, and returns the first so
-- the caller can queue it exactly where it queues a motion today.
function M.arm(which)
	-- THE ROLL HAPPENS HERE, BEFORE ANYTHING IS ASKED FOR THE STEPS - unless
	-- M.prepick already made it for this arm.
	if patterns_mode() and not prepicked then M.pick_pattern(which) end
	prepicked = false
	rd_head = nil
	local sched = M.schedule(which)
	if sched == nil then return nil end
	inputOrientation.steps_begin()
	pending = {}
	for i = 2, #sched do pending[#pending + 1] = sched[i] end
	if #pending == 0 then pending = nil end
	anchor = nil
	arm_hold = sched[1].hold
	arm_hold_btn = sched[1].hold_btn
	arm_hold_btn_ticks = sched[1].hold_btn_ticks
	arm_rev = sched[1].rev or sched[1].rev_alone
	arm_rev_alone = sched[1].rev == nil and sched[1].rev_alone ~= nil
	loop_sched = sched
	loop_which = which
	loop_build = nil
	oneshot_owner = nil
	air_seen = false
	contact_used = false
	rapid_used = false
	gate_busy_seen = false
	-- Same reason as in M.cancel: a new run must not inherit the direction the
	-- previous one was still holding.
	held_after = nil
	-- A fresh run, so the readout is this run's numbers and not the last one's.
	--
	-- Step one goes in on the arm path, not through service_body, and its wait
	-- is measured from the trigger by guardCancel - a different question from
	-- the one this readout answers. Its Act is not a measurement though: it is
	-- how long its input list is, known here, so the row starts with it.
	M.wait_log = {}
	log_entry({ index = 1, op = sched[1].op_ticks })
	return sched[1].sequence
end

-- RANDOM START WAIT: STEP ONE, WHEN THE ARM CANNOT PLACE IT (user, 2026-10-02).
--
-- The arm aims at the free tick and nothing else: the motion goes into the
-- buffer during the stun and the press lands on free-1 (a special) or free+0.
-- A start that waits cannot ride that - the motion would go stale long before
-- a sixty Tick wait was over - so guardCancel hands it here instead, with
-- everything the arm would have asked already answered:
--
--   wait      the drawn number of Ticks
--   adj       -1 for a special (pressed on free-1), 0 for everything else
--   delay     the press offset after the motion: Guard Action Delay, or step
--             one's Wait in a sequence
--   hold_dir  whether the direction stays down while the button waits
--   rev       a dash cancel's reverse direction (Specified only)
--   lever     the Button Lever row (Dummy tab), as names, or nil
--   auto_dash the dash motion's name when Guard Action Delay is Auto
--             (Specified only) - see DASH_ACTION_ID
--   delay_extra  with auto_dash, the button's Random Delay draw (v11.7.21.2),
--             which `delay` already holds but the Auto swap would drop
--
-- The step waits until the dummy can act on the ground, then goes in on the
-- tick clock aimed so the press lands `wait` Ticks after the tick the arm would
-- have pressed on - a numbered Wait's own arithmetic, `wait - lead`, from that
-- tick. A wait shorter than the input itself cannot be met from there and comes
-- out as early as the input allows.
--
-- WITH A DELAY, THE BUTTON IS A STEP OF ITS OWN. The arm splits the press from
-- the motion when the button waits (v173): the motion finishes where it always
-- would and only the button moves. Here that is two steps - the motion, then a
-- one-entry press `delay` Ticks after its last tap - which is exactly how a
-- numbered step after a dash already lands. A dash cancel adds the arm's two
-- Ticks and parks its reverse the way a dash-cancel step does.
local LEVER_NAME = {
	["forward"] = true, ["back"] = true, ["up"] = true, ["down"] = true,
	["h_charge"] = true, ["v_charge"] = true,
}
-- Guard Action Delay = Auto on a dash: the arm's own per-character number is an
-- ARM-path offset, and this path is the step path, which was measured on its
-- own (MEASURED_STEP_FLOORS - for the cancels the two run from four under to
-- nine over). So the button step asks auto_ticks_for, exactly as an Attack
-- step after a Dash step does.
local DASH_ACTION_ID = {
	["forward dash"] = "dash.f", ["back dash"] = "dash.b",
	["forward dash cancel"] = "dashc.f", ["back dash cancel"] = "dashc.b",
}

local function start_steps(src, o)
	local list = src and src.sequence
	if type(list) ~= "table" or #list == 0 then return nil end
	local dirs, btns = {}, {}
	for _, k in ipairs(list[#list]) do
		if LEVER_NAME[k] then dirs[#dirs + 1] = k else btns[#btns + 1] = k end
	end
	local adj = o.adj or 0
	local delay = o.delay or 0
	local a = {}
	for k, v in pairs(src) do a[k] = v end
	a.start_free = true
	a.start_part = true
	a.timing = nil
	a.auto = false
	a.wait = 0
	a.is_loop = nil
	-- Step one's Random Delay was drawn with the Random Start Wait and is in
	-- o.wait already (guardCancel, GA.rsw_defer); drawing it again here would
	-- count it twice.
	a.rdelay = nil
	local split = (#btns > 0) and (delay > 0 or o.rev ~= nil)
	if not split then
		local seq = list
		-- The lever row replaces the direction the press rides on, or with no
		-- button the last direction of the motion (Neutral, {}, is left alone
		-- there). The arm applies it everywhere except a special pressed on
		-- free-1, where the motion and the press are one injection.
		if o.lever ~= nil and adj == 0 and (#btns > 0 or #o.lever > 0) then
			seq = {}
			for i = 1, #list - 1 do seq[i] = list[i] end
			local e = {}
			for _, k in ipairs(o.lever) do e[#e + 1] = k end
			for _, k in ipairs(btns) do e[#e + 1] = k end
			seq[#list] = e
		end
		a.sequence = seq
		a.lead = lead_ticks(seq)
		-- With no button the delay moves the last tap, as on the arm.
		a.start_wait = adj + (o.wait or 0) + delay
		-- And a reverse has no button to be let go by (M.park_rev). A sequence's
		-- own, on its last step, is kept.
		a.rev_alone = o.rev or a.rev_alone
		return { a }
	end
	local mseq = {}
	for i = 1, #list - 1 do mseq[i] = list[i] end
	mseq[#list] = dirs
	a.sequence = mseq
	a.lead = lead_ticks(mseq)
	a.start_wait = adj + (o.wait or 0)
	-- The step's own holds and reverse belong after the press, so they move to
	-- the button step. What is held between the two is the arm's choice.
	a.hold, a.hold_btn, a.hold_btn_ticks = nil, nil, nil
	a.rev = o.rev
	if o.rev == nil and o.hold_dir and #dirs > 0 then a.hold = dirs end
	local e = {}
	if o.lever ~= nil then
		for _, k in ipairs(o.lever) do e[#e + 1] = k end
	elseif o.rev == nil and o.hold_dir then
		for _, k in ipairs(dirs) do e[#e + 1] = k end
	end
	for _, k in ipairs(btns) do e[#e + 1] = k end
	-- rev_ticks: how far after the reverse's own two ticks the button sits. Two
	-- is the arm's own arrangement; a loop lap asks for one (GA.specified_lap).
	local bwait = delay + ((o.rev ~= nil) and (o.rev_ticks or 2) or 0)
	if o.auto_dash ~= nil and DASH_ACTION_ID[o.auto_dash] ~= nil then
		local n = M.auto_ticks_for({ action = DASH_ACTION_ID[o.auto_dash] },
		                           { action = "atk" })
		-- The Random Delay on the button (v11.7.21.2) was added to the arm's
		-- number in `delay`; it goes back on top of the step's own.
		if n ~= nil then bwait = n + (o.delay_extra or 0) end
	end
	local b = {
		sequence = { e },
		motion = src.motion,
		button = src.button,
		index = src.index,
		wait = bwait,
		auto = false,
		lead = 0,
		op_ticks = 1,
		start_part = true,
		hold = src.hold,
		hold_btn = src.hold_btn,
		hold_btn_ticks = src.hold_btn_ticks,
		rev = src.rev,
	}
	return { a, b }
end

-- 22, with a neutral in front of it or without: its two Downs are asked for as new presses, and the
-- Pose, or a guard, may hold one already (let_go_first).
local function is_taps(list)
	local i = #list > 0 and #list[1] == 0 and 1 or 0
	return #list == i + 4 and #list[i + 2] == 0 and list[i + 1][1] == "down" and list[i + 3][1] == "down"
end
-- The direction of a dash, whose two taps are the same; nil for anything else.
local function dash_dir(list)
	local dir = #list >= 3 and #list[1] == 1 and #list[2] == 0 and list[1][1] or nil
	return (dir == "forward" or dir == "back") and list[3][1] == dir and dir or nil
end
function M.first_dash(which)
	local sched = M.schedule(which)
	return sched and dash_dir(sched[1].sequence) or nil
end
-- A step that opens with a direction which may be held already (let_go_first): a copy of its
-- record for that, the schedule's own stays as it is.
local function lets_go(step)
	if step.opens ~= nil then return step end
	local opens = dash_dir(step.sequence) or is_taps(step.sequence) and #step.sequence[1] > 0 and "down"
	if not opens then return step end
	local a = {}
	for k, v in pairs(step) do a[k] = v end
	a.opens, a.ahead, a.sequence = opens, {}, { unpack(step.sequence) }
	return a
end

-- AFTER AIR GUARD (guardCancel.lua, GA.air_start): where the start waits.
--   nil     the first Tick the dummy can act on the ground, and the wait
--   "air"   aimed from inside the guard's stun (air_guard_left), so the press is
--           on the first Tick the dummy can act. The run-up goes in during the
--           hitstop, so its entries count there
--   "land"  the gate of an Auto (Landing) step; the wait is counted from there
local function start_at(list, o)
	if list == nil or o == nil or o.start == nil then return list end
	local a = list[1]
	-- A special gets no Tick ahead of a normal here (adj, kd_press_base): out of
	-- an air guard both are taken from the same Tick on.
	a.start_wait = a.start_wait - (o.adj or 0)
	-- Button Wait counts from the last direction's first Tick, as on the ground,
	-- and a button in a step of its own from its second (a direction takes two). A
	-- special's motion goes in that Tick sooner; behind a dash or a jump, which
	-- cannot, the wait is one less. A dash cancel's reverse has its own (rev_ticks)
	-- and Auto's number was measured for the step.
	local button, early = list[2], 0
	if button ~= nil and o.rev == nil and DASH_ACTION_ID[o.auto_dash] == nil
	   and #a.sequence[#a.sequence] > 0 then
		if (o.adj or 0) < 0 then early = 1 else button.wait = math.max(button.wait - 1, 0) end
	end
	a.lead = a.lead + early
	-- Not in front of a charge ({ back, h_charge }): there it is to stay held.
	if #a.sequence > 1 and #a.sequence[1] == 1 and LEVER_NAME[a.sequence[1][1]] then
		a.opens = a.sequence[1][1]
		local e = a.sequence[2]
		a.ahead = (#e == 2 and LEVER_NAME[e[1]] and LEVER_NAME[e[2]]
		           and (e[1] == a.opens or e[2] == a.opens)) and a.sequence[1] or {}
		a.sequence = { unpack(a.sequence) }
	end
	a.through_freeze = true
	if o.start == "air" then
		a.start_free = "air"
	else
		a.start_extra, a.start_free, a.start_wait = a.start_wait, nil, nil
		a.timing = TIMING_LANDING
	end
	for _, part in ipairs(list) do part.after_air = o.start end
	return list
end

-- What goes in front of a dash or a command whose first direction is held already: Back
-- may be held by the guard while the attack it guarded goes on, any by the Pose, Down by
-- the command the last guard broke off. Every Tick until it goes, so that nothing is
-- spent on it when there is nothing to let go of.
--   One Tick of nothing, while it is held: both can ask for it as a new press.
--   Two Ticks more of the first, where the second is the diagonal next to it (41236,
--   236): the game has counted the one that was held as the command's first already,
--   and second_in_time picks where the second goes in.
--   Back is 1 on either side: the game has turned $123 to the facing (ROM 0x02218E).
local OPENS_BIT = { ["back"] = 0x01, ["forward"] = 0x02, ["down"] = 0x04, ["up"] = 0x08 }
local LONGEST_STEP = 19
local function let_go_first(step, now)
	local bit = OPENS_BIT[step.opens]
	local down = memory.readbyte(P2_BASE + 0x123) % (bit * 2) >= bit
	if down then step.down_at = now end
	if #step.ahead > 0 and step.down_at ~= nil then down = (now - step.down_at) % 256 < LONGEST_STEP end
	if down == (step.let_go == true) then return end
	step.let_go = down
	if down then
		table.insert(step.sequence, 1, step.ahead)
	else
		table.remove(step.sequence, 1)
	end
	step.lead = step.lead + (down and 1 or -1) * entry_cost(step.ahead)
end

-- WHERE THE SECOND DIRECTION GOES IN, on the Tick the step is handed over. From the
-- first one on the game waits 14 to 19 Ticks for it (drawn, ROM 0x02A55A), reads
-- nothing on the last of them, and wants the first again - held will do - on the Tick
-- after. A second one that comes on either of the two Ticks is lost, and the command with
-- it: 22 of 73 for 41236 after a guard in the air, in the game. What is left of the
-- waits stands in the dummy's command blocks (VSAV_MEMORY_NOTES, 9). Of the three
-- places, two Ticks apart, a wait can spoil one, so two waits - 41236 with a punch and
-- with a kick - leave one.
--   What a block waits for stands in its first two bytes: 0202 a second direction, 0604 the
-- Forward of a charged 46.
local BLOCK1, BLOCK12 = P2_BASE + 0x300, P2_BASE + 0x358
local function waits(what, left)
	for b = BLOCK1, BLOCK12, 8 do
		if memory.readword(b) == what then
			local t = memory.readbyte(b + 4)
			if t == left or t == left + 1 then return true end
		end
	end
	return false
end
M.waits = waits
local function runs_out(left) return waits(0x0202, left) end

-- WHAT THE GAME HAS COUNTED OF EACH COMMAND. The blocks say how many directions (+1, twice), not
-- which: that is kept here, a digit each, as $12B had them on the Tick before - and by Tick, so
-- that one the emulator runs again finds what was there ahead of it.
local counts, before, by_tick = {}, {}, {}
local function lever_now() return memory.readbyte(P2_BASE + 0x12B) % 16 end
function M.note_commands()
	local now, lever = memory.readbyte(P2_TICKS), string.format("%x", lever_now())
	counts, before = {}, by_tick[(now - 1) % 256] or {}
	for b = BLOCK1, BLOCK12, 8 do
		local n, had = math.floor(memory.readbyte(b + 1) / 2), before[b] or ""
		if memory.readbyte(b) ~= 0 and n > 0 then
			counts[b] = n <= #had and had:sub(1, n) or (n == #had + 1 and had .. lever or "?")
		end
	end
	by_tick[now], by_tick[(now - 8) % 256] = counts, nil
end
local function begins(had, cmd) return had ~= nil and cmd:sub(1, #had) == had end
M.TAPS = "0"                                        -- 22
-- A command in the same digits; nil for what is none of three directions or more: a dash, buttons
-- in between, 360 (the game reads it in a way of its own).
local function spell(list)
	if list == nil or #list < 3 then return nil end
	if is_taps(list) then return M.TAPS end
	if #list[1] ~= 1 or list[1][1] == "up" then return nil end
	local cmd = ""
	for i, e in ipairs(list) do
		local lever = 0
		for _, v in ipairs(e) do
			if OPENS_BIT[v] then lever = lever + OPENS_BIT[v] elseif i < #list then return nil end
		end
		if lever == 0 then return nil end
		cmd = cmd .. string.format("%x", lever)
	end
	return cmd
end
-- The command so, where the game has counted a beginning of it, or holds the Down of a 22.
-- nil: the motion goes in as it is.
function M.counted(list)
	local cmd = spell(list)
	if cmd == M.TAPS then
		if lever_now() % 8 >= 4 then return cmd end
		for _, had in pairs(counts) do if #had == 1 and tonumber(had, 16) % 8 >= 4 then return cmd end end
		return nil
	end
	for b = BLOCK1, cmd and BLOCK12 or 0, 8 do
		if begins(counts[b], cmd) or begins(before[b], cmd) then return cmd end
	end
	return nil
end
-- Whether all but its last direction is counted.
function M.last_awaited(cmd)
	for b = BLOCK1, BLOCK12, 8 do
		if begins(counts[b], cmd) and #counts[b] == #cmd - 1 then return true end
	end
	return false
end
-- A DP THE GAME HAS HALF COUNTED - Forward, Down (the last Forward of an answer a second hit broke
-- off, then the Pose's Down) - is finished by the Down-Forward of a 236 after it, and the button
-- brings the DP. Only its wait ending takes it out of the way. Not for 421 behind Back: a guard's
-- Back and the Pose's Down count that often, and waiting on it would hold up 214.
function M.dp_in_the_way(cmd)
	if cmd:sub(2, 2) ~= "6" then return false end       -- only a Down-Forward finishes it
	for b = BLOCK1, BLOCK12, 8 do
		if counts[b] == "24" and not begins(counts[b], cmd) then return true end
	end
	return false
end
-- How long a motion is for the arm: two more, where its second direction may have to wait.
function M.length(list)
	return #list + (M.counted(list) and 2 or 0)
end
-- IS IT LOST, with its second direction `from` Ticks from now and every other one `each` Ticks
-- behind the one before? The game goes on where it stands in the command. It gives up when the
-- wait for the next direction is over (+4): nothing is read on that Tick, and on the one after the
-- first is wanted again. One that waits for the button is left to run out. Now (from = 0) the first
-- has to be in as well. Of 22 only the first Down can be, on that Tick.
function M.loses(cmd, from, each)
	if cmd == M.TAPS then return from == 0 and lever_now() ~= 0 or runs_out(from == 0 and 0 or 1) end
	if from == 0 and string.format("%x", lever_now()) ~= cmd:sub(1, 1) then return true end
	for b = BLOCK1, BLOCK12, 8 do
		local n, out = counts[b] and #counts[b], memory.readbyte(b + 4) - 1
		if begins(counts[b], cmd) then
			if n == #cmd or (out >= math.max(from - 1, 0) and out <= from + (n - 1) * each) then return true end
		elseif from == 0 and n == nil and begins(before[b], cmd) then return true end
	end
	return false
end
-- A DP THE GAME HAS HALF COUNTED takes a 236 handed over now: behind the Forward the input
-- before ended on, its Down is the DP's second direction and the Down-Forward its third (in game:
-- Soul Fist laps came out as Shadow Blade, Chaos Flare laps as Demon Cradle). Only the end of that
-- wait takes it out of the way, so nothing goes in ahead until then, a Tick an entry - not Down,
-- which is what it takes. Answers how many. "2", Forward counted, would take the first direction;
-- "24" the second, two Ticks on. On the ground only: in the air the press's Tick is the height.
-- Not where the 623 is the guard cancel alone (seq_has_dp): finished outside guard it gives nothing,
-- and waiting held Jedah's Dio Sega back 10 to 15 Ticks (in game).
local function dp_wait(list, i)
	local motion = spell(i == 0 and list or { unpack(list, i + 1) })
	if motion == nil or motion:sub(1, 2) ~= "46" or memory.readbyte(P2_BASE + 0x38) ~= 0 then return 0 end
	if seq_has_dp ~= nil and not seq_has_dp(memory.readbyte(P2_BASE + 0x382)) then return 0 end
	local wait = 0
	for b = BLOCK1, BLOCK12, 8 do
		local at = counts[b] == "2" and 0 or counts[b] == "24" and 2
		if at and memory.readbyte(b) == 2 then wait = math.max(wait, memory.readbyte(b + 4) - 1 - i - at) end
	end
	return wait
end
-- A LATER STEP OR A LAP, WHOSE COMMAND THE GAME HAS COUNTED THE BEGINNING OF. It is handed over
-- at one go, two Ticks an entry: the first direction stays in until the next is not lost, or the
-- nothing in front of a 22 does. Not for a step aimed at a touchdown: that one is placed to the
-- Tick (sooner, below), unless its deadline lets it out.
--   22, `from` its first Down: that one is not read on the Tick the wait ends, and behind two Downs
-- of the answer before no other is until then.
--   may_wait: a step whose Tick no hit gives waits for a half counted DP too (dp_wait).
local function in_time(list, may_wait)
	local i = #list[1] == 0 and 1 or 0
	local taps = is_taps(list)
	local cmd = M.counted(taps and list or { unpack(list, i + 1) })
	local charge = #list == i + 2 and #list[i + 1] == 1 and list[i + 1][1] == "back" and #list[i + 2] > 0
	local wait = may_wait and dp_wait(list, i) or 0
	local function lost(n)
		if charge then return waits(0x0604, i + 2 + 2 * n) end
		if cmd == nil then return false end
		if cmd == M.TAPS then
			local what, left = memory.readword(BLOCK1), memory.readbyte(BLOCK1 + 4)
			return what == 0x0202 and left == i + n + 1 or what == 0x0204 and left > i + n
		end
		return M.loses(cmd, wait + i + 2 + 2 * n, 2)
	end
	local n = 0
	while n < 7 and lost(n) do n = n + 1 end
	if n == 7 then n = 0 end
	if n == 0 and wait == 0 then return list, 0 end
	local out = { unpack(list) }
	for _ = 1, n do table.insert(out, taps and 1 or i + 1, taps and {} or list[i + 1]) end
	for _ = 1, wait do table.insert(out, i + 1, {}) end
	return out, (taps and n or 2 * n) + wait
end
local function second_in_time(step)
	if not runs_out(4) then return end
	step.sequence[2] = step.sequence[3]
	if runs_out(2) then step.sequence[1] = step.sequence[3] end
end

-- AIMED AT A TOUCHDOWN, a step cannot wait in front of its second direction: the button is placed on
-- the landing. Where that direction would come as a wait for it ends, the list goes in sooner and the
-- second stays in longer by as much: the button falls where it did. There are four places for it, two
-- Ticks apart, and a wait spoils one of them. Several commands count the same first direction at once
-- (Demitri has five behind Down) and which wait is the one's is not known, so all of them are kept
-- clear of. Answers the list to hand over now and how many Ticks sooner that is, or nil: nowhere else,
-- and not where the sooner one would be lost as well. The list of a later step has a Tick of nothing in
-- front (`i`), which stands where it did.
local function sooner(step)
	local list, lead = step.sequence, step.lead or 0
	local i = list[1] and #list[1] == 0 and 1 or 0
	if step.after_air or (step.start_extra or 0) > 0 or lead <= 0 or #list < i + 3
	   or memory.readbyte(P2_BASE + 0x38) == 0 or memory.readbyte(P2_BASE + 0x5C) ~= 0
	   or seq_ticks_to_landing == nil then return nil end
	local landing = seq_ticks_to_landing()
	local ahead = landing and landing - lead
	-- One entry more for every two Ticks ahead of its time: the same Tick of the landing is the
	-- button's. One more a single Tick ahead, where the gate opened late, lands it on the next.
	if ahead ~= 6 and ahead ~= 4 and ahead ~= 2 and ahead ~= 1 then return nil end
	local n = math.ceil(ahead / 2)
	local cmd = M.counted({ unpack(list, i + 1) })
	if cmd == nil or cmd == M.TAPS or M.loses(cmd, i + 2, 2) then return nil end
	for k = 0, n - 1 do
		if not M.loses(cmd, ahead + i + 2 - 2 * k, 2) then return nil end
	end
	local out = { unpack(list) }
	for _ = 1, n do table.insert(out, i + 2, list[i + 2]) end
	return out, 2 * n
end

-- Ticks until the dummy can act after a guard in the air, from inside its stun;
-- nil anywhere else. The jump state is back, and takes input, on the Tick after the
-- one the hitstop ($5C) reads 0 on (ROM 0x025286; VSAV_MEMORY_NOTES).
local function air_guard_left()
	if memory.readbyte(P2_BASE + 0x05) ~= 2 or memory.readbyte(P2_BASE + 0x54) ~= 0xFF
	   or memory.readbyte(P2_BASE + 0x38) == 0 then return nil end
	return memory.readbyte(P2_BASE + 0x5C) + 1
end

-- THE NEXT GUARD IN THE AIR BREAKS INTO THE COMMAND OF THE LAST ONE'S ANSWER. When all but
-- its last entry is in, that one goes in too: the command is taken inside the stun, where
-- nothing comes of it. The game would go on waiting for the last direction, 14 to 19 Ticks
-- from the one before (0x02A55A again), and the shortest wait ends on the very Tick the next
-- answer presses when the guards are 12 Ticks apart: its command was lost in 27 of 127, in
-- the game. Not where that would hold up the next answer, as long as this one: the stun of a
-- projectile is over in 5 Ticks, before any such wait.
function M.break_off(player)
	local q = player.pending_input_sequence
	if q == nil or q.pb_tick then return end
	local n = #q.sequence
	player.pending_input_sequence = nil
	if q.seq_tick and n > 1 and q.current_frame == n
	   and list_ticks(q.sequence) + 1 < (air_guard_left() or 0) then
		queue_input_sequence(player, { q.sequence[n] })
		q = player.pending_input_sequence
		q.seq_tick, q.seq_through_freeze, q.broken_off = true, true, true
	end
end

-- STEP ONE DEFERRED AND NOT YET OUT (v11.7.29.1; review of bbe8bfe). A Random
-- Start Wait (or step one's Random Delay) parks the first run in `pending`
-- instead of the delivery slot, so the slot test in M.menu_open read it as a
-- run in progress and the menu dropped it. True from the deferred arm until
-- its first segment is handed out.
M.first_waiting = false

-- The per-run state M.arm resets, for the two entries below.
local function start_reset()
	M.first_waiting = false
	rd_head = nil
	anchor = nil
	arm_hold = nil
	arm_hold_btn = nil
	arm_hold_btn_ticks = nil
	arm_rev = nil
	air_seen = false
	contact_used = false
	rapid_used = false
	gate_busy_seen = false
	held_after = nil
	M.wait_log = {}
end

-- Action Steps / Action Patterns. The whole list is queued, step one first and
-- waiting; the loop keeps the list as compiled, so its laps are unchanged.
function M.arm_deferred(which, o)
	if patterns_mode() and not prepicked then M.pick_pattern(which) end
	prepicked = false
	local sched = M.schedule(which)
	if sched == nil then return false end
	local first = start_at(start_steps(sched[1], o or {}), o)
	if first == nil then return false end
	start_reset()
	inputOrientation.steps_begin()
	pending = first
	M.first_waiting = true
	for i = 2, #sched do pending[#pending + 1] = sched[i] end
	loop_sched = sched
	loop_which = which
	loop_build = nil
	oneshot_owner = nil
	log_entry({ index = 1, op = sched[1].op_ticks })
	return true
end

-- Reversal / Counter Attack - Specified: one input list. `owner` is the guard
-- action it belongs to - see oneshot_owner. `build`, with the Specified Loop
-- row on, is what makes every lap after this one (loop_build); with it off the
-- start runs once, as it always has.
function M.arm_oneshot(owner, list, o, build)
	if type(list) ~= "table" or #list == 0 then return false end
	local first = start_at(start_steps({ sequence = list, index = 1,
	                                     op_ticks = list_ticks(list) }, o or {}), o)
	if first == nil then return false end
	start_reset()
	inputOrientation.steps_begin()
	pending = first
	M.first_waiting = true
	loop_sched = nil
	loop_which = nil
	loop_build = (type(build) == "function" and M.specified_loop_on()) and build or nil
	oneshot_owner = owner
	return true
end

-- An answer to an air guard that has still to go in, up to its button: "air" or
-- "land", where it starts. nil: none.
function M.waits_after_air()
	return pending ~= nil and pending[1] ~= nil and pending[1].after_air or nil
end

-- The Specified Loop row (training_settings.specified_loop). Read live, like
-- M.loop_on: switching it off stops the loop at the next lap.
function M.specified_loop_on()
	return training_settings ~= nil and training_settings.specified_loop == true
end

-- A SPECIFIED FIRST RUN THE ARM PLACED ITSELF (no Random Start Wait).
--
-- That input never passes through here - guardCancel queues it into the
-- delivery slot as it always has, and every measurement of the reversal's
-- timing was made on that. All this does is take the guard action over for the
-- laps after it: owned, the walker runs, and loop_refill builds lap two at
-- once, which then waits behind the first run in the slot (service_body does
-- nothing while the slot is taken) and at its own gate after that. A new first
-- run replaces whatever an earlier lap still had queued: the opportunity is the
-- new one's (handoff 14.2).
function M.arm_specified_loop(owner, build)
	if type(build) ~= "function" or not M.specified_loop_on() then return false end
	if pending ~= nil then M.steps_dropped = M.steps_dropped + #pending end
	start_reset()
	pending = nil
	loop_sched = nil
	loop_which = nil
	loop_build = build
	oneshot_owner = owner
	return true
end

-- ONE LAP OF A SPECIFIED LOOP, FROM THE INPUT LIST THE ARM WOULD QUEUE.
--
-- The same conversion a Random Start Wait start goes through (start_steps, with
-- the options rsw_defer builds), so a Button Wait, a dash cancel's reverse and
-- the Button Lever row come out on every lap as on the first. What start_steps
-- adds for a FIRST run is taken back off: start_free would be answered before
-- the lap's own gate (service_body tests it first), and start_wait carries the
-- arm's free-1 press offset, which the lap has no use for - loop_refill gives
-- step one the landing gate, and its run-up comes from the list itself (lead).
function M.specified_lap(list, o)
	if type(list) ~= "table" or #list == 0 then return nil end
	local out = start_steps({ sequence = list, index = 1,
	                          op_ticks = list_ticks(list) }, o or {})
	if out == nil then return nil end
	for _, r in ipairs(out) do
		r.start_free, r.start_part, r.start_wait = nil, nil, nil
	end
	return out
end

-- STEP ONE'S RANDOM DELAY, FOR THE ARM (v11.7.21.1).
--
-- Step one goes out on the arm, which only knows the free tick, so its Random
-- Delay is drawn there together with the Random Start Wait (guardCancel,
-- GA.rsw_defer): a total above 0 takes the deferred start, 0 keeps the fastest.
-- The pattern has to be picked first so the draw belongs to the pattern that
-- runs - prepick makes that pick, and the arm that follows uses it.
function M.prepick(which)
	if patterns_mode() then M.pick_pattern(which) end
	prepicked = true
end

function M.draw_first_delay(which)
	local sched = M.schedule(which)
	local n = (sched ~= nil and sched[1] ~= nil) and (sched[1].rdelay or 0) or 0
	if n <= 0 then return 0 end
	return math.random(0, n)
end

-- Whether the runner and its tick walker work for this guard action: always
-- for Action Steps / Patterns, and for a Specified one while its start is
-- queued.
function M.owns(ga)
	if ga == 'sequence' then return true end
	return oneshot_owner ~= nil and ga == oneshot_owner
end

-- Returns step one's hold once, then forgets it. One-shot because the walker
-- asks on every tick where nothing is being delivered, and only the first of
-- those is the moment step one finished.
function M.take_arm_hold()
	local h = arm_hold
	arm_hold = nil
	return h
end

-- Same contract for the button hold: answered once, then gone.
function M.take_arm_hold_button()
	local h, n = arm_hold_btn, arm_hold_btn_ticks
	arm_hold_btn, arm_hold_btn_ticks = nil, nil
	return h, n
end

-- Step one's wait, in the encoding kd_delay_ticks already understands:
-- a count of ticks, or negative for Auto.
function M.first_wait(which)
	local sched = M.schedule(which)
	if sched == nil then return nil end
	return sched[1].raw_wait
end

-- What step one IS, for the parts of the arm that ask about the motion rather
-- than about the list: whether it is a special (which moves the press by a
-- tick), which dash it is (which is what Auto reads), and which button to put
-- in when an entry carries none.
function M.first_motion(which)
	local sched = M.schedule(which)
	if sched == nil then return nil end
	return sched[1].motion
end

function M.first_button(which)
	local sched = M.schedule(which)
	if sched == nil then return nil end
	return sched[1].button
end


-- Whether step one is a named special move. Asked by guardCancel to decide the
-- press offset: a special goes in on free-1, a normal on free+0, and a
-- button-order super is a special whose motion is a name.
function M.first_is_special(which)
	local sched = M.schedule(which)
	if sched == nil then return false end
	return sched[1].special == true
end
-- DOES THE FIRST STEP ASK NOT TO BE PRESSED EARLY?
--
-- Separate from first_is_special on purpose. "Not a special" and "a special
-- that presses like a normal" are different answers, and guardCancel falls back
-- to the motion table when the first is false - which would put DPF back on
-- free-1 and undo the whole point for Kienzan.
function M.first_press_free0(which)
	local sched = M.schedule(which)
	if sched == nil then return false end
	return sched[1].press_free0 == true
end

-- How long the first step is. guardCancel sizes its arm window from the
-- motion's length, so it has to be asked about the compiled list, not about the
-- stick name - they are no longer the same thing.
function M.first_len(which, plain)
	local sched = M.schedule(which)
	if sched == nil then return nil end
	return plain and #sched[1].sequence or M.length(sched[1].sequence)
end

-- What the first step would hold, for tests. NOT what guardCancel uses -
-- that has to be the one-shot above, or the hold re-arms every tick.
function M.first_hold_button(which)
	local sched = M.schedule(which)
	if sched == nil or sched[1].hold_btn == nil then return nil end
	return sched[1].hold_btn, sched[1].hold_btn_ticks
end

-- WHAT "CAN ACT" MEANS ON THE GROUND, AND WHAT IT MEANS IN THE AIR.
--
-- On the ground: neither in stun nor mid-action, the same pair of bytes the
-- recording wizard waits on before it re-offers Play again. Unchanged.
--
-- In the air neither byte ever reaches zero, so that test can never pass and
-- Auto never fired there at all. This is what the GAME tests, read out of the
-- ROM rather than guessed at - 0x052996, in the handler for falling after a
-- dash, and the same shape in the other airborne handlers:
--
--     movea.l ($1c,A6), A0     ; the current animation frame
--     btst    #$1, ($1,A0)     ; does this frame allow another attack?
--     beq     ...              ; no - nothing can come out
--     jsr     $277f8           ; pressed, and not already used this trip
--
-- and $277f8 is
--
--     bsr $274ba               ; $126 & $77 - an attack button's press edge
--     bsr $2759a               ; which button: 0..2 punches, 4..6 kicks
--     btst D1, ($1a6,A6)       ; already used during this air trip?
--     bne ...                  ; yes, refuse
--
-- THE RUNNER ASKS "MAY IT PRESS NOW", NOT "WILL IT COME OUT" (user, 2026-09-25).
--
-- It used to copy both halves of that - the frame's permission and $1a6, the
-- buttons already spent this air trip - and refuse whatever either refused.
-- The second half is gone, for every character. Whether a press becomes an
-- attack is the game's to decide: Bulleta gets a whiffed jumping MK and then a
-- second MK out of one jump (user), and Anakaris throws four and five MPs in
-- one float with $1a6 holding MP's bit the whole time (measured, two floats
-- by hand). A press the game refuses costs one step; a press the runner
-- refused cost the rest of the string.
--
-- What is left is timing, and either of two signals will do:
--
--   * $07 back to 02 - air neutral, the attack before it finished. The air
--     counterpart of After on the ground. Anakaris's float needs it: bit 1 of
--     the frame flags is never set anywhere in it, and every repeated MP came
--     2 to 5 frames after $07 fell back to 02.
--   * the frame's own permission, bit 1 of ($1c)+1 - earlier than that where
--     the animation lets another attack in. Measured on Jedah at 25 and 24.
--
-- THREE EARLIER ATTEMPTS READ $21 INSTEAD, AND $21 IS ONLY A COPY.
--
-- Keying on bit 1 of $21 fitted both measured floors (25 and 24) by
-- coincidence - $21 carries the same flag byte, but the copy is a tick out of
-- step with the frame, so every attempt to line it up properly made it worse.
-- $21's own bit 1 is tested at 0x022BD6 and leads to $27122, which is the
-- DIRECTION check: it gates movement, not attacks.
--
-- Reading ($1c) directly needs no latch. It is the same value, on the same
-- tick, that the game is about to test.
local function air_ready()
	if memory.readbyte(P2_BASE + 0x07) == 0x02 then return true end
	-- Same validity guard autoguard.lua's cel_ptr uses.
	local p = memory.readdword(P2_BASE + 0x1C)
	if p == nil or p < 0x1000 or p >= 0x1000000 then return false end
	return math.floor(memory.readbyte(p + 1) / 2) % 2 == 1
end

local function dummy_free(step)
	if memory.readbyte(P2_BASE + 0x05) ~= 0 then return false end
	if memory.readbyte(P2_BASE + 0x38) == 0 then
		return memory.readbyte(P2_BASE + 0x06) == 0
	end
	return air_ready()
end
-- For guardCancel's walker (seq_free_aim below).
function M.dummy_free_now() return dummy_free(nil) end

-- TICKS UNTIL THE DUMMY'S ANIMATION ENDS, from the game's own cel list - the
-- same walk as guardCancel's anim_ticks_left: $20 is what is left of this cel
-- (027F70 takes one a tick), then each following cel's duration (+0, 24 bytes
-- a cel) up to the one with bit 6 of its flag byte (+1), the last. nil when a
-- cel jumps (bit 7) or no last cel is found.
--
-- In the LAST animation of the dummy's own move this is the time to free.
-- Measured on Sasquatch's Big Branch (invuln_log, archive v11.7.28_10):
-- whiffed, phase 04, the prediction equalled the ticks to free on all 16 ticks
-- read; connected, phases 06 and 08 under one animation, it read one short on
-- all 48. But a move can be several animations, and the end of the first is
-- not the end of the move: the Branch's phase 02 ends into 04 or 06, and a
-- run-up started there went in 95 ticks early (archive v11.7.28_12). So it is
-- only used on an animation already seen to end in free - see FINAL below.
-- Free itself is never taken from it - see seq_free_aim.
function M.anim_ticks_left()
	local p = memory.readdword(P2_BASE + 0x1C)
	if p == nil or p < 0x1000 or p >= 0x400000 then return nil end
	local left = memory.readbyte(P2_BASE + 0x20)
	for _ = 1, 24 do
		local flag = memory.readbyte(p + 1)
		if flag >= 0x80 then return nil end
		if flag % 0x80 >= 0x40 then return left end
		p = p + 0x18
		left = left + memory.readbyte(p)
	end
	return nil
end

-- WHICH ANIMATIONS END THE MOVE, AS SEEN THIS SESSION.
--
-- Keyed by the address of an animation's last cel (the one with bit 6): an
-- animation that went on into another one while the dummy was still busy is
-- false, one the dummy came out of free is true - false stays false, so one
-- that only sometimes ends the move is never aimed at. Nothing is known about
-- a move the first time it is seen, and its dash is the After dash it always
-- was; from the second time on, it is aimed. The addresses are the ROM's, so
-- characters do not collide.
M.final_anim = {}
local seen_last = nil
local function last_cel_of_anim()
	local p = memory.readdword(P2_BASE + 0x1C)
	if p == nil or p < 0x1000 or p >= 0x400000 then return nil end
	for _ = 1, 24 do
		local flag = memory.readbyte(p + 1)
		if flag >= 0x80 then return nil end
		if flag % 0x80 >= 0x40 then return p end
		p = p + 0x18
	end
	return nil
end
M.last_cel_of_anim = last_cel_of_anim
-- Busy in a move of its own on the ground, hit stop or not.
local function in_own_move()
	if memory.readbyte(P2_BASE + 0x05) ~= 0 then return false end
	if memory.readbyte(P2_BASE + 0x38) ~= 0 then return false end
	local a = memory.readbyte(P2_BASE + 0x06)
	return a ~= 0 and a ~= 0x04
end
-- Every pass of the tick hook, before anything is decided.
function M.observe()
	local cur = in_own_move() and last_cel_of_anim() or nil
	if seen_last ~= nil then
		if memory.readbyte(P2_BASE + 0x05) == 0 and memory.readbyte(P2_BASE + 0x38) == 0
		   and memory.readbyte(P2_BASE + 0x06) == 0 then
			if M.final_anim[seen_last] == nil then M.final_anim[seen_last] = true end
			seen_last = nil
			return
		end
		if cur ~= nil and cur ~= seen_last then
			M.final_anim[seen_last] = false
		end
	end
	seen_last = cur
end

-- In a move of its own, on the ground, nothing frozen: not hit or thrown ($05),
-- not in the air ($38), no hit stop ($5C - the animation does not advance
-- through it, so the count would be wrong), not free ($06 0) and not walking
-- ($06 0x04, an animation that loops).
local function own_move_on_ground()
	if memory.readbyte(P2_BASE + 0x05) ~= 0 then return false end
	if memory.readbyte(P2_BASE + 0x38) ~= 0 then return false end
	if memory.readbyte(P2_BASE + 0x5C) ~= 0 then return false end
	local a = memory.readbyte(P2_BASE + 0x06)
	return a ~= 0 and a ~= 0x04
end


-- TOUCHDOWN, FROM THE CLOCK THE REVERSAL ARM ALREADY USES.
--
-- Auto (After) asks the wrong question while the dummy is airborne: $38 sends
-- dummy_free down the air_ready branch, which is "may it press now in the
-- AIR". A grounded follow-up - a crouching normal after a dash attack that
-- ends in the air - is not asking that, and waiting for the whole landing to
-- finish is later than the frame the game will take.
--
-- guardCancel already predicts the touchdown for wake-up and air-recovery
-- reversals (ticks_to_landing replays the ROM physics; kd_land_arm is how far
-- ahead to fire so the press lands ON the actionable tick, not after it). This
-- asks the same clock rather than building a second answer out of $38 edges.
--
-- The direction is already down by then: a landing step is a timing step, so
-- waiting_step_lever holds its lever for the whole descent. That is the input
-- being present at touchdown, which is what a landing cancel is.
-- air_seen (declared beside gate_busy_seen, above M.cancel): seen airborne since
-- this landing step reached the head of the queue. The touchdown is an EDGE, and
-- an edge needs the other side of it remembered.

-- HOW LONG THE NEUTRAL IN THE MIDDLE OF A DASH MAY LAST.
--
-- A dash is N, forward, neutral, forward. The game gives the first forward ten
-- frames to be held, then TEN FRAMES OF NEUTRAL, then takes the second forward.
-- Unlike a special move - where the grace between inputs is one of six random
-- values, 10F at 16/32 down to 15F at 2/32 - the dash grace is FIXED. 10F at
-- Normal speed, 8F at the game's own Turbo setting (NOT the emulator's turbo,
-- which is a different thing and was confused for it here once).
--
-- The tool runs on ticks and one frame is one tick at Normal, so this is ten
-- ticks. Source and the probability table are in VSAV_MEMORY_NOTES.md under
-- "コマンド受付の猶予" - reference material, not something measured here.
--
-- The list spends one tick on that neutral already, so a hold may add nine
-- before the motion expires. Hit stop is eleven ticks ($5C is slammed to 0x0B),
-- which is longer than the whole grace - so a freeze landing on the neutral
-- kills the dash outright, and holding the last press into it presses into a
-- window that has already closed. That is why exceeding this restarts the
-- motion from the top rather than waiting longer.
M.DASH_GRACE_TICKS = 10

-- RANDOM DELAY'S CEILING, AND THE ONE PLACE A SAVED VALUE IS READ (v11.7.21.1).
-- Sixty Ticks, the same as Random Start Wait: small numbers are the human
-- wobble on a fastest input, large ones vary a gap in a pressure string.
M.RANDOM_DELAY_MAX = 60
function M.random_delay_of(step)
	local v = math.floor(tonumber(step and step.random_delay) or 0)
	if v < 0 then v = 0 end
	if v > M.RANDOM_DELAY_MAX then v = M.RANDOM_DELAY_MAX end
	return v
end

-- HOW LONG A HALF-ENTERED DASH STAYS ALIVE, FROM THE ROM (2026-10-02).
--
-- The forward-dash recogniser is 0x02A4C8, called every tick from 0x02239E -
-- before 0x022552 looks at $5C, so it runs straight through hit stop:
--
--   step 0  forward press edge ($127)        -> step 2, timer 12
--   step 2  forward held: wait; neutral       -> step 4, timer 12
--   step 4  forward press edge                -> recognised: $113 = 1 for
--                                                that one tick only
--   every tick in step 2/4: timer - 1, and at 0 back to step 0
--
-- The 12 is the 0x0C written at 0x02A552. The dash itself is only taken by a
-- $06 handler (0x027B80 reads $113), and those do not run during hit stop -
-- so a recognition that falls inside a freeze, or anywhere 0x027B80 refuses,
-- is spent and gone.
M.DASH_STEP_TICKS = 12

-- WHERE THAT STATE LIVES, FOR P2. Read rather than modelled: guardCancel's
-- walker asks the game what step the dash is on before it presses. The forward
-- recogniser is $1F0 (step) / $1F4 (timer), the back one $1F8 / $1FC - the
-- lea ($1f0,A6) / ($1f8,A6) at 0x029F12 / 0x029F1C. Confirmed against a P2 RAM
-- trace on 2026-10-02: step 2 timer 12 on the forward edge, counting down
-- through hit stop, step 4 on the neutral, back to 0 on the recognition.
M.DASH_REC_FORWARD = 0xFF89F0
M.DASH_REC_BACK = 0xFF89F8

-- Which recogniser a delivery's motion runs on, or nil when it is not a dash:
-- its last entry has to be a lone forward or back tap. Everything else - a
-- command motion, an attack - has recognisers of its own and is left alone.
function M.dash_recognizer(list)
	local last = type(list) == "table" and list[#list] or nil
	if last == nil or #last ~= 1 then return nil end
	if last[1] == "forward" then return M.DASH_REC_FORWARD end
	if last[1] == "back" then return M.DASH_REC_BACK end
	return nil
end

-- A SPECIAL THAT LANDS INTO A RECOVERY OF ITS OWN ($06 0x0E / 0x10 / 0x12 on the floor, $05 0:
-- Felicia's Rolling Buckler 13 Ticks, Morrigan's Shadow Blade 3) takes no press before it ends.
local function in_special()
	local a = memory.readbyte(P2_BASE + 0x06)
	return a == 0x0E or a == 0x10 or a == 0x12
end

-- In such a recovery: the Ticks left of its animation (999 where they can't be read: a chain with
-- a jump in it); nil outside one.
function M.landing_recovery()
	if memory.readbyte(P2_BASE + 0x05) ~= 0 or memory.readbyte(P2_BASE + 0x38) ~= 0
	   or not in_special() then return nil end
	return M.anim_ticks_left() or 999
end

-- AN INPUT AIMED AT A TOUCHDOWN THAT RUNS INTO THAT RECOVERY. For guardCancel's walker, on a
-- record with seq_land_lead (the Ticks of its run-up). The last entry used to be pressed on the
-- touchdown, and was lost (a lap of Rolling Buckler then read as Cat Spike). Now it waits until
-- the floor shows which it is, and behind a recovery:
--   a command: its last direction goes in during the last Ticks - the game waits 14 to 19 Ticks
--     for the button from there - and the button on the first free Tick. Where the run-up that
--     went in before the touchdown has run out by then, the motion is entered again.
--   a dash: its second tap waits for free. Where the recogniser would run out first, the motion
--     is entered again in time - behind a tap that uses the old one up, no dash coming of it here.
--   anything else waits for free.
-- Where the recovery's length can't be read, what runs out is entered again as it does.
-- Whatever held the press back, the air or a recovery, what went in is looked at once more on
-- the Tick the dummy is down and free: a hit stop in the air can outlast a command's wait, and a
-- dash's always (a dash aimed at a touchdown came out before, and not after being held).
-- Answers nil: go on; "wait" and the levers to keep in (nil: leave the input alone); "drop": the
-- dummy was hit while waiting; or the levers of the last entry, to go in alone.
M.LAND_FEED = 8                        -- Ticks before free from which a last direction may go in

-- The command of an entry list as the game counts it (a leading nothing aside).
local function held_command(list) return spell({ unpack(list, #list[1] == 0 and 2 or 1) }) end

-- THE BLOCKS A RUN-UP STANDS IN AS IT STARTS TO BE HELD BACK: all but its last direction
-- counted, or complete and waiting for the button. Two of the same motion (a punch and a kick)
-- wait for times of their own, and which of them is the wanted one is not known: the run-up is
-- good only while every one of them is.
local function keep_blocks(q)
	if q.land_blocks ~= nil then return end
	local cmd, out = held_command(q.land_seq or q.sequence), {}
	for b = BLOCK1, (cmd ~= nil and cmd ~= M.TAPS) and BLOCK12 or 0, 8 do
		local had = counts[b]
		if begins(had, cmd) and (#had == #cmd - 1 or (#had == #cmd and memory.readbyte(b) == 4)) then
			out[#out + 1] = b
		end
	end
	q.land_blocks = out
end

function M.landing_hold(q)
	local i, n = q.current_frame or 1, #q.sequence
	if q.seq_land_lead == nil or i > n then return nil end
	-- While it waits, the direction before the last stays in, not the Pose's: the Pose could
	-- finish the command by itself (Forward for a 236), or let a charge go. (A dash's: neutral.)
	local held
	if n > 1 then
		held = {}
		for _, v in ipairs(q.sequence[n - 1]) do if OPENS_BIT[v] then held[#held + 1] = v end end
	end
	local left = M.landing_recovery()
	if left == nil then
		if q.land_held and memory.readbyte(P2_BASE + 0x05) ~= 0 then return "drop" end
		if i < n or (q.tick_held or 0) > 0 then return nil end
		-- A special still in the air: whether it lands into a recovery shows on the floor, and
		-- a press before that is lost in one (Hell Cat's was). Once held, it stays so until
		-- the floor, out of the special's state or not.
		if memory.readbyte(P2_BASE + 0x38) ~= 0 and (q.land_held or in_special()) then
			q.land_held = true
			keep_blocks(q)
			return "wait", held
		end
		if not q.land_held or q.land_free then return nil end
		q.land_free = true                   -- down and free: the one look
	else
		if i < n or (q.tick_held or 0) > 0 then return nil end   -- the run-up goes in as it is
		q.land_held = true
		if left >= 999 then q.land_unknown = true end
	end
	keep_blocks(q)
	local levers, button = {}, false
	for _, v in ipairs(q.sequence[n]) do
		if OPENS_BIT[v] then levers[#levers + 1] = v else button = true end
	end
	if q.land_fed then
		if left == nil then return nil end
		return levers
	end
	-- The run-up as it was queued; an entry again is made from it, not from the last one.
	local orig = q.land_seq or q.sequence
	-- Ticks before the press can go in (0: now), and whether that count is a real one.
	local ahead, unknown = left or 0, false
	if left == nil then unknown = q.land_unknown == true
	elseif left >= 999 then unknown = true end
	local dash = M.dash_recognizer(orig)
	local again, spend = false, false
	if dash ~= nil then
		local state, timer = memory.readbyte(dash), memory.readbyte(dash + 4)
		-- To take the second tap: on its last step, 2 or more to go on the Tick it goes in.
		if state ~= 4 or timer - (unknown and 0 or ahead) < 2 then
			-- (One that ends on this Tick is over by the new run-up's first tap.)
			if state == 0 or timer <= 1 then again = unknown or ahead <= q.seq_land_lead + 1
			elseif not unknown and ahead <= q.seq_land_lead + 4 then again, spend = true, true end
		end
	else
		local cmd = spell({ unpack(orig, #orig[1] == 0 and 2 or 1) })
		-- (22 ends in its button alone.)
		if cmd ~= nil and button and (#levers > 0 or cmd == M.TAPS)
		   and (unknown or ahead <= math.max(M.LAND_FEED, q.seq_land_lead + 1)) then
			again = true
			if cmd == M.TAPS then
				-- Both Downs counted (block 1 reads 0204) and the wait good until the press. Where it
				-- ends before that, nothing counts on it until it has: waited out, then entered again.
				local both = memory.readword(BLOCK1) == 0x0204
				again = not (both and memory.readbyte(BLOCK1 + 4) >= (unknown and 2 or ahead + 2))
				if again and both then
					q.land_again = nil
					if left == nil then q.land_free = nil end
					return "wait", held
				end
			else
				-- Every block kept: still waiting for the last direction when that goes in, or
				-- complete and good until the press. (A Pose may hold the last direction.) One whose
				-- wait for the button ends before that is let out first: nothing counts on it until
				-- then.
				local need = unknown and 2 or math.max(ahead - M.LAND_FEED, 0) + 2
				local good, done = #q.land_blocks > 0, false
				for _, b in ipairs(q.land_blocks) do
					local had, t = counts[b], memory.readbyte(b + 4)
					if begins(had, cmd) and #had == #cmd and memory.readbyte(b) == 4 then
						if t < ahead + 2 then good, done = false, true end
					elseif not (begins(had, cmd) and #had == #cmd - 1 and t >= need) then
						good = false
					end
				end
				again = not good
				if again and done then
					q.land_again = nil           -- (and it goes in again once that is over)
					if left == nil then q.land_free = nil end
					return "wait", held
				end
			end
		end
	end
	-- Once where the end is known; while it is not, whenever what went in has run out (an entry
	-- again made then does not use up the one for when it can be read).
	if again and (unknown or not q.land_again) then
		if not unknown then q.land_again = true end
		q.land_seq = orig
		local list = orig
		if spend then list = { levers, {}, unpack(orig) } end
		q.sequence = in_time(list)
		q.current_frame, q.tick_held, q.entry_ticks = 1, 0, 0
		q.land_blocks = nil
		-- A neutral in front of the new run-up: its own leading nothing, where it has one.
		if #q.sequence[1] == 0 then return nil end
		return "wait", {}
	end
	if left == nil then return nil end
	if dash == nil and button and #levers > 0 and ahead <= M.LAND_FEED then
		q.land_fed = true
		return levers
	end
	return "wait", held
end

local function landing_ready(step)
	local _air = memory.readbyte(P2_BASE + 0x38) ~= 0
	if _air then
		air_seen = true
		-- ONLY A STEP THAT NEEDS RUN-UP STARTS IN THE AIR.
		--
		-- The press has to land ON the touchdown, and a step's last entry
		-- arrives `lead` ticks after it fires - the same arithmetic
		-- `wait - lead` does for a numbered wait. A one-entry normal has lead 0
		-- and therefore starts on the floor, not above it: firing two ticks
		-- early put the button in the air, which is the press that went in and
		-- produced nothing.
		--
		-- A command motion has entries to get through, so it starts early and
		-- uses the prediction to know how early.
		local _lead = step.lead or 0
		-- NOT WHILE THE PHYSICS IS FROZEN.
		--
		-- ticks_to_landing() answers in PHYSICS ticks and the delivery runs on
		-- the CLOCK, and hitstop separates the two: position stops updating
		-- while the tick counter keeps going (measured 2026-09-18 - y, vy and ay
		-- identical across ticks while the hook kept firing). Committing in
		-- there sends the run-up into a window that is still counting down, so
		-- the motion expires mid-flight: the command acceptance counter does NOT
		-- freeze with the physics.
		--
		-- $5C is the remaining hitstop, already read by tickDataVsav.lua. Zero
		-- means the two clocks agree and the prediction can be acted on.
		--
		-- Nothing is lost by waiting. If the moment goes past, the branch below
		-- fires this step on the touchdown instead - late, but out. A dummy that
		-- stays silent teaches nothing, which is the whole reason the deadline
		-- on this gate exists at all.
		--
		-- AN ANSWER TO A GUARD IN THE AIR KNOWS BETTER: the Ticks left of that
		-- stun, and the speed the fall starts from after it. The one in memory is
		-- still the jump's until then - it opened this gate too early for a low
		-- guard, and the special came out in the air.
		local _stun = step.after_air and air_guard_left() or nil
		if _stun == nil and memory.readbyte(P2_BASE + 0x5C) ~= 0 then return false end
		if _lead > 0 and seq_ticks_to_landing ~= nil then
			local _ld = seq_ticks_to_landing(_stun ~= nil)
			if _ld ~= nil and _ld + (_stun or 0) <= _lead then return true end
		end
		return false
	end
	-- THE TOUCHDOWN ITSELF.
	--
	-- $38 back to zero is the fact, and it needs no prediction -
	-- ticks_to_landing "Returns nil when the object is not on a descending
	-- path", so a scripted descent is invisible to it anyway.
	--
	-- Only after the dummy has actually been airborne: a step that reaches the
	-- head on the ground has no landing to wait for, and firing there would be
	-- "now" under another name.
	return air_seen
end
-- HAS THE CHANCE GONE?
--
-- "Auto (After)" is the dummy having finished what it was doing, and that is
-- exactly the point past which a chain, a cancel or a repeat can no longer
-- happen: they all live inside the move in front of them.
--
-- AN EDGE, NOT A LEVEL. dummy_free is true for a tick or two immediately after
-- the previous step's press, before the game has started the move - reading the
-- level alone would call every connection missed before it had a chance. So the
-- dummy has to be seen BUSY first; only then does becoming free again count as
-- the chance having passed.
--
-- Reset when a step fires, so each waiting step judges its own window.
-- gate_busy_seen is declared beside contact_used, above M.cancel: declared here
-- it would be a DIFFERENT variable from the one cancel() and arm() clear, and
-- those two would silently write a global instead. Nothing in Lua says so - it
-- showed up as a latch that leaked from one run into the next.
local function timing_missed(step)
	if not dummy_free(step) then
		gate_busy_seen = true
		return false
	end
	return gate_busy_seen
end

local function service_body(defender)
	local now = memory.readbyte(P2_TICKS)
	-- This pass fires a ground dash's run-up before the dummy is free (Auto
	-- (After), see there): the walker holds its last press for free.
	local aim_free = false

	-- A WAIT NAMES THE TICK THE STEP COMES OUT ON.
	--
	-- Not the tick its first direction goes in. If a forward dash is F N F and
	-- the wait is five, the dash happens five ticks after the step before it -
	-- so the list has to START early enough for its LAST entry to land there,
	-- exactly as the arm places a reversal's press on free+0 and puts the
	-- motion in ahead of it. lead is how far ahead that is.
	--
	-- The clock does not run while anything is still being delivered, which is
	-- also what keeps the schedule out of the block: the arm holds step one in
	-- this slot for the whole of it.
	if defender.pending_input_sequence ~= nil then
		anchor = nil
		return
	end
	if anchor == nil then
		-- The slot is freed on the tick AFTER the last entry went in - the
		-- walker only notices it has run off the end on its next pass, and the
		-- arm drops step one at the press for the same reason. So the tick
		-- being named here is the one before this.
		anchor = (now - 1) % 256
	end

	local step = lets_go(pending[1])
	pending[1] = step
	if step.opens ~= nil then let_go_first(step, now) end
	-- The list of a step aimed at a touchdown that goes in sooner, and how much (sooner).
	local early, early_by = nil, 0
	-- A step aimed at a landing that is let out by its deadline instead.
	local deadline = false
	if step.start_free then
		-- A RANDOM START WAIT'S STEP ONE (see start_steps): counted from the
		-- first tick the dummy can act, on the ground. $05 alone, not
		-- dummy_free: Pose may have the dummy crouching or walking by then, and
		-- the input goes in on top of that the way a reversal's does. Hit or
		-- blocked again before it goes, it starts counting again from the
		-- next recovery.
		-- After an air guard it is counted in the air as well (start_at).
		local _air = step.start_free == "air"
		if memory.readbyte(P2_BASE + 0x05) ~= 0
		   or (memory.readbyte(P2_BASE + 0x38) ~= 0 and not _air) then
			step.free_at = nil
			local _left = _air and air_guard_left() or nil
			if _left == nil or _left + (step.start_wait or 0) > (step.lead or 0) then return end
		else
			if step.free_at == nil then step.free_at = now end
			local _start = (step.start_wait or 0) - (step.lead or 0)
			if _start < 0 then _start = 0 end
			-- The emulator re-runs a tick or two now and then, so the clock can
			-- read just before free_at. That is "not yet", not 255 Ticks later.
			local _e = (now - step.free_at) % 256
			if _e >= 128 or _e < _start then return end
			-- On the ground a command the game has counted the beginning of waits a Tick or
			-- more behind the random wait, where it would be lost.
			local e = step.sequence
			local cmd = not _air and M.counted(e)
			if cmd and M.loses(cmd, 2, 2) then return end
			if not _air and #e == 2 and e[1][1] == "back" and #e[2] > 0 and waits(0x0604, 2) then return end
		end
	elseif CONNECT_TIMED[step.timing] then
		local _ok
		if step.timing == TIMING_CHAIN then _ok = chain_ready(step)
		elseif step.timing == TIMING_RAPID then _ok = rapid_ready(step)
		elseif step.timing == TIMING_CANCEL then _ok = cancel_ready(step, false)
		else _ok = cancel_ready(step, true) end
		-- MISSING THE CONNECTION IS NOT A REASON TO STOP.
		--
		-- A chain that did not connect, a cancel window that never opened - the
		-- step used to sit at the head of the queue for ever, holding its
		-- direction, and the rest of the list never came out. Whiffing one link
		-- of a string therefore ended the whole run, which is not what a drill
		-- should do.
		--
		-- So the connection has a deadline, and it is the one the row next to
		-- it already names: Auto (After). Past that point the move it was
		-- supposed to connect to is over and no gate can open, so the step goes
		-- out on its own instead of waiting for something that cannot happen.
		if not _ok and not timing_missed(step) then return end
	elseif step.timing == TIMING_LANDING then
		-- A LANDING THAT CANNOT HAPPEN IS NOT A REASON TO STOP EITHER.
		--
		-- The connect-timed gate above already carries this deadline. Landing
		-- did not, and it is the same mistake: if the step before it never left
		-- the ground - a dash that did not come out, a jump that was swapped
		-- away - there is no landing to wait for and the list stopped there for
		-- good.
		--
		-- Reported 2026-09-17 on a three step list: Dash Forward Cancel, then
		-- Attack LP, then Attack Down on Auto (Landing). The dash did not come
		-- out, the standing LP did, and the run ended.
		--
		-- Same deadline as the others: once the dummy has been busy and is free
		-- again, the moment being waited for is over and the step goes out on
		-- its own. That is Auto (After) - which is what every Auto should fall
		-- back to when its condition is missed (user, same report).
		-- WHICH GATE LET THIS OUT, ON THE RECORD.
		--
		-- KEPT ON PURPOSE - this is not a leftover diagnostic. The two gates
		-- mean different things and produce the same visible result, so telling
		-- them apart is the only way to check this branch:
		-- test_landing_ground_recovery reads the mark and asserts 2 for the
		-- recovery gate and 1 for the predicted one. Remove it and that test
		-- stops observing anything. The three diagnostics from the same
		-- investigation WERE removed (2026-09-23); this one is a seam.
		--
		-- Costs nothing when the knockdown logger is off: seq_debug is nil.
		--
		--   val = gate (1 = landing_ready, 2 = timing_missed)
		--         * 100000 + lead * 1000 + $5C * 10 + airborne
		--   pc  = ticks_to_landing(), or 99 when it is nil
		do
			early, early_by = sooner(step)
			local _lr = landing_ready(step)
			_lr = _lr or early ~= nil
			-- THE DEADLINE DOES NOT OVERTAKE THE AIM.
			--
			-- timing_missed exists for a landing that never comes - the step
			-- that asked to wait for a touchdown on a character that did not
			-- jump (test_landing_deadline [1]). It has no aim of its own: it
			-- fires the moment the dummy is free, and a falling dummy IS free.
			--
			-- MEASURED 2026-09-20 (Morrigan, dash then Forward+MK, looped, MK
			-- guarded). Thirteen landing steps, ELEVEN released by the deadline:
			--
			--     gate            lead  toLand  $5C  air
			--     timing_missed      3       6    0    1    <- three ticks early
			--     landing_ready      3       3    0    1    <- on target
			--
			-- $5C is zero throughout, so hit stop is not what does this. The
			-- deadline simply opens three ticks before the aim would, the press
			-- lands in the air, and no dash comes out.
			--
			-- A grounded normal after a failed dash must finish like After.
			-- Only an airborne prediction may defer that recovery: grounded
			-- Morrigan keeps y=floor=40, vy=-135168, ay=-24576, so the predictor
			-- returns 1 forever (kd_c05_s02, frames 3536..3706). timing_missed
			-- still requires busy -> free, so this does not skip the normal.
			--
			-- NOT IN THE AIR AT ALL, PREDICTION OR NONE (2026-09-25).
			--
			-- This let the deadline through in the air when the predictor had
			-- no answer. Anakaris's float is exactly that - it is not the
			-- physics ticks_to_landing replays - and once air_ready began
			-- reading "back in air neutral" as free, the step after his last
			-- float attack went out five frames above the floor, in the air,
			-- and nothing came out (user: the attack after landing does not
			-- come out; reversal_logs_archive/2026-09-25-air-trip, P2 f14957).
			--
			-- An airborne dummy always comes down, and landing_ready fires on
			-- the first grounded tick without needing a prediction; the
			-- prediction only lets a run-up step start early. So the deadline
			-- is only for a landing that never comes - a dummy on the ground.
			local _tm = false
			if not _lr and timing_missed(step) then
				_tm = (memory.readbyte(P2_BASE + 0x38) == 0)
			end
			deadline = not _lr and _tm
			if _lr or _tm then
				local _dbg = seq_debug
				if _dbg ~= nil and _dbg.mark_write ~= nil then
					local _ld = seq_ticks_to_landing and seq_ticks_to_landing()
					_dbg.mark_write("land_gate",
						(_lr and 100000 or 200000)
						+ ((step.lead or 0) % 100) * 1000
						+ (memory.readbyte(P2_BASE + 0x5C) % 100) * 10
						+ ((memory.readbyte(P2_BASE + 0x38) ~= 0) and 1 or 0),
						(_ld ~= nil) and (_ld % 99) or 99)
				end
			else
				return
			end
		end
	elseif step.auto then
		-- Air attack readiness does not permit a ground dash. After starts
		-- its input only when grounded and free; Landing has its own earlier
		-- branch so its predicted airborne run-up remains unchanged.
		if step.ground_dash and memory.readbyte(P2_BASE + 0x38) ~= 0 then return end
		-- A GROUND DASH AFTER THE DUMMY'S OWN MOVE COMES OUT ON ITS FIRST FREE
		-- TICK (user, 2026-10-16: "最速ダッシュは欲しいです" - Sasquatch's dash after
		-- Big Branch). Started once free, a dash spends its whole run-up after
		-- it, and came out five ticks late (invuln_log, archive v11.7.28_10:
		-- free at 6676, the dash at 6681). The game counts a dash's first tap
		-- in any state: its recogniser (0x029F12, $1F0) runs in the per-tick
		-- routine 0x02239E with no $05/$06 test. So the run-up goes in while
		-- the move ends - when what is left of its animation is no more than
		-- the run-up (lead) - and the walker in guardCancel holds the neutral
		-- in front of the last tap until the dummy is free, then presses it on
		-- that tick if the recogniser is still on its last step. A wrong
		-- prediction costs nothing: the recogniser gone, the motion is entered
		-- again from the top, which is the After dash there was before.
		if step.ground_dash and not dummy_free(step) and own_move_on_ground()
		   and M.final_anim[last_cel_of_anim() or 0] == true then
			local _left = M.anim_ticks_left()
			if _left ~= nil and _left <= (step.lead or 0) then aim_free = true end
		end
		if not aim_free and not dummy_free(step) then
			gate_busy_seen = true
			return
		end
		-- IN THE AIR, FREE IS NOT ENOUGH: SOMETHING HAS TO HAVE HAPPENED.
		--
		-- After is "once the move the step before made has finished". In the
		-- air a press can be refused - Anakaris's float stops taking attacks
		-- before it lands - and then the dummy never leaves air neutral, so it
		-- stays free, and every After behind it went out on the following
		-- ticks, refused the same way. The list was used up above the floor and
		-- nothing was left for after the landing (user, 2026-09-25).
		--
		-- So in the air the step waits until the dummy has been busy at least
		-- once since the step before it fired. A press that took makes it busy
		-- at once, so a real follow-up is not slowed - the float's repeats and
		-- Jedah's measured air chain are unchanged. A refused one leaves it
		-- waiting for the next busy spell, and for a float that ends that is
		-- the landing ($07 = 04), so the step comes out on the ground.
		--
		-- Not on the ground. A refused press there is rare, and waiting for a
		-- busy spell that never comes would stop the list outright.
		if memory.readbyte(P2_BASE + 0x38) ~= 0 and not gate_busy_seen then
			return
		end
	else
		-- Negative means the motion is longer than the wait: there is no way to
		-- land it on the named tick, so it goes as early as it can.
		local _start = step.wait - step.lead
		if _start < 0 then _start = 0 end
		if ((now - anchor) % 256) < _start then return end
	end

	-- RANDOM DELAY: THIS STEP'S OWN, AFTER ITS WAIT (v11.7.21.1).
	--
	-- A fresh draw of 0..rdelay Ticks each time the step comes up, counted from
	-- the tick its own gate opened - so it rides on whatever the Wait is: a
	-- number, After, a measured Auto, Landing, or a Chain/Cancel window. On a
	-- connection a long draw can carry the press out of the window, and the
	-- step then goes out on its own: a human missing the link, reproduced.
	if (step.rdelay or 0) > 0 then
		if rd_head == nil or rd_head.step ~= step then
			rd_head = { step = step, n = math.random(0, step.rdelay), from = nil }
		end
		if rd_head.n > 0 then
			if rd_head.from == nil then rd_head.from = now end
			local _e = (now - rd_head.from) % 256
			if _e >= 128 or _e < rd_head.n then return end
		end
	end

	-- A LOOP LAP'S RANDOM START WAIT, AFTER WHATEVER LOOP WAIT ASKED FOR.
	--
	-- Drawn in loop_refill. Counted from the tick the lap's own gate opened, so
	-- a number, Auto (After) and Auto (Landing) all come out that many Ticks
	-- later than they would have. Loop Wait tops out at 120 and this at 60, so
	-- the fixed gate above never runs far enough past its anchor to wrap.
	if (step.start_extra or 0) > 0 then
		if step.extra_from == nil then step.extra_from = now end
		local _e = (now - step.extra_from) % 256
		if _e >= 128 or _e < step.start_extra then return end
	end

	-- Fired on this contact, so the next timing-gated step waits for a fresh
	-- one. Only the four modes consume it: a numbered or Auto step is not timed
	-- off the hit and must not eat the contact a mode behind it is waiting for.
	if step.timing == TIMING_LANDING then air_seen = false end
	if step.timing == TIMING_RAPID then rapid_used = true end
	if HIT_TIMED[step.timing] then
		contact_used = true
		-- Its direction stays down for the rest of this contact, so the last
		-- step gets what every earlier one got from the step behind it.
		held_after = waiting_step_lever(step)
	end

	-- The gap this step really waited. `anchor` names the tick the step before
	-- it finished delivering, and `lead` is how far ahead of its own press this
	-- step had to start - so adding it back gives press-to-press, which is what
	-- the Wait row means.
	-- A later step or a lap (in_time). Not the start a Random Start Wait holds, which has waited for
	-- this above, and not one at the end of a guard in the air. One aimed at a touchdown cannot wait
	-- (sooner); let out by its deadline, with no landing to wait for, it can.
	local entries, later = step.sequence, 0
	if early ~= nil then
		entries, later = early, early_by
	elseif step.start_free == nil and step.after_air == nil and (step.timing ~= TIMING_LANDING or deadline) then
		entries, later = in_time(entries, not CONNECT_TIMED[step.timing])
	end
	log_wait(step, ((now - anchor) % 256) + (step.lead or 0) + later)

	table.remove(pending, 1)
	M.first_waiting = false
	if #pending == 0 then pending = nil end
	anchor = nil
	gate_busy_seen = false
	rd_head = nil

	M.steps_fired = M.steps_fired + 1
	if step.let_go and #step.ahead > 0 then second_in_time(step) ; entries = step.sequence end
	-- A Loop Steps lap is a run of its own. Its step one is queued only once
	-- the last lap's last segment has been delivered (queue_input_sequence
	-- waits for the slot), so nothing of that lap is resolved under this one.
	if step.is_loop then inputOrientation.steps_begin() end
	queue_input_sequence(defender, entries)
	-- Hand it to the tick hook rather than the frame path. Tagged after
	-- queueing because queue_input_sequence builds the record; without this the
	-- step would be walked at one entry per displayed frame, about 1.6 ticks
	-- each, which is what a scheduled step is not allowed to be.
	local q = defender.pending_input_sequence
	if q ~= nil then
		q.seq_tick = true
		q.tick_held = 0
		q.orient_run = inputOrientation.steps_run()
		-- AIMED AT A TOUCHDOWN THAT HAS NOT HAPPENED YET.
		--
		-- lead is the cost of every entry BUT THE LAST (lead_ticks), so the
		-- whole schedule exists to put the final press on one named tick. For a
		-- landing step that tick is a prediction, and the walker needs to know
		-- which segments are living on one.
		q.seq_land = (step.timing == TIMING_LANDING
		               and (step.lead or 0) > 0) or nil
		-- Every step aimed at a touchdown, with the Ticks of its run-up: the walker holds it
		-- through a special's landing recovery (landing_hold).
		q.seq_land_lead = step.timing == TIMING_LANDING
		                  and (step.lead or 0) + (early ~= nil and early_by or 0) or nil
		-- Rides on the record so the walker picks it up when it runs off the
		-- end of this segment - that is the tick the holding has to start, and
		-- the walker is the only thing that knows it has arrived.
		q.seq_hold = step.hold
		-- The button hold rides the same way, with its tick count beside it.
		q.seq_hold_btn = step.hold_btn
		q.seq_hold_btn_ticks = step.hold_btn_ticks
		-- Same ride for the dash cancel's reverse direction.
		q.seq_rev = step.rev
		q.seq_rev_alone = step.rev_alone
		-- A SPECIAL MOVE IS TAKEN THROUGH HIT STOP (user, 2026-10-11).
		--
		-- The walker does not count a press made during hit stop and enters
		-- a motion again after ten frozen ticks, because a dash and a normal
		-- lose such a press: the dash is only taken by a $06 handler
		-- (0x027B80) and a rapid-fire press only by one, and those do not run
		-- during hit stop (0x022552). A special does not lose it - the
		-- character's special check runs through hit stop. Measured on the
		-- sequence recognizer (0x02A0C8): Lei-Lei's crouching MK into
		-- Tenraiha, on a numbered Wait, had MP and up accepted and the super
		-- started with $5C still at 10 and 9. On Cancel the same walker held
		-- LK through the freeze, entered the whole command again after it,
		-- and the super started six ticks after the freeze - too late to
		-- combo (reversal_logs_archive/mixed-v11.7.24.2+v11.7.25, command_log
		-- and invuln_log side by side). A command motion goes through the
		-- same special check (Morrigan's calls 0x029E32 before 0x029E7A), so
		-- motions count too - the user's rule: specials take presses made in
		-- hit stop, dashes do not. Repeat (mash) and dedicated moves keep the
		-- old rule: nothing has measured them.
		--
		-- `step` here is the compiled record, so the answer comes from compile.
		q.seq_through_freeze = step.through_freeze
		-- Fired before free: the last tap waits for it (guardCancel's walker).
		q.seq_free_aim = aim_free or nil
	end
end

-- THE LOOP'S WAIT IS STEP ONE'S WAIT, ON EVERY PASS AFTER THE FIRST.
--
-- Step one's own Wait is the ARM's press delay - kd_delay_ticks reads it - and
-- the arm only places the pass it was triggered for. From pass two on, step one
-- is delivered by the tick walker like any other step, so it takes an ordinary
-- step wait and the machinery below it needs nothing new.
--
-- On and off is its own switch, so this field only ever answers "when" - the
-- same two answers a step's Wait gives:
--
--   -1   Auto - service_body waits for dummy_free, the After of the editor
--   0+   ticks from the previous step, and service_body starts the input list
--        `lead` early so the LAST entry lands on that tick
--
-- THE TWO ARE NOT THE SAME EARLIEST, WHICH IS WHY BOTH ARE OFFERED.
--
-- Auto begins the input when the dummy is free, so the press falls `lead` ticks
-- after that - three or four for a dash. Good enough to keep a blocking drill
-- going round; not the fastest dash. A number gets the lead subtraction and can
-- be walked down until the move stops coming out, which is what a loop tight
-- enough to be an infinite needs.
local LOOP_AUTO = -1
-- A loop boundary can also be "when the dummy lands", which is what a hop into
-- an air normal wants: the next lap's first step is a dash, and a dash has to
-- START before the touchdown for its last input to arrive on the first tick the
-- dummy can act. Auto (After) is too late by that run-up; a number cannot know
-- how long the hop took. -2 because -1 is already Auto and zero has no meaning
-- here (see M.loop_wait).
local LOOP_LANDING = -2

-- Whether the list repeats at all. Read live rather than latched at arm time:
-- switching it off should stop the loop that is running, which reads better
-- than a setting that only takes effect next time.
function M.loop_on()
	return training_settings ~= nil and training_settings.action_steps_loop == true
end

-- When the next pass starts. Auto unless a number was typed.
function M.loop_wait()
	local _v = training_settings and training_settings.action_steps_loop_wait
	-- -1 is Auto. Zero was briefly accepted by the menu, but a loop boundary
	-- has no supported zero-tick meaning. Treat old or manually edited zero
	-- values as Auto as a second line of defence behind settings migration.
	if _v == LOOP_LANDING then return LOOP_LANDING end
	if type(_v) ~= "number" or _v <= 0 then return LOOP_AUTO end
	return _v
end

-- The raw steps, for the two questions the menu asks about the loop. Same
-- reads M.schedule does, without the compile.
local function loop_steps(which)
	-- The same source schedule uses, so the Loop Wait row on the menu is
	-- answering about the list that will actually run.
	local seq = source_seq(which)
	local steps = seq and seq.steps
	if type(steps) ~= "table" or #steps == 0 then return nil end
	return steps
end

-- WHAT Auto RESOLVES TO FOR THE LOOP, OR nil.
--
-- The step before the loop's first step is the LAST step of the list - looping
-- is what makes them neighbours - so this is the editor's own Wait question
-- with the editor's own answer function. The menu prints a number where there
-- is one and After where there is not, exactly as a step's row does: naming
-- After where the table has a number promises something the row does not do.
--
-- A one-step list is its own predecessor, which is the right answer rather than
-- a special case.
function M.loop_auto_ticks(which)
	local steps = loop_steps(which)
	if steps == nil then return nil end
	return M.auto_ticks_for(steps[#steps], steps[1], steps[#steps - 1])
end

-- Not while the training menu is up. The dummy is frozen behind it, so a
-- restart armed in there would fire the instant it closes - macro.lua holds its
-- own playback off for the same reason (LOOP_MENU_CLOSE_HOLD). No count is
-- needed here: the state that matters is whether the menu is open.
local function loop_blocked()
	return globals ~= nil and globals.show_menu == true
end

-- THE MATCH IS THE OTHER WALL (user, 2026-09-21). The arm fires on an
-- opportunity, which only exists in a fight - but the LOOP refills on the
-- first tick the queue is empty, and nothing downstream knows where the
-- player is. Back on the character select (0xFF8009 leaves 4, the dummy
-- object lingers) the refill kept handing laps to the walker and the
-- injections kept reaching 0xFF8B94: the pattern ran against an empty scene.
-- Reported as "back on the character select, the Action Pattern loop is
-- still playing".
--
-- Asked of globals.match_running - the one definition the master script
-- publishes (fight really running, not the entrance, not a transformation).
-- nil means whoever is driving the tests did not publish it, so the answer
-- stays yes and nothing changes for them.
local function match_live()
	local f = globals ~= nil and globals.match_running or nil
	if f == nil then return true end
	return f() == true
end

-- Whether a lap exists at all - armed and running, or mid-delivery. The
-- master script's select-screen cleanup asks this so its diagnostic can tell
-- "the loop is alive here" from "nothing was ever armed".
function M.loop_alive()
	return loop_sched ~= nil or pending ~= nil or loop_build ~= nil
end

-- Puts the whole list back, with step one carrying the loop's wait instead of
-- the arm's. The copy is one level deep and only step one needs it - the other
-- entries are handed on untouched, and loop_sched must survive intact because
-- M.schedule caches it.
local function queue_lap(_w)
	local _first = {}
	for k, v in pairs(loop_sched[1]) do _first[k] = v end
	-- LANDING IS A TIMING, NOT A NUMBER.
	--
	-- service_body branches on step.timing before it looks at auto or wait, so
	-- handing the restart the landing gate is all it takes: the prediction, the
	-- run-up and the deadline all come with it. Safe to set here because
	-- M.compile only ever puts a timing on steps 2 and later - step one's is
	-- always nil, so nothing is being overwritten.
	if _w == LOOP_LANDING then
		_first.timing = TIMING_LANDING
		_first.auto = false
		_first.wait = 0
	else
		_first.auto = (_w == LOOP_AUTO)
		_first.wait = (_w == LOOP_AUTO) and 0 or _w
	end
	-- Marked so the readout can say Loop rather than repeating step one's own
	-- mode, which is not what this pass waited for.
	_first.is_loop = true
	-- Random Start Wait, drawn afresh for every lap; service_body adds it after
	-- the gate above opens. The Loop item on the readout includes it.
	_first.start_extra = rsw_roll()
	pending = { _first }
	for i = 2, #loop_sched do pending[#pending + 1] = loop_sched[i] end
	-- Left for service_body to name on the first tick with the slot free, the
	-- same tick every other step's wait is counted from.
	anchor = nil
end

local function loop_refill()
	-- A SPECIFIED LOOP: A FRESH LAP FROM THE GUARD ACTION, ON THE LANDING.
	--
	-- Auto (Landing) and nothing else (handoff 14.2): an airborne action - a
	-- jump, a hop, a dash that leaves the ground - starts its next lap so it
	-- arrives on the touchdown, and one that stays on the ground starts once
	-- the dummy has been busy and is free again, which is the landing gate's own
	-- deadline (timing_missed) and the same thing Auto (After) waits for. No
	-- Loop Wait row: the Action Steps one is that list's, and is not read here.
	if loop_build ~= nil then
		if not M.specified_loop_on() then return end
		if not match_live() then return end
		local _fresh = loop_build()
		if _fresh == nil or #_fresh == 0 then
			loop_build = nil
			loop_sched = nil
			return
		end
		loop_sched = _fresh
		queue_lap(LOOP_LANDING)
		return
	end
	if loop_sched == nil or #loop_sched == 0 then return end
	if not M.loop_on() then return end
	if not match_live() then return end
	-- EDITS TAKE EFFECT ON THE NEXT LAP.
	--
	-- loop_sched is what M.arm compiled, and replaying it meant the loop kept
	-- running the list as it was when the guard action armed - so changing a
	-- step with the loop on appeared to do nothing until the next arm, which
	-- with a loop running may never come (user, 2026-09-06).
	--
	-- Asked again here instead. M.schedule caches on the stored table's
	-- identity and save_draft writes a fresh copy, so an unchanged list hands
	-- back the very same compiled schedule and this costs nothing.
	--
	-- A missing or invalid newly saved list stops the loop. Replaying the old
	-- compiled list would hide the failure and execute inputs no longer shown
	-- by the Editor.
	if loop_which ~= nil then
		-- A NEW ROLL FOR EACH LAP, AND THIS IS THE LAST PLACE IT CAN HAPPEN.
		--
		-- pending empties on the tick the last step FIRES, not when it
		-- finishes, so loop_refill runs one tick after that - long before the
		-- landing the restart may be predicting. Rolling any later would leave
		-- the new lap's first step unknown while its run-up should already be
		-- going in, and Loop Wait = Auto (Landing) would have nothing to
		-- predict for (user, 2026-09-20).
		--
		-- Before the schedule is fetched, so the fetch below is already about
		-- the pattern this lap will run.
		if patterns_mode() then M.pick_pattern(loop_which) end
		local _fresh = M.schedule(loop_which)
		if _fresh == nil or #_fresh == 0 then
			loop_sched = nil
			loop_which = nil
			return
		end
		loop_sched = _fresh
	end
	queue_lap(M.loop_wait())
end



-- The direction to hold this tick, or nil. Asked by the walker on ticks where
-- nothing is being delivered, the same place the dash cancel's reverse is
-- asked. nil once the step has fired - it is off the queue by then.
-- NOT WHILE THE MENU IS UP.
--
-- The hold exists so the direction is already down on the tick a gate opens,
-- and no gate can open behind the menu: the dummy is not fighting, the step
-- being waited for cannot fire, and loop_blocked already refuses to restart
-- there for the same reason.
--
-- Left running it is asserted on every tick the menu is open, which is as long
-- as it takes to toggle Loop Steps or walk a Wait row - so the direction goes
-- in for seconds, and comes back out of the menu already down, with no press
-- edge left for whatever was supposed to tap it next. Reported as the last
-- input of an action step staying in, when toggling the loop or changing a
-- timing (user, 2026-09-06).
function M.waiting_lever()
	if loop_blocked() then return nil end
	local _w = (pending ~= nil) and waiting_step_lever(pending[1]) or nil
	if _w ~= nil then return _w end
	return held_after
end
-- The menu's end of a run (see M.service): the queue, the segment in the
-- delivery slot and the loop.
local function drop_for_menu(defender)
	if pending ~= nil then
		M.steps_dropped = M.steps_dropped + #pending
		pending = nil
	end
	-- AND THE SEGMENT ALREADY BEING DELIVERED.
	--
	-- Dropping the queue alone left the step in the delivery slot to finish
	-- walking its entries, so closing the editor was followed by the tail
	-- of the input that was in flight when it opened - a leftover from a
	-- run that has been abandoned. Nothing of the old pass comes out.
	--
	-- The same pair the savestate clean-up in the master script does, for
	-- the same reason: the schedule lives on the Lua side and clearing one
	-- half does not reach the other.
	defender.pending_input_sequence = nil
	loop_sched = nil
	loop_which = nil
	loop_build = nil
	anchor = nil
	held_after = nil
	-- AND WHAT THE RUN WAS STILL HOLDING (v11.7.28.2; user, 2026-10-17:
	-- "ダッシュキャンセルをしてすぐメニューだと後歩きしちゃう").
	--
	-- A dash cancel parks its reverse until the next step's button merges it
	-- (rev), or until its own record ends if it is step one (arm_rev). Neither
	-- is cleared by anything above: the merge never comes, the record was just
	-- dropped, and the walker asserts a parked reverse on every free tick - so
	-- the dummy walked backwards after the menu closed. Step one's Hold waits
	-- for its record the same way. Cleared as cancel() clears them.
	rev = nil
	arm_rev = nil
	arm_hold = nil
	arm_hold_btn = nil
	arm_hold_btn_ticks = nil
end

-- EVERY OPEN ENDS THE RUN, NOT SOME (v11.7.28.2; user, 2026-10-17: "推奨通り").
--
-- M.service is reached from the walker, on the game's ticks - and since
-- v11.7.28 the game stands while the menu is open, so there are none. The run
-- was dropped only when a tick still ran after the menu opened (the second of
-- a turbo frame's two, about one open in three), and otherwise came back on
-- close, mid-pass. The master calls this on every frame the menu is open,
-- before the game runs that frame, so the run ends the same way each time.
--
-- A REACTION STILL WAITING IS NOT A RUN IN PROGRESS (v11.7.28.4; user,
-- 2026-10-17: "ダウン中にメニューをおしても次の技はでたほうがいい ... 立小Pとかで
-- つぶしたときは出ない"). While step one is still the arm's - its record in the
-- slot, not a segment of ours - the run has not begun: the game stands
-- behind the menu, so it comes out on close at the tick it would have. Ending
-- it there is what lost the reversal after a hit stun, and with the game
-- standing, a knockdown or a stun is where the dummy's next move gets set in
-- the menu. Only a run whose own steps have begun ends here.
function M.menu_open(defender)
	if defender == nil or not loop_blocked() then return end
	local _s = defender.pending_input_sequence
	if _s ~= nil and not _s.seq_tick then return end
	-- Nor a first run the arm deferred: it waits in `pending`, the slot empty,
	-- and its wait is on the Tick clock, which stands behind the menu - kept,
	-- it goes out on close at the Tick it would have, its draw unchanged.
	if M.first_waiting and pending ~= nil then return end
	drop_for_menu(defender)
end

-- Called once per tick from the walker in guardCancel. No latch: the air test
-- reads what the game is about to read, on the same tick.
--
-- The spent schedule used to end the story here. With a loop set it is asked
-- every tick instead, so the restart waits for the menu to close on its own
-- without anyone counting frames at it.
function M.service(defender)
	M.observe()
	if defender == nil then return end
	-- Every tick, before anything can return early. The gates below ask it, and
	-- so does the direction the last step is still holding - that has to come
	-- off when the contact ends, and by then the schedule is empty and
	-- service_body is never reached again.
	refresh_contact()
	-- THE MENU ENDS THE RUN. IT DOES NOT PAUSE IT.
	--
	-- Opening the menu only calls disable_both_players; the game keeps running
	-- and the tick clock keeps counting. So a schedule left in flight behind
	-- the menu is not waiting, it is elapsing: a numbered wait runs out while a
	-- Wait row is being walked, and Auto asks whether a dummy that is standing
	-- still can act, which it can. Both are answered against a fight that is
	-- not happening, and there is no way to resume in the middle from that.
	--
	-- So the pass is dropped rather than frozen - the same call the refusal
	-- path in guardCancel makes, for the same reason: an opportunity is one
	-- unit, and this one is over.
	--
	-- THE LOOP DOES NOT COME BACK ON ITS OWN EITHER.
	--
	-- Restarting from the top on close means the dummy is already moving before
	-- the menu has finished closing, which is not what closing a menu should
	-- do - and after an edit it is worse, because the first thing seen is a lap
	-- nobody asked for. loop_sched goes with the pass, so the next lap needs a
	-- fresh arm: hit the dummy once and it picks up again from the edited list
	-- (user, 2026-09-06). With the game standing behind the menu this is
	-- reached only when a tick still runs; M.menu_open is what ends it on
	-- every open.
	if loop_blocked() then
		-- The same answer as M.menu_open, which asks first on the frame.
		M.menu_open(defender)
		return
	end
	-- AND THE SELECT SCREEN DROPS THE LOOP WITH IT (user, 2026-09-21).
	--
	-- loop_refill now refuses to refill out of a match, which alone would
	-- leave a lap already in pending to finish walking on the select screen -
	-- the same half-cleared state the menu path cleans below. Same treatment:
	-- the whole pass goes, and the next arm starts it again. The queue at that
	-- point is one lap of the pattern, so counting it as dropped steps keeps
	-- the readout honest.
	--
	-- match_running missing (the offline tests, any other launcher) reads as
	-- live, same as it does in loop_refill.
	if not match_live() then
		if pending ~= nil then
			M.steps_dropped = M.steps_dropped + #pending
			pending = nil
		end
		defender.pending_input_sequence = nil
		loop_sched = nil
		loop_which = nil
		loop_build = nil
		anchor = nil
		held_after = nil
		return
	end
	-- THE SPECIFIED LOOP ROW SWITCHED OFF DROPS THE LAP STILL WAITING (handoff
	-- 14.2). loop_refill builds the next lap the tick the last one fires, so
	-- one is nearly always queued; left there it would go out once more after
	-- the row said stop. Only a lap whose first step has not gone yet: one that
	-- has started finishes, so a dash is not left without its button.
	if loop_build ~= nil and not M.specified_loop_on() then
		loop_build = nil
		loop_sched = nil
		if pending ~= nil and pending[1] ~= nil and pending[1].is_loop then
			M.steps_dropped = M.steps_dropped + #pending
			pending = nil
		end
	end
	if pending == nil then
		loop_refill()
		if pending == nil then
			-- A Specified start has gone out in full, its last entry included:
			-- hand the guard action back to the arm. A reverse still held alone keeps it.
			if oneshot_owner ~= nil and defender.pending_input_sequence == nil
			   and not (rev ~= nil and rev.alone) then
				oneshot_owner = nil
			end
			return
		end
	end
	service_body(defender)
end

return M
