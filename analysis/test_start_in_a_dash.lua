-- THE SCRIPT STARTED IN THE MIDDLE OF A DASH (playerStateService.lua).
--
-- The dash attack readout takes the Ticks from the dash's start to the attack.
-- Started (or restarted from the Lua console) while P1 was already dashing, it
-- had no start on record, and the attack out of that dash indexed nil: an error
-- in a hook stops the whole script.
--
--   [1] no start on record: nothing measured, no error
--   [2] the next dash is measured as before
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_start_in_a_dash.lua
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

-- rawStateService's streams, reduced to what is read here.
local dash, attack, tick = {}, {}, 0
local on_tick
local function stream(read) return { getValue = function() return read() end } end
globals = { truth = {
	p1_state = { dash = stream(function() return dash end), attack = stream(function() return attack end) },
	framer = stream(function() return tick end), cycler = stream(function() return 0 end),
	ticker = { subscribe = function(_, f) on_tick = f end },
	get_frame_from_tick = function(t) return t end,
} }
local M = dofile("playerStateService.lua")
M.registerStart()
local was_d, was_a = nil, nil
local function step(d, a)
	tick = tick + 1
	dash, attack = { current = d, previous = was_d }, { current = a, previous = was_a }
	was_d, was_a = d, a
	return pcall(on_tick, tick)
end
local lengths = M.p1_derived_events.dash_attack_lengths

print("[1] ダッシュの途中で起動した")
eq("最初の Tick", step(true, false), true)
eq("そのダッシュから攻撃しても止まらない", step(true, true), true)
eq("  測っていない", #lengths, 0)

print("[2] 次のダッシュ")
step(false, false)
step(true, false)                          -- the dash starts here
for _ = 1, 4 do step(true, false) end
eq("攻撃", step(true, true), true)
eq("  5 Tick", lengths[1] ~= nil and lengths[1].tick_diff or nil, 5)

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
