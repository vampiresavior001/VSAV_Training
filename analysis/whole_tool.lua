-- THE WHOLE TOOL, WITHOUT THE EMULATOR.
--
-- A stand-in for FBNeo's Lua host and a scripted match for it. A test loads the
-- master script the way FBNeo does and runs it frame by frame, so what is
-- tested is every module together, wired as the player gets them - not one file
-- with the rest stubbed. Not a test itself: analysis/test_restore_replay.lua
-- uses it.
--
--     local T = dofile("../analysis/whole_tool.lua")    -- from scripts/
--     T.load()
--     T.match(0x05, 0x0A)
--     T.step()
--
-- NOTHING IS READ FROM OR WRITTEN TO THE PLAYER'S FILES. What the tool writes
-- stays in memory, no command runs, and training_data\ reads as not there, nor
-- the settings file of before 2026-10-07 (scripts\training_settings.json, which
-- settingsFile.lua would take over): the run starts from the shipped defaults on
-- every machine.
--
-- WHAT IT IS NOT: the game. The bytes the tool reads are moved by a script (the
-- match below, from VSAV_MEMORY_NOTES), and what the dummy presses changes
-- nothing. It answers "does the tool do the same thing twice", "does anything
-- stop with an error" - never "does the move come out". That is for the game.
local T = { frame = 0, PAD = {}, hooks = {} }
local floor = math.floor

-- ---------------------------------------------------------------------------
-- Files and commands
do
	local real_open = io.open
	local files = {}
	local function key(p) return (tostring(p):gsub("\\", "/"):gsub("/+", "/")) end
	local function handle(path, text, writing)
		local h, at = {}, 1
		function h.read(_, how)
			if how == nil or how == "*l" then
				if at > #text then return nil end
				local e = text:find("\n", at, true)
				local line = text:sub(at, (e or #text + 1) - 1)
				at = (e or #text) + 1
				return line
			end
			local out = text:sub(at)
			at = #text + 1
			return out
		end
		function h.lines(_) return function() return h:read("*l") end end
		function h.write(_, ...)
			for i = 1, select("#", ...) do text = text .. tostring((select(i, ...))) end
			return true
		end
		function h.close() if writing then files[path] = text end return true end
		function h.flush() return true end
		return h
	end
	io.open = function(path, mode)
		local k = key(path)
		mode = mode or "r"
		if mode:find("[wa+]") then
			return handle(k, mode:find("a") and files[k] or "", true)
		end
		if files[k] ~= nil then return handle(k, files[k], false) end
		if k:find("training_data", 1, true) or k:find("training_settings%.json") then return nil, k .. ": No such file or directory", 2 end
		return real_open(path, mode)
	end
	os.rename = function(a, b)
		a, b = key(a), key(b)
		if files[a] == nil then return nil, a .. ": No such file or directory", 2 end
		files[b], files[a] = files[a], nil
		return true
	end
	os.remove = function(p) files[key(p)] = nil return true end
	os.execute = function() return 0 end
	io.popen = function() return handle("", "", false) end
end

-- ---------------------------------------------------------------------------
-- Memory: RAM from 0xFF0000, everything below it answers from T.ROM
local RAM, ROM = {}, {}
T.RAM, T.ROM = RAM, ROM
local REG = setmetatable({}, { __index = function() return 0 end })
local function rb(a)
	a = floor(a) % 0x1000000
	return (a >= 0xFF0000 and RAM[a] or a < 0xFF0000 and ROM[a]) or 0
end
local function rw(a) return rb(a) * 0x100 + rb(a + 1) end
local function rd(a) return rw(a) * 0x10000 + rw(a + 2) end
local function wb(a, v)
	a = floor(a) % 0x1000000
	if a >= 0xFF0000 then RAM[a] = floor(v) % 0x100 end
end
local function ww(a, v) v = floor(v) % 0x10000 wb(a, floor(v / 0x100)) wb(a + 1, v % 0x100) end
local function wd(a, v) v = floor(v) % 0x100000000 ww(a, floor(v / 0x10000)) ww(a + 2, v % 0x10000) end
local function signed(f, bits)
	return function(a) local v = f(a) return v >= 2 ^ (bits - 1) and v - 2 ^ bits or v end
end
T.rb, T.wb, T.ww, T.wd = rb, wb, ww, wd
-- What the tool writes goes past T.on_write first; the match's own does not.
local function tool_write(name, f)
	return function(a, v)
		if T.on_write ~= nil then T.on_write(name, a, v) end
		f(a, v)
	end
end
memory = {
	readbyte = rb, readword = rw, readdword = rd,
	readbytesigned = signed(rb, 8), readwordsigned = signed(rw, 16), readdwordsigned = signed(rd, 32),
	writebyte = tool_write("byte", wb), writeword = tool_write("word", ww),
	writedword = tool_write("dword", wd), writebyte_audio = function() end,
	getregister = function(r) return REG[r] end,
	setregister = function(r, v) REG[r] = v end,
	registerexec = function(a, f) T.hooks[a] = f end,
	registerwrite = function() end, registerread = function() end,
}
local function exec(pc, a6)
	local f = T.hooks[pc]
	if f == nil then return end
	REG["m68000.a6"], REG["m68000.a5"], REG["m68000.d1"], REG["m68000.pc"] = a6 or 0, 0xFF8000, 0, pc
	f()
end

-- ---------------------------------------------------------------------------
-- The rest of the host
local on = { start = {} }
emu = {
	framecount = function() return T.frame end,
	screenwidth = function() return 384 end, screenheight = function() return 224 end,
	romname = function() return "vsavj" end, parentname = function() return "vsav" end,
	sourcename = function() return "CPS2" end, gamename = function() return "Vampire Savior" end,
	message = function() end, pause = function() end, softreset = function() end,
	registerstart = function(f) on.start[#on.start + 1] = f end,
	registerbefore = function(f) on.before = f end,
	registerafter = function(f) on.after = f end,
	registerexit = function() end,
	frameadvance = function() coroutine.yield() end,
}
fba = emu
local function nothing() end
gui = { text = nothing, box = nothing, rect = nothing, line = nothing, drawline = nothing, pixel = nothing,
        image = nothing, gdoverlay = nothing, clearuncommitted = nothing, transparency = nothing,
        register = function(f) on.gui = f end }
local KEYS = { "Up", "Down", "Left", "Right", "Weak Punch", "Medium Punch", "Strong Punch",
               "Weak Kick", "Medium Kick", "Strong Kick", "Coin", "Start" }
for p = 1, 2 do for _, k in ipairs(KEYS) do T.PAD["P" .. p .. " " .. k] = false end end
T.PAD["Volume Up"], T.PAD["Volume Down"] = false, false
-- What joypad.set was given stands in joypad.get until the next frame
-- (luaengine.cpp, FBA_LuaReadJoypad).
local given = nil
joypad = {
	get = function()
		local t = {}
		for k, v in pairs(T.PAD) do t[k] = v end
		for k, v in pairs(given or {}) do t[k] = v end
		return t
	end,
	getdown = function() local t = {} for k, v in pairs(T.PAD) do if v then t[k] = true end end return t end,
	getup = function() local t = {} for k, v in pairs(T.PAD) do if not v then t[k] = false end end return t end,
	set = function(t) given = t if T.on_joypad ~= nil then T.on_joypad(t) end end,
}
input = { get = function() return {} end, registerhotkey = function() end }
function AND(a, b)
	local r, p = 0, 1
	a, b = a % 0x100000000, b % 0x100000000
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then r = r + p end
		a, b, p = floor(a / 2), floor(b / 2), p * 2
	end
	return r
end
function OR(a, b) return a + b - AND(a, b) end
function XOR(a, b) return a + b - 2 * AND(a, b) end
function SHIFT(a, n) return floor(a / 2 ^ n) end
bit = { band = AND, bor = OR, bxor = XOR, rshift = SHIFT, arshift = SHIFT,
        lshift = function(a, n) return a * 2 ^ n % 0x100000000 end }
-- gd's images: enough for the loading code, drawn by nobody.
local image = setmetatable({}, { __index = function(_, name)
	if name == "gdStr" then return function() return "" end end
	if name == "sizeXY" then return function() return 8, 8 end end
	return function() return 8 end
end })
gd = setmetatable({}, { __index = function() return function() return image end end })
package.preload["gd"] = function() return gd end

-- A STATE IS THE MEMORY, THE FRAME COUNT AND WHERE THE MATCH IS. FBNeo's load
-- sets emu.framecount() back as well (burner/state.cpp), and both callbacks get
-- the name as a string (luasav.cpp).
local states, on_save, on_load = {}, nil, nil
local clock = { tick = 0, part = 0 }
savestate = {
	create = function(n) return { name = n } end,
	save = function(s)
		local name = tostring(type(s) == "table" and s.name or s)
		local st = { ram = {}, rom = {}, frame = T.frame, tick = clock.tick, part = clock.part }
		for a, v in pairs(RAM) do st.ram[a] = v end
		for a, v in pairs(ROM) do st.rom[a] = v end
		states[name] = st
		if on_save ~= nil then on_save(name) end
	end,
	load = function(s)
		local name = tostring(type(s) == "table" and s.name or s)
		local st = assert(states[name], "no such state: " .. name)
		for a in pairs(RAM) do RAM[a] = nil end
		for a in pairs(ROM) do ROM[a] = nil end
		for a, v in pairs(st.ram) do RAM[a] = v end
		for a, v in pairs(st.rom) do ROM[a] = v end
		T.frame, clock.tick, clock.part = st.frame, st.tick, st.part
		if on_load ~= nil then on_load(name) end
	end,
	registersave = function(f) on_save = f end,
	registerload = function(f) on_load = f end,
	loadscriptdata = function() end,
}

local main
-- The tool's console output is left out unless T.verbose.
local real_print = print
T.print = real_print
function T.load()
	print = function(...) if T.verbose then real_print(...) end end
	package.path = "../?.lua;" .. package.path
	main = coroutine.create(assert(loadfile("../scripts/vsav_training_master_script.lua")))
	local ok, err = coroutine.resume(main)
	if not ok then error("load: " .. tostring(err)) end
	for _, f in ipairs(on.start) do f() end
end
-- One displayed frame: before, the game's Ticks, after, drawing.
function T.step()
	T.frame = T.frame + 1
	given = nil
	on.before()
	T.frame_ticks()
	on.after()
	if on.gui ~= nil and T.draw ~= false then on.gui() end
	local ok, err = coroutine.resume(main)
	if not ok then error("main: " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- THE MATCH. Two characters standing, and one exchange after another, each a
-- function of the Tick number alone: played again from a saved state, the game
-- is the same to the byte.
local P1, P2 = 0xFF8400, 0xFF8800
T.P1, T.P2 = P1, P2
T.seed = 1
local LEN = 90                -- Ticks an exchange lasts
local function cel(b) return 0x100000 + (b == P1 and 0x100 or 0x200) end

function T.match(p1, p2)
	clock.tick, clock.part = 0, 0
	wd(0xFF8004, 0x40000) wd(0xFF8008, 0x40000)
	wb(0xFF8009, 4)
	for i, b in ipairs({ P1, P2 }) do
		wb(b, 1) wb(b + 1, 1) wd(b + 4, 0x02000000) wb(b + 0x382, i == 1 and p1 or p2)
		ww(b + 0x10, i == 1 and 0x250 or 0x2B0) ww(b + 0x14, 0x28) ww(b + 0x3A, 0x28)
		wb(b + 0x0B, i == 1 and 1 or 0) wb(b + 0x120, i == 1 and 1 or 0)
		wb(b + 0x70, i) ww(b + 0x50, 288) ww(b + 0x52, 288)
		wd(b + 0x1C, cel(b)) wd(b + 0x8C, 0x110000) wd(b + 0x90, 0x120000)
		for n, o in ipairs({ 0x80, 0x84, 0x88 }) do wd(b + o, 0x130000 + n * 0x100) end
		for o = 0x94, 0x97 do wb(b + o, 1) end
		ROM[cel(b) + 0x01], ROM[cel(b) + 0x17], ROM[cel(b) + 0x0A] = 0x80, 0xFF, 0
	end
	ww(0xFF8290, 0x1C0)
	for id = 0, 31 do                -- every box the same size
		for _, t in ipairs({ 0x120000, 0x130100, 0x130200, 0x130300 }) do
			ROM[t + id * 8 + 3], ROM[t + id * 8 + 5], ROM[t + id * 8 + 7] = 0x30, 0x10, 0x20
		end
		local e = 0x110000 + id * 32
		ROM[e + 1], ROM[e + 3], ROM[e + 5], ROM[e + 7] = 0x30, 0x30, 0x20, 0x10
	end
end

local function window(b) if rb(b + 0x174) > 0 then wb(b + 0x174, rb(b + 0x174) - 1) end end   -- the reversal's
-- att's normal, guarded or taken, over 45 Ticks.
local function hit(att, def, k, guarded)
	if k == 0 then
		wb(att + 6, 0x0A) wb(att + 7, 2) wb(att + 0x105, 1)
		ROM[cel(att) + 0x17] = 0x00
	elseif k == 5 then
		ROM[cel(att) + 0x0A] = 1
		wd(def + 4, 0x02020000) wb(def + 0x5C, 11) wb(att + 0x5C, 11)
		wb(def + 0x54, guarded and 0xFF or 0x40) wb(def + 0x59, 0) wb(def + 0x140, guarded and 2 or 0)
		if guarded then wb(def + 0x158, 14) wb(def + 0x1AB, 14) wb(def + 0x170, 0) ww(def + 0x164, 0) end
	elseif k > 5 and k < 17 then
		if k == 6 then wb(def + 7, 2) end    -- 02 00 00 is the contact's own Tick only
		wb(def + 0x5C, 16 - k) wb(att + 0x5C, 16 - k)
	elseif k == 17 then
		wb(def + 6, 2) wb(def + 7, 2) ROM[cel(att) + 0x0A] = 0
	elseif k == 24 then
		wb(att + 6, 0) wb(att + 7, 0) wb(att + 0x105, 0) ROM[cel(att) + 0x17] = 0xFF
	elseif k == 29 then wd(def + 4, 0x02020400)
	elseif k == 30 then
		wd(def + 4, 0x02000000) wb(def + 0x140, 0) wb(def + 0x54, 0) ww(def + 0x164, 0) wb(def + 0x174, 5)
	elseif k > 30 then window(def) end
	if guarded and k > 5 then
		for _, o in ipairs({ 0x158, 0x1AB }) do if rb(def + o) > 0 then wb(def + o, rb(def + o) - 1) end end
		if k >= 17 and k < 29 then ww(def + 0x164, k - 16) end
	end
end
-- P2 on the ground from k = from on: `len` Ticks of $1a7, then free.
local function wake(k, from, len, s07)
	if k == from then wb(P2 + 0x38, 0) ww(P2 + 0x14, 0x28) wd(P2 + 4, 0x02020600 + s07) wb(P2 + 0x140, 0x0A) wb(P2 + 0x1A7, 1)
	elseif k > from and k < from + len then
		wb(P2 + 0x1A7, k - from + 1)
		if k == from + 4 then wb(P2 + 7, 2) end
	elseif k == from + len then
		wd(P2 + 4, 0x02000000) wb(P2 + 0x1A7, 0) wb(P2 + 0x140, 0) wb(P2 + 0x174, 6)
	elseif k > from + len then window(P2) end
end
local function jump(b, k)
	if k == 3 then wb(b + 6, 6) wb(b + 7, 2)
	elseif k == 6 then wb(b + 0x38, 1)
	elseif k > 6 and k < 42 then
		ww(b + 0x14, 0x28 + 100 - floor((k - 24) ^ 2 * 0.3))
		if k == 20 then wb(b + 7, 6) wb(b + 0x105, 1) elseif k == 30 then wb(b + 0x105, 0) wb(b + 7, 2) end
	elseif k == 42 then wb(b + 0x38, 0) ww(b + 0x14, 0x28) wb(b + 7, 4)
	elseif k == 47 then wb(b + 6, 0) wb(b + 7, 0) end
end
T.EXCHANGES = {
	function(k) if k < 45 then hit(P1, P2, k, true) end end,
	function(k) if k < 45 then hit(P1, P2, k, false) end end,
	function(k) if k < 45 then hit(P2, P1, k, true) end end,
	function(k) if k < 45 then hit(P2, P1, k, false) end end,
	-- Knocked down, two lengths of wake-up.
	function(k) if k < 25 then hit(P1, P2, k, false) else wake(k, 25, 47, 4) end end,
	function(k) if k < 25 then hit(P1, P2, k, false) else wake(k, 25, 27, 2) end end,
	function(k) jump(P2, k) end,
	function(k) jump(P1, k) end,
	-- Thrown, then the knockdown.
	function(k)
		if k == 4 then wd(P2 + 4, 0x02060000) wb(P1 + 5, 4) elseif k == 40 then wb(P1 + 5, 0) end
		if k >= 40 then wake(k, 40, 27, 2) end
	end,
	-- Guarded, and P2 jumps on its first free Tick: a jump as a reversal.
	function(k) if k <= 30 then hit(P1, P2, k, true) else window(P2) jump(P2, k - 28) end end,
	function() end,
}
-- A number that looks random from one that does not.
function T.hash(v)
	for _ = 1, 3 do v = (v * 48271 + floor(v / 1000)) % 2147483647 end
	return v
end
local function pick(i) return T.EXCHANGES[T.hash(i * 7919 + T.seed * 104729) % #T.EXCHANGES + 1] end
-- A TEST'S OWN MATCH in place of the exchanges: T.script(n) moves the bytes for
-- Tick n before the tool's hooks see it, T.late(n) after them - what the game's
-- own update of the Tick leaves for the frame to read. T.hit is a normal, by k.
T.hit = hit
local function tick()
	local k = T.script ~= nil and clock.tick or clock.tick % LEN
	if k == 0 then                   -- whatever the last one left
		for _, b in ipairs({ P1, P2 }) do
			wd(b + 4, 0x02000000) ww(b + 0x14, 0x28) ww(b + 0x164, 0)
			for _, o in ipairs({ 0x38, 0x5C, 0x105, 0x140, 0x54, 0x158, 0x1AB, 0x1A7, 0x174 }) do wb(b + o, 0) end
			ROM[cel(b) + 0x17], ROM[cel(b) + 0x0A] = 0xFF, 0
		end
	end
	if T.script ~= nil then T.script(k) else pick(floor(clock.tick / LEN))(k) end
	clock.tick = clock.tick + 1
	wb(0xFF8081, (rb(0xFF8081) + 1) % 0x100)
	exec(0x0011AC) exec(0x001354)
	for _, b in ipairs({ P1, P2 }) do exec(0x02211A, b) exec(0x0221CC, b) exec(0x0275E0, b) end
	exec(0x8E6A)
	if T.late ~= nil then T.late(clock.tick - 1) end
end
-- Turbo 3: 4 Ticks in 3 frames. None while the tool holds the game (menu).
function T.frame_ticks()
	if globals ~= nil and globals.game_frozen == true then return end
	clock.part = clock.part + 4
	while clock.part >= 3 do
		clock.part = clock.part - 3
		tick()
	end
end

return T
