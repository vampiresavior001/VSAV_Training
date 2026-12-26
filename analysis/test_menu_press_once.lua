-- A ROW THAT DOES SOMETHING ANSWERS A PRESS, NOT A HOLD (menu.lua
-- right_is_repeat, just_opened, right_held_since).
--
-- Right auto-repeats in this menu: 23 frames, then every 4. Play Recording
-- toggles, so a held Right switched the playback on and off for as long as it
-- was held. The rows had a guard against it, kept in the row itself - and every
-- row is made again each drawn frame, so it never once held.
--
-- The real menu is built and driven here with a pad, frame by frame, the way
-- the master calls it: playerObject's edge and hold times, then guiRegister.
--
--   [1] Play Recording, Play Quick Recording, Restore State and Return to
--       Character Select: Right held for 60 frames is one go, pressed again is
--       another, LP still works
--   [2] Save State: the Right that opens the box does not answer its Yes
--   [3] Loop Interval: the Right that opens the box does not run Before up;
--       pressed again inside it, it counts and repeats
--   [4] a state load takes emu.framecount() back (FBNeo burner/state.cpp):
--       the boxes can still be opened
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_menu_press_once.lua
package.preload["./scripts/charMoves"] = function()
	return { get_player_movelists = function()
		return { P1 = { reversal_names = { "Stub" } }, P2 = { reversal_names = { "Stub" } } }
	end }
end
package.preload["./scripts/actionSequenceEditor"] = function()
	return dofile("actionSequenceEditor.lua")
end
package.preload["./scripts/actionSequenceRunner"] = function()
	return dofile("actionSequenceRunner.lua")
end
package.preload["./scripts/position"] = function()
	return dofile("position.lua")
end

local now = 1000
emu = { framecount = function() return now end, message = function() end }
memory = { readbyte = function() return 0 end }
gui = { text = function() end, box = function() end, rect = function() end }
training_settings = {}
local calls = {}
local function count(name) return function() calls[name] = (calls[name] or 0) + 1 end end
globals = {
	getCharacter = function() return "Demitri" end,
	macroLua = {
		user_play = count("user_play"),
		play_quick = function() count("play_quick")() return true end,
		quick_playing = function() return false end,
		get_recording_status = function() return {} end,
	},
	trainingState = { save = count("save"), request_restore = count("restore") },
	return_to_css = count("css"),
}
dofile("menu.lua")
function mark_training_settings_dirty() end

local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

-- The pad, as playerObject.lua keeps it: pressed on the frame it goes down,
-- state_time counting the frames it has been held since.
local KEYS = { "up", "down", "left", "right", "LP", "MP", "HP", "LK", "MK", "HK", "start" }
local function pad()
	local o = { input = { pressed = {}, released = {}, down = {}, state_time = {} } }
	for _, k in ipairs(KEYS) do
		o.input.pressed[k], o.input.released[k], o.input.down[k], o.input.state_time[k] = false, false, false, 0
	end
	return o
end
player_objects = { pad(), pad() }
P1, P2 = player_objects[1], player_objects[2]
local function frame(held)
	now = now + 1
	for _, k in ipairs(KEYS) do
		local on = held ~= nil and held[k] == true
		local i = P1.input
		i.pressed[k] = on and not i.down[k]
		i.released[k] = i.down[k] and not on
		if i.down[k] == on then i.state_time[k] = i.state_time[k] + 1 else i.state_time[k] = 0 end
		i.down[k] = on
	end
	menuModule.guiRegister()
end
local function run(n, held) for _ = 1, n do frame(held) end end

-- Put the cursor on a row, by its name.
local function row(tab, name)
	current_popup = nil
	globals.show_menu = true
	frame()
	for ti, t in ipairs(menu) do
		if t.name == tab then
			main_menu_selected_index = ti
			for ri, r in ipairs(t.entries) do
				if r.name == name then sub_menu_selected_index = ri return true end
			end
		end
	end
	error("行が無い: " .. tab .. " / " .. name)
end
-- Down once from the tab line puts the menu on its rows; row() then picks one.
globals.show_menu = true
frame()
frame({ down = true })
frame()

print("[1] 押しっぱなしで 1 回、押し直して 2 回")
for _, c in ipairs({
	{ "Recording", "Play Recording", "user_play" },
	{ "Recording", "Play Quick Recording", "play_quick" },
	{ "Recording", "Restore State", "restore" },
	{ "Game", "Return to Character Select", "css" },
}) do
	row(c[1], c[2])
	calls[c[3]] = 0
	run(60, { right = true })
	eq(c[2] .. ": 右を 60 フレーム押し続ける", calls[c[3]], 1)
	run(3)
	run(2, { right = true })
	eq("  離して押し直す", calls[c[3]], 2)
	run(3)
	run(40, { LP = true })
	eq("  LP でも動く (押し続けても 1 回)", calls[c[3]], 3)
	run(3)
end

print("[2] Save State の確認")
row("Recording", "Save State")
calls.save = 0
run(60, { right = true })
eq("開いた右を押し続けても Yes を選ばない", calls.save, 0)
eq("  確認は開いたまま", current_popup ~= nil, true)
run(3)
run(1, { right = true })
eq("  押し直すと保存する", calls.save, 1)
eq("  確認は閉じる", current_popup, nil)
run(20)

print("[3] Loop Interval")
row("Recording", "Loop Interval (Frames)")
training_settings.loop_interval_before_frames = 0
run(60, { right = true })
eq("開いた右を押し続けても Before は増えない", training_settings.loop_interval_before_frames, 0)
eq("  箱は開いている", current_popup ~= nil, true)
run(3)
run(1, { right = true })
eq("  押し直すと 1 増える", training_settings.loop_interval_before_frames, 1)
run(40, { right = true })
eq("  その押しを続ければ増え続ける", training_settings.loop_interval_before_frames > 3, true)
run(3)
current_popup = nil
run(1)

print("[4] 状態の読み込みでフレーム数が戻った後")
row("Recording", "Save State")
run(1, { right = true })
eq("確認が開く", current_popup ~= nil, true)
run(20)
run(1, { left = true })
eq("  左で閉じる", current_popup, nil)
-- The state being gone back to was saved long before that box was opened.
now = now - 5000
globals.show_menu = false
run(2)
row("Recording", "Save State")
run(1, { right = true })
eq("復元した後も開く", current_popup ~= nil, true)
run(20)
calls.save = 0
run(1, { LP = true })
eq("  LP で保存できる", calls.save, 1)

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
