-- UNBLOCKABLE (Trainer > Show Unblockable; user, 2026-12-24:
-- "ザベルのガード不能の時にUnblockableと表示", and then the unblockable attacks
-- listed on the vswiki: "これらにひろげて").
--
-- "Unblockable" over the side just hit, when the game did not let it guard the
-- hit. No attack is known here by name. The game's own rules decide, so an
-- attack on no list shows the word as well, and one on the list does not when
-- it could have been guarded that time.
--
-- WHEN A HIT CANNOT BE GUARDED. Holding back takes the guard pose only while
-- the game finds an attack near: 0x0276A6, ported in autoguard.lua. The one
-- attacking counts while its $105 is on, bit 7 of its cel's +$17 is clear and
-- its box is in range; an object of its at any distance, by the same bit. A
-- hit outside the pose is not guarded (VSAV_MEMORY_NOTES, section 7). So:
--   never   that test has not passed since the side hit could act
--   gone    it last passed longer ago than a pose can outlast it
--   lost    the pose was on when it last passed, and back was held from there
--           to the hit. Back alone walks out of the pose on the second Tick
--           without the test (0x027122)
--   type    an attack of hit type $2D is guarded at no height (0x0182E8)
--   held    guarding at the right height, and hit all the same. In the stun of
--           a guard that is without the lever too: the game asks the stun's own
--           cel there (+$0B, 0x0182F2), not Back. Nothing read in
--           the ROM does this: it is for what has not been read, such as
--           Sasquatch's Big Trap, a projectile players call unblockable
-- What players know fits never, gone and lost - the end of Zabel's jumping LK,
-- Karame Dama and Enma Seki at some distances, Tenraiha's last ball - but that
-- it is this test that turns those down is worked out from the ROM and what
-- they write, NOT SEEN IN THE GAME YET. The log at the end of this file is for
-- that.
--
-- READ WHERE THE GAME READS IT. The two players are updated in a random order
-- every Tick (0x02209A), so a character sees the other's cel of this Tick or of
-- the one before, and on the Tick the cel changes that decides it. The test is
-- made at the top of that character's own update, on the memory the game is
-- about to read.
--
-- LEFT OUT: throws, the rest of a combo, and an attack from the ground on
-- someone in the air, which the game does not let be guarded as a rule
-- (0x0276FE). In the air only never and type are told: how long a guard there
-- outlasts the test is not known.

local autoguardModule = require "./scripts/autoguard"
local tickDataVsav = require "./scripts/tickDataVsav"

local M = {}

-- The top of a player's update: once for each player and Tick, A6 the player
-- (VSAV_REFERENCE, section 2).
M.PC = 0x022114

local BASE = { 0xFF8400, 0xFF8800 }
local OBJECTS = 0xFF9400           -- from here on; below are the players and their clones
local GUARDED = 0xFF               -- $54
local NO_GUARD = 0x2D              -- +$17 of an attack's box entry
local POSE = 0x0C                  -- $06
-- The most Ticks a pose outlasts the test: 5 to 8 were measured (Demitri), a
-- Tick either way.
local POSE_TICKS = 9

-- By the side that may be hit. ago: Ticks since the test passed; 0 as well
-- while that is not known, nil when it has not since that side could act.
-- posed: the pose was on at that pass, and the guard asked for on every Tick
-- since. hit: this Tick's, not judged yet. shown: the word is up. stun: it was
-- in one after the last Tick. ticks, test: the log's, below.
local side = {}
local clean = false                -- nothing to reset

function M.reset()
	for i = 1, 2 do side[i] = { ago = 0, ticks = {} } end
	clean = true
end
M.reset()

local function on()
	return globals ~= nil and globals.options ~= nil and globals.options.display_unblockable == true
end
local function logging()
	return globals.options.knockdown_logger_enable == true
end
local log_hit, log_test, log_tick  -- at the end of the file

-- Back held, as turned to the side's facing, or Auto Guard on ($3B2).
local function asks(me)
	return memory.readbyte(me + 0x12B) % 2 == 1 or memory.readbyte(me + 0x3B2) ~= 0
end

-- A player's update begins.
local function on_update()
	if not on() then return end
	local me = (memory.getregister("m68000.a6") or 0) % 0x1000000
	local i = (me == BASE[1] and 1) or (me == BASE[2] and 2) or nil
	if i == nil then return end
	local d = side[i]
	local test, why = autoguardModule.guard_test(me, BASE[3 - i])
	if test ~= false then
		-- nil is what could not be read. It counts as passed: no word rather
		-- than a wrong one.
		d.ago = 0
	elseif memory.readbyte(me + 0x05) ~= 0 then
		-- In a stun each Tick starts over: if the stun ends in this update, the
		-- game tests in it, and no Tick before it counts.
		d.ago = nil
	elseif d.ago ~= nil then
		d.ago = d.ago + 1
	end
	clean = false
	if logging() then d.test = log_test(me, BASE[3 - i], test, why) end
end

-- Why the hit found on `me` cannot be guarded, nil when it could be, and false
-- when it is not one to judge. `me` is as its update left it.
local function why_not(by, me, d, height, kind)
	local s5, s6 = memory.readbyte(me + 0x05), memory.readbyte(me + 0x06)
	local air = memory.readbyte(me + 0x38) ~= 0
	if s5 ~= 0 then
		-- A stun: judged after a guard only ($140: $02 on the ground, $12 in the
		-- air). The rest is a combo.
		local after = memory.readbyte(me + 0x140)
		if s5 ~= 0x02 or memory.readbyte(me + 0x54) ~= GUARDED or (after ~= 0x02 and after ~= 0x12) then return false end
	end
	if kind == NO_GUARD then return "type" end
	if s5 ~= 0 or s6 == POSE then
		-- A pose with back let go is not known to go on guarding. A stun is: the
		-- lever is not asked there (0x0182F2).
		if air or height == nil or (s5 == 0 and not asks(me)) then return nil end
		local right = height == "mid" or memory.readbyte(me + 0x3B2) ~= 0
			or (height == "low") == (memory.readbyte(me + 0x121) ~= 0)
		return right and "held" or nil
	end
	if d.ago == nil then
		if air and by < OBJECTS and memory.readbyte(by + 0x38) == 0 and memory.readbyte(by + 0xAC) == 0 then return nil end
		return "never"
	end
	if air then return nil end
	if d.ago > POSE_TICKS then
		-- In an attack of its own, a limb may have been hit from out of range.
		return memory.readbyte(me + 0x105) == 0 and "gone" or nil
	end
	-- Standing or walking: a move of its own would have ended the pose too.
	if d.posed and asks(me) and (s6 == 0x00 or s6 == 0x04) then return "lost" end
	return nil
end

-- The game has found a hit, and not decided yet whether it is guarded
-- (tickDataVsav.lua, 0x018230). by: a player, a clone or an object.
local function on_strike(by, me)
	if not on() then return end
	local d = side[me == BASE[1] and 1 or 2]
	local height, kind = autoguardModule.attack_height(by)
	local why = why_not(by, me, d, height, kind)
	if why == false then return end
	d.hit = { why = why }
	if logging() then log_hit(d, by, me, height, kind) end
end

-- After the Tick: guarded or not is known now.
local function on_tick(tick)
	if not on() or (globals.match_running ~= nil and not globals.match_running()) then
		if not clean then M.reset() end
		return
	end
	for i = 1, 2 do
		local d, me = side[i], BASE[i]
		local h, stun = d.hit, memory.readbyte(me + 0x05) ~= 0
		d.hit = nil
		if h ~= nil and stun then
			h.guarded = memory.readbyte(me + 0x54) == GUARDED
			d.shown = h.why ~= nil and not h.guarded
		elseif stun and not d.stun then
			d.shown = false                        -- no hit: a throw
		end
		d.stun = stun
		if d.ago == 0 then d.posed = memory.readbyte(me + 0x06) == POSE end
		d.posed = d.posed and asks(me)
		if d.test ~= nil then log_tick(i, d, tick, h) end
	end
end

-- Over the character, at a height no other readout uses (timers.lua), where
-- cps2-hitboxes.lua would put a point of it. Until that side is next hit, guards
-- or is thrown out of a stun: no time to read it in, so none to miss it.
local WORD, CH = "Unblockable", 4
local CAMERA_X, CAMERA_Y = 0xFF8290, 0xFF8294
function M.draw()
	if not on() then return end
	if M.error ~= nil then
		gui.text(120, 60, "Show Unblockable stopped: " .. M.error:sub(1, 60), "#FF0000")
		return
	end
	for i = 1, 2 do
		if side[i].shown then
			local x = memory.readwordsigned(BASE[i] + 0x10) - memory.readwordsigned(CAMERA_X) - #WORD * CH / 2
			local y = 239 - memory.readwordsigned(BASE[i] + 0x14) + memory.readwordsigned(CAMERA_Y) - 85
			gui.text(math.max(2, math.min(x, 382 - #WORD * CH)), math.max(30, y), WORD, "#00FF00")
		end
	end
end

-- ---------------------------------------------------------------------------
-- WHILE KNOCKDOWN LOGGER IS ON: every hit judged above, a guarded one too, with
-- the Ticks before it, for analysis/unblockable_summary.py. A side that holds
-- back all the time (Guard = None, Pose = Back) tells whether the word is right:
-- a hit with it is not guarded, one without it is. Not Auto Guard: it guards
-- without the lever and at any height. Written from the frame callback -
-- io.open cannot write inside an exec hook. archive_logs.py archives it.
local LOG = "reversal_logs/unblockable_log.jsonl"
local LOG_TICKS = 24
local MAX_PENDING = 100
local pending = {}
local seq, log_started, last_write = 0, false, 0

-- The cel of a player or an object, its +$17 and its attack box.
local function cel_text(base)
	local cel = memory.readdword(base + 0x1C)
	local rom = cel >= 0x1000 and cel < 0x400000
	return string.format('"%06X", "%02X", "%02X"', cel % 0x1000000,
		rom and memory.readbyte(cel + 0x17) or 0, rom and memory.readbyte(cel + 0x0A) or 0)
end

-- What the test saw, on the Tick it was made.
log_test = function(me, foe, test, why)
	return string.format('%d, "%s", %s, %d, %d, "%s"', test == nil and -1 or (test and 1 or 0), tostring(why),
		cel_text(foe), memory.readbyte(foe + 0x105), memory.readbyte(foe + 0x38), autoguardModule.objects(me))
end

-- The two sides and what struck, as the hit was found.
log_hit = function(d, by, me, height, kind)
	local foe = me == BASE[1] and BASE[2] or BASE[1]
	local attack = {}
	for a = 0x100, 0x106 do attack[#attack + 1] = string.format("%02X", memory.readbyte(foe + a)) end
	d.hit.row = string.format('"char": "%02X", "foe": "%02X", "attack": "%02X %s", "by": "%s", "id": "%08X", "cel": [%s], '
		.. '"type": "%02X", "height": "%s", "x": [%d, %d, %d], "state": "%08X", "back": %d, "auto": %d, "crouch": %d, '
		.. '"air": %d, "ago": %d, "posed": %d, "why": "%s"',
		memory.readbyte(me + 0x382), memory.readbyte(foe + 0x382), memory.readbyte(foe + 0x06), table.concat(attack, " "),
		by == foe and "body" or by < OBJECTS and "clone" or "object", memory.readdword(by), cel_text(by),
		kind or 0, height or "?", memory.readwordsigned(me + 0x10), memory.readwordsigned(foe + 0x10),
		memory.readwordsigned(by + 0x10), memory.readdword(me + 0x04), memory.readbyte(me + 0x12B) % 2,
		memory.readbyte(me + 0x3B2), memory.readbyte(me + 0x121), memory.readbyte(me + 0x38), d.ago or -1,
		d.posed and 1 or 0, d.hit.why or "")
end

-- The rest of that Tick's row, read after it; and the hit, if it brought one.
log_tick = function(i, d, tick, h)
	local me, t = BASE[i], d.ticks
	t[#t + 1] = string.format('[%d, %s, "%08X", "%X", %d, %d, "%02X", %d, %d]', tick, d.test,
		memory.readdword(me + 0x04), memory.readbyte(me + 0x12B), memory.readbyte(me + 0x3B2),
		memory.readbyte(me + 0x121), memory.readbyte(me + 0x54), memory.readbyte(me + 0x5C), memory.readbyte(me + 0x38))
	d.test = nil
	if #t > LOG_TICKS then table.remove(t, 1) end
	if h == nil or h.row == nil then return end
	seq = seq + 1
	pending[#pending + 1] = string.format('{"seq": %d, "hit": %d, %s, "stun": %d, "guarded": %d, "shown": %d, "ticks": [%s]}\n',
		seq, i, h.row, d.stun and 1 or 0, h.guarded and 1 or 0, d.shown and 1 or 0, table.concat(t, ", "))
	if #pending > MAX_PENDING then table.remove(pending, 1) end
end

local HEADER = '{"log": "unblockable", "version": 2, '
	.. '"row": "one hit on player `hit` (char), who could act, stood in the guard pose or was in the stun of a guard; '
	.. 'foe: the other side, attack: its $06, then $100-$106; by: what struck - body, clone or object - with its first '
	.. 'four bytes (id) and its cel, +17, +0A (attack box); type: +17 of the box entry; height: the guard it asks for; '
	.. 'x: of the one hit, the foe, what struck; state, back ($12B bit 0), auto ($3B2), crouch ($121), air ($38): of the '
	.. 'one hit, when the hit was found; ago: Ticks since the guard test passed, -1 not since it could act; posed: in the '
	.. 'guard pose then, and guard asked for since; why: why it could not be guarded, empty if it could; stun: it took '
	.. 'effect", '
	.. '"ticks": ["tick", "the test at the top of that update: 1 passed, 0 not, -1 not readable", "what decided it", '
	.. '"the foe\'s cel at that moment", "+17", "+0A", "its $105", "its $38", "its objects: slot:+17:+0A:height", '
	.. '"after the Tick, the side hit: $04-$07", "$12B", "$3B2 (Auto Guard)", "$121", "$54", "$5C", "$38"]}\n'

-- Once a second at most, and only when there is something new.
function M.registerAfter()
	if #pending == 0 or not logging() then return end
	local at = emu.framecount()
	-- A state load takes the count back: written at once then.
	if at >= last_write and at - last_write < 60 then return end
	last_write = at
	local f = io.open(LOG, log_started and "a" or "w")
	if f == nil then return end
	if not log_started then
		f:write(HEADER)
		log_started = true
	end
	f:write(table.concat(pending))
	f:close()
	pending = {}
end

-- ---------------------------------------------------------------------------
-- An error inside one of the game's hooks would stop the hook, and what else
-- hangs on it. It ends this readout instead, and draw() says so.
local function safe(fn)
	return function(...)
		if M.error ~= nil then return end
		local ok, err = pcall(fn, ...)
		-- Without the path in front of it, which is all there would be room for.
		if not ok then M.error = tostring(err):match("[^/\\]*$") end
	end
end

local started = false
function M.registerStart()
	-- Once: the ticker outlives a reset of the game.
	if started then return end
	started = true
	memory.registerexec(M.PC, safe(on_update))
	tickDataVsav.strike_listener = safe(on_strike)
	globals.truth.ticker:subscribe(safe(on_tick))
end

-- For analysis/test_unblockable.lua.
function M._pending() return pending end

return M
