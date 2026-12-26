-- UNBLOCKABLE (scripts/unblockable.lua, 2026-12-24).
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_unblockable.lua
--
--   [1] getting up, and [2] in the middle of a round: an attack that is one to
--       the guard test for some of its Ticks, every Tick it can hit on, both
--       orders of update. Back held all the time: the word is up exactly when
--       the hit was not guarded. Never held: exactly when no lever would have
--       guarded it
--   [3] back held only a part of the time, a move of one's own, the wrong
--       height, in the air
--   [4] the hit type that is guarded at no height
--   [5] guarding, at the right height, and hit all the same
--   [6] what strikes: a body, a clone, an object; either side, both at once
--   [7] how long the word stays: a combo leaves it, the next hit, guard or
--       throw decides anew
--   [8] a stun that ends without the mark (Q-Bee's wake-up); what was passed in
--       the stun counts for nothing; what cannot be read shows nothing
--   [9] off, no match, a state load
--   [10] where the word is drawn
--   [11] the log, and the archive
--   [12] an error in a hook ends the readout, not the hook
--   [13] the hook-up: menu, config, master script, one hook on the address
--
-- THE GAME HERE is a small model with rules of its own, written from
-- VSAV_MEMORY_NOTES section 7: the two updates in the order given, the guard
-- test and the guard pose inside the update of the one to be hit, the contact
-- after both. autoguard.lua and tickDataVsav.lua are the real ones.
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

local ram, reg, hook = {}, {}, {}
local function rb(a) return ram[a] or 0 end
local function rw(a) return rb(a) * 0x100 + rb(a + 1) end
local function rd(a) return rw(a) * 0x10000 + rw(a + 2) end
memory = {
	readbyte = rb, readword = rw, readdword = rd,
	readwordsigned = function(a) local v = rw(a) return v >= 0x8000 and v - 0x10000 or v end,
	writebyte = function(a, v) ram[a] = v end,
	registerexec = function(pc, fn) hook[pc] = fn end,
	getregister = function(r) return reg[r] end,
}
local function wb(a, v) ram[a] = v end
local function ww(a, v) wb(a, math.floor(v / 0x100) % 0x100) wb(a + 1, v % 0x100) end
local function wd(a, v) ww(a, math.floor(v / 0x10000)) ww(a + 2, v % 0x10000) end
local frame = 0
emu = { framecount = function() return frame end }
local tick_fn = nil
globals = {
	options = { display_unblockable = true },
	truth = { ticker = { subscribe = function(_, fn) assert(tick_fn == nil, "2 回目の購読") tick_fn = fn end } },
}
package.loaded["./scripts/debugKnockdown"] = {}
dofile("autoguard.lua")
package.loaded["./scripts/autoguard"] = autoguardModule
package.loaded["./scripts/tickDataVsav"] = dofile("tickDataVsav.lua")
local U = dofile("unblockable.lua")
package.loaded["./scripts/unblockable"] = U
U.registerStart()
U.registerStart()

local words
gui = { text = function(x, y, s, c) words[#words + 1] = { x = x, y = y, s = s, c = c } end }
local function drawn() words = {} U.draw() return words end
local function shown()
	local w = drawn()
	return (#w == 0) and "-" or w[1].s .. (#w > 1 and " x" .. #w or "")
end

local P1, P2, CLONE, OBJECT = 0xFF8400, 0xFF8800, 0xFF8C00, 0xFF9400
local MARK, NEUTRAL, STUN = 0x02020400, 0x02000000, 0x02020200
local MID, LOW, HIGH, NO_GUARD = 0x05, 0x02, 0x2C, 0x2D   -- +$17 of the box entry
-- A cel: +$17 with bit 7 clear is an attack to the guard test, +$0A its box.
local TBL, cels = 0x200000, {}
local function cel(threat, kind)
	local key = (threat and "t" or "s") .. (kind or "")
	if cels[key] == nil then
		local n = 0
		for _ in pairs(cels) do n = n + 1 end
		local a = 0x100000 + n * 0x40
		cels[key] = a
		wb(a + 0x01, 0x80) wb(a + 0x17, threat and 0 or 0x80)
		if kind ~= nil then
			wb(a + 0x0A, 0x20 + n)
			ww(TBL + (0x20 + n) * 32 + 4, 0x20) wb(TBL + (0x20 + n) * 32 + 0x17, kind)
		end
	end
	return cels[key]
end

local clock = 0
local kept = {}                    -- the $140 a contact leaves for the next Tick
local function setup(char1, char2)
	for a in pairs(ram) do if a >= 0xFF0000 then ram[a] = nil end end
	kept = {}
	U.reset()
	for i, b in ipairs({ P1, P2 }) do
		wd(b + 0x8C, TBL) wd(b + 0x1C, cel(false)) wb(b + 0x382, i == 1 and (char1 or 0x04) or (char2 or 0x05))
		wd(b + 4, NEUTRAL)
	end
	wb(P1 + 0x70, 0) wb(P2 + 0x70, 1)
	ww(P1 + 0x10, 0x180) ww(P2 + 0x10, 0x1A0) ww(P1 + 0x14, 40) ww(P2 + 0x14, 40)
	ww(0xFF8290, 0x100) ww(0xFF8294, 16)
end

-- What the attacker shows: "threat" / "silent" with a hit type, "none".
local function show(b, how, kind)
	wd(b + 0x1C, how == "none" and cel(false) or cel(how == "threat", kind or MID))
	if b < CLONE then wb(b + 0x105, how == "none" and 0 or 1) end
end
-- An object of z's in the first slot; nil takes it away.
local function object(z, how, kind)
	wb(OBJECT, how and 1 or 0) wb(OBJECT + 1, 1) wb(OBJECT + 0x70, rb(z + 0x70)) ww(OBJECT + 0x30, z % 0x10000)
	wd(OBJECT + 0x8C, TBL)
	if how then show(OBJECT, how, kind) end
end

-- 0x0276A6, from the notes: an object at any distance; the body with $105 on,
-- and not from the ground on someone in the air. (All in range here.)
local function test(me, foe)
	if rb(OBJECT) == 1 and rb(OBJECT + 0x70) ~= rb(me + 0x70) and rb(rd(OBJECT + 0x1C) + 0x17) < 0x80 then return true end
	if rb(foe + 0x105) == 0 or rb(rd(foe + 0x1C) + 0x17) >= 0x80 then return false end
	return rb(foe + 0x38) ~= 0 or rb(me + 0x38) == 0
end
-- The guard pose of someone who can act. lever: 4 back, 1 down and back, 5
-- nothing. Asked for while the test passes it is taken; after that it runs on
-- (02 / 06) for `last` Ticks, or until the next Tick with the lever straight to
-- a side, which walks.
local running = 0
local function stand(d, z, lever, last)
	wb(d + 0x12B, lever == 4 and 1 or lever == 1 and 5 or 0)
	local s6, s7 = rb(d + 6), rb(d + 7)
	if lever ~= 5 and test(d, z) then
		s6, s7 = 0x0C, lever == 1 and 4 or 0
		wb(d + 0x121, lever == 1 and 1 or 0)
	elseif s6 == 0x0C and (s7 == 0 or s7 == 4) then
		s7, running = s7 + 2, last
	elseif s6 == 0x0C and lever ~= 4 and running > 1 then
		running = running - 1
	else
		s6, s7 = lever == 4 and 0x04 or 0, 0
		wb(d + 0x121, 0)
	end
	wd(d + 4, NEUTRAL + s6 * 0x100 + s7)
end
-- The contact: guarded in the pose, or on from a guard whatever the lever
-- (0x0182F2 asks the stun's cel, not Back), at the height the hit asks for. $140 follows on the next Tick.
local function contact(by, d, through)
	reg["m68000.a6"], reg["m68000.a1"] = by, d
	hook[0x018230]()
	local kind = rb(TBL + rb(rd(by + 0x1C) + 0x0A) * 32 + 0x17)
	local crouch = rb(d + 0x121) ~= 0
	local on = (rb(d + 5) == 0 and rb(d + 6) == 0x0C) or (rb(d + 5) == 2 and rb(d + 0x54) == 0xFF)
	local guarded = on and not through and kind ~= NO_GUARD
		and not (kind == LOW and not crouch) and not (kind == HIGH and crouch)
	wb(d + 0x54, guarded and 0xFF or kind)
	wd(d + 4, 0x02020000)
	kept[d] = guarded and (rb(d + 0x38) ~= 0 and 0x12 or 0x02) or 0
	return guarded
end
-- One Tick: the updates of the two in the order given, the contact, the ticker.
-- o.z / o.d: what the two updates do. o.hit: what strikes d, or true for z;
-- o.also: and then this.
local function tick(z, d, o)
	clock, frame = clock + 1, frame + 1
	for _, b in ipairs(o.z_first and { z, d } or { d, z }) do
		reg["m68000.a6"] = b
		hook[U.PC]()
		if kept[b] ~= nil then wb(b + 0x140, kept[b]) kept[b] = nil end
		if b == z then if o.z then o.z() end elseif o.d then o.d() end
	end
	local guarded = nil
	if o.hit then
		guarded = contact(o.hit == true and z or o.hit, d, o.through)
		if o.also then contact(o.also, d) end
	end
	tick_fn(clock)
	return guarded
end

-- An attack of z's over d: from Tick 0 it is out, one to the test before Tick
-- `ends`, and it hits on `at`. d gets up and can act from `free` (nil: it could
-- all along). order: which update comes first ("d", "z", or z first from that
-- Tick on). Returns the word, and whether the hit was guarded.
local function attack(z, d, o)
	local guarded
	for n = -14, o.at do
		local z_first = o.order == "z" or (type(o.order) == "number" and n >= o.order)
		guarded = tick(z, d, {
			z_first = z_first,
			z = function() show(z, n < 0 and "none" or n < o.ends and "threat" or "silent", o.kind) end,
			d = function()
				if o.free ~= nil and n < o.free then
					wb(d + 0x12B, o.lever == 4 and 1 or o.lever == 1 and 5 or 0)
					wd(d + 4, n < o.free - 1 and STUN or MARK)
				else
					stand(d, z, o.lever, o.last or 5)
				end
			end,
			hit = n == o.at,
		})
	end
	return shown(), guarded
end

-- ---------------------------------------------------------------------------
-- Every case against the two rules at the top. What no lever would have guarded:
-- the most a pose can give is down and back held, on the longest pose there is.
local function sweep(name, list)
	local n, bad, up, guards = 0, 0, 0, 0
	for _, o in ipairs(list) do
		setup()
		local word, guarded = attack(P1, P2, o)
		local want
		if o.lever == 5 then
			setup()
			local _, could = attack(P1, P2, { free = o.free, ends = o.ends, at = o.at, order = o.order, lever = 1, last = 9 })
			want = not could
		else
			want = not guarded
		end
		n = n + 1
		if word == "Unblockable" then up = up + 1 end
		if guarded then guards = guards + 1 end
		if (word == "Unblockable") ~= want then
			bad = bad + 1
			if bad < 6 then
				print(string.format("  NG free %s ends %d at %d order %s lever %d last %s -> %s, guarded %s", tostring(o.free), o.ends,
					o.at, tostring(o.order), o.lever, tostring(o.last), word, tostring(guarded)))
			end
		end
	end
	eq(name .. ": 合った数", (n - bad) .. "/" .. n, n .. "/" .. n)
	eq("  文字が出た回、ガードした回、どちらでもない回がある", up > n / 10 and guards > n / 10 and up + guards < n, true)
end

print("[1] 起き上がり")
do
	local list = {}
	for _, lever in ipairs({ 4, 1, 5 }) do for free = 0, 9 do for at = free, 9 do
		for _, order in ipairs({ "d", "z", 1, 4, 5, 6, 8 }) do
			list[#list + 1] = { free = free, ends = 5, at = at, order = order, lever = lever, last = 5 + (free + at) % 4 }
		end
	end end end
	sweep("動けるようになる Tick × 当たる Tick × 更新の順番 × レバー", list)
	setup()
	eq("変わり目の Tick に動ける: 相手が後なら、まだ通る", (attack(P1, P2, { free = 5, ends = 5, at = 5, order = "d", lever = 5 })), "-")
	setup()
	eq("  相手が先なら、もう通らない", (attack(P1, P2, { free = 5, ends = 5, at = 5, order = "z", lever = 5 })), "Unblockable")
end

print("[2] 立ち回り: ずっと動けていた相手に")
do
	local list = {}
	for _, lever in ipairs({ 4, 1, 5 }) do for _, ends in ipairs({ 0, 1, 3 }) do for at = 0, ends + 13 do
		for _, order in ipairs({ "d", "z", 1, 3 }) do for last = 5, 8 do
			list[#list + 1] = { ends = ends, at = at, order = order, lever = lever, last = last }
		end end
	end end end
	sweep("攻撃と見なされる長さ × 当たる Tick × 更新の順番 × レバー × 構えの長さ", list)
	-- The three ways, by name.
	setup()
	eq("構えを取らせないまま、出た Tick に当たる (絡め魂、閻魔石の間合い)", (attack(P1, P2, { ends = 0, at = 0, order = "z", lever = 5 })), "Unblockable")
	setup()
	eq("← を入れっぱなしでも、構えが解けて当たる (天雷破の鉄球)", (attack(P1, P2, { ends = 3, at = 5, order = "z", lever = 4 })), "Unblockable")
	setup()
	eq("  その Tick なら、↙ ではガードになる", (attack(P1, P2, { ends = 3, at = 5, order = "z", lever = 1 })), "-")
	setup()
	eq("  後ろを入れていなければ、出さない", (attack(P1, P2, { ends = 3, at = 5, order = "z", lever = 5 })), "-")
end

print("[3] 後ろを離した、自分の技、高さ、空中")
do
	-- The pose at the last pass, then: what the side does until it is hit, three
	-- Ticks later. The body's cel is silent from there.
	local function after(does, kind)
		setup()
		for _ = 1, 14 do tick(P1, P2, { d = function() stand(P2, P1, 5, 5) end }) end
		tick(P1, P2, { z_first = true, z = function() show(P1, "threat", kind) end, d = function() stand(P2, P1, 4, 5) end })
		local guarded
		for n = 1, 3 do
			guarded = tick(P1, P2, { z_first = true, z = function() show(P1, "silent", kind) end, d = function() does(n) end, hit = n == 3 })
		end
		return shown() .. " " .. tostring(guarded)
	end
	eq("後ろを入れっぱなし", after(function() stand(P2, P1, 4, 5) end), "Unblockable false")
	eq("1 Tick 離した", after(function(n) stand(P2, P1, n == 2 and 5 or 4, 5) end), "- false")
	eq("当たる Tick に離した", after(function(n) stand(P2, P1, n == 3 and 5 or 4, 5) end), "- false")
	eq("  ↓ だけにした", after(function(n) stand(P2, P1, n == 3 and 5 or 4, 5) if n == 3 then wb(P2 + 0x12B, 4) end end), "- false")
	eq("途中で技を出した", after(function(n) stand(P2, P1, 4, 5) if n > 1 then wd(P2 + 4, 0x02000A00) wb(P2 + 0x105, 1) end end), "- false")
	eq("途中で跳んだ", after(function(n) stand(P2, P1, 4, 5) if n > 1 then wd(P2 + 4, 0x02000600) end end), "- false")
	eq("  Auto Guard ならレバーは要らない", after(function(n) wb(P2 + 0x3B2, 1) stand(P2, P1, 5, 5) if n > 1 then wd(P2 + 4, NEUTRAL) end end), "Unblockable false")
	-- In the pose, and the height was wrong: nothing unblockable about it.
	for _, c in ipairs({ { 4, LOW, "- false" }, { 1, LOW, "- true" }, { 1, HIGH, "- false" }, { 4, HIGH, "- true" } }) do
		setup()
		local word, guarded = attack(P1, P2, { ends = 9, at = 3, order = "z", lever = c[1], kind = c[2] })
		eq((c[2] == LOW and "下段" or "中段") .. "に " .. (c[1] == 4 and "←" or "↙"), word .. " " .. tostring(guarded), c[3])
	end
	-- An attack of its own reaches out: hit from farther than the test looks.
	setup()
	for n = 1, 20 do
		tick(P1, P2, { z = function() show(P1, "silent") end, d = function() wd(P2 + 4, 0x02000A00) wb(P2 + 0x105, 1) end, hit = n == 20 })
	end
	eq("自分の技を出している間に、判定の外から当たった", shown(), "-")
	-- In the air. by: what strikes; it is as the body would be.
	local function in_air(z_air, ac, free, by)
		setup()
		wd(CLONE + 0x8C, TBL)
		for n = 1, 20 do
			tick(P1, P2, {
				z = function()
					if by == OBJECT then object(P1, "silent") else show(by or P1, "silent") end
					wb((by or P1) + 0x38, z_air) wb((by or P1) + 0xAC, ac)
				end,
				d = function() wb(P2 + 0x38, 1) wd(P2 + 4, n < free and STUN or 0x02000600) end,
				hit = n == 20 and (by or P1),
			})
		end
		return shown()
	end
	eq("空中: 動けるようになってから 1 度も通っていない", in_air(1, 0, 15), "Unblockable")
	eq("  地上からの攻撃 (もともと空中ではガードできない)", in_air(0, 0, 15), "-")
	eq("  地上からでも $AC が立っていれば判定どおり", in_air(0, 1, 15), "Unblockable")
	eq("  地上の分身", in_air(0, 0, 15, CLONE), "-")
	eq("  飛び道具は、どこにあっても判定どおり", in_air(0, 0, 15, OBJECT), "Unblockable")
	eq("  前に通ったことがあれば出さない", in_air(1, 0, 1), "-")
end

print("[4] 高さに関係なくガードできない種類 (ウォータージェイル)")
do
	for _, lever in ipairs({ 5, 4, 1 }) do
		setup()
		local word, guarded = attack(P1, P2, { ends = 9, at = 3, order = "z", lever = lever, kind = NO_GUARD })
		eq("レバー " .. lever, word .. " " .. tostring(guarded), "Unblockable false")
	end
	setup()
	for n = 1, 6 do
		tick(P1, P2, { z = function() object(P1, "threat", NO_GUARD) end, d = function() wb(P2 + 0x38, 1) wd(P2 + 4, 0x02000600) end, hit = n == 6 and OBJECT })
	end
	eq("空中の相手に", shown(), "Unblockable")
	-- Out of the stun of a guard, and in a combo.
	setup()
	attack(P1, P2, { ends = 9, at = 3, order = "z", lever = 4 })
	tick(P1, P2, { z = function() object(P1, "threat", NO_GUARD) end })
	tick(P1, P2, { hit = OBJECT })
	eq("ガード硬直の中で", shown(), "Unblockable")
	setup()
	for n = 1, 6 do
		tick(P1, P2, { z = function() object(P1, "threat", n == 6 and NO_GUARD or MID) end, hit = n == 6 and OBJECT,
			d = function() wb(P2 + 0x38, 1) wd(P2 + 4, 0x02020000) wb(P2 + 0x54, 0xFF) wb(P2 + 0x140, 0x12) end })
	end
	eq("  空中ガードの硬直の中で", shown(), "Unblockable")
	setup()
	attack(P1, P2, { ends = 9, at = 3, order = "z", lever = 5 })
	tick(P1, P2, { z = function() object(P1, "threat", NO_GUARD) end })
	tick(P1, P2, { hit = OBJECT })
	eq("コンボの中では、もともとガードできない", shown(), "-")
end

print("[5] 正しい高さでガードしていたのに当たった (理由が ROM で読めていない攻撃)")
do
	local function through(lever, kind, auto)
		setup()
		for n = 1, 4 do
			tick(P1, P2, { z_first = true, z = function() show(P1, "threat", kind) end, d = function() stand(P2, P1, lever, 5) wb(P2 + 0x3B2, auto or 0) end,
				hit = n == 4, through = true })
		end
		return shown()
	end
	eq("立ちガードで上段", through(4, MID), "Unblockable")
	eq("しゃがみガードで上段", through(1, MID), "Unblockable")
	eq("しゃがみガードで下段", through(1, LOW), "Unblockable")
	eq("立ちガードで下段", through(4, LOW), "-")
	eq("しゃがみガードで中段", through(1, HIGH), "-")
	eq("  Auto Guard は高さを見ない", through(1, HIGH, 1), "Unblockable")
	setup()
	for n = 1, 4 do
		tick(P1, P2, { z_first = true, z = function() show(P1, "threat") end, hit = n == 4, through = true,
			d = function() stand(P2, P1, 4, 5) if n == 4 then wd(P1 + 0x8C, 0) end end })
	end
	eq("  高さが読めなければ出さない", shown(), "-")
	-- The second hit, in the stun of a guard: with the lever as given.
	local function second(lever, kind, how)
		setup()
		attack(P1, P2, { ends = 9, at = 3, order = "z", lever = 4 })
		tick(P1, P2, { z = function() show(P1, "threat", kind) end, d = function() wb(P2 + 0x12B, lever == 5 and 0 or 1) end })
		if how then how() end
		return tostring(tick(P1, P2, { hit = true, through = true })) .. " " .. shown()
	end
	eq("ガード硬直の中で、後ろを入れたまま", second(4, MID), "false Unblockable")
	eq("  後ろを離していても、硬直の中はガードが続く", second(5, MID), "false Unblockable")
	eq("  高さが違った", second(4, LOW), "false -")
	eq("  後ろを離していて、高さも違った", second(5, LOW), "false -")
	eq("  空中のガード硬直", second(4, MID, function() wb(P2 + 0x38, 1) wb(P2 + 0x140, 0x12) end), "false -")
	eq("  ガードのあとの、別の硬直 ($140 がガードの値でない)", second(4, MID, function() wb(P2 + 0x140, 0x0A) end), "false -")
	eq("  投げられている間 ($05 が 02 でない)", second(4, MID, function() wb(P2 + 0x05, 0x04) end), "false -")
	-- The guard itself in there takes nothing up.
	setup()
	attack(P1, P2, { ends = 9, at = 3, order = "z", lever = 4 })
	tick(P1, P2, {})
	eq("  ガードを続ければ出ない", tostring(tick(P1, P2, { hit = true })) .. " " .. shown(), "true -")
	setup()
	attack(P1, P2, { ends = 9, at = 3, order = "z", lever = 4 })
	tick(P1, P2, { d = function() wb(P2 + 0x12B, 0) end })
	eq("  後ろを離してガードが続いても出ない", tostring(tick(P1, P2, { hit = true })) .. " " .. shown(), "true -")
end

print("[6] だれの攻撃か")
do
	for _, char in ipairs({ 0x00, 0x04, 0x0B, 0x0F }) do
		setup(char)
		eq(string.format("キャラ %02X", char), (attack(P1, P2, { free = 6, ends = 5, at = 7, order = "z", lever = 4 })), "Unblockable")
	end
	setup()
	eq("P2 が P1 に当てる", (attack(P2, P1, { free = 6, ends = 5, at = 7, order = "z", lever = 4 })), "Unblockable")
	eq("  P1 の上に出る", math.abs(drawn()[1].x + 22 - (0x180 - 0x100)) <= 1, true)
	setup()
	attack(P1, P2, { free = 6, ends = 5, at = 7, order = "z", lever = 4 })
	attack(P2, P1, { free = 6, ends = 5, at = 7, order = "z", lever = 4 })
	eq("両方に当たる", shown(), "Unblockable x2")
	-- What strikes is not the body: a clone or an object that the test does not
	-- take for an attack, while the body stands still.
	local function other(by, body, how, kind)
		setup()
		wd(CLONE + 0x8C, TBL)
		local guarded
		for n = 1, 16 do
			guarded = tick(P1, P2, {
				z_first = true,
				z = function()
					show(P1, body, MID)
					if by == OBJECT then object(P1, n >= 14 and how or nil, kind) else show(CLONE, n >= 14 and how or "none", kind) end
				end,
				d = function() stand(P2, P1, 4, 5) end,
				hit = n == 16 and by,
			})
		end
		return shown() .. " " .. tostring(guarded)
	end
	eq("分身 (ミラージュボディの初段)", other(CLONE, "none", "threat"), "Unblockable false")
	eq("  本体の攻撃が近ければガードできる", other(CLONE, "threat", "threat"), "- true")
	eq("攻撃と見なされない飛び道具 (チアー＆ファイアの 2 段目から)", other(OBJECT, "none", "silent"), "Unblockable false")
	eq("  ふつうの飛び道具はガードできる", other(OBJECT, "none", "threat"), "- true")
	eq("  下段の飛び道具を立ちで食らう", other(OBJECT, "none", "threat", LOW), "- false")
	-- Two on one Tick, the body's second.
	local function both(lever, body, kind, kept140)
		setup()
		wb(P2 + 0x140, kept140)
		for n = 1, 16 do
			tick(P1, P2, {
				z_first = true,
				z = function() show(P1, body, kind) object(P1, body) end,
				d = function() stand(P2, P1, lever, 5) end,
				hit = n == 16 and OBJECT, also = P1,
			})
		end
		return shown()
	end
	eq("同じ Tick に 2 つ当たる: 飛び道具がガード不能", both(5, "silent", MID, 0), "Unblockable")
	eq("  $140 に前のガードの値が残っていても", both(5, "silent", MID, 0x02), "Unblockable")
	eq("  飛び道具はガードして、本体が下段", both(4, "threat", LOW, 0x02), "-")
	setup()
	for _ = 1, 16 do tick(P1, P2, {}) end
	reg["m68000.a6"], reg["m68000.a1"] = P2, P2
	hook[0x018230]()
	wd(P2 + 4, 0x02020000)
	tick_fn(clock + 1)
	clock = clock + 1
	eq("自分自身は相手ではない", shown(), "-")
	reg["m68000.a6"] = CLONE
	hook[U.PC]()
	eq("分身の処理では何もしない", U.error, nil)
end

print("[7] 文字が残る間")
do
	local how = { free = 6, ends = 5, at = 6, order = "z", lever = 5 }
	local function out() wd(P2 + 4, NEUTRAL) end
	local function free_again()
		tick(P1, P2, { d = function() wd(P2 + 4, MARK) end })
		tick(P1, P2, { z = function() show(P1, "none") end, d = out })
	end
	setup()
	attack(P1, P2, how)
	eq("ガード不能で当たった", shown(), "Unblockable")
	for _ = 1, 200 do tick(P1, P2, { z = function() show(P1, "none") end }) end
	eq("硬直の間、ずっと残る", shown(), "Unblockable")
	tick(P1, P2, { z = function() show(P1, "threat") end, hit = true })
	eq("コンボの次の打撃でも残る", shown(), "Unblockable")
	free_again()
	for _ = 1, 50 do tick(P1, P2, {}) end
	eq("起き上がって動けるようになっても残る", shown(), "Unblockable")
	tick(P1, P2, { z_first = true, z = function() show(P1, "threat") end })
	tick(P1, P2, { hit = true })
	eq("次に、ガードできた攻撃が当たると消える", shown(), "-")
	setup()
	attack(P1, P2, how)
	free_again()
	tick(P1, P2, { z_first = true, z = function() show(P1, "threat") end, d = function() stand(P2, P1, 4, 5) end })
	eq("  ガードしても", tostring(tick(P1, P2, { hit = true, d = function() stand(P2, P1, 4, 5) end })) .. " " .. shown(), "true -")
	setup()
	attack(P1, P2, how)
	free_again()
	tick(P1, P2, { d = function() wd(P2 + 4, 0x02040000) end })
	eq("  投げられても", shown(), "-")
	setup()
	attack(P1, P2, how)
	free_again()
	tick(P1, P2, { z = function() show(P1, "silent") end, d = function() wb(P2 + 0x38, 1) end, hit = true })
	eq("  地上技を空中で食らっても", shown(), "-")
	-- A strike the game found and made nothing of: no stun, and $54 is an old one.
	setup()
	for _ = 1, 16 do tick(P1, P2, { z = function() show(P1, "silent") end }) end
	reg["m68000.a6"], reg["m68000.a1"] = P1, P2
	hook[0x018230]()
	tick_fn(clock + 1)
	clock = clock + 1
	eq("硬直にならなかった打撃では出さない", shown(), "-")
	setup()
	attack(P1, P2, how)
	free_again()
	for _ = 1, 16 do tick(P1, P2, { z = function() show(P1, "threat") end }) end
	hook[0x018230]()
	tick_fn(clock + 1)
	clock = clock + 1
	eq("  出ていた文字も消さない", shown(), "Unblockable")
end

print("[8] 目印の無い終わり、硬直の中、読めないとき")
do
	-- Q-Bee's wake-up: free with no mark, the test made in that same update.
	for _, c in ipairs({ { "threat", "-" }, { "silent", "Unblockable" } }) do
		setup()
		show(P1, c[1])
		tick(P1, P2, { d = function() wd(P2 + 4, STUN) end })
		tick(P1, P2, { z = function() show(P1, "silent") end, d = function() wd(P2 + 4, 0x02000002) end })
		tick(P1, P2, {})
		tick(P1, P2, { hit = true })
		eq("目印なし、動けるようになった Tick の判定が " .. c[1], shown(), c[2])
	end
	setup()
	show(P1, "silent")
	tick(P1, P2, { d = function() wd(P2 + 4, STUN) end })
	tick(P1, P2, { hit = true })
	eq("硬直の中の打撃だけでは出ない", shown(), "-")
	-- One Tick of a stun passing says nothing about the next.
	setup()
	show(P1, "threat")
	tick(P1, P2, { d = function() wd(P2 + 4, STUN) end })
	tick(P1, P2, { z = function() show(P1, "silent") end, d = function() wd(P2 + 4, MARK) end })
	tick(P1, P2, { d = function() wd(P2 + 4, NEUTRAL) end, hit = true })
	eq("硬直の間に判定が通っていても、数えない", shown(), "Unblockable")
	setup()
	for n = 0, 15 do
		tick(P1, P2, { z = function() wd(P1 + 0x1C, 0) wb(P1 + 0x105, 1) end, hit = n == 15,
			d = function() wd(P2 + 4, n == 0 and STUN or n == 1 and MARK or NEUTRAL) end })
	end
	eq("セルが読めなければ出さない", shown(), "-")
	setup()
	show(P1, "silent")
	for _ = 1, 8 do tick(P1, P2, {}) end
	tick(P1, P2, { hit = true })
	eq("見始めてから 9 Tick までは出さない", shown(), "-")
end

print("[9] OFF、試合の外、ステートの復元")
do
	local how = { free = 6, ends = 5, at = 7, order = "z", lever = 5 }
	setup()
	attack(P1, P2, how)
	globals.options.display_unblockable = false
	eq("OFF では描かない", shown(), "-")
	tick(P1, P2, {})
	globals.options.display_unblockable = true
	eq("  ON に戻しても、前の文字は出ない", shown(), "-")
	globals.options.display_unblockable = false
	attack(P1, P2, how)
	globals.options.display_unblockable = true
	eq("  OFF の間の打撃は数えない", shown(), "-")
	globals.options.display_unblockable = false
	attack(P1, P2, { ends = 9, at = 3, order = "z", lever = 5, kind = NO_GUARD })
	globals.options.display_unblockable = true
	tick(P1, P2, {})
	eq("  そのあとの Tick でも", shown(), "-")
	local real, calls = autoguardModule.guard_test, 0
	autoguardModule.guard_test = function(...) calls = calls + 1 return real(...) end
	globals.options.display_unblockable = false
	attack(P1, P2, how)
	globals.options.display_unblockable = true
	eq("  OFF の間は判定もしない", calls, 0)
	setup()
	attack(P1, P2, how)
	eq("  ON なら 1 人につき 1 Tick に 1 回", calls, 22 * 2)
	autoguardModule.guard_test = real
	setup()
	attack(P1, P2, how)
	U.reset()
	eq("ステートの復元で消える", shown(), "-")
	setup()
	attack(P1, P2, how)
	globals.match_running = function() return false end
	tick(P1, P2, {})
	globals.match_running = function() return true end
	eq("試合が終わると消える", shown(), "-")
	setup()
	eq("試合の間は出る", (attack(P1, P2, how)), "Unblockable")
	globals.match_running = nil
end

print("[10] 描く場所")
do
	setup()
	attack(P1, P2, { free = 6, ends = 5, at = 7, order = "z", lever = 5 })
	local w = drawn()[1]
	eq("当たった側の X の真ん中、頭の高さ、緑", w.x .. " " .. w.y .. " " .. w.c, (0x1A0 - 0x100 - 22) .. " " .. (239 - 40 + 16 - 85) .. " #00FF00")
	ww(0xFF8294, 0xFFF8)
	eq("画面が下へ揺れても (カメラの Y が負)", drawn()[1].y, 239 - 40 - 8 - 85)
	ww(P2 + 0x10, 0x100 + 4) ww(P2 + 0x14, 300)
	w = drawn()[1]
	eq("画面の左と上で止まる", w.x .. " " .. w.y, "2 30")
	ww(P2 + 0x10, 0x100 + 380)
	eq("画面の右で止まる", drawn()[1].x + 44, 382)
end

print("[11] ログ: Knockdown Logger が ON のとき、判定した打撃を書く")
do
	local how = { free = 6, ends = 5, at = 8, order = "z", lever = 4 }
	setup()
	attack(P1, P2, how)
	eq("OFF のあいだは書かない", #U._pending(), 0)
	globals.options.knockdown_logger_enable = true
	setup()
	for _ = 1, 30 do tick(P1, P2, { d = function() wd(P2 + 4, STUN) end }) end
	object(P1, "silent")
	attack(P1, P2, how)
	tick(P1, P2, { hit = true })
	eq("1 打撃 1 行。コンボの中の打撃は書かない", #U._pending(), 1)
	local row = U._pending()[1]
	local silent = string.format("%06X", cel(false, MID))
	local box = string.format("%02X", rb(cel(false, MID) + 0x0A))
	eq("だれが何で", row:match('^(.-), "attack"') .. " " .. row:match('"by": .-, "height": "%a+"'),
		'{"seq": 1, "hit": 2, "char": "05", "foe": "04" "by": "body", "id": "00000000", "cel": ["' .. silent .. '", "80", "' .. box
		.. '"], "type": "05", "height": "mid"')
	eq("  当たったときの状態と結果", row:match('"x": .-, "ticks"'),
		'"x": [416, 384, 384], "state": "02000400", "back": 1, "auto": 0, "crouch": 0, "air": 0, "ago": -1, "posed": 0, "why": "never", '
		.. '"stun": 1, "guarded": 0, "shown": 1, "ticks"')
	eq("24 Tick 分", select(2, row:gsub("%[%d+, [01]", "")), 24)
	eq("  判定と、その Tick に見えたセルと飛び道具", row:find('0, "far", "' .. silent .. '", "80", "' .. box .. '", 1, 0, "0:80:' .. box .. ':mid", "02000400"', 1, true) ~= nil
		and row:find('1, "reach", "' .. string.format("%06X", cel(true, MID)) .. '", "00", ', 1, true) ~= nil, true)
	object(P1, nil)
	local wrote, mode = {}, {}
	local real_open = io.open
	io.open = function(p, m)
		mode[#mode + 1] = p .. " " .. m
		return { write = function(_, s) wrote[#wrote + 1] = s end, close = function() end }
	end
	frame = 1000
	U.registerAfter()
	U.registerAfter()
	setup()
	attack(P1, P2, { ends = 5, at = 2, order = "z", lever = 4 })
	eq("ガードした打撃も書く", (U._pending()[1] or ""):match('"why": .-, "ticks"'), '"why": "held", "stun": 1, "guarded": 1, "shown": 0, "ticks"')
	frame = 1010
	U.registerAfter()
	frame = 5
	U.registerAfter()
	io.open = real_open
	eq("起動ごとに新しいファイル、そのあとは追記", table.concat(mode, " / "),
		"reversal_logs/unblockable_log.jsonl w / reversal_logs/unblockable_log.jsonl a")
	eq("見出し、1 行目、2 行目", #wrote .. " " .. wrote[1]:sub(1, 22) .. " " .. wrote[3]:sub(1, 9), '3 {"log": "unblockable", {"seq": 2')
	local arch = slurp("../analysis/archive_logs.py")
	eq("archive_logs.py が退避する", arch:find('"unblockable_log.jsonl"', 1, true) ~= nil, true)
	-- Switched on in the middle of a Tick, by a frame that ends there.
	globals.options.knockdown_logger_enable = false
	setup()
	local n = #U._pending()
	wd(P2 + 4, MARK)
	tick(P1, P2, { z_first = true, d = function() wd(P2 + 4, NEUTRAL) end })
	globals.options.knockdown_logger_enable = true
	reg["m68000.a6"] = P2
	hook[U.PC]()
	globals.options.knockdown_logger_enable = false
	contact(P1, P2)
	tick_fn(clock + 1)
	clock = clock + 1
	eq("Tick の途中で切り替えても止まらない", tostring(U.error) .. " " .. (#U._pending() - n), "nil 0")
	setup()
	reg["m68000.a6"] = P2
	hook[U.PC]()
	globals.options.knockdown_logger_enable = true
	contact(P1, P2)
	tick_fn(clock + 1)
	clock = clock + 1
	globals.options.knockdown_logger_enable = false
	eq("  逆でも", tostring(U.error) .. " " .. (#U._pending() - n), "nil 0")
end

print("[12] フックの中のエラー: 外へ出さず、表示で知らせる")
do
	local real, calls = autoguardModule.guard_test, 0
	setup()
	autoguardModule.guard_test = function() error("boom") end
	reg["m68000.a6"] = P2
	eq("フック", pcall(hook[U.PC]), true)
	eq("画面に理由", shown():find("Show Unblockable stopped", 1, true) ~= nil and shown():find("boom", 1, true) ~= nil, true)
	autoguardModule.guard_test = function(...) calls = calls + 1 return real(...) end
	tick(P1, P2, { hit = true })
	eq("  そのあとは何もしない", calls, 0)
	autoguardModule.guard_test = real
	U.error = nil
end

print("[13] つなぎ込み: 設定、メニュー、マスタースクリプト、フック")
do
	eq("出荷時は OFF", dofile("config.lua").default_training_settings.display_unblockable, false)
	local menu_src = slurp("menu.lua")
	local at = menu_src:find('checkbox_menu_item("Show Unblockable", training_settings, "display_unblockable", false,', 1, true)
	eq("メニューの行", at ~= nil, true)
	eq("  Show Attack Dash Gap Trainer の次、Show Short Hop Counter (Sas) の前",
		(menu_src:find('"Show Attack Dash Gap Trainer"', 1, true) or 0) < (at or 0)
		and (at or 0) < (menu_src:find('"Show Short Hop Counter (Sas)"', 1, true) or 0), true)
	local master = slurp("vsav_training_master_script.lua")
	for _, w in ipairs({ 'require "./scripts/unblockable"', "unblockableModule.registerStart()",
	                     "unblockableModule.registerAfter()", "unblockableModule.reset()", "pcall(unblockableModule.draw)" }) do
		eq("マスター: " .. w, master:find(w, 1, true) ~= nil, true)
	end
	-- registerexec keeps one callback an address.
	eq("フックの番地", string.format("%06X", U.PC), "022114")
	local others = {}
	for _, f in ipairs({ "guardCancel", "grabMashing", "chainLog", "commandLog", "timers", "dummyState", "debugKnockdown",
	                     "gameFreeze", "idleSound", "shadowGuide", "stage-select", "frameskip-service", "tickDataVsav" }) do
		if slurp(f .. ".lua"):lower():find("registerexec%(0x0?22114") then others[#others + 1] = f end
	end
	eq("同じ番地にほかのフックは無い", table.concat(others, " "), "")
	-- What All Guard left for its own log and the screen is still there.
	prox_why, prox_obj_n = "kept", 7
	autoguardModule.guard_test(P2, P1)
	eq("All Guard の表示用の値は変えない", prox_why .. " " .. prox_obj_n, "kept 7")
end

if fails == 0 then print("\nunblockable: 全て通過") else print("\nunblockable: " .. fails .. " 件 NG") os.exit(1) end
