-- REVERSAL TRAINER (scripts/reversalTrainer.lua, 2026-12-24).
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_reversal_trainer.lua
--
--   [1] every offset from -12 to +12, for a special, a normal and a dash, after
--       each kind of recovery: the number is the press against the first Tick
--       the move could have come out on
--   [2] past 12 Ticks, or nothing pressed: no line
--   [3] which press is judged: a completed special before a button, the nearest
--       of a kind, the later of two as near
--   [4] a command that ran out, or a charge let go, is not a special
--   [5] a completed command that brought nothing out: ?
--   [6] Kienzan and Q-Bee's wake-up: their own right Tick
--   [7] a normal throw, Dark Force, a jump, a special with no press (the
--       dummy's Character Specific), one that shows a Tick late
--   [8] a hit after the reversal Tick does not end the line, a guard does; a
--       guard cancel makes none; push block and guard cancel presses are left out
--   [9] the lines as drawn, and the place hud.lua gives them
--   [10] read off the game's memory, for P1 and P2, once a Tick: off, a change
--       of side, a state load, Ticks missed
--   [11] the log: the Ticks around the recovery, the archive
--   [12] an error in the hook stops the readout, not the game
--   [13] the hook-up: menu, config, master script
--
-- THE GAME IN [1]-[8] is a small model (G, below) with the rules measured on
-- the machine, not the trainer's own: a special comes out on the update its
-- button goes in on, from R; anything else from R + 1; the command blocks go on
-- through the stun, and one is at rest again once completed.
bit = bit or {
	band = function(a, b)
		local r, m = 0, 1
		while a > 0 and b > 0 do
			if a % 2 == 1 and b % 2 == 1 then r = r + m end
			a, b, m = math.floor(a / 2), math.floor(b / 2), m * 2
		end
		return r
	end,
}
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end
local function slurp(path)
	local fh = io.open(path)
	assert(fh, path .. " が読めない")
	local s = fh:read("*a")
	fh:close()
	return s
end

local ram = {}
memory = {
	readbyte = function(a) return ram[a] or 0 end,
	readword = function(a) return (ram[a] or 0) * 0x100 + (ram[a + 1] or 0) end,
	readdword = function(a)
		return (((ram[a] or 0) * 0x100 + (ram[a + 1] or 0)) * 0x100 + (ram[a + 2] or 0)) * 0x100 + (ram[a + 3] or 0)
	end,
}
local frame = 0
emu = { framecount = function() return frame end }
globals = { options = { reversal_trainer = 2 } }
local T = dofile("reversalTrainer.lua")

local LP, MP, HP, LK, HK = 0x0100, 0x0200, 0x0400, 0x1000, 0x4000
local MARK = 0x02020400
local clock = 0

-- ---------------------------------------------------------------------------
-- The model. o.kind: what $140 / $1A7 say on the last Tick. o.at: { [Tick
-- against R] = { what, buttons } }. o.hit / o.guard: the other side's attack
-- lands on that Tick. Returns the last line, as { kind, name, number }.
local KIND = { ["Wake-up"] = { 0x0A, 40 }, Guard = { 0x02, 0 }, Hit = { 0x00, 0 },
               Air = { 0x04, 0 }, Throw = { 0x0E, 0 } }
local function snapshot(o)
	local s = { t = 0, state = 0x02000000, s05 = 0, s06 = 0, s140 = 0, s1a7 = 0, s54 = 0,
		edge = 0, release = 0, lever = 0, pb = 0, gc = 0, hitstop = 0, air = false, attack = false,
		dash = false, char = 0x05, opp05 = 0, ph = {}, tm = {} }
	for i = 0, 11 do s.ph[i], s.tm[i] = 0, 0 end
	for k, v in pairs(o or {}) do s[k] = v end
	return s
end
local function set(s, state)
	s.state = state
	s.s05 = math.floor(state / 0x10000) % 0x100
	s.s06 = math.floor(state / 0x100) % 0x100
end

local function G(o)
	local R = clock + 60
	local last_r = R + (o.last or 30)
	local busy, hurt = nil, false
	-- Block 3 is the special's: its motion is always in, waiting for a button.
	local ph, tm = 4, 9
	for t = clock + 1, last_r do
		local n = t - R
		local s = snapshot({ t = t, char = o.char })
		-- What the update started from.
		if n < -1 then set(s, 0x02020200) elseif n == -1 then set(s, MARK) else set(s, 0x02000000) end
		if n < 0 then s.s140, s.s1a7 = KIND[o.kind][1], KIND[o.kind][2] end
		local a = o.at[n]
		tm = tm > 2 and tm - 1 or 9
		ph = 4
		if a ~= nil then
			if a[1] == "SP" then ph, tm = 0, 0 end
			if a[1] == "RELEASE" then ph, tm, s.release = 0, 0, a[2] elseif a[1] ~= "DASH" then s.edge = a[2] end
			if a[1] == "DASH" then s.dash = true end
		end
		local special = a ~= nil and (a[1] == "SP" or a[1] == "RELEASE")
		if hurt then set(s, 0x02020000)
		elseif busy ~= nil then set(s, busy)
		elseif a ~= nil and n >= 0 and special and not o.refuse then busy = 0x02000E00 set(s, busy)
		elseif a ~= nil and n >= 1 and not special then
			busy = (a[1] == "DASH") and 0x02001400 or 0x02000A00
			set(s, busy)
		end
		if o.hit == n then hurt = true s.hitstop = 11 set(s, 0x02020000) end
		if hurt and o.hit ~= n then s.hitstop = math.max(0, 11 - (n - o.hit)) end
		if o.guard == n then s.hitstop, s.s54 = 11, 0xFF set(s, 0x02020000) end
		s.ph[3], s.tm[3] = ph, tm
		if o.each ~= nil then o.each(s, n) end
		T.update(s)
	end
	clock = last_r
	local lines = T.lines()
	local l = lines[#lines]
	if #lines < 2 then return nil end
	local text = ""
	for _, c in ipairs(l) do text = text .. c[1] end
	return text, l
end
local function short(text)
	if text == nil then return "no line" end
	local kind, name, _, d = text:match("^(%S+)%s+(%S+)%s+(%S+)%s+(.-)%s*$")
	return kind .. " " .. name .. " " .. d
end
local function run(o) T.reset() return short(G(o)) end
local function signed(d) return (d > 0 and "+" or "") .. d .. "t" end

-- ---------------------------------------------------------------------------
print("[1] 押した Tick と正解の差: 必殺技は R、ほかは R + 1 が 0t")
do
	local bad, n = 0, 0
	for _, kind in ipairs({ "Wake-up", "Guard", "Hit", "Air", "Throw" }) do
		for _, w in ipairs({ { "SP", HP, "SP", 0 }, { "BTN", LP, "LP", 1 }, { "DASH", 0, "Dash", 1 },
		                     { "BTN", HK, "HK", 1 }, { "RELEASE", LK, "SP", 0 } }) do
			for d = -12, 12 do
				local got = run({ kind = kind, at = { [d + w[4]] = { w[1], w[2] } } })
				n = n + 1
				if got ~= kind .. " " .. w[3] .. " " .. signed(d) then
					bad = bad + 1
					if bad < 6 then print("  NG " .. kind .. " " .. w[1] .. " " .. d .. " -> " .. got) end
				end
			end
		end
	end
	eq("5 種の復帰 × 必殺技・通常技・ダッシュ・ボタン離し × -12t..+12t", (n - bad) .. "/" .. n, "625/625")
end

print("[2] 12 Tick より外、何も押さない: 行は出ない")
eq("13 Tick 早い必殺技", run({ kind = "Guard", at = { [-13] = { "SP", LP } } }), "no line")
eq("13 Tick 早い通常技", run({ kind = "Guard", at = { [-12] = { "BTN", LP } } }), "no line")
eq("13 Tick 遅い必殺技", run({ kind = "Guard", at = { [13] = { "SP", LP } } }), "no line")
eq("何も押さない", run({ kind = "Wake-up", at = {} }), "no line")

print("[3] どの押しを見るか")
eq("早い必殺技のあとの連打は見ない", run({ kind = "Wake-up",
	at = { [-3] = { "SP", LP }, [-1] = { "BTN", LP }, [1] = { "BTN", LP } } }), "Wake-up SP -3t")
eq("必殺技が 2 回なら近いほう", run({ kind = "Wake-up",
	at = { [-9] = { "SP", LP }, [-1] = { "SP", LP } } }), "Wake-up SP -1t")
eq("必殺技が無ければ、いちばん近いボタン", run({ kind = "Guard",
	at = { [-6] = { "BTN", LP }, [-1] = { "BTN", LP }, [5] = { "BTN", LP } } }), "Guard LP -2t")
eq("同じ近さなら、技が出た遅いほう", run({ kind = "Guard",
	at = { [-1] = { "BTN", LP }, [3] = { "BTN", MP } } }), "Guard MP +2t")
-- What it cancels into, or does next, is not a try at the reversal: without
-- this the special would be the one judged.
eq("技が出たら、そのあとは見ない: 通常技からのキャンセル必殺技", run({ kind = "Guard",
	at = { [3] = { "BTN", LP }, [8] = { "SP", LP } } }), "Guard LP +2t")
eq("  ダッシュからの必殺技", run({ kind = "Guard",
	at = { [3] = { "DASH", 0 }, [8] = { "SP", LP } } }), "Guard Dash +2t")
eq("  ダークフォースのあとの必殺技", run({ kind = "Guard",
	at = { [3] = { "BTN", LP + LK }, [8] = { "SP", LP } }, each = function(s, n)
		if n >= 3 then set(s, 0x02001600) end
	end }), "Guard DF +2t")
eq("  空中の通常技のあとの必殺技", run({ kind = "Air",
	at = { [3] = { "BTN", LP }, [8] = { "SP", LP } }, each = function(s, n)
		s.air = true
		if n >= 0 then set(s, 0x02000600) s.attack = n >= 3 end
	end }), "Air LP +2t")

print("[4] コマンドの時間切れ、溜めの中断は、必殺技に数えない")
do
	-- Block 3 falls to rest on the press with its time run out (+4 was 1).
	local got = run({ kind = "Hit", at = { [-3] = { "BTN", LP } }, each = function(s, n)
		if n == -4 then s.ph[3], s.tm[3] = 4, 1 elseif n == -3 then s.ph[3], s.tm[3] = 0, 0 end
	end })
	eq("時間切れと同じ Tick の押し", got, "Hit LP -4t")
	local function charge(phase, lever)
		return run({ kind = "Hit", at = { [-3] = { "BTN", LP } }, each = function(s, n)
			s.ph[7], s.tm[7] = (n < -3) and phase or 0, 0
			if n == -3 then s.lever = lever end
		end })
	end
	eq("溜め終わり、前 + ボタン", charge(4, 0x02), "Hit SP -3t")
	eq("溜め終わり、上 + ボタン", charge(4, 0x08), "Hit SP -3t")
	eq("溜め終わり、レバーは戻しただけ", charge(4, 0x00), "Hit LP -4t")
	eq("溜めの途中", charge(2, 0x02), "Hit LP -4t")
	eq("1 回転のあと、ボタン待ち", charge(8, 0x01), "Hit SP -3t")
	eq("1 回転の途中", charge(6, 0x01), "Hit LP -4t")
	-- A hit may clear the blocks: not a completed command.
	local got2 = run({ kind = "Hit", at = { [-3] = { "BTN", LP } }, each = function(s, n)
		s.ph[7], s.tm[7] = (n < -3) and 4 or 0, 9
		if n == -3 then s.hitstop = 11 end
	end })
	eq("攻撃が当たった Tick に消えたブロック", got2, "Hit LP -4t")
end

print("[5] コマンドは完成したが、技が出なかった: ?")
eq("ちょうどの Tick", run({ kind = "Wake-up", refuse = true, at = { [0] = { "SP", LP } } }), "Wake-up SP 0t ?")
eq("遅れた Tick", run({ kind = "Wake-up", refuse = true, at = { [2] = { "SP", LP } } }), "Wake-up SP +2t ?")
eq("早い Tick は、出ないのが当たり前", run({ kind = "Wake-up", refuse = true, at = { [-1] = { "SP", LP } } }), "Wake-up SP -1t")

print("[6] 鬼炎斬とキュービーの起き上がり")
do
	-- Kienzan is block 0 of Bishamon, refused on R.
	local function kienzan(char, n)
		return run({ kind = "Wake-up", char = char, refuse = n < 1, at = { [n] = { "SP", LP } }, each = function(s, m)
			s.ph[0], s.tm[0] = s.ph[3], s.tm[3]
			s.ph[3], s.tm[3] = 0, 0
		end })
	end
	eq("ビシャモンの $300 は R + 1 が正解", kienzan(0x08, 1), "Wake-up SP 0t")
	eq("  R では 1 Tick 早い", kienzan(0x08, 0), "Wake-up SP -1t")
	eq("ほかのキャラの $300 は R が正解", kienzan(0x01, 0), "Wake-up SP 0t ?")
	eq("ビシャモンのほかの必殺技は R が正解", run({ kind = "Wake-up", char = 0x08, at = { [-2] = { "SP", LP } } }), "Wake-up SP -2t")
	-- Q-Bee stands up on F with no mark before it; everything starts on F + 1.
	local function qbee(what, n)
		T.reset()
		local F, ends = clock + 40, 0
		for t = clock + 1, F + 30 do
			local s = snapshot({ t = t, char = 0x0C })
			if t < F then set(s, 0x02020200) s.s140, s.s1a7 = 0x0A, 40 end
			s.ph[3], s.tm[3] = 4, 9
			if t == F + n then
				s.edge = LP
				if what == "SP" then s.ph[3] = 0 end
				if n >= 1 then set(s, (what == "SP") and 0x02000E00 or 0x02000A00) end
			end
			if T.update(s) ~= nil then ends = ends + 1 end
		end
		clock = F + 30
		if ends ~= 1 then return ends .. " recoveries" end
		local l = T.lines()
		local text = ""
		for _, c in ipairs(l[#l]) do text = text .. c[1] end
		return short(text)
	end
	eq("キュービー: 必殺技", qbee("SP", 1), "Wake-up SP 0t")
	eq("キュービー: 通常技", qbee("BTN", 1), "Wake-up LP 0t")
	eq("キュービー: 立った Tick の押しは 1 Tick 早い", qbee("SP", 0), "Wake-up SP -1t")
end

print("[7] 投げ、ダークフォース、ジャンプ、押しの無い必殺技")
eq("通常投げ: 必殺技の状態で始まるが、ボタンで書く", run({ kind = "Guard", at = { [1] = { "BTN", HP } }, each = function(s, n)
	if n >= 1 then set(s, 0x02000E00) s.opp05 = 0x06 end
end }), "Guard HP 0t")
eq("  R で投げが出たなら、それが最速", run({ kind = "Guard", at = { [0] = { "BTN", HP } }, each = function(s, n)
	if n >= 0 then set(s, 0x02000E00) s.opp05 = 0x06 end
end }), "Guard HP 0t")
eq("コマンド投げで掴んだ Tick の状態 ($05 = 04) も、出ている", run({ kind = "Guard", at = { [0] = { "SP", HP } }, each = function(s, n)
	if n >= 0 then set(s, 0x02040E00) end
end }), "Guard SP 0t")
eq("投げられたあとも、遅れた押しを書く", run({ kind = "Wake-up", at = { [4] = { "BTN", LP } }, each = function(s, n)
	if n >= 2 then set(s, 0x02060A00) end
end }), "Wake-up LP +3t")
eq("ブロックに見えなかった必殺技は SP", run({ kind = "Guard", at = { [0] = { "BTN", HP } }, each = function(s, n)
	if n >= 0 then set(s, 0x02000E00) end
end }), "Guard SP 0t")
eq("ダークフォース", run({ kind = "Guard", at = { [1] = { "BTN", LP + LK } }, each = function(s, n)
	if n >= 1 then set(s, 0x02001600) end
end }), "Guard DF 0t")
eq("LP + HK はダークフォースではない", run({ kind = "Guard", at = { [-1] = { "BTN", LP + HK } } }), "Guard HK -2t")
eq("ジャンプしただけ: 行は出ない", run({ kind = "Wake-up", at = { [6] = { "BTN", HK } }, each = function(s, n)
	if n >= 1 then set(s, 0x02000600) s.air = n >= 4 end
end }), "no line")
eq("早い必殺技のあとジャンプ", run({ kind = "Wake-up", at = { [-2] = { "SP", LP } }, each = function(s, n)
	if n >= 1 then set(s, 0x02000600) s.air = n >= 4 end
end }), "Wake-up SP -2t")
eq("空中復帰の落下は、ジャンプに数えない", run({ kind = "Air", at = { [3] = { "BTN", LP } }, each = function(s, n)
	s.air = true
	if n >= 0 then set(s, 0x02000600) s.attack = n >= 3 end
end }), "Air LP +2t")
do
	local function poke(from)
		return run({ kind = "Wake-up", at = {}, each = function(s, n)
			if n >= from then set(s, 0x02000E00) end
		end })
	end
	eq("押しの無い必殺技 (ダミーの Character Specific)", poke(0), "Wake-up SP 0t")
	eq("  2 Tick 遅れ", poke(2), "Wake-up SP +2t")
	eq("完成の次の Tick に状態が変わる必殺技は、出ている", run({ kind = "Wake-up", refuse = true, at = { [0] = { "SP", LP } },
		each = function(s, n) if n >= 1 then set(s, 0x02000E00) end end }), "Wake-up SP 0t")
end

eq("$140 が 0 でも、$1A7 が数えていれば起き上がり", run({ kind = "Hit", at = { [0] = { "SP", LP } }, each = function(s, n)
	if n < 0 then s.s1a7 = 27 end
end }), "Wake-up SP 0t")

print("[8] 当たり、ガード、ガードキャンセル、プッシュブロック")
eq("リバーサル Tick に当たっても、遅れた押しを書く", run({ kind = "Wake-up", hit = 0, at = { [2] = { "SP", LP } } }), "Wake-up SP +2t")
eq("  通常技も", run({ kind = "Wake-up", hit = 0, at = { [2] = { "BTN", LP } } }), "Wake-up LP +1t")
eq("ガードしたら終わり: そのあとの押しは別の話", run({ kind = "Wake-up", guard = 0, at = { [3] = { "BTN", LP } } }), "no line")
eq("  ガードの前の押しは書く", run({ kind = "Wake-up", guard = 2, at = { [-2] = { "SP", LP } } }), "Wake-up SP -2t")
eq("プッシュブロックの受付中の押しは数えない", run({ kind = "Guard", at = { [-5] = { "BTN", LP } }, each = function(s, n)
	if n <= -4 then s.pb = 5 end
end }), "no line")
eq("  受付の最後の Tick は、更新のあと 0 と読める", run({ kind = "Guard", at = { [-5] = { "BTN", LP } }, each = function(s, n)
	if n <= -6 then s.pb = -5 - n end
end }), "no line")
eq("  その次の Tick からは数える", run({ kind = "Guard", at = { [-4] = { "BTN", LP } }, each = function(s, n)
	if n <= -6 then s.pb = -5 - n end
end }), "Guard LP -5t")
eq("ガードキャンセルの受付中の必殺技は数えない", run({ kind = "Guard", at = { [-5] = { "SP", LP } }, each = function(s, n)
	if n <= -4 then s.gc = 5 end
end }), "no line")
do
	-- A guard cancel leaves the stun without the mark, then a normal.
	T.reset()
	for i = 1, 40 do
		local s = snapshot({ t = clock + i })
		if i < 20 then set(s, 0x02020200) s.s140 = 2 elseif i < 35 then set(s, 0x02000E00) end
		if i == 20 or i == 38 then s.edge = LP end
		T.update(s)
	end
	clock = clock + 40
	eq("ガードキャンセル: 行は出ない", #T.lines(), 1)
	-- Q-Bee's too: only her wake-up ends without the mark.
	for i = 1, 40 do
		local s = snapshot({ t = clock + i, char = 0x0C })
		if i < 20 then set(s, 0x02020200) s.s140 = 2 elseif i < 35 then set(s, 0x02000E00) end
		if i == 20 or i == 28 then s.edge = LP end
		T.update(s)
	end
	clock = clock + 40
	eq("  キュービーも", #T.lines(), 1)
end

-- ---------------------------------------------------------------------------
print("[9] 行の見た目と、出す場所")
do
	local function text(l) local s = "" for _, c in ipairs(l) do s = s .. c[1] end return s end
	local function colour_at(l, col)
		local n = 0
		for _, c in ipairs(l) do
			if col <= n + #c[1] then return c[2] end
			n = n + #c[1]
		end
	end
	T.reset()
	G({ kind = "Wake-up", at = { [-3] = { "SP", LP }, [-1] = { "BTN", HP } } })
	G({ kind = "Guard", at = { [3] = { "BTN", MP } } })
	G({ kind = "Hit", at = { [0] = { "SP", HK } } })
	G({ kind = "Throw", at = { [-9] = { "SP", LP } } })
	G({ kind = "Air", at = { [12] = { "BTN", LK } } })
	local L = T.lines()
	eq("見出し", text(L[1]),             "Reversal P1    early|late")
	eq("早い必殺技と、後ろの連打", text(L[2]), "Wake-up SP   ....P.P|.......  -3t")
	eq("遅い通常技", text(L[3]),         "Guard   MP   .......|.P.....  +2t")
	eq("ちょうど", text(L[4]),           "Hit     SP   .......K.......   0t")
	eq("帯より早い", text(L[5]),         "Throw   SP   <......|.......  -9t")
	eq("帯より遅い", text(L[6]),         "Air     LK   .......|......> +11t")
	eq("見出しの | は、帯の真ん中の上", text(L[1]):find("|", 1, true), text(L[3]):find("|", 1, true))
	eq("見た押しは強さの色 (LP)", colour_at(L[2], 18), "#00CAFF")
	eq("  ほかの押しは灰色", colour_at(L[2], 20), "#999999")
	eq("0t は緑", colour_at(L[4], 33), "#00FF00")
	eq("2 Tick までは黄色", colour_at(L[3], 33), "#FFFF00")
	eq("それより外は赤", colour_at(L[2], 33), "#FF0000")
	local widest = 0
	for _, l in ipairs(L) do widest = math.max(widest, #text(l)) end
	eq("いちばん長い行は 33 文字", widest, 33)

	local drawn, boxes = {}, {}
	gui = { text = function(x, y, s, c) drawn[#drawn + 1] = { x, y, s, c } end,
	        box = function(...) boxes[#boxes + 1] = { ... } end }
	T.draw(21, 37)
	eq("箱は文字を囲む", table.concat({ boxes[1][1], boxes[1][2], boxes[1][3], boxes[1][4] }, ","),
		table.concat({ 19, 36, 21 + 33 * 4 + 1, 37 + 6 * 8 }, ","))
	eq("見出しは箱の左上", table.concat({ drawn[1][1], drawn[1][2] }, ","), "21,37")
	eq("PB Stats の右に置いても、GC Command Trace (x 208) に重ならない", 74 + 33 * 4 + 1 < 208, true)
	for _, d in ipairs(drawn) do
		if type(d[1]) ~= "number" or type(d[3]) ~= "string" or type(d[4]) ~= "string" then
			eq("gui.text の引数", tostring(d[3]) .. "/" .. tostring(d[4]), "text/colour")
		end
	end
	for _ = 1, 9 do G({ kind = "Hit", at = { [1] = { "BTN", LP } } }) end
	eq("残すのは 6 行と見出し", #T.lines(), 7)
end

-- ---------------------------------------------------------------------------
print("[10] ゲームのメモリから、1 Tick に 1 回")
local tick_fn = nil
globals.truth = { ticker = { subscribe = function(_, fn) assert(tick_fn == nil, "2 回目の購読") tick_fn = fn end } }
local function wb(a, v) ram[a] = v end
local function ww(a, v) wb(a, math.floor(v / 0x100)) wb(a + 1, v % 0x100) end
local function wd(a, v) ww(a, math.floor(v / 0x10000)) ww(a + 2, v % 0x10000) end
-- A guard, then LP + the motion on the Tick n against R, on the side at base.
local function play(base, n, stop_at)
	wb(base + 0x382, 0x05)
	for i = -20, 16 do
		if i == stop_at then return end
		clock = clock + 1
		frame = frame + 1
		wd(base + 4, (i < -1) and 0x02020200 or (i == -1) and MARK or (n >= 0 and i >= n) and 0x02000E00 or 0x02000000)
		wb(base + 0x140, (i < 0) and 0x02 or 0)
		ww(base + 0x126, (i == n) and LP or 0)
		wb(base + 0x300 + 3 * 8, (i == n) and 0 or 4)
		wb(base + 0x304 + 3 * 8, 9)
		tick_fn(clock)
	end
end
local function last_line()
	local l = T.lines()
	if #l < 2 then return "no line" end
	local s = ""
	for _, c in ipairs(l[#l]) do s = s .. c[1] end
	return short(s)
end
do
	T.registerStart()
	T.registerStart()
	eq("購読は 1 回", tick_fn ~= nil, true)
	T.reset()
	play(0xFF8400, -2)
	eq("P1", last_line(), "Guard SP -2t")
	play(0xFF8800, 0)
	eq("P1 を見ているとき、P2 のリバーサルは出ない", #T.lines(), 2)
	globals.options.reversal_trainer = 3
	play(0xFF8800, 0)
	eq("P2 に変えると、行は消えて P2 のもの", #T.lines() .. " " .. last_line(), "2 Guard SP 0t")
	play(0xFF8800, 1, 1)
	T.discard()
	eq("ステートの復元: 終わった行は残る", #T.lines(), 2)
	play(0xFF8800, 3)
	eq("  途中のものは捨てて、次から数える", #T.lines() .. " " .. last_line(), "3 Guard SP +3t")
	play(0xFF8800, 5, 2)
	clock = clock + 7
	wd(0xFF8804, 0x02000E00)
	tick_fn(clock)
	eq("Tick が飛んだら、途中のものは捨てる", #T.lines(), 3)
	-- The charge's own test needs the lever as commands read it ($12B), and a
	-- throw's the other side's state.
	T.reset()
	wb(0xFF8800 + 0x300 + 7 * 8, 4)
	wb(0xFF8800 + 0x12B, 0x01) wb(0xFF8800 + 0x123, 0x02)
	for i = -20, 14 do
		clock = clock + 1
		wd(0xFF8804, (i < -1) and 0x02020200 or (i == -1) and MARK or 0x02000000)
		ww(0xFF8800 + 0x126, (i == -4) and LP or 0)
		if i == -4 then wb(0xFF8800 + 0x300 + 7 * 8, 0) wb(0xFF8800 + 0x12B, 0x02) wb(0xFF8800 + 0x123, 0x01) end
		tick_fn(clock)
	end
	eq("溜めのレバーは $12B から読む", last_line(), "Hit SP -4t")
	for i = -20, 14 do
		clock = clock + 1
		wd(0xFF8804, (i < -1) and 0x02020200 or (i == -1) and MARK or (i >= 1) and 0x02000E00 or 0x02000000)
		wb(0xFF8405, (i >= 1) and 0x06 or 0x00)
		ww(0xFF8800 + 0x126, (i == 1) and 0x0400 or 0)
		tick_fn(clock)
	end
	wb(0xFF8405, 0)
	eq("投げは、相手の $05 で見分ける", last_line(), "Hit HP 0t")
	globals.match_running = function() return false end
	tick_fn(clock + 1)
	eq("試合が終わると消える", #T.lines(), 1)
	globals.match_running = nil
	play(0xFF8800, 0)
	globals.options.reversal_trainer = 1
	tick_fn(clock + 1)
	eq("OFF: 何も持たず、描かない", #T._rows() .. " " .. #T.lines(), "0 0")
	local reads = 0
	local rb = memory.readbyte
	memory.readbyte = function(a) reads = reads + 1 return rb(a) end
	tick_fn(clock + 2)
	memory.readbyte = rb
	eq("OFF: メモリも読まない", reads, 0)
end

print("[11] ログ: Knockdown Logger が ON のとき、復帰の前後を書く")
do
	globals.options.reversal_trainer = 2
	globals.options.knockdown_logger_enable = true
	T.reset()
	play(0xFF8400, -2)
	play(0xFF8400, 1)
	eq("復帰ごとに 1 行", #T._pending(), 2)
	local row = T._row_text(T._pending()[1])
	eq("種類と、トレーナーが出した行", row:match('"kind": "(.-)"') .. " " .. row:match('"line": "(.-)"'), "Guard SP -2t")
	local n = select(2, row:gsub("%[%d+, ", ""))
	eq("前後 14 Tick ずつ", n, 29)
	eq("押しの Tick に、エッジと落ちたブロック", row:find('"0100", "0000", "0", "02020200"', 1, true) ~= nil
		and row:find('"318:00.00.09.00"', 1, true) ~= nil, true)
	local wrote, mode = {}, {}
	local real_open = io.open
	io.open = function(p, m)
		mode[#mode + 1] = p .. " " .. m
		return { write = function(_, s) wrote[#wrote + 1] = s end, close = function() end }
	end
	frame = 1000
	T.registerAfter()
	T.registerAfter()
	play(0xFF8400, 0)
	frame = 2000
	T.registerAfter()
	io.open = real_open
	eq("起動ごとに新しいファイル、そのあとは追記", table.concat(mode, " / "),
		"reversal_logs/reversal_trainer.jsonl w / reversal_logs/reversal_trainer.jsonl a")
	eq("見出しが 1 行、復帰が 3 行", #wrote, 4)
	local arch = slurp("../analysis/archive_logs.py")
	eq("archive_logs.py が退避する", arch:find('"reversal_trainer.jsonl"', 1, true) ~= nil, true)
	globals.options.knockdown_logger_enable = false
end

print("[12] フックの中のエラー: ゲームは止めず、表示で知らせる")
do
	local U = dofile("reversalTrainer.lua")
	tick_fn = nil
	U.registerStart()
	local rd = memory.readdword
	memory.readdword = function() error("boom") end
	eq("購読した関数は、エラーを外へ出さない", pcall(tick_fn, 1), true)
	memory.readdword = rd
	local said = nil
	gui = { text = function(_, _, s) said = s end, box = function() end }
	U.draw(21, 37)
	eq("画面に理由", said ~= nil and said:find("Reversal Trainer stopped", 1, true) ~= nil and said:find("boom", 1, true) ~= nil, true)
end

print("[13] つなぎ込み: 設定、メニュー、マスタースクリプト")
do
	local shipped = dofile("config.lua").default_training_settings
	eq("出荷時は OFF", shipped.reversal_trainer, 1)
	local menu_src = slurp("menu.lua")
	local at = menu_src:find('list_menu_item("Reversal Trainer", training_settings, "reversal_trainer", { "Off", "P1", "P2" }, 1,', 1, true)
	eq("メニュー: Off / P1 / P2", at ~= nil, true)
	eq("  Seq. Command Trainer の次", (menu_src:find("_ct_item,", 1, true) or 0) < (at or 0)
		and (at or 0) < (menu_src:find('"Show Frame Trap Trainer"', 1, true) or 0), true)
	local master = slurp("vsav_training_master_script.lua")
	for _, w in ipairs({ 'require "./scripts/reversalTrainer"', "reversalTrainerModule.registerStart()",
	                     "reversalTrainerModule.registerAfter()", "reversalTrainerModule.discard()",
	                     "pcall(reversalTrainerModule.draw," }) do
		eq("マスター: " .. w, master:find(w, 1, true) ~= nil, true)
	end
end

if fails == 0 then print("\nreversal_trainer: 全て通過") else print("\nreversal_trainer: " .. fails .. " 件 NG") os.exit(1) end
