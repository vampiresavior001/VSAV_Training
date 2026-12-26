-- LEAVING THE RECORDING WIZARD'S SLOT LIST DOES NOT PRESS ANYTHING IN THE GAME
-- (recordingWizard.lua mask_until_release).
--
-- The list masks the pad while it is up. MP closes it, and the MP that did so is
-- still held on the frame after - when nothing masked it any more, so the
-- player's own character came out with a medium punch. Back to menu and Lua key
-- 1 already kept the pad masked until it was let go.
--
-- The real wizard, driven frame by frame the way the master does: mask_input on
-- the frame's input, then guiRegister.
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_wizard_cancel.lua
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

memory = { readbyte = function() return 0 end, readword = function() return 0 end, writeword = function() end }
gui = { text = function() end, box = function() end }
recording_store = { read = function() return nil end, write = function() return true end }
positionModule = nil
local menu_opened = 0
globals = {
	options = {}, hotkeys_armed = true, show_menu = false, dummy = { p2_char = "Demitri" },
	macroLua = { get_recording_status = function() return {} end },
	controllerModule = { enable_both_players = function() end, set_controlling_target = function() end },
	menuModule = { togglemenu = function() menu_opened = menu_opened + 1 globals.show_menu = true end },
}
local W = dofile("recordingWizard.lua")
globals.recordingWizard = W

local KEYS = { up = "P1 Up", down = "P1 Down", left = "P1 Left", right = "P1 Right", LP = "P1 Weak Punch",
	MP = "P1 Medium Punch", HP = "P1 Strong Punch", LK = "P1 Weak Kick", MK = "P1 Medium Kick", HK = "P1 Strong Kick" }
player_objects = { { input = { pressed = {}, down = {} } }, { input = { pressed = {}, down = {} } } }
-- One frame. Returns what of the pad reached the game.
local function frame(held)
	local inp = player_objects[1].input
	for k in pairs(KEYS) do
		local on = held ~= nil and held[k] == true
		inp.pressed[k] = on and not inp.down[k]
		inp.down[k] = on
	end
	globals._input = {}
	for k, name in pairs(KEYS) do globals._input[name] = held ~= nil and held[k] == true end
	W.mask_input(globals._input)
	local got = {}
	for k, name in pairs(KEYS) do if globals._input[name] then got[#got + 1] = k end end
	table.sort(got)
	W.guiRegister()
	return table.concat(got, "+")
end
local function open()
	globals.show_menu = false
	W.start()
	for _ = 1, 40 do frame() end
end
local function leaked(held, frames)
	local out = {}
	for _ = 1, frames do
		local g = frame(held)
		if g ~= "" then out[#out + 1] = g end
	end
	return table.concat(out, ",")
end

print("[1] MP でやめる")
open()
eq("一覧が出ている", W.is_active(), true)
eq("押している間、ゲームには何も入らない", leaked({ MP = true }, 12), "")
eq("  ウィザードは終わっている", W.is_active(), false)
frame()
eq("離した後の MP は入る", leaked({ MP = true }, 2), "MP,MP")
frame()

print("[2] ほかの抜け方 (これまでどおり)")
open()
for _ = 1, 5 do frame({ down = true }) frame() end
eq("Back to menu を LP で", leaked({ LP = true }, 12), "")
eq("  メニューが開く", menu_opened, 1)
frame()
open()
W.request_cancel()
eq("Lua key 1、何か押したまま", leaked({ HP = true }, 12), "")
eq("  メニューが開く", menu_opened, 2)

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
