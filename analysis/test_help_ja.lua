-- THE MENU'S HELP TEXTS IN JAPANESE (Display > Language). The rows themselves are
-- test_menu_ja.lua's.
--
-- helpJa.lua finds a text by its English, so rewording a text in menu.lua takes it
-- out of Japanese without a word - it is shown in English from then on. This is
-- what says so.
--
--   [1] every help text of the menu, in every value, has its Japanese, and
--       nothing is left over
--   [2] every one fits the help: thirteen lines of fourteen characters, every
--       character has a glyph
--   [3] the numbers and the addresses are the English text's, the names the screen's
--   [4] where the lines break
--   [5] the picture jaText.lua hands to gui.image
--   [6] what the menu draws in either language, and the settings around it
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_help_ja.lua
for _, name in ipairs({ "actionSequenceEditor", "actionSequenceRunner", "position", "jaFont" }) do
	package.preload["./scripts/" .. name] = function() return dofile(name .. ".lua") end
end
package.preload["./scripts/charMoves"] = function()
	return { get_player_movelists = function()
		return { P1 = { reversal_names = { "Stub" } }, P2 = { reversal_names = { "Stub" } } }
	end }
end

training_settings = {}
globals = {}
memory = { readbyte = function() return 0 end }
local texts, images = {}, {}
gui = {
	text = function(x, y, s) texts[#texts + 1] = { x, y, s } end,
	image = function(x, y, s) images[#images + 1] = { x, y, s } end,
	box = function() end,
}
dofile("menu.lua")
for k, v in pairs(dofile("config.lua").default_training_settings) do training_settings[k] = v end
globals.getCharacter = function() return "Demitri" end
menuModule.guiRegister()

local H, T = dofile("helpJa.lua"), dofile("jaText.lua")
local L = menu_layout
local WIDTH = L.help_cols * 4
local LINES = math.floor(L.help_lines * L.help_height / T.line_height)

local fails = 0
local function want(what, got, w)
	if got ~= w then
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(w) .. "]")
	else
		print("  ok " .. what)
	end
end

-- Every help text there is, with the row it belongs to.
local all, seen = {}, {}
local function add(name, text)
	if text ~= "" and not seen[text] then
		seen[text] = true
		all[#all + 1] = { name = name, en = text }
	end
end
for _, tab in ipairs(menu) do
	for _, e in ipairs(tab.entries) do
		if e.description ~= nil then
			local values = { false }
			if e.property_name ~= nil then
				if e.list ~= nil then
					for i = 1, #e.list do values[i] = i end
				else
					values = { true, false, e.min or 0, e.max or 1 }
				end
			end
			local keep = e.property_name and training_settings[e.property_name]
			for _, v in ipairs(values) do
				if e.property_name ~= nil then training_settings[e.property_name] = v end
				add(tab.name .. " > " .. e.name, e:description())
			end
			if e.property_name ~= nil then training_settings[e.property_name] = keep end
		end
	end
end

print("[1] 訳がそろっている")
do
	local none, used = {}, {}
	for _, t in ipairs(all) do
		t.ja = H.of(t.en)
		if t.ja == nil then none[#none + 1] = t.name end
		used[t.en] = true
	end
	want("説明をひととおり集めた", #all >= 150, true)
	want("訳の無い説明", table.concat(none, " / "), "")
	local left = {}
	for en in pairs(H.texts) do
		if not used[en] then left[#left + 1] = en:sub(1, 40) end
	end
	want("どの行にも出ない訳", table.concat(left, " / "), "")
	want("英文が変われば訳は出ない", H.of(all[1].en .. " "), nil)
	-- Reversal Action Patterns puts what is saved in front.
	local base = "Named Action Steps lists, saved so they can be picked again."
	local whole = nil
	for _, t in ipairs(all) do if t.en:sub(1, #base) == base then whole = t end end
	local counted = "12/34: 12 ticked of 34 saved.\n" .. whole.en
	want("パターンの数つきの説明も訳す", H.of(counted), "12/34：保存34個のうち、12個にチェック。\n" .. whole.ja)
	all[#all + 1] = { name = "数つきのパターン", en = counted, ja = H.of(counted) }
	want("順押しの技は 10 とも訳す", (function()
		local n = 0
		for _, t in ipairs(all) do if t.name:find("Seq. Command Trainer", 1, true) and t.ja ~= nil then n = n + 1 end end
		return n
	end)(), 11)
end

print("[2] 枠に収まり、文字がある")
do
	local over, none, most, most_of = {}, {}, 0, ""
	for _, t in ipairs(all) do
		if t.ja ~= nil then
			local lines = T.lines(t.ja, WIDTH)
			if #lines > most then most, most_of = #lines, t.name end
			if #lines > LINES then over[#over + 1] = t.name .. " " .. #lines .. " 行" end
			local _, w, h = T.image(lines, 0xFFFFFFFF, 0x000000FF)
			if L.help_x - 1 + w > L.right or L.y - 1 + h > L.bottom - 8 then
				over[#over + 1] = t.name .. " " .. w .. "x" .. h
			end
			for _, c in ipairs(T.missing(t.ja)) do none[#none + 1] = c end
			-- Breaking moves the breaks and nothing else.
			if (table.concat(lines):gsub("[ \n]", "")) ~= (t.ja:gsub("[ \n]", "")) then over[#over + 1] = t.name .. " の文字が変わった" end
		end
	end
	print(("  -- %d 件、最長 %d / %d 行 (%s)"):format(#all, most, LINES, most_of))
	want("枠からはみ出す訳", table.concat(over, " / "), "")
	want("文字データに無い文字", table.concat(none), "")
end

print("[3] 数字と、画面に出る名前が合っている")
do
	-- A number or a ROM / RAM address the English has and the Japanese does not.
	local wrong = {}
	for _, t in ipairs(all) do
		local have = {}
		for n in (t.ja or ""):gmatch("%$?%w+") do have[n] = true end
		for n in (t.ja or ""):gmatch("%d+") do have[n] = true end
		for n in t.en:gmatch("%$?%w+") do
			if (n:match("^%$%x+$") or n:match("^0x%x+$") or n:match("^%d+$")) and not have[n] then
				wrong[#wrong + 1] = t.name .. ": " .. n
			end
		end
	end
	want("訳に無い数字", table.concat(wrong, " / "), "")
	-- What stands in 「」 is on the screen by that name: a tab, a row, a value, a row of
	-- a box or of a step.
	local J = dofile("menuJa.lua")
	local names = { ["全部ガード＋AG"] = true } -- the three Push Block values, short
	for _, t in ipairs({ J.names, J.values, J.parts }) do
		for _, name in pairs(t) do names[name] = true end
	end
	for _, t in pairs(J.values_of) do for _, name in pairs(t) do names[name] = true end end
	local unknown, named = {}, 0
	for _, t in ipairs(all) do
		for name in (t.ja or ""):gmatch("「(.-)」") do
			named = named + 1
			if not names[name] then unknown[#unknown + 1] = t.name .. ": " .. name end
		end
	end
	want("行の名前を挙げている", named > 80, true)
	want("「」の中は画面にある名前", table.concat(unknown, " / "), "")
	-- And no row is left by its English name. Loop Wait is what a readout prints.
	local left = {}
	for _, tab in ipairs(menu) do
		for _, e in ipairs(tab.entries) do
			if e.name:find("%a %a") and e.name ~= "Loop Wait" then
				for _, t in ipairs(all) do
					if (t.ja or ""):find(e.name, 1, true) then left[#left + 1] = t.name .. ": " .. e.name end
				end
			end
		end
	end
	for _, t in ipairs(all) do
		for _, word in ipairs({ "yes", "no", "None", "Off", "Normal", "Auto", "Action Steps", "Playback" }) do
			if (" " .. (t.ja or "") .. " "):find("%f[%a]" .. word .. "%f[%A]") then left[#left + 1] = t.name .. ": " .. word end
		end
		-- Recording an input is 録画 (user, 2026-12-26). The Frame Meter does 記録.
		if (t.ja or ""):find("記録", 1, true) and not t.ja:find("メーターは記録", 1, true) then left[#left + 1] = t.name .. ": 記録" end
	end
	want("英語のまま残った名前", table.concat(left, " / "), "")
end

print("[4] 折り返し")
local function broken(text, width) return table.concat(T.lines(text, width), "/") end
want("幅で折る", broken("あいうえおかき", 30), "あいう/えおか/き")
want("英単語の途中では折らない", broken("あSlotう", 30), "あSlot/う")
want("英単語は次の行へ送る", broken("あいうSlot", 40), "あいう/Slot")
want("句点は行末にぶら下げる", broken("あいう。え", 34), "あいう。/え")
want("ぶら下げるのは最後の 1 つだけ", broken("あいう」。え", 34), "あい/う」。/え")
want("句点を行頭に置かない", broken("あいう」え", 30), "あい/う」え")
want("開き括弧を行末に置かない", broken("あい（う", 30), "あい/（う")
want("元の改行は残す", broken("あ\n\nい", 30), "あ//い")
want("行頭の空白は落とす", broken("あいう Slot", 30), "あいう/Slot")
want("長すぎる語は切る", broken("abcdefgh", 30), "abcdef/gh")
want("空の文でも止まらない", broken("", 30), "")

print("[5] 画像")
do
	local ink, edge = 0x11223344, 0x55667788
	local s, w, h = T.image({ "ア。" }, ink, edge)
	local function be(i) return s:byte(i) * 256 + s:byte(i + 1) end
	want("gd の真の色の頭", s:sub(1, 2) .. s:sub(7, 11), "\255\254\1\255\255\255\255")
	want("大きさ", be(3) .. "x" .. be(5), w .. "x" .. h)
	want("ぶら下げた句点は半分の幅", w, 10 + 5 + 2)
	want("1 行の高さ", h, T.line_height + 1)
	want("長さは 1 画素 4 バイト", #s, 11 + w * h * 4)
	-- Dot by dot against the font: the glyph where it has a dot, the outline
	-- beside one, nothing anywhere else.
	local F = dofile("jaFont.lua")
	local function dot(c, x, y)
		if x < 0 or x > 9 or y < 0 or y > 10 then return false end
		return math.floor(tonumber(F[c]:sub(y * 3 + 1, y * 3 + 3), 16) / 2 ^ (9 - x)) % 2 == 1
	end
	local function on(x, y) return dot("ア", x - 1, y - 1) or dot("。", x - 11, y - 1) end
	local bad, count = 0, 0
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local i = 12 + (y * w + x) * 4
			local got = s:sub(i, i + 3)
			local near = false
			for dy = -1, 1 do for dx = -1, 1 do near = near or on(x + dx, y + dy) end end
			local w4 = on(x, y) and "\0\17\34\51" or near and "\0\85\102\119" or "\127\0\0\0"
			if on(x, y) then count = count + 1 end
			if got ~= w4 then bad = bad + 1 end
		end
	end
	want("文字が描かれている", count > 15, true)
	want("字と縁取りの画素", bad, 0)
	-- A hanging mark is cut at half its width, so nothing of it may be past there.
	local past = 0
	for _, c in ipairs({ "。", "、" }) do
		for y = 0, 10 do for x = 5, 9 do if dot(c, x, y) then past = past + 1 end end end
	end
	want("句読点の点は左半分だけ", past, 0)
	want("どの文字も 33 桁", (function()
		local n = 0
		for _, g in pairs(F) do if #g ~= 33 or g:find("%X") then n = n + 1 end end
		return n
	end)(), 0)
end

print("[6] メニューが描くもの")
do
	local row = nil
	for _, tab in ipairs(menu) do if tab.name == "Display" then row = tab.entries[1] end end
	want("言語の行", row.name, "Language")

	-- The drawing itself: the function the panel calls for the selected row.
	local draw = nil
	for i = 1, 60 do
		local n, v = debug.getupvalue(menuModule.guiRegister, i)
		if n == "draw_menu_help" then draw = v end
	end
	want("パネルが説明を描く関数を使う", type(draw), "function")
	local function drawn(language, text)
		training_settings.help_language = language
		texts, images = {}, {}
		draw({ name = "Guard", description = function() return text end })
		return #texts, #images, texts[1], images[1]
	end
	local en = all[1].en
	want("モジュールが無くても英語で出る", table.concat({ drawn(2, en) }, " ", 1, 2), "1 0")
	globals.helpJa, globals.jaText, globals.menuJa = H, T, dofile("menuJa.lua")
	local nt, ni, t = drawn(1, en)
	want("英語なら gui.text だけ", nt .. " " .. ni, "1 0")
	want("英語の文は今までどおり折る", t[3], menu_help_text(en))
	local nt2, ni2, name, im = drawn(2, en)
	want("日本語なら画像と、行の英語名", nt2 .. " " .. ni2 .. " " .. name[3], "1 1 Guard")
	want("英語名は説明の上", name[1] .. "," .. (name[2] < L.y - 6 and "上" or "重なる"), L.help_x .. ",上")
	want("画像は訳文のもの", im[3], (T.image(T.lines(all[1].ja, WIDTH), text_disabled_color, text_default_border_color)))
	want("置く場所", im[1] .. "," .. im[2], (L.help_x - 1) .. "," .. (L.y - 1))
	local again = im[3]
	local _, _, _, im2 = drawn(2, en)
	want("同じ文なら作り直さない (同じ画像)", im2[3] == again, true)
	want("訳の無い文は英語のまま", table.concat({ drawn(2, "No such text.") }, " ", 1, 2), "2 0")
	want("空の説明でも止まらない", table.concat({ drawn(2, "") }, " ", 1, 2), "2 0")
	want("言語の行は、英語でも日本語を読める形で出る", table.concat({ drawn(1, row:description()) }, " ", 1, 2), "0 1")
	training_settings.help_language = 1

	-- Loaded at start-up: a first require while the game runs does not find its
	-- file in FBNeo.
	local f = assert(io.open("vsav_training_master_script.lua", "rb"))
	local master = f:read("*a")
	f:close()
	want("master が起動時に訳を読む", master:find('\nlocal helpJaModule%s+= require "./scripts/helpJa"') ~= nil, true)
	want("master が起動時に描く部品を読む", master:find('\nlocal jaTextModule%s+= require "./scripts/jaText"') ~= nil, true)
	want("メニューへ渡している", master:find("globals.helpJa = helpJaModule", 1, true) ~= nil
		and master:find("globals.jaText = jaTextModule", 1, true) ~= nil, true)
end

print(fails == 0 and "\nすべて OK" or ("\nNG: " .. fails))
os.exit(fails == 0 and 0 or 1)
