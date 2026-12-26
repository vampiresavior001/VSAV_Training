-- A STATE FROM THE MIDDLE OF A STUN GETS ITS REVERSAL ON EVERY RESTORE
-- (guardCancel.lua GA.on_save / GA.after_load, called by the master's two
-- savestate callbacks).
--
-- What the reversal knows about the stun the dummy is in is kept on the Lua
-- side, and a load does not take it back. A restore made while a reversal was
-- armed found "this stun has had its attempt" still set, and none came out in
-- the pass after it; and the length of a wake-up, picked by $07 on the first
-- Tick of $1a7, was picked from the middle of it instead.
--
--   [1] every latch the frame path lets go when the dummy stands free is let go
--       by a load too - read from the source, so a new one cannot be forgotten
--   [2] the real functions: a wake-up's length is the same after a restore from
--       the middle of it; a state with nothing kept is read from where it is
--   [3] what was on its way is dropped
--   [4] the master calls both, the load after the pending input is gone
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_restore_in_stun.lua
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
local src = slurp("guardCancel.lua")
local function lift(head, tail)
	local a = assert(src:find(head, 1, true), head .. " が見つからない")
	local b = assert(src:find(tail or "\nend\n", a, true))
	return src:sub(a, b + #(tail or "\nend\n") - 1)
end
-- Names on the left of an assignment, comments left out.
local function assigned(code)
	local out = {}
	for line in code:gmatch("[^\n]+") do
		line = line:gsub("%-%-.*$", "")
		for stmt in (line .. ";"):gmatch("([^;]*);") do
			local left = stmt:match("^%s*([%w_%.,%s]-)%s*=[^=]")
			if left ~= nil and not left:match("^local%s") then
				for name in left:gmatch("[%w_%.]+") do out[name] = true end
			end
		end
	end
	return out
end

print("[1] 立ったときに外す印は、読み込みでも外す")
do
	local sv = lift("local function service_held_reversal()", "\n\t_seq.held = (_seq.held or 0) + 1")
	local load = assigned(lift("function GA.after_load(slot)"))
	local want = {}
	for _, head in ipairs({ "\n\tif _kd == 0 then\n", "\n\tif not _hurt_or_block then\n", "\n\tif not _in_stun then\n",
		"\n\tif _kd == 0 and not _in_stun and memory.readbyte(0xFF8974) == 0 then\n" }) do
		local a, b = sv:find(head, 1, true)
		eq("区画がある: " .. head:gsub("%s+", " "), a ~= nil, true)
		if a ~= nil then
			local e = assert(sv:find("\n\tend\n", b, true))
			for name in pairs(assigned(sv:sub(b, e))) do want[name] = true end
		end
	end
	local n, missing = 0, {}
	for name in pairs(want) do n = n + 1 if not load[name] then missing[#missing + 1] = name end end
	table.sort(missing)
	eq("外す印の数 (拾えている)", n >= 18, true)
	eq("読み込みで外していないもの", table.concat(missing, " "), "")
	eq("BLK.episode と prev_in_stun も", load["BLK.episode"] == true and load["prev_in_stun"] == true, true)
end

local ram = {}
memory = { readbyte = function(a) return ram[a] or 0 end }
globals = {}
hs_elec, hs_elec_b2_lg = false, nil
local LATCHES = { "kd_armed", "kd_armed_by_land", "arm_edge", "hs_arm_edge", "prebuffer_used", "csp_pending",
	"prev_in_stun", "hs_armed", "hs_ready", "hs_0c_armed", "hs_throw_armed", "hs_countdown", "hs_arm_lg",
	"hs_last_deliver_f", "hs_ready_wait", "pit_of_blame_armed", "pit_of_blame_fired", "pit_of_blame_air_seen",
	"pit_of_blame_frames", "hs_flush_q", "fast_press_q", "fast_press_lg", "gc_delayed", "pending_retry",
	"pending_palette", "pending_wakeup_flag_zero", "seq_held_btn", "seq_held_btn_until" }
local code = "local GA, BLK = {}, { edge = true, episode = true, prev158 = 9 }\n"
	.. "local " .. table.concat(LATCHES, ", ") .. "\n"
	.. lift("local KD_END_1A7 = {", "\n}\n") .. lift("local KD_END_0A = {", "\n}\n")
	.. "local kd_start_07, kd_start_0a, kd_motion_done = nil, nil, false\n"
	.. lift("local function kd_end_1a7()") .. lift("local function kd_set_motion_done(_v)")
	.. lift("local function kd_capture_start_07()")
	.. lift("GA.noted = {}", "\n") .. lift("function GA.on_save(slot)") .. lift("function GA.after_load(slot)")
	.. "local function set(v) " do
	for _, n in ipairs(LATCHES) do code = code .. n .. " = v " end
	code = code .. "end\nlocal function get() return {" for _, n in ipairs(LATCHES) do code = code .. n .. " = " .. n .. ", " end
	code = code .. "BLK = BLK, done = kd_motion_done } end\nreturn GA, kd_capture_start_07, kd_end_1a7, set, get, kd_set_motion_done"
end
local GA, capture, length, set, get, done = assert(loadstring(code))()

local P2 = 0xFF8800
-- One Tick of a wake-up: $1a7, and $07 as it reads there.
local function wake(kd, s07, s0a)
	ram[P2 + 0x05], ram[P2 + 0x06], ram[P2 + 0x07], ram[P2 + 0x0A] = kd > 0 and 2 or 0, kd > 0 and 6 or 0, s07 or 0, s0a or 0
	ram[P2 + 0x1A7] = kd
	capture()
end

print("[2] 起き上がりの長さ")
for _, c in ipairs({ { 0x05, "モリガン", 4, 0, 47 }, { 0x05, "モリガン", 2, 0, 27 }, { 0x0C, "Q-Bee", 2, 0xFF, 40 } }) do
	ram[P2 + 0x382] = c[1]
	wake(0)
	wake(1, c[3], c[4])
	eq(c[2] .. " ($07 = " .. c[3] .. "): 1 回目", length(), c[5])
	for k = 2, 10 do wake(k, k < 5 and c[3] or 2, 0) end
	GA.on_save("1")
	for k = 11, c[5] do wake(k, 2, 0) end
	wake(0)
	eq("  立った後は無い", length(), nil)
	GA.after_load("1")
	wake(11, 2, 0)
	eq("  途中の状態を復元しても同じ", length(), c[5])
end
ram[P2 + 0x382] = 0x05
wake(0)
GA.after_load("別の日の状態")
wake(11, 2, 0)
eq("控えの無い状態: その場の $07 から", length(), 27)

print("[3] 読み込んだ後の印")
set(true)
done(true)
GA.after_load("1")
local g = get()
local left = {}
for _, n in ipairs(LATCHES) do
	local v = g[n]
	if not (v == false or v == nil or v == 0 or v == -1 or (type(v) == "table" and next(v) == nil)) then left[#left + 1] = n end
end
eq("残っている印", table.concat(left, " "), "")
eq("この硬直の反撃は済んだ、も外れる", g.done, false)
eq("ガードの区切り", tostring(g.BLK.episode) .. "/" .. tostring(g.BLK.edge) .. "/" .. tostring(g.BLK.prev158), "false/false/0")

print("[4] master")
do
	local ms = slurp("vsav_training_master_script.lua")
	local s = assert(ms:find("savestate.registersave(function(slot)", 1, true))
	local l = assert(ms:find("savestate.registerload(function(slot)", 1, true))
	local e = assert(ms:find("\n\tend)", l, true))
	eq("保存のとき", ms:sub(s, l):find("guardCancelModule.registerSave(slot)", 1, true) ~= nil, true)
	eq("読み込みのとき", ms:sub(l, e):find("guardCancelModule.registerLoad(slot)", 1, true) ~= nil, true)
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
