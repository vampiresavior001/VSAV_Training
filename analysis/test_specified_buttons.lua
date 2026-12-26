-- WHAT A ROW SAYS IS WHAT IS PRESSED: Dummy > Button, Input Motion and Push
-- Block Type, from the menu's list to the inputs that go in.
--
-- Three files hold a part of this and nothing kept them in step: menu.lua's
-- list, dummyState.lua's index -> word, controller.lua's word -> inputs. The
-- twelfth button row said HP+HK and pressed MP+MK, and Push Block - Descending
-- pressed HP twice in a row - one button held, so five presses for six.
--
--   [1] every row of Button: the word is the row's, and the last entry of the
--       input holds exactly the buttons in its name
--   [2] every row of Input Motion comes back as the same words
--   [3] Push Block Type: six presses in every row - a press is a button that
--       was not down on the Tick before, one entry a Tick - and Ascending and
--       Descending in the order their rows give
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_specified_buttons.lua
package.preload["./scripts/charMoves"] = function()
	return { get_player_movelists = function()
		return { P1 = { reversal_names = { "Stub" } }, P2 = { reversal_names = { "Stub" } } }
	end }
end
package.preload["./scripts/actionSequenceEditor"] = function() return dofile("actionSequenceEditor.lua") end
package.preload["./scripts/actionSequenceRunner"] = function() return dofile("actionSequenceRunner.lua") end
package.preload["./scripts/position"] = function() return dofile("position.lua") end

local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

memory = { readbyte = function() return 0 end, readword = function() return 0 end, readdword = function() return 0 end,
	writebyte = function() end, writeword = function() end, writedword = function() end,
	registerexec = function() end, getregister = function() return 0 end }
emu = { framecount = function() return 1 end }
gui = { text = function() end, box = function() end, rect = function() end }
training_settings = {}
globals = { getCharacter = function() return "Demitri" end, options = { min_pb_inputs = 1 },
	game_state = { match_begun = false }, char_moves = { P1 = { reversals = {} }, P2 = { reversals = {} } } }
Rx = { ReplaySubject = { create = function() return setmetatable({}, { __call = function() end }) end } }
dofile("menu.lua")
menuModule.guiRegister()
local D = dofile("dummyState.lua")

local function list_of(name)
	for _, t in ipairs(menu) do
		for _, r in ipairs(t.entries) do if r.name == name then return r.list, r.property_name end end
	end
	error("行が無い: " .. name)
end
local function word(property, i, field)
	globals.options[property] = i
	return D.registerBefore().get_dummy_state()[field]
end
local csrc = assert(io.open("controller.lua")):read("*a")
local cs = assert(csrc:find("function make_input_sequence", 1, true))
local ce = assert(csrc:find("\nend", csrc:find("return _sequence", cs, true), true))
assert(loadstring(csrc:sub(cs, ce + 4)))()

local function joined(t)
	local c = {} for i, v in ipairs(t) do c[i] = v end
	table.sort(c)
	return table.concat(c, "+")
end

print("[1] Button")
do
	local list, prop = list_of("Button")
	eq("行の数", #list, 12)
	for i, label in ipairs(list) do
		local w = word(prop, i, "counter_attack_button")
		eq(label .. " の読み", w, label == "None" and "none" or label)
		local want = {}
		if label ~= "None" then for b in label:gmatch("[^+]+") do want[#want + 1] = b end end
		local seq = make_input_sequence("none", w, "delay_before", 0)
		eq("  押すボタン", joined(seq[#seq]), joined(want))
	end
end

print("[2] Input Motion")
do
	local list, prop = list_of("Input Motion")
	for i, label in ipairs(list) do
		local w = word(prop, i, "counter_attack_stick")
		-- Character Specific has its own Guard Action; here it reads none.
		local want = label == "Character Specific" and "none" or label:lower()
		eq(label, tostring(w):lower():gsub("%-", " ") .. "", want)
	end
end

print("[3] Push Block Type")
do
	local list, prop = list_of("Push Block Type")
	for i, label in ipairs(list) do
		local w = word(prop, i, "pb_type")
		if label == "None" then
			eq("None", w, "none")
		else
			local seq = make_input_sequence("PB-" .. w, "", "", 0)
			local presses, order, down = 0, {}, {}
			for _, e in ipairs(seq) do
				local nowd = {}
				for _, b in ipairs(e) do
					if b ~= "" then
						nowd[b] = true
						if not down[b] then presses = presses + 1 order[#order + 1] = b end
					end
				end
				down = nowd
			end
			eq(label .. ": 押した回数", presses, 6)
			local named = label:match("%((%u%u,.*)%)")
			if named ~= nil then eq("  順番", table.concat(order, ","), named) end
			eq("  14 Tick の窓に入る", #seq <= 14, true)
		end
	end
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
