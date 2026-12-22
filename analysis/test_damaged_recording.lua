-- A DAMAGED .mis IS NOT PLAYED, AND LEAVES NOTHING BEHIND (scripts/macro.lua).
--
-- A file cut off inside <...> used to stop the script: parse() called char(),
-- which is defined nowhere. Now it says so and does not play.
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_damaged_recording.lua
--
--   [1] a good file plays, a cut one / text that is no recording / an empty
--       one do not, and none of them raises
--   [2] what a cut file left held does not go into the next good one
--   [3] nor does its incremental wait
--   [4] the Recording Wizard's own playback refuses it too
--   [5] every recording in scripts/macro still reads
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

-- The emulator, enough for macro.lua (as analysis/test_quick_recording.lua).
local frame_no = 0
emu = { framecount = function() return frame_no end, romname = function() return "vsavj" end,
        parentname = function() return "vsav" end, sourcename = function() return "cps2.cpp" end,
        message = function() end, registerstart = function() end }
savestate = { registersave = function() end, registerload = function() end }
input = { registerhotkey = function() end }
joypad = { get = function() return {} end, getup = function() return {} end,
           set = function() end }
memory = { readbyte = function() return 0 end, readword = function() return 0 end,
           writeword = function() end }
gui = { text = function() end }
fba = true

-- The macro folder, in memory: nothing here touches scripts/macro.
local FAKE = "DR_FAKE/"
local files = {}
local real_open, real_input = io.open, io.input
local function handle(name)
	return { read = function() return files[name] end, close = function() end }
end
io.open = function(name, mode)
	if type(name) == "string" and name:sub(1, #FAKE) == FAKE then
		return files[name] ~= nil and handle(name) or nil
	end
	return real_open(name, mode)
end
io.input = function(name)
	if type(name) == "string" and name:sub(1, #FAKE) == FAKE then return handle(name) end
	return real_input(name)
end

globals = {
	options = { looped_playback = false, use_character_specific_slots = false, random_playback = false },
	dummy = { p2_char = "Felicia", recording_slot = "slot_1.mis" },
	controlling_p1 = true,
	match_running = function() return true end,
}
dofile("macro-options.lua")
dofile("macro-modules.lua")
dofile("macro.lua")
path = FAKE
macroLuaModule.registerStart()
local said = {}
local real_print = print
local function api() globals.macroLua = macroLuaModule.registerBefore() return globals.macroLua end
api()

-- Starts text as the slot: did it raise, is it playing, what was printed.
local function play(text, name)
	name = name or "slot_1.mis"
	globals.dummy.recording_slot = name
	-- The slash is macro.lua's own, for the character folder that is off here.
	files[FAKE .. "/" .. name] = text
	said = {}
	print = function(...)
		local t = { ... }
		for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
		said[#said + 1] = table.concat(t, " ")
	end
	local ok, err = pcall(api().playcontrol)
	print = real_print
	return ok, api().playing == true, table.concat(said, "\n"), err
end
-- Plays what was started to its end; what goes to the game, frame by frame.
local function keys()
	local all = {}
	print = function() end
	for _ = 1, 40 do
		if api().playing ~= true then break end
		local t = {}
		for k in pairs(api().get_keytable() or {}) do t[#t + 1] = k end
		table.sort(t)
		all[#all + 1] = table.concat(t, "+")
		frame_no = frame_no + 1
	end
	print = real_print
	return table.concat(all, " / ")
end
local function stop() if api().playing then print = function() end api().playcontrol() print = real_print end end

local GOOD = "1.\n<R/1>.\n.\n1.\n"
local CUT  = "1.\n<R/1"

print("[1] 正常・途中で切れた・無関係な文字列・空")
do
	local ok, playing, out = play(GOOD)
	eq("正常: エラーなし", ok, true)
	eq("  再生する", playing, true)
	stop()
	local err
	ok, playing, out, err = play(CUT)
	eq("途中で切れた: エラーなし", ok, true)
	if err then print("     " .. tostring(err)) end
	eq("  再生しない", playing, false)
	eq("  理由を出す", out:find("brackets were left open", 1, true) ~= nil, true)
	eq("  どのファイルか出す", out:find("slot_1.mis' is damaged", 1, true) ~= nil, true)
	ok, playing = play("hello, this is no recording")
	eq("無関係な文字列: エラーなし", ok, true)
	stop()
	ok, playing = play("")
	eq("空: エラーなし", ok, true)
	eq("  再生しない", playing, false)
end

print("[2] 壊れた記録の押しっぱなしが、次の記録に残らない")
do
	play(GOOD)
	local want = keys()
	stop()
	eq("元の記録は入力を出す", want:find("P1", 1, true) ~= nil, true)
	-- "_2" holds MP until it is released; the file ends before that.
	play("_2.\n3<R/1")
	eq("壊れた方は再生しない", api().playing == true, false)
	play(GOOD)
	eq("次の記録の入力は同じ", keys(), want)
	stop()
end

print("[3] 壊れた記録の W 待ちが、次の記録に残らない")
do
	play("1.\nW5?\n<R/1")
	eq("壊れた方は再生しない", api().playing == true, false)
	local _, playing, out = play(GOOD)
	eq("次は自分の中身を再生する", playing and out:find("(4 frames)", 1, true) ~= nil, true)
	stop()
end

print("[4] Recording Wizard の再生も断る")
do
	files[FAKE .. "wizard_temp.mis"] = CUT
	print = function() end
	local ok, r = pcall(play_temporary_recording)
	print = real_print
	eq("エラーなし", ok, true)
	eq("  false を返す", r, false)
end

print("[5] scripts/macro の同梱の記録がすべて読める")
do
	-- Fixed names, as macro.lua builds them; no directory listing in Lua.
	local chars = { "", "Anakaris/", "Aulbath/", "Bishamon/", "Bulleta/", "Demitri/", "Felicia/",
		"Gallon/", "Jedah/", "Lei-Lei/", "Lilith/", "Morrigan/", "Q-Bee/", "Sasquatch/", "Victor/", "Zabel/" }
	local n, bad = 0, {}
	for _, c in ipairs(chars) do
		for i = 1, 5 do
			local f = real_open("macro/" .. c .. "slot_" .. i .. ".mis", "r")
			if f then
				local text = f:read("*a") f:close()
				n = n + 1
				local ok, _, out = play(text)
				if not ok or out:find("damaged", 1, true) then bad[#bad + 1] = c .. i end
				stop()
			end
		end
	end
	eq("読んだ本数が 75 以上", n >= 75, true)
	eq("壊れている扱いの記録", table.concat(bad, " "), "")
end

print("")
if fails == 0 then print("ALL OK") else print("NG " .. fails) os.exit(1) end
