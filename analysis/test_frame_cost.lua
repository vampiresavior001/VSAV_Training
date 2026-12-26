-- WHAT IS NO LONGER DONE EVERY FRAME CHANGES NOTHING ON SCREEN (v11.7.39).
--
-- Work was cut in five places. Each is held here against the way it was done
-- before, on the same input.
--
--   [1] menu.lua: closed, the rows are not made again; the move lists that
--       dummyState.lua reads still follow the character; opened, they are made
--       on that same frame
--   [2] cps2-hitboxes.lua: the samples of the boxes are moved down, not copied,
--       and an entry is copied one level deep: the same boxes, frame by frame
--   [3] inputHistory.lua: the input bar stops at the left edge: the same
--       drawing on the screen
--   [4] dummyState.lua: the state made on every Tick holds the four fields its
--       readers follow, equal to the full state's
--   [5] frameskip-service.lua: the low five bits of the Tick counter as a
--       remainder: the same for all 256 values
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_frame_cost.lua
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
local function swap(src, old, new)
	local a, b = src:find(old, 1, true)
	assert(a, "見つからない: " .. old)
	return src:sub(1, a - 1) .. new .. src:sub(b + 1)
end

local ram = {}
local function rb(a) return ram[a] or 0 end
local function rw(a) return rb(a) * 256 + rb(a + 1) end
local function rd(a) return rw(a) * 65536 + rw(a + 2) end
local function ww(a, v) v = v % 65536 ram[a], ram[a + 1] = math.floor(v / 256), v % 256 end
local function wd(a, v) ww(a, math.floor(v / 65536)) ww(a + 2, v % 65536) end
memory = {
	readbyte = rb, readword = rw, readdword = rd,
	readbytesigned = function(a) local v = rb(a) return v >= 128 and v - 256 or v end,
	readwordsigned = function(a) local v = rw(a) return v >= 32768 and v - 65536 or v end,
	writebyte = function(a, v) ram[a] = v % 256 end, writeword = ww, writedword = wd,
	registerexec = function() end, registerwrite = function() end, getregister = function() return 0 end,
}
local drawn = {}
local function note(name) return function(...) drawn[#drawn + 1] = name .. "(" .. table.concat({ ... }, ",") .. ")" end end
gui = { text = note("text"), box = note("box"), rect = note("rect"), image = note("image"), drawline = note("line"), line = note("line") }
emu = { framecount = function() return 1 end, screenwidth = function() return 384 end, screenheight = function() return 224 end,
	romname = function() return "vsavj" end, parentname = function() return "vsav" end, gamename = function() return "" end }

print("[1] メニュー")
do
	local cid = 5
	local lists = { [5] = { "Shadow Blade" }, [8] = { "Kienzan", "Enma Seki" } }
	package.preload["./scripts/charMoves"] = function()
		return { get_player_movelists = function()
			return { P1 = { reversal_names = lists[5] }, P2 = { reversal_names = lists[cid] } }
		end }
	end
	package.preload["./scripts/actionSequenceEditor"] = function() return dofile("actionSequenceEditor.lua") end
	package.preload["./scripts/actionSequenceRunner"] = function() return dofile("actionSequenceRunner.lua") end
	package.preload["./scripts/position"] = function() return dofile("position.lua") end
	training_settings = {}
	globals = { getCharacter = function() return "Demitri" end, show_menu = false }
	dofile("menu.lua")
	function mark_training_settings_dirty() end
	menuModule.guiRegister()
	local first = menu
	eq("最初の 1 回は閉じていても作る", type(first), "table")
	for _ = 1, 5 do menuModule.guiRegister() end
	eq("閉じている間は作り直さない", menu == first, true)
	drawn = {}
	menuModule.guiRegister()
	eq("  前のフレームの絵を消す描画だけ", table.concat(drawn, " "), "box(0,0,0,0,0,0)")
	cid = 8
	menuModule.guiRegister()
	eq("ダミーが変われば反撃技の一覧も変わる", globals.p2_current_move_list == lists[8], true)
	local key = { pressed = {}, down = {}, state_time = {}, released = {} }
	player_objects = { { input = key }, { input = key } }
	P1, P2 = player_objects[1], player_objects[2]
	globals.show_menu = true
	menuModule.guiRegister()
	eq("開いたフレームで作り直す", menu ~= first, true)
	local row = nil
	for _, t in ipairs(menu) do for _, r in ipairs(t.entries) do if r.name == "P2 Reversal List" then row = r end end end
	eq("  P2 Reversal List は今のダミーのもの", row ~= nil and table.concat(row.list, "/"), "Kienzan/Enma Seki")
	globals.show_menu = false
end

print("[2] 当たり判定")
do
	local function band(a, b)
		local r, p = 0, 1
		while a > 0 and b > 0 do
			if a % 2 == 1 and b % 2 == 1 then r = r + p end
			a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
		end
		return r
	end
	bit = { band = band, lshift = function(a, n) return a * 2 ^ n % 4294967296 end,
		rshift = function(a, n) return math.floor(a / 2 ^ n) end, arshift = function(a, n) return math.floor(a / 2 ^ n) end }
	function copytable(o)
		if type(o) ~= "table" then return o end
		local c = {}
		for k, v in pairs(o) do c[copytable(k)] = copytable(v) end
		return c
	end
	fba = { registerfuncs = nil }
	local cfg = { options = { display_hitbox_default = true, display_pushbox_axis = true }, dummy = {} }
	local new = slurp("cps2-hitboxes.lua")
	local old = swap(new, "frame_buffer[f] = frame_buffer[f+1]", "frame_buffer[f] = copytable(frame_buffer[f+1])")
	old = swap(old, "local box = copy_entry(box_entry)", "local box = copytable(box_entry)")
	-- The same stretch of play for both: the pair walks, a box comes out, a
	-- projectile lives for a while, one player's $0 clears, the match stops.
	local function play(src)
		for k in pairs(ram) do ram[k] = nil end
		local M = assert(loadstring(src, "cps2-hitboxes"))()
		M.registerStart(cfg)
		wd(0xFF8004, 0x40000) wd(0xFF8008, 0x40000) ww(0xFF8290, 0x1C0) ww(0xFF8294, 0x10)
		for i, b in ipairs({ 0xFF8400, 0xFF8800, 0xFF9400, 0xFF9500 }) do
			ram[b], ram[b + 1], ram[b + 4] = i <= 2 and 1 or 0, 1, 2
			ram[b + 0x0B] = i % 2
			wd(b + 0x1C, 0x100000 + i * 0x40) wd(b + 0x80, 0x130000) wd(b + 0x84, 0x130100) wd(b + 0x88, 0x130200)
			wd(b + 0x8C, 0x110000) wd(b + 0x90, 0x120000)
			for o = 0x94, 0x97 do ram[b + o] = o - 0x90 end
		end
		for _, t in ipairs({ 0x120000, 0x130000, 0x130100, 0x130200 }) do
			for id = 0, 15 do ww(t + id * 8, id) ww(t + id * 8 + 2, 0x30 + id) ww(t + id * 8 + 4, 0x10 + id) ww(t + id * 8 + 6, 0x20) end
		end
		for id = 0, 15 do ww(0x110000 + id * 32, 0x28) ww(0x110002 + id * 32, 0x38) ww(0x110004 + id * 32, 0x18) ww(0x110006 + id * 32, 0x0C) end
		local out, count = {}, 0
		for f = 1, 160 do
			ww(0xFF8410, 0x240 + f % 40) ww(0xFF8810, 0x2B0 - f % 30) ww(0xFF8414, 0x28 + f % 7) ww(0xFF8814, 0x28)
			ww(0xFF8290, 0x1C0 + math.floor(f / 5))
			ram[0x100040 + 0x0A] = (f % 20 < 6) and 3 or 0
			ram[0xFF9400], ram[0xFF9401] = (f > 50 and f < 90) and 1 or 0, (f > 50 and f < 90) and 1 or 0
			ww(0xFF9410, 0x200 + f * 2) ram[0x1000C0 + 0x0A] = 5
			ram[0xFF8800] = (f > 100 and f < 105) and 0 or 1
			wd(0xFF8008, (f > 120 and f < 126) and 0 or 0x40000)
			M.registerAfter()
			drawn = {}
			M.guiRegister()
			count = count + #drawn
			local p = M.getPushboxes()
			out[f] = table.concat(drawn, " ") .. " | " .. tostring(p and p.p1 and p.p1.left) .. "/" .. tostring(p and p.p2 and p.p2.left)
		end
		return out, count
	end
	local a, na = play(old)
	local b, nb = play(new)
	local first = nil
	for f = 1, 160 do if a[f] ~= b[f] and first == nil then first = f end end
	eq("160 フレームの描画と押し合い判定: 最初に違うフレーム", first, nil)
	eq("  描いた数", nb, na)
	eq("  比べる中身がある", na > 1000, true)
end

print("[3] 入力バー")
do
	local src = slurp("inputHistory.lua")
	local s = assert(src:find("function draw_input_history_entry(", 1, true))
	local e = assert(src:find("\nend\n", src:find("function draw_input_history(", s, true), true))
	local new = "local frame_number = 5000\n" .. src:sub(s, e + 4)
	local old = swap(new, "if _current_x < -80 then break end", "")
	for _, n in ipairs({ "img_no_button", "img_L_button", "img_M_button", "img_H_button", "img_L_button_held",
		"img_M_button_held", "img_H_button_held", "img_L_button_release", "img_M_button_release", "img_H_button_release" }) do
		_G[n] = n
	end
	img_dir = {} for d = 1, 9 do img_dir[d] = "dir" .. d end
	globals = { options = { show_gc_trainer = true, inp_history_scroll = 0 } }
	math.randomseed(7)
	local R = math.random
	local EV = { "p1_gc_none", "p1_gc_begin", "p1_gc_in_progress", "p1_gc_ended", "p1_gc_success" }
	local PB = { "p1_pb_none", "p1_pb_begin", "p1_pb_in_progress", "p1_pb_ended" }
	local function history(n)
		local h = {}
		for i = 1, n do
			local e1 = { frame = 5000 - (n - i) * R(1, 40), direction = R(1, 9), buttons = {}, released = {}, pressed = {},
				gc_event = EV[R(#EV)], pb_event = PB[R(#PB)], gc_ticks = R(3) == 1 and R(1, 14) or nil,
				gc_guard = R(6) == 1 and { pers = R(1, 9) } or nil }
			for b = 1, 6 do e1.buttons[b] = R(4) == 1 e1.released[b] = R(8) == 1 e1.pressed[b] = R(2) == 1 end
			h[i] = e1
		end
		return h
	end
	-- What of it is on the screen, in the order it was drawn.
	local shown, calls = nil, 0
	local function on(name, wide)
		return function(x, y, a, ...)
			calls = calls + 1
			local x2 = wide(x, a)
			if math.max(x, x2) >= 0 and math.min(x, x2) < 384 then
				shown[#shown + 1] = name .. x .. "," .. y .. "," .. tostring(a) .. "," .. table.concat({ ... }, ",")
			end
		end
	end
	gui = { text = on("t", function(x, a) return x + 4 * #tostring(a) end), box = on("b", function(_, a) return a end),
		image = on("i", function(x) return x + 16 end) }
	local function draw(code, h, left, scroll)
		assert(loadstring(code))()
		shown, calls = {}, 0
		globals.options.inp_history_scroll = scroll
		draw_input_history(h, 384 - 15 + scroll, 205, left)
		return table.concat(shown, " "), calls
	end
	local diff, less, total = 0, 0, 0
	for i = 1, 60 do
		local h = history(R(1, 80))
		local left, scroll = i % 4 ~= 0, (i % 3 == 0) and R(0, 60) or 0
		local a, na = draw(old, h, left, scroll)
		local b, nb = draw(new, h, left, scroll)
		if a ~= b then diff = diff + 1 end
		less, total = less + nb, total + na
	end
	eq("60 通りの履歴で、画面に出る絵の違い", diff, 0)
	print(("  -- 描画の命令 %d -> %d"):format(total, less))
	eq("  命令は減っている", less < total * 0.6, true)
end

print("[4] Tick ごとの状態")
do
	globals = { getCharacter = function() return "Demitri" end, options = { min_pb_inputs = 1 },
		game_state = { match_begun = false }, char_moves = { P1 = { reversals = {} }, P2 = { reversals = {} } } }
	local got = nil
	Rx = { ReplaySubject = { create = function() return setmetatable({}, { __call = function(_, s) got = s end }) end } }
	local D = dofile("dummyState.lua")
	local bad = 0
	for i = 1, 400 do
		for _, o in ipairs({ 0x115, 0x105, 0x121, 0x38 }) do ram[0xFF8400 + o] = (math.random(2) == 1) and 0 or math.random(1, 255) end
		local full = D.registerBefore().get_dummy_state()
		D.dummy_state_service_updater(i % 4, i, i * 2)
		for _, k in ipairs({ "p1_is_dashing", "p1_is_attacking", "p1_is_crouching", "p1_in_air" }) do
			if got[k] == nil or got[k] ~= full[k] then bad = bad + 1 end
		end
		if got.cycle ~= i % 4 or got.frame ~= i or got.tick ~= i * 2 then bad = bad + 1 end
	end
	eq("400 通りで、全部の状態との違い", bad, 0)
	-- Every reader in the scripts asks for one of the four.
	local asked = {}
	for k in slurp("rawStateService.lua"):gmatch("globals%.dummy_state_service,%s*'([%w_]+)'") do asked[#asked + 1] = k end
	table.sort(asked)
	eq("読む側が見る項目", table.concat(asked, " "), "p1_in_air p1_is_attacking p1_is_crouching p1_is_dashing")
end

print("[5] フレームスキップの番号")
do
	local src = slurp("frameskip-service.lua")
	local s = assert(src:find("local mod_32_bitmask", 1, true))
	local e = assert(src:find("\nend\n", src:find("local function bitwise_and", s, true), true))
	local f = assert(loadstring(src:sub(s, e + 4) .. "\nreturn bitwise_and, mod_32_bitmask"))
	local old, mask = f()
	local expr = assert(src:match("local calculated_frameskip_index = memory%.readbyte%([^\n]-%) (%%[^\n]+)\n"))
	local new = assert(loadstring("local v, mod_32_bitmask = ... return v " .. expr))
	local bad = 0
	for v = 0, 255 do if old(v, mask) ~= new(v, mask) then bad = bad + 1 end end
	eq("0〜255 で違う値の数", bad, 0)
end

print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
