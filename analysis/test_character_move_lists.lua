-- EVERY CHARACTER ID GETS LISTS, AND GETS THEM ONCE (charMoves.lua
-- get_player_lists).
--
-- Oboro has an id (0x18) and a name but no move table: his line in moves_lookup
-- is commented out. The lists were made with pairs(nil), so the script stopped
-- on every frame he was in, on either side. The lists were also made again four
-- times a frame, from tables that never change.
--
--   [1] every id from 0x00 to 0x18, on either side: lists, no error
--   [2] the names are the reversal moves of that character's own table
--   [3] asked again: the same tables, and a change of character is followed
--   [4] Oboro: no moves, one row for the menu to draw, and no move behind it
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_character_move_lists.lua
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end
local cid = { [0xFF8400 + 0x382] = 5, [0xFF8800 + 0x382] = 5 }
memory = { readbyte = function(a) return cid[a] or 0 end }
local M = dofile("charMoves.lua")
local function lists(p1, p2)
	cid[0xFF8400 + 0x382], cid[0xFF8800 + 0x382] = p1, p2
	return M.get_player_movelists()
end

print("[1] 0x00 から 0x18 まで、両方の側")
local bad = {}
for id = 0, 0x18 do
	local ok1, a = pcall(lists, id, 5)
	local ok2, b = pcall(lists, 5, id)
	if not ok1 or not ok2 or type(a.P1.reversal_names[1]) ~= "string" or type(b.P2.reversal_names[1]) ~= "string" then
		bad[#bad + 1] = string.format("%02X", id)
	end
end
eq("一覧の出ない番号", table.concat(bad, " "), "")

print("[2] 名前はそのキャラの反撃技")
local wrong, n = {}, 0
for id = 0, 0x17 do
	local l = lists(id, 5).P1
	if #l.all > 0 then
		n = n + 1
		local want = {}
		-- list_name: the name the list shows where the saved one is not the move's.
		for _, m in ipairs(l.all) do if m.isReversalMove == true then want[#want + 1] = m.list_name or m.name end end
		if table.concat(want, "/") ~= table.concat(l.reversal_names, "/") or #want ~= #l.reversals then
			wrong[#wrong + 1] = string.format("%02X", id)
		end
	end
end
eq("表のあるキャラの数 (0x0B の Zabel と Dark Gallon を含む)", n, 17)
eq("食い違うキャラ", table.concat(wrong, " "), "")

print("[3] 作るのは 1 回")
local a, b = lists(5, 0x0A), lists(5, 0x0A)
eq("P1 の表は同じもの", a.P1.reversal_names == b.P1.reversal_names, true)
eq("P2 の表は同じもの", a.P2.reversal_names == b.P2.reversal_names, true)
eq("キャラが変われば変わる", lists(5, 8).P2.reversal_names ~= a.P2.reversal_names, true)
eq("同キャラ対戦は同じ表", lists(8, 8).P1.all == lists(8, 8).P2.all, true)

print("[4] Oboro (技表が無い)")
local o = lists(5, 0x18).P2
eq("技は 0 個", #o.all + #o.reversals, 0)
eq("メニューに出す行は 1 つ", #o.reversal_names, 1)
eq("  その行の技は無い", o.reversals[1], nil)

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
