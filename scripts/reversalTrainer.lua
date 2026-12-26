-- REVERSAL TRAINER (Trainer tab; user, 2026-12-24: "自分のリバーサルが何Tick早いか
-- 遅いかを表示するトレーナー").
--
-- One line for each recovery with a try at something near its end, the newest
-- at the bottom:
--
--   Reversal P1    early|late
--   Wake-up SP   ....P..|.......  -3t
--   Guard   LP   .......|.P.....  +2t
--   Hit     SP   .......P.......   0t
--
-- A mark is a Tick and the middle one is the right one. The press judged is in
-- its strength's colour, the others grey; D is a dash; < and > stand for a
-- press past the end of the bar, whose Ticks the number still counts. 0t is the
-- first Tick that move could have come out on.
--
-- THE RIGHT TICK, AS THE GAME HAS IT. On the last Tick of a recovery $04-$07
-- read 02 02 04 00; R is the first Tick without it - the reversal Tick, the one
-- Frame Meter marks in magenta and Meaty Timing counts from. On R only a
-- special (or a guard) can start, and its button goes in on R itself. Anything
-- else - a normal, a throw, a dash, Dark Force - starts on R + 1 at the
-- earliest and is pressed there. guardCancel.lua measured it on 373 wake-ups
-- without an exception (WHAT IS ALLOWED ON THE FREE TICK); its free-1 and
-- free+0 are R and R + 1 here, because its hook runs before the update and the
-- ticker reads what the update left. Two exceptions:
--   Q-Bee's wake-up has no such mark: every action, specials too, starts on the
--   Tick after the one she stands up on (40 of 40, meatyTiming.lua).
--   Bishamon's Kienzan does not come out on R but does on R + 1 (user,
--   2026-09-05; press_free0 in charMoves.lua).
--
-- WHICH PRESS IS JUDGED: the completed special nearest its right Tick; with
-- none, the nearest button or dash. A special first, because a button mashed
-- behind it says nothing about the special.
--
-- A SPECIAL PRESSED TOO EARLY CAN STILL BE SEEN. The game goes on matching
-- commands through a recovery and only refuses the move, and a command's block
-- ($300 + 8n, twelve of them) falls from "waiting" (+0 not 0) to 0 on the Tick
-- it is completed (VSAV_MEMORY_NOTES, section 9). It falls to 0 when a step's
-- time (+4) runs out too, so a fall counts with a button on that Tick and time
-- left on the step. Two kinds keep no time at +4: a charge, once charged (+0
-- 4), counts with the lever forward or up; a full circle (+0 8) as it is.
--
-- LEFT OUT: presses while a block's push block ($1AB) or guard cancel ($158)
-- window is open - they are for those; and what ends without the mark: a stun
-- left by a guard cancel, an air guard.

local M = {}

-- How far from the right Tick a press still belongs to the recovery, before and
-- after. 12: the shortest recovery is 13 Ticks after the hit stop
-- (chainTrainer.lua, REV_LEAD), so an early one is always from the same stun.
M.WINDOW = 12
M.BAR = 7                     -- marks drawn each side of the right one
M.MAX_ROWS = 6                -- lines kept (display space, not game time)

local BASE = { 0xFF8400, 0xFF8800 }
local MARK = 0x02020400
local BUTTONS = 0x7700
local BLOCKS = 12
local BISHAMON, QBEE = 0x08, 0x0C
local KIENZAN_BLOCK = 0       -- $300 (analysis/COMMAND_TABLE.md)
-- $06: a special, an ES, an EX.
local SPECIAL = { [0x0E] = true, [0x10] = true, [0x12] = true }
local NORMAL, JUMP, DASH, DARK_FORCE = 0x0A, 0x06, 0x14, 0x16
local FREE, HURT, THROWING, THROWN = 0x00, 0x02, 0x04, 0x06   -- $05
local GUARDED = 0xFF                               -- $54

local band = bit.band

local rows = {}               -- finished lines, oldest first
local prev = nil              -- the Tick before, as read
local tries = {}              -- what went in lately: { t, what, b }
local open = nil              -- the recovery being judged: { sp, other, kind }
local last_side = nil
local ring, rec = {}, nil     -- the log's: the Ticks just read, the recovery being written

-- Which player is measured: 1, 2, or nil when off.
function M.side()
	local v = globals ~= nil and globals.options ~= nil and globals.options.reversal_trainer
	if v == 2 then return 1 elseif v == 3 then return 2 end
	return nil
end

-- What is in progress goes, the lines stay: a state load in the middle of a
-- practice loop must not wipe the last tries.
function M.discard()
	prev, tries, open = nil, {}, nil
	ring, rec = {}, nil
end

function M.reset()
	rows = {}
	M.discard()
end

-- The first Tick this try's move can come out on.
local function right_tick(o, e)
	return (e.what == "SP" and not e.kienzan) and o.sp or o.other
end

-- The commands completed on this Tick: how many, and the last one's block.
local function completed(p, s)
	local n, which = 0, nil
	for i = 0, BLOCKS - 1 do
		local ph, tm = p.ph[i], p.tm[i]
		if ph ~= 0 and s.ph[i] == 0
		   and (tm >= 2 or (tm == 0 and (ph == 8 or (ph == 4 and band(s.lever, 0x0A) ~= 0)))) then
			n, which = n + 1, i
		end
	end
	return n, which
end

-- What went in on this Tick, or nil. SP: a special's command was completed, on
-- a press or a release. BTN: a button on its own. DASH: the dash recognizer's
-- flags, which last one Tick ($113 / $114).
local function entered(p, s)
	-- p as well: on a window's last Tick it reads 0 once the update is through.
	if s.pb ~= 0 or s.gc ~= 0 or p.pb ~= 0 or p.gc ~= 0 then return nil end
	local press, release = band(s.edge, BUTTONS), band(s.release, BUTTONS)
	-- Not on the Tick a hit lands: that may clear the blocks by itself.
	if (press ~= 0 or release ~= 0) and s.hitstop <= p.hitstop then
		local n, which = completed(p, s)
		if n > 0 then
			return { t = s.t, what = "SP", b = (press ~= 0) and press or release,
				kienzan = n == 1 and which == KIENZAN_BLOCK and s.char == BISHAMON }
		end
	end
	if press ~= 0 then return { t = s.t, what = "BTN", b = press } end
	if s.dash then return { t = s.t, what = "DASH", b = 0 } end
	return nil
end

-- What the character started on this Tick, or nil.
local function started(p, s)
	if s.s05 == THROWING and p.s05 ~= THROWING then return "THROW" end
	if s.s05 ~= FREE then return nil end
	local a, b = s.s06, p.s06
	if SPECIAL[a] and not SPECIAL[b] then return "SP" end
	if (a == DARK_FORCE or a == DASH or a == NORMAL) and a ~= b then return "OTHER" end
	-- A normal in the air keeps $06 at the jump's 0x06: its attack flag.
	if s.air and s.attack and not p.attack then return "OTHER" end
	if a == JUMP and b ~= JUMP and not p.air then return "JUMP" end
	return nil
end

-- $140 on the recovery's last Tick; it is cleared on R. $1A7 as well: on some
-- wake-ups $140 already reads 0 there.
local function kind_of(p)
	if p.s140 == 0x0A or p.s1a7 ~= 0 then return "Wake-up" end
	if p.s140 == 0x02 then return "Guard" end
	if p.s140 == 0x04 then return "Air" end
	if p.s140 == 0x0E then return "Throw" end
	return "Hit"
end

-- The recovery is over: its line, if anything was tried.
local function close()
	local o, best, best_d = open, nil, nil
	open = nil
	for _, e in ipairs(tries) do
		local d = e.exact and 0 or (e.t - right_tick(o, e))
		if math.abs(d) <= M.WINDOW then
			local better
			if best == nil then better = true
			elseif (e.what == "SP") ~= (best.what == "SP") then better = e.what == "SP"
			else
				-- As near on both sides: the later one, which came out.
				better = math.abs(d) < math.abs(best_d) or (math.abs(d) == math.abs(best_d) and d > best_d)
			end
			if better then best, best_d = e, d end
		end
	end
	if best ~= nil then
		local row = { kind = o.kind, judged = best, d = best_d, tries = tries,
			zero = best.t - best_d, refused = best.refused == true and best_d >= 0 }
		rows[#rows + 1] = row
		while #rows > M.MAX_ROWS do table.remove(rows, 1) end
		o.row = row
	end
	tries = {}
end

-- One Tick. s: read() below, or a test's. Returns the recovery that ended on it,
-- for the log.
function M.update(s)
	local p = prev
	prev = s
	-- The first Tick, or some were missed: nothing is carried over them.
	if p == nil or s.t ~= p.t + 1 then
		tries, open = {}, nil
		return
	end
	local e, act = entered(p, s), started(p, s)

	-- THE END OF A STUN.
	local ended = nil
	if p.state == MARK and s.state ~= MARK then
		if open ~= nil then close() end
		ended = { sp = s.t, other = s.t + 1, kind = kind_of(p) }
	elseif p.s05 == HURT and s.s05 == FREE and s.char == QBEE and p.s140 == 0x0A then
		ended = { sp = s.t + 1, other = s.t + 1, kind = "Wake-up" }
	end
	open = ended or open

	-- WHAT CAME OUT HAS THE LAST WORD on what the press was. A special whose
	-- command was not seen to complete is still one; so is one with no press at
	-- all (the dummy's Character Specific is written into its state). Not a
	-- normal throw, which starts in a special's state too: the other side is
	-- being thrown ($05 0x06) on that Tick.
	if act == "SP" and (e == nil or e.what ~= "SP") and s.opp05 ~= THROWN then
		local before = tries[#tries]
		if e == nil and before ~= nil and before.refused and before.t == s.t - 1 then
			before.refused = nil    -- it only showed a Tick later
		else
			e = { t = s.t, what = "SP", b = e and e.b or band(s.release, BUTTONS) }
		end
	end
	if e ~= nil then
		-- Completed while free, and no special came of it: no meter, say.
		if e.what == "SP" and act ~= "SP" and s.s05 == FREE then e.refused = true end
		-- Out on R: nothing is earlier than that, whatever kind it is.
		if open ~= nil and s.t == open.sp and act ~= nil then e.exact = true end
		tries[#tries + 1] = e
	end
	while tries[1] ~= nil and tries[1].t < s.t - M.WINDOW and open == nil do
		table.remove(tries, 1)
	end

	-- Judged when something starts, when an attack is guarded, or when the
	-- window is over. A hit does not end it: the press that came too late to
	-- stop it is what this is for.
	if open ~= nil and (act ~= nil or (s.hitstop > p.hitstop and s.s54 == GUARDED)
	   or s.t >= open.other + M.WINDOW) then
		close()
	end
	return ended
end

-- ---------------------------------------------------------------------------
-- Reading the game: once a Tick, from the ticker (rawStateService.lua), as Air
-- Guard Gaps and Frame Meter do.
local function read(side, tick)
	local a, o = BASE[side], BASE[3 - side]
	local s = {
		t = tick, state = memory.readdword(a + 0x04), s05 = memory.readbyte(a + 0x05),
		s06 = memory.readbyte(a + 0x06), s140 = memory.readbyte(a + 0x140),
		s1a7 = memory.readbyte(a + 0x1A7), s54 = memory.readbyte(a + 0x54),
		edge = memory.readword(a + 0x126), release = memory.readword(a + 0x128),
		lever = memory.readbyte(a + 0x12B), pb = memory.readbyte(a + 0x1AB),
		gc = memory.readbyte(a + 0x158), hitstop = memory.readbyte(a + 0x5C),
		air = memory.readbyte(a + 0x38) ~= 0, attack = memory.readbyte(a + 0x105) ~= 0,
		dash = memory.readbyte(a + 0x113) ~= 0 or memory.readbyte(a + 0x114) ~= 0,
		char = memory.readbyte(a + 0x382), opp05 = memory.readbyte(o + 0x05),
		ph = {}, tm = {},
	}
	for i = 0, BLOCKS - 1 do
		s.ph[i] = memory.readbyte(a + 0x300 + i * 8)
		s.tm[i] = memory.readbyte(a + 0x304 + i * 8)
	end
	return s
end

-- ---------------------------------------------------------------------------
-- The lines, as text: each a list of { text, colour }, one glyph a column, so
-- the offline test reads exactly what the screen gets.
local C_HEAD, C_TEXT, C_DOT, C_OTHER = "#AAAAAA", "#FFFFFF", "#555555", "#999999"
local C_ON, C_NEAR, C_FAR = "#00FF00", "#FFFF00", "#FF0000"
-- The dummy input column's, as AirGap's and Chain Trainer's.
local STRENGTH = { L = "#00CAFF", M = "#FFFF00", H = "#FF0000" }
local HEAVY_FIRST = { { 0x0400, "HP" }, { 0x4000, "HK" }, { 0x0200, "MP" },
                      { 0x2000, "MK" }, { 0x0100, "LP" }, { 0x1000, "LK" } }
local LABEL_W, MOVE_W = 8, 5

local function button(b)
	for _, k in ipairs(HEAVY_FIRST) do
		if band(b, k[1]) ~= 0 then return k[2] end
	end
	return nil
end

local function move_name(e)
	if e.what == "SP" then return "SP" end
	if e.what == "DASH" then return "Dash" end
	-- The same strength of punch and kick on one Tick is Dark Force.
	if band(band(e.b, 0x0700) * 16, e.b) ~= 0 then return "DF" end
	return button(e.b) or "?"
end

local function mark_of(e, judged)
	local n = button(e.b)
	if e.what == "DASH" then return "D", judged and C_TEXT or C_OTHER end
	if n == nil then return "S", judged and C_TEXT or C_OTHER end
	return n:sub(2), judged and STRENGTH[n:sub(1, 1)] or C_OTHER
end

local function pad(s, w) return s .. string.rep(" ", w - #s) end

local function line_of(r)
	local cells = {}
	for i = -M.BAR, M.BAR do cells[i] = { (i == 0) and "|" or ".", (i == 0) and C_TEXT or C_DOT } end
	-- The judged one last, so that nothing covers it.
	local function put(e)
		local i, text, colour = e.t - r.zero, mark_of(e, e == r.judged)
		if i < -M.BAR then i, text = -M.BAR, "<" elseif i > M.BAR then i, text = M.BAR, ">" end
		cells[i] = { text, colour }
	end
	for _, e in ipairs(r.tries) do
		if e ~= r.judged then put(e) end
	end
	put(r.judged)
	local l = { { pad(r.kind, LABEL_W) .. pad(move_name(r.judged), MOVE_W), C_TEXT } }
	for i = -M.BAR, M.BAR do
		local c, tail = cells[i], l[#l]
		if tail[2] == c[2] and #l > 1 then tail[1] = tail[1] .. c[1] else l[#l + 1] = c end
	end
	local far = math.abs(r.d)
	l[#l + 1] = { string.format("%5s", (r.d > 0 and "+" or "") .. r.d .. "t") .. (r.refused and " ?" or ""),
		r.refused and C_NEAR or (far == 0 and C_ON) or (far <= 2 and C_NEAR) or C_FAR }
	return l
end

function M.lines()
	local side = M.side()
	if side == nil then return {} end
	local out = { { { pad("Reversal P" .. side, LABEL_W + MOVE_W + M.BAR - 5) .. "early|late", C_HEAD } } }
	for _, r in ipairs(rows) do
		-- Drawn every frame, and it does not change any more once it is there.
		r.line = r.line or line_of(r)
		out[#out + 1] = r.line
	end
	return out
end

-- At the top left, under what hud.lua has there: the master script passes the
-- place in. 4 pixels a glyph, the font's own step, so a run is one call.
local CH, ROW = 4, 8
function M.draw(x, y)
	if M.side() == nil then return end
	if M.error ~= nil then
		gui.text(x, y, "Reversal Trainer stopped: " .. M.error:sub(1, 60), C_FAR)
		return
	end
	local lines, w = M.lines(), 0
	for _, l in ipairs(lines) do
		local n = 0
		for _, c in ipairs(l) do n = n + #c[1] end
		w = math.max(w, n)
	end
	gui.box(x - 2, y - 1, x + w * CH + 1, y + #lines * ROW, "#00000099", "#00000055")
	for i, l in ipairs(lines) do
		local cx = x
		for _, c in ipairs(l) do
			gui.text(cx, y + (i - 1) * ROW, c[1], c[2])
			cx = cx + #c[1] * CH
		end
	end
end

-- ---------------------------------------------------------------------------
-- WHILE KNOCKDOWN LOGGER IS ON: every recovery of the measured side, Tick by
-- Tick, as it was read. The rule above was measured on the dummy, whose inputs
-- the tool writes; this is how a session of real play checks it for a player's
-- (analysis/reversal_trainer_summary.py). Written from the frame callback -
-- io.open cannot write inside an exec hook. archive_logs.py archives it.
local LOG = "reversal_logs/reversal_trainer.jsonl"
local LOG_SPAN = M.WINDOW + 2  -- Ticks kept before and after R
local MAX_PENDING = 100
local pending = {}
local seq, log_started, last_write = 0, false, 0

local function logging()
	return globals.options.knockdown_logger_enable == true
end

-- One Tick, and the recovery that ended on it if one did.
local function log(s, side, ended)
	if not logging() then
		ring, rec = {}, nil
		return
	end
	-- For the log alone: the emulator's frame, which in turbo two Ticks out of
	-- four share, and the rest of each command block in use.
	local a, last = BASE[side], ring[#ring]
	s.frame = emu.framecount()
	local used = {}
	for i = 0, BLOCKS - 1 do
		if s.ph[i] ~= 0 or (last ~= nil and last.ph[i] ~= 0) then
			used[#used + 1] = string.format("%03X:%02X.%02X.%02X.%02X", 0x300 + i * 8, s.ph[i],
				memory.readbyte(a + 0x301 + i * 8), s.tm[i], memory.readbyte(a + 0x305 + i * 8))
		end
	end
	s.blocks = table.concat(used, " ")
	ring[#ring + 1] = s
	if #ring > LOG_SPAN + 1 then table.remove(ring, 1) end
	if ended ~= nil then rec = { o = ended, p = side, char = s.char, ticks = { unpack(ring) } }
	elseif rec ~= nil then rec.ticks[#rec.ticks + 1] = s end
	if rec ~= nil and s.t >= rec.o.sp + LOG_SPAN then
		pending[#pending + 1] = rec
		if #pending > MAX_PENDING then table.remove(pending, 1) end
		rec = nil
	end
end

local HEADER = '{"log": "reversal_trainer", "version": 1, '
	.. '"row": "one recovery of the measured player p. sp / other: the Tick a special / anything else is right on; '
	.. 'line: what the trainer showed (empty: nothing was tried)", '
	.. '"ticks": ["tick", "frame", "edge $126", "release $128", "lever $12B", "state $04-$07", "$140", "$1A7", "$1AB", "$158", '
	.. '"$5C", "$54", "air", "$105", "dash $113/$114", "the other side\'s $05", '
	.. '"command blocks not at rest, address:+0.+1.+4.+5"], '
	.. '"read_at": "the ticker: what each update left, with the edges it worked on"}\n'

local function row_text(r)
	local line = ""
	if r.o.row ~= nil then
		line = move_name(r.o.row.judged) .. " " .. (r.o.row.d > 0 and "+" or "") .. r.o.row.d .. "t"
			.. (r.o.row.refused and " ?" or "")
	end
	local t = {}
	for i, s in ipairs(r.ticks) do
		t[i] = string.format('[%d, %d, "%04X", "%04X", "%X", "%08X", "%02X", %d, %d, %d, %d, "%02X", %d, %d, %d, "%02X", "%s"]',
			s.t, s.frame, s.edge, s.release, s.lever, s.state, s.s140, s.s1a7, s.pb, s.gc,
			s.hitstop, s.s54, s.air and 1 or 0, s.attack and 1 or 0, s.dash and 1 or 0, s.opp05, s.blocks)
	end
	seq = seq + 1
	return string.format('{"seq": %d, "p": %d, "char": "%02X", "kind": "%s", "sp": %d, "other": %d, "line": "%s", "ticks": [%s]}\n',
		seq, r.p, r.char, r.o.kind, r.o.sp, r.o.other, line, table.concat(t, ", "))
end

-- Once a second at most, and only when there is something new.
function M.registerAfter()
	if #pending == 0 or not logging() then return end
	local now = emu.framecount()
	-- A state load takes the count back: written at once then.
	if now >= last_write and now - last_write < 60 then return end
	last_write = now
	local f = io.open(LOG, log_started and "a" or "w")
	if f == nil then return end
	if not log_started then
		f:write(HEADER)
		log_started = true
	end
	for _, r in ipairs(pending) do f:write(row_text(r)) end
	f:close()
	pending = {}
end

-- ---------------------------------------------------------------------------
local function on_tick(tick)
	local side = M.side()
	if side == nil or (globals.match_running ~= nil and not globals.match_running()) then
		if prev ~= nil or #rows > 0 then M.reset() end
		return
	end
	if side ~= last_side then
		M.reset()
		last_side = side
	end
	local s = read(side, tick)
	log(s, side, M.update(s))
end

local subscribed = false
function M.registerStart()
	-- Once: the ticker outlives a reset of the game.
	if subscribed then return end
	subscribed = true
	globals.truth.ticker:subscribe(function(tick)
		-- An error in here would stop the game's Tick hook, and with it the
		-- dummy. It ends this readout instead, and draw() says so.
		if M.error ~= nil then return end
		local ok, err = pcall(on_tick, tick)
		-- Without the path in front of it, which is all there would be room for.
		if not ok then M.error = tostring(err):match("[^/\\]*$") end
	end)
end

-- For analysis/test_reversal_trainer.lua.
function M._rows() return rows end
function M._pending() return pending end
M._row_text = row_text

return M
