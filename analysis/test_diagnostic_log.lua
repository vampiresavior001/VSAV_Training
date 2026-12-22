-- THE LOGGER'S LINES APPEAR WITH THE LOGGER ON, AND ONLY THEN.
--
-- Two faults of the same kind (review, 2026-12-22). controller.lua never wrote
-- seq_queued, because the logger's module was not bound in that file; and
-- rawStateService.lua printed every input to the console for everybody.
-- Both are called here, not searched for in the source.
--
--   cd scripts && lua5.1 ../analysis/test_diagnostic_log.lua

local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok  " .. what) return end
	fails = fails + 1
	print(("  NG  %s: %s (期待 %s)"):format(what, tostring(got), tostring(want)))
end

local on, marks = false, {}
package.loaded["./scripts/debugKnockdown"] = {
	enabled = function() return on end,
	mark_write = function(name, val) marks[#marks + 1] = name .. "=" .. tostring(val) end,
}
package.path = "./?.lua;" .. package.path

memory = setmetatable({}, { __index = function() return function() return 0 end end })
emu = setmetatable({}, { __index = function() return function() return 0 end end })
input, joypad, gui, savestate = emu, emu, emu, emu
copytable = function(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
globals = { options = { counter_attack_stick = 11 }, current_frame = 1 }

print("--- controller.lua: seq_queued")
dofile("controller.lua")
local dummy = { flip_input = false }
queue_input_sequence(dummy, { { "down" }, { "forward" }, { "LP" } })
eq("予約した入力を 1 件記録する", table.concat(marks, " "), "seq_queued=3")
eq("予約そのものも入る", dummy.pending_input_sequence ~= nil, true)

print("--- rawStateService.lua: コンソール出力")
Rx = require "rx-lua/rx"
globals.history_service_p1 = Rx.Subject.create()
globals.dummy_state_service = Rx.ReplaySubject.create(2)
local skip = Rx.Subject.create()
globals.frameskipService = { get_current_frame_frameskip_data = function() return skip end }
local dash = false
globals.dummy_state_service_updater = function(c, f, t)
	globals.dummy_state_service({ cycle = c, frame = f, tick = t, p1_is_dashing = dash })
end
local raw = dofile("rawStateService.lua")
raw.registerStart()

local real_print, lines = print, 0
local function run(logger)
	on, lines = logger, 0
	print = function() lines = lines + 1 end
	for i = 0, 3 do
		dash = not dash
		skip({ calculated_frameskip_index = i })
		globals.history_service_p1({ direction = 6, buttons = { true } })
	end
	print = real_print
	return lines
end
eq("Logger がオフなら何も出さない", run(false), 0)
eq("オフでも Tick の時計は進む", raw.ticker:getValue(), 4)
eq("オフでもダッシュの状態は届く", raw.p1_state["dash"]:getValue().tick, 4)
eq("Logger がオンなら出す", run(true) > 0, true)
eq("時計は続きから進む", raw.ticker:getValue(), 8)

print(fails == 0 and "--- all ok" or ("--- " .. fails .. " NG"))
os.exit(fails == 0 and 0 or 1)
