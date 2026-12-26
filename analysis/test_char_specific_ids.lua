-- CHARACTER SPECIFIC WRITES A MOVE ID STRAIGHT INTO THE GAME, SO THE ID MUST
-- BE ONE THE GAME HAS, AND THE NAME MUST BE THAT MOVE'S.
--
-- Q-Bee's "R.M." wrote 0x12 until 2026-12-25. Her table of specials ends at
-- 0x10, so the game jumped into the middle of +B and never came out: she sank
-- to Y 18 and stayed there until something hit her. Her "Taunt" wrote R.M.
--
-- LAST and TAUNT below are read off the ROM, not off charMoves.lua:
--   LAST   the last id in the jump table behind $bd2fa + char * 4
--   TAUNT  the id written after the START test (0x02A606); Felicia has two,
--          by the distance to the opponent
--
-- Run from scripts/ - the dofile below is relative.
--   cd scripts && lua5.1 ../analysis/test_char_specific_ids.lua

local ram = {}
memory = {
	readbyte = function(a) return ram[a] or 0 end,
	readword = function(a) return ram[a] or 0 end,
}
globals = { options = {} }
local M = dofile("charMoves.lua")

local fails = 0
local function want(what, got, w)
	if got ~= w then
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(w) .. "]")
	else
		print("  ok " .. what)
	end
end

local CHARS = {
	{ 0x00, "Bulleta",   0x18, { 0x18 } },       { 0x01, "Demitri",   0x14, { 0x12 } },
	{ 0x02, "Gallon",    0x18, { 0x18 } },       { 0x03, "Victor",    0x18, { 0x16 } },
	{ 0x04, "Zabel",     0x12, { 0x12 } },       { 0x05, "Morrigan",  0x12, { 0x12 } },
	{ 0x06, "Anakaris",  0x1E, { 0x1A } },       { 0x07, "Felicia",   0x18, { 0x00, 0x16 } },
	{ 0x08, "Bishamon",  0x1A, { 0x1A } },       { 0x09, "Aulbath",   0x18, { 0x18 } },
	{ 0x0A, "Sasquatch", 0x16, { 0x16 } },       { 0x0C, "Q-Bee",     0x10, { 0x0E } },
	{ 0x0D, "Lei-Lei",   0x10, { 0x10 } },       { 0x0E, "Lilith",    0x18, { 0x14 } },
	{ 0x0F, "Jedah",     0x12, { 0x12 } },
}

-- The lookup the tool pokes by, lifted out of dummyState.lua rather than copied.
local src = io.open("dummyState.lua"):read("*a")
local s = src:find("local function get_p2_char_specific_reversal()", 1, true)
local e = s and src:find("\nend\n", s, true)
assert(s and e, "get_p2_char_specific_reversal が dummyState.lua に見つからない")
local lookup = assert(loadstring(src:sub(s, e + 4) .. "\nreturn get_p2_char_specific_reversal"))()

-- What each row of the P2 Reversal List writes, in the order of the list.
local function rows_of(cid)
	ram[0xFF8400 + 0x382], ram[0xFF8800 + 0x382] = cid, cid
	local moves = M.registerBefore()
	globals.char_moves, globals.p2_current_move_list = moves, moves.P2.reversal_names
	local out = {}
	for i, n in ipairs(moves.P2.reversal_names) do
		globals.options.p2_reversal_list = i
		local m = lookup()
		out[i] = { name = n, id = m and m.value or -1 }
	end
	return out
end

print("-- どのキャラの行も、書き込む番号が ROM の技の表に収まる")
for _, c in ipairs(CHARS) do
	local outside, twice, seen, same, shown = {}, {}, {}, {}, {}
	for i, r in ipairs(rows_of(c[1])) do
		if r.id < 0 or r.id > c[3] or r.id % 2 ~= 0 then
			outside[#outside + 1] = string.format("%s=%02X", r.name, r.id)
		end
		if seen[r.id] then twice[#twice + 1] = seen[r.id] .. "+" .. r.name end
		seen[r.id] = r.name
		-- 選んだ位置の行がそのまま引けること。以前は表示名で引いていて、同じ
		-- 名前が 2 行あると、前の行を選んでも後ろの技が出た。
		if globals.char_moves.P2.reversals[i].value ~= r.id then same[#same + 1] = r.name end
		-- 画面で見分けが付かない行を作らない。
		if shown[r.name] then same[#same + 1] = "2 行とも " .. r.name end
		shown[r.name] = true
	end
	want(string.format("%-9s 番号は 0x%02X まで", c[2], c[3]), table.concat(outside, " "), "")
	want(string.format("%-9s 行ごとに別の番号", c[2]), table.concat(twice, " "), "")
	want(string.format("%-9s 選んだ行の技が出て、表示名が重ならない", c[2]), table.concat(same, " "), "")
end
-- キャラを替えて一覧が短くなると、保存された位置に行が無いことがある。
rows_of(0x0C)
globals.options.p2_reversal_list = 40
want("一覧に無い位置では何も引かない", lookup(), nil)

print("-- 挑発の番号は、ゲームが START で書く番号と同じ")
for _, c in ipairs(CHARS) do
	local got, wanted = {}, {}
	for _, r in ipairs(rows_of(c[1])) do
		if r.name:find("Taunt", 1, true) then got[#got + 1] = string.format("%02X", r.id) end
	end
	for _, v in ipairs(c[4]) do wanted[#wanted + 1] = string.format("%02X", v) end
	table.sort(got)
	want(c[2], table.concat(got, " "), table.concat(wanted, " "))
end

print("-- ES 版の有無は、ゲームのコマンド処理と同じ")
-- The ids whose command ends in 0x02984C, the one place that starts a special in
-- $06 = 0x10 (strength 6). Read off the ROM. Pit of Blame (Anakaris 16) is in it
-- but is never written by the tool.
local ES_IDS = {
	[0x00] = "00 02 04 06 0A 0C 10",
	[0x01] = "00 02 04 06 0A 0C",
	[0x02] = "00 02 08 0A 0C 12 14",
	[0x03] = "00 02 04 06 08 12 14",
	[0x04] = "00 02 06 0E 10",
	[0x05] = "02 04 06 0E 10",
	[0x06] = "00 04 06 08 0A 12 16 18",
	[0x07] = "04 06 08 0A 12 14 18",
	[0x08] = "00 02 04 06 08 0A 10",
	[0x09] = "00 02 0E 10 12 14",
	[0x0A] = "00 04 06 08 0C 10 14",
	[0x0C] = "00 04 06 08 10",
	[0x0D] = "00 02 04 06",
	[0x0E] = "00 02 04 06 0C 12",
	[0x0F] = "00 02 04 0A 0C 0E",
}
for _, c in ipairs(CHARS) do
	rows_of(c[1])
	local wrong = {}
	for _, m in ipairs(globals.char_moves.P2.reversals) do
		local has = (" " .. ES_IDS[c[1]] .. " "):find(string.format(" %02X ", m.value), 1, true) ~= nil
		if has ~= (not m.isEX and not m.noES) then wrong[#wrong + 1] = m.name end
	end
	want(c[2], table.concat(wrong, " | "), "")
	-- The writer looks a move up by its id among all rows and takes the first.
	local seen, twice = {}, {}
	for _, m in ipairs(globals.char_moves.P2.all) do
		if seen[m.value] then twice[#twice + 1] = m.name end
		seen[m.value] = true
	end
	want(c[2] .. " 同じ番号の行が 2 つない", table.concat(twice, " | "), "")
end

print("-- 並び (p2_reversal_list は位置で保存される) と番号")
local function listing(cid)
	local t = {}
	for i, r in ipairs(rows_of(cid)) do t[i] = string.format("%s=%02X", r.name, r.id) end
	return table.concat(t, " | ")
end
want("Q-Bee", listing(0x0C),
	"Delta-A=00 | SxP=02 | OM=04 | C>R=06 | QJ=0A | +B=0C | Taunt=0E | R.M.=10")
want("Zabel は今までの 8 行の後ろに 1 行", listing(0x04),
	"Skull Sting=00 | Death Voltage=04 | Skull Punish=06 | Evil Scream=08 | Hell Dunk=0A | "
	.. "Hell Gate=0C | Guard Cancel=10 | Taunt=12 | Death Hurricane=02")

print("-- 一覧の表示名だけを変えた行 (list_name)。name は Action Steps が保存するので変えない")
do
	local with = {}
	for _, c in ipairs(CHARS) do
		rows_of(c[1])
		for _, m in ipairs(globals.char_moves.P2.all) do
			if m.list_name then with[#with + 1] = c[2] .. ": " .. m.name .. " -> " .. m.list_name end
		end
	end
	want("1 行だけ", table.concat(with, " | "), "Zabel: Air Death Hurricane -> Death Hurricane")
	ram[0xFF8800 + 0x382] = 0x04
	local cmd = seq_special_command("Air Death Hurricane")
	want("保存済みの Steps の名前で、今までどおりコマンドが引ける", cmd and cmd.motion, "QCB")
	-- display_name は Tick Data のもの。一覧に使うとデミトリの Dash DP が
	-- 「Demon Cradle」になり、本物の行と見分けが付かない。
	want("デミトリの一覧は変わらない", listing(0x01):find("Demon Cradle=", 1, true) ~= nil
		and listing(0x01):find("Dash DP=06", 1, true) ~= nil, true)
end

if fails == 0 then
	print("test_char_specific_ids ok")
else
	print(fails .. " 件 NG")
	os.exit(1)
end
