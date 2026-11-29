-- ALL GUARD'S HEIGHT AGAINST BISHAMON'S ENMA SEKI (scripts/autoguard.lua
-- guard_height; user, 2026-11-29: the dummy stood under it and was hit).
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_guard_height_objects.lua
--
--   [1] Bishamon in Enma Seki ($382 08, $06 12, $106 0E): "low" from the
--       move's start, before its stone exists - and with an overhead box on
--       Bishamon's own cel, still "low"
--   [2] not Enma Seki: another character, another $06, another $106 - nil
--       when nothing else is there
--   [3] objects are as before: an attacking object with a low box gives
--       "low"; one not attacking yet ($01 = 0 or $A2 set) gives nothing
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

local ram = {}
local function rb(a) return ram[a] or 0 end
memory = {
	readbyte = rb,
	readword = function(a) return rb(a) * 256 + rb(a + 1) end,
	readdword = function(a) return ((rb(a) * 256 + rb(a + 1)) * 256 + rb(a + 2)) * 256 + rb(a + 3) end,
	writebyte = function(a, v) ram[a] = v end,
}
local function wd(a, v)
	ram[a] = math.floor(v / 16777216) % 256; ram[a + 1] = math.floor(v / 65536) % 256
	ram[a + 2] = math.floor(v / 256) % 256; ram[a + 3] = v % 256
end
emu = { framecount = function() return 1 end }
globals = { options = { guard = 4 }, controlling_p1 = true }
package.loaded["./scripts/debugKnockdown"] = {}
dofile("autoguard.lua")
local A = autoguardModule
local ME, FOE = 0xFF8800, 0xFF8400
local OBJ = 0xFF9400 + 1 * 0x100      -- slot 1, where the stone was
local CEL, TBL = 0x100000, 0x200000

local function reset()
	ram = {}
	ram[ME + 0x70] = 1                -- the dummy's side; objects' $70 stay 0
end
local function enma(char, s06, s106)
	ram[FOE + 0x382], ram[FOE + 0x06], ram[FOE + 0x106] = char, s06, s106
end
local function object(base, opts)
	ram[base] = 1
	ram[base + 0x01] = opts.active and 1 or 0
	ram[base + 0xA2] = opts.a2 or 0
	wd(base + 0x1C, CEL)
	ram[CEL + 0x0A] = 0x0A
	ram[CEL + 0x01] = 0x40            -- last cel
	wd(base + 0x8C, TBL)
	ram[TBL + 0x0A * 32 + 0x17] = 0x02
end

print("[1] Enma Seki")
reset(); enma(0x08, 0x12, 0x0E)
eq("from the start, no stone yet", A._guard_height(ME, FOE), "low")
-- an overhead box on Bishamon's own cel, attacking
ram[FOE + 0x105] = 1
wd(FOE + 0x1C, 0x300000); ram[0x300000 + 0x0A] = 0x03; ram[0x300000 + 0x01] = 0x40
wd(FOE + 0x8C, 0x400000); ram[0x400000 + 0x03 * 32 + 0x17] = 0x2C
eq("an overhead box on his cel", A._guard_height(ME, FOE), "low")

print("[2] not Enma Seki")
reset(); enma(0x02, 0x12, 0x0E)
eq("another character", A._guard_height(ME, FOE), nil)
reset(); enma(0x08, 0x0E, 0x0E)
eq("another $06", A._guard_height(ME, FOE), nil)
reset(); enma(0x08, 0x12, 0x0C)
eq("another $106", A._guard_height(ME, FOE), nil)

print("[3] objects as before")
reset(); object(OBJ, { active = true })
eq("attacking object, low box", A._guard_height(ME, FOE), "low")
reset(); object(OBJ, { active = false })
eq("$01 = 0", A._guard_height(ME, FOE), nil)
reset(); object(OBJ, { active = true, a2 = 1 })
eq("$A2 set", A._guard_height(ME, FOE), nil)

if fails > 0 then print(fails .. " 件 NG"); os.exit(1) end
print("全部 ok")
