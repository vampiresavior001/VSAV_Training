-- WHAT IS STAMPED WITH emu.framecount() AFTER A STATE LOAD.
--
-- Loading a state sets the count back to the one it was saved with (FBNeo
-- burner/state.cpp: nCurrentFrame is part of the state). A number kept from
-- before the load is then ahead of now, and "now - then < N" is true until the
-- count has caught up again - as long as the play the load went back over.
-- The menu's boxes and the position shortcut have tests of their own
-- (test_menu_press_once.lua, test_position_hotkey.lua).
--
--   [1] Show Jump In Trainer (the real playerObject.lua): the hit of a jump-in
--       is measured to its landing once; a landing that touched nothing is not
--       measured against the hit before it, nor against one from before a load
--   [2] the master's load handler drops what is stamped
--   [3] Looped Playback's 30 frames after a menu the game ran under (the real
--       lines of macro.lua): over when the count has gone back
--   [4] a playback goes on after the emulator's own Load State instead of
--       standing still with its last keys held (macro.lua)
--   [5] the first frames after a load: two frames back is not there yet
--       (guardCancel.lua)
--   [6] the six log writers write at once after a load
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_state_load_counts.lua
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end
local function slurp(p)
	local fh = assert(io.open(p), p .. " が読めない")
	local s = fh:read("*a"):gsub("\r\n", "\n")
	fh:close()
	return s
end

local now = 0
emu = { framecount = function() return now end }
joypad = { get = function() return {} end }
memory = { readbyte = function() return 0 end }
util = { tablelength = function(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end }
local COUNTERS = { "short_hop_counter", "jump_in_frames", "total_pb_attempt_counter", "successful_pb_counter",
	"dash_length_frames", "time_between_dashes", "airdash_heights", "time_between_dash_start_attack_start",
	"time_between_attack_end_dash_start" }
globals = { options = {} }
for _, k in ipairs(COUNTERS) do globals[k] = {} end
last_dummy_dict = {}
local P = dofile("playerObject.lua")
player_objects = { P.make_player_object(1, 0xFF8400, "P1"), P.make_player_object(2, 0xFF8800, "P2") }

-- One frame: P1 in the air or not, P2 touched (hit or block) or not.
local function frame(air, touched)
	now = now + 1
	globals.current_frame = now
	last_dummy_dict[now] = { p1_in_air = air, p2_is_blocking_or_hit = touched, p2_pushback_timer = 0,
		p1_facing = "right", p2_facing = "left" }
	P.read_player_vars(player_objects[1], player_objects[2])
end
local function run(n, air, touched) for _ = 1, n do frame(air, touched) end end
local function shown() return table.concat(globals.jump_in_frames, ",") end

print("[1] Show Jump In Trainer")
run(5, false, false)
run(20, true, false)
run(6, true, true)
run(1, false, true)
eq("飛び込みが触れてから着地まで", shown(), "6")
run(15, false, false)
run(4, true, false)       -- a hop that touches nothing, quickly after
run(5, false, false)
eq("続けて何にも触れずに着地: 記録しない", shown(), "6")
run(20, true, false)
run(9, true, true)
run(3, false, false)
eq("次の飛び込みは測る", shown(), "6,9")
-- A hit in the air, then a state from long before it.
run(10, true, false)
run(3, true, true)
globals.jump_in_attack_start = nil   -- the load handler ([2])
now = now - 40
last_dummy_dict = {}
run(5, true, false)
run(3, false, false)
eq("読み込んだ後の着地: 前の試合の接触から測らない", shown(), "6,9")

print("[2] 状態の読み込みで消すもの (master)")
do
	local ms = slurp("vsav_training_master_script.lua")
	local s = ms:find("savestate.registerload(function(slot)", 1, true)
	local e = s and ms:find("\n\tend)", s, true)
	local block = (s and e) and ms:sub(s, e) or ""
	for _, f in ipairs({ "jump_in_attack_start", "jump_in_attack_end", "p2_fastest", "ag_back",
		"last_dash_started", "last_dash_ended", "last_attack_started", "last_attack_ended" }) do
		eq("globals." .. f, block:find("globals." .. f .. " = nil", 1, true) ~= nil, true)
	end
end

print("[3] Looped Playback、メニューを閉じた後の 30 フレーム (macro.lua)")
do
	local src = slurp("macro.lua")
	local s = assert(src:find("local function loop_menu_hold_active()", 1, true))
	local e = assert(src:find("\nend\n", s, true))
	local hold = assert(loadstring([[
		local loop_pending, loopmode, LOOP_MENU_CLOSE_HOLD = true, false, 30
		local loop_menu_hold_until = 10030
	]] .. src:sub(s, e + 4) .. "\nreturn loop_menu_hold_active"))()
	now = 10000
	eq("閉じた直後: 待つ", hold(), true)
	now = 10029
	eq("29 フレーム後: 待つ", hold(), true)
	now = 10030
	eq("30 フレーム後: 終わり", hold(), false)
	now = 3000
	eq("状態を読み込んで 7000 フレーム戻った: 待たない", hold(), false)
end

print("[4] 再生中にエミュレータの Load State を使った (macro.lua registerLoad)")
do
	-- The slot comes as a string whatever it is, and the count is back already.
	local src = slurp("macro.lua")
	local s = assert(src:find('["registerLoad"] = function(slot)', 1, true))
	local e = assert(src:find("\n\t\tif mame then", s, true))
	local load = assert(loadstring("local playing, frame, framediff = ...\nlocal t = {" .. src:sub(s, e)
		.. "\tend }\nt.registerLoad('1')\nreturn framediff"))
	-- The place is count - framediff: frame 50 of the take, started at 9000.
	now = 9050
	local due = function(framediff, frame) return now - frame >= framediff end
	eq("読み込む前は進む", due(9000, 49), true)
	now = 3000
	eq("(比較) 数え直さないと止まる", due(9000, 50), false)
	local d = load(true, 50, 9000)
	now = 3001
	eq("次のフレームで続きから進む", due(d, 50), true)
	eq("  続きの次の番号まで、余分には進まない", due(d, 51), false)
	eq("再生していなければ何も変えない", load(false, 50, 9000), 9000)
end

print("[5] 読み込んだ直後の 2 フレーム目 (guardCancel.lua)")
do
	local src = slurp("guardCancel.lua")
	local s = assert(src:find("local bulletproof_reversal = ", 1, true))
	local e = assert(src:find("local should_reversal = bulletproof_reversal", s, true))
	local f = assert(loadstring("local current, prev, state_minus_2 = ...\n" .. src:sub(s, e - 1)
		.. "\nreturn bulletproof_reversal"))
	local function st(rev, status) return { p2_reversal = rev, p2_status_1 = status } end
	local ok, got = pcall(f, st(4, "Normal"), st(0, "Normal"), nil)
	eq("2 フレーム前が無くても止まらない", ok, true)
	eq("  反撃の始まりとは取らない", got, false)
	eq("直前がやられ・ガード中なら、無くても始まり", f(st(4, "Normal"), st(0, "Hurt or Block"), nil), true)
	eq("2 フレーム前がやられ・ガード中 (これまでどおり)",
	   f(st(4, "Normal"), st(0, "Normal"), st(0, "Hurt or Block")), true)
	eq("どちらも違う", f(st(4, "Normal"), st(0, "Normal"), st(0, "Normal")), false)
end

print("[6] ログは読み込んだ直後にも書く")
for _, m in ipairs({ "chainLog", "commandLog", "grabMashing", "idleSound", "invulnLog", "shadowGuide" }) do
	local src = slurp(m .. ".lua")
	eq(m .. ".lua", src:find("now >= last_write and now - last_write < ", 1, true) ~= nil, true)
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
