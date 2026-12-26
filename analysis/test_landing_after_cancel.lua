-- A RUN CANCELLED IN THE AIR DOES NOT LEAK INTO THE NEXT ONE
-- (actionSequenceRunner.lua, air_seen).
--
-- An Auto (Landing) step goes out on the touchdown: on the ground, once the
-- dummy has been seen in the air. "Seen" is a latch, and M.cancel meant to
-- clear it - but it was declared further down the file, so what M.cancel
-- cleared was a global of the same name. A run dropped between take-off and
-- touchdown (Restore State, the emulator's Load State, a Coin recording) left
-- it set, and the next run's landing step was sent before the jump had even
-- left the ground: nothing came out on the landing.
--
--   [1] cancelled in the air, run again: nothing before the touchdown, then the
--       press on it
--   [2] the same when a new run is armed over the old one without a cancel
--   [3] and through the entry a Random Start Wait uses (arm_deferred)
--   [4] a run that is not interrupted is as it was
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_landing_after_cancel.lua
local ram = {}
memory = {
	readbyte  = function(a) return ram[a] or 0 end,
	readword  = function(a) return ram[a] or 0 end,
	readdword = function(a) return ram[a] or 0 end,
}
gui = { text = function() end, box = function() end }
emu = { framecount = function() return 1 end }
globals = { dummy = { guard_action = "sequence" }, options = {} }
training_settings = { action_sequences = {} }
function mark_training_settings_dirty() end
function dash_attack_ticks_for() return nil end
seq_dash_cancel_reverse = {}

local fh = assert(io.open("controller.lua"))
local csrc = fh:read("*a")
fh:close()
local cs = assert(csrc:find("function make_input_sequence", 1, true))
local ce = assert(csrc:find("\nend", csrc:find("return _sequence", cs, true), true))
assert(loadstring(csrc:sub(cs, ce + 4)))()
function queue_input_sequence(_d, _seq)
	_d.pending_input_sequence = { sequence = _seq, current_frame = 1 }
end

local R = dofile("actionSequenceRunner.lua")

local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

local P2 = 0xFF8800
-- LP, then MP on Auto (Landing). Bishamon, as in test_landing_deadline.lua.
ram[0xFF8B82] = 0x08
training_settings.action_sequences = { reversal = { ["8"] = { version = 1, steps = {
	{ action = "atk", lever = "none", button = "LP", wait = 0 },
	{ action = "atk", lever = "none", button = "MP", timing = "landing", wait = -1 },
} } } }

-- $38 / $06 / $07 while it stands, before the jump leaves the ground
-- (VSAV_MEMORY_NOTES: 0x025286 writes 02 00 06 02), and in the air.
local STATES = { stand = { 0, 0, 0 }, prejump = { 0, 0x06, 0x02 }, air = { 1, 0x06, 0x06 } }
local function put(name)
	local s = STATES[name]
	ram[P2 + 0x05], ram[P2 + 0x38], ram[P2 + 0x06], ram[P2 + 0x07] = 0, s[1], s[2], s[3]
end

-- The dummy for n Ticks: how many times the landing step's MP was handed over.
-- A segment is walked and let go on the Tick after, as guardCancel's walker does.
local defender = {}
local function run(name, n)
	put(name)
	local sent = 0
	for _ = 1, n do
		ram[0xFF8081] = ((ram[0xFF8081] or 0) + 1) % 256
		if R.pending_count() > 0 then R.service(defender) end
		local q = defender.pending_input_sequence
		if q ~= nil then
			local last = q.sequence[#q.sequence]
			for _, k in ipairs(last) do if k == "MP" then sent = sent + 1 end end
			defender.pending_input_sequence = nil
		end
	end
	return sent
end

local function arm() defender = {} R.arm("reversal") end
-- One whole pass: before take-off, in the air, on the ground again.
local function pass(label)
	eq(label .. ": 跳ぶ前", run("prejump", 4), 0)
	eq(label .. ": 空中", run("air", 12), 0)
	eq(label .. ": 着地", run("stand", 4), 1)
end

print("[1] 空中で止めた後の、次の回")
R.cancel() arm()
run("prejump", 4)
run("air", 6)
eq("着地待ちのまま止める", R.pending_count(), 1)
R.cancel()
arm()
pass("次の回")

print("[2] 止めずに、次の反撃が始まる")
arm()
run("prejump", 4)
run("air", 6)
arm()
pass("次の回")

print("[3] Random Start Wait の入口")
arm()
run("prejump", 4)
run("air", 6)
R.cancel()
defender = {}
eq("始まる", R.arm_deferred("reversal", { wait = 0 }), true)
run("stand", 3)
pass("次の回")

print("[4] 途中で止まらない回")
R.cancel()
arm() pass("1 回目")
arm() pass("2 回目")

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
