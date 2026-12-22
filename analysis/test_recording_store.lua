-- THE RECORDINGS MOVED TO training_data\macro\, AND NOTHING IS LOST ON THE WAY.
--
-- scripts\recordingStore.lua, against real files in a temporary FBNeo folder
-- whose path has spaces and brackets in it, with macro.lua and
-- recordingWizard.lua reading and writing through it. Each start() loads the
-- module afresh, as a start of FBNeo would.
--
--   lua5.1 analysis/test_recording_store.lua
--
-- Needs Windows: cmd.exe makes and removes the temporary folders.
--
--   [1] the first start copies every slot and quick recording byte for byte and
--       leaves scripts\macro as it was; work files are not copied
--   [2] a second start copies nothing; scripts\ replaced by an update changes
--       nothing the player reads
--   [3] a file already in the new place is not written over
--   [4] a copy that could not be written: said, not marked done, read from the
--       old place meanwhile, finished at the next start
--   [5] reading: the new place first, then the samples
--   [6] saving: the new place only; the folder is made when it is missing
--   [7] training_data\ not found: scripts\macro as before
--   [8] macro.lua: Coin's take, Copy to Slot, playback, the wizard's take, a
--       save that fails
--   [9] the hook-up in the master script; the names P2 can have

local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what)
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

-- ---------------------------------------------------------------------------
-- A throwaway FBNeo folder

local TMP = assert(os.getenv("TEMP") or os.getenv("TMP"), "TEMP が無い")
local ROOT = TMP .. "\\vsav recordings test (x86)"
local DATA = ROOT .. "\\training_data"
local NEW = DATA .. "\\macro\\"
local OLD = ROOT .. "\\scripts\\macro\\"
local MARK = NEW .. "copied_from_scripts.txt"

local real_execute = os.execute
local function sh(cmd) real_execute(cmd .. " >nul 2>nul") end
local function rmtree(p) sh('rmdir /s /q "' .. p .. '"') end
local function mkdir(...)
	local t = { ... }
	for i = 1, #t do t[i] = '"' .. t[i] .. '"' end
	sh("mkdir " .. table.concat(t, " "))
end
local function put(path, text)
	local f = assert(io.open(path, "wb"), path)
	f:write(text)
	f:close()
end
local function get(path)
	local f = io.open(path, "rb")
	if f == nil then return nil end
	local s = f:read("*a")
	f:close()
	return s
end
local real_print = print
local said = {}
local function quietly(fn, ...)
	said = {}
	print = function(...)
		local t = { ... }
		for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
		said[#said + 1] = table.concat(t, " ")
	end
	local r = { pcall(fn, ...) }
	print = real_print
	if not r[1] then error(r[2], 0) end
	return r[2], r[3]
end
local function out(needle) return table.concat(said, "\n"):find(needle, 1, true) ~= nil end

-- CRLF, as text mode writes on Windows, and a byte outside ASCII.
local function take(tag) return "# vsavj " .. tag .. "\r\n# p2facing 1\r\n\r\n1.\r\n\137.\r\n" end

local function old_tree()
	rmtree(ROOT)
	mkdir(OLD .. "Felicia", OLD .. "Dark Gallon", OLD .. "Q-Bee", OLD .. "Random Select")
	put(OLD .. "slot_1.mis", take("shared 1"))
	put(OLD .. "Felicia\\slot_1.mis", take("Felicia 1"))
	put(OLD .. "Felicia\\slot_5.mis", take("Felicia 5"))
	put(OLD .. "Felicia\\quick_recording.mis", take("Felicia quick"))
	put(OLD .. "Dark Gallon\\slot_2.mis", take("Dark Gallon 2"))
	put(OLD .. "Q-Bee\\slot_3.mis", "")
	put(OLD .. "Random Select\\slot_4.mis", take("Random Select 4"))
	put(OLD .. "wizard_temp.mis", take("temp"))
	put(OLD .. "last_recording.mis", take("last"))
end
local COPIED = { "slot_1.mis", "Felicia\\slot_1.mis", "Felicia\\slot_5.mis", "Felicia\\quick_recording.mis",
	"Dark Gallon\\slot_2.mis", "Q-Bee\\slot_3.mis", "Random Select\\slot_4.mis" }

local shells = 0
os.execute = function(cmd) shells = shells + 1 return real_execute(cmd) end

local function start(dir)
	local S = dofile("scripts/recordingStore.lua")
	local lines = quietly(S.start, dir, OLD)
	return S, lines
end

-- ---------------------------------------------------------------------------
print("[1] 最初の起動で写す")
old_tree()
local S, lines = start(DATA)
eq("エラーなし", lines, nil)
local same, kept = 0, 0
for _, n in ipairs(COPIED) do
	if get(NEW .. n) ~= nil and get(NEW .. n) == get(OLD .. n) then same = same + 1 end
	if get(OLD .. n) ~= nil then kept = kept + 1 end
end
eq("7 本とも 1 バイトも変わらない", same, #COPIED)
eq("元のファイルは残る", kept, #COPIED)
eq("作業用のファイルは写さない", (get(NEW .. "wizard_temp.mis") or get(NEW .. "last_recording.mis")), nil)
eq(".tmp が残らない", get(NEW .. "slot_1.mis.tmp"), nil)
eq("済んだ印を付ける", get(MARK) ~= nil, true)
eq("本数を出す", out("7 recordings copied"), true)
eq("コンソール窓は 1 回だけ", shells, 1)

print("[2] 2 回目の起動と、scripts の入れ替え")
put(OLD .. "Felicia\\slot_1.mis", take("SAMPLE of an update"))
put(OLD .. "Felicia\\slot_2.mis", take("SAMPLE 2"))
shells = 0
S, lines = start(DATA)
eq("何も出さない", lines == nil and #said, 0)
eq("コンソール窓を出さない", shells, 0)
eq("自分の記録のまま", get(NEW .. "Felicia\\slot_1.mis"), take("Felicia 1"))
eq("後から来た見本は写さない", get(NEW .. "Felicia\\slot_2.mis"), nil)
eq("  見本として読める", (S.read("Felicia/slot_2.mis") or ""):find("SAMPLE 2", 1, true) ~= nil, true)

print("[3] 移行先に既にあるファイル")
old_tree()
mkdir(NEW .. "Felicia")
put(NEW .. "Felicia\\slot_1.mis", take("MINE"))
S = start(DATA)
eq("上書きしない", get(NEW .. "Felicia\\slot_1.mis"), take("MINE"))
eq("ほかは写す", get(NEW .. "Felicia\\slot_5.mis"), take("Felicia 5"))

print("[4] 写せないとき")
old_tree()
mkdir(DATA .. "\\macro")
put(NEW .. "Felicia", "a file where the folder should go")
S, lines = start(DATA)
eq("画面に出す行を返す", lines ~= nil and lines[1]:find("Could not copy", 1, true) ~= nil, true)
eq("  どれか分かる", lines ~= nil and lines[3]:find("Felicia/slot_1.mis", 1, true) ~= nil, true)
eq("済んだ印を付けない", get(MARK), nil)
eq("写せたものは写す", get(NEW .. "slot_1.mis"), take("shared 1"))
eq("写せなかったものは元の場所から読む", (S.read("Felicia/slot_1.mis") or ""):find("Felicia 1", 1, true) ~= nil, true)
eq("元のファイルは無事", get(OLD .. "Felicia\\slot_1.mis"), take("Felicia 1"))
os.remove(NEW .. "Felicia")
put(NEW .. "slot_1.mis", take("recorded since"))
S, lines = start(DATA)
eq("次の起動で残りを写す", lines == nil and get(NEW .. "Felicia\\slot_1.mis"), take("Felicia 1"))
eq("  その間に録ったものは残す", get(NEW .. "slot_1.mis"), take("recorded since"))
eq("  済んだ印を付ける", get(MARK) ~= nil, true)

print("[5] 読む")
old_tree()
S = start(DATA)
put(OLD .. "Felicia\\slot_1.mis", take("OLD PLACE"))
eq("移行先が先", S.read("Felicia/slot_1.mis"):find("Felicia 1", 1, true) ~= nil, true)
eq("共通スロット (先頭の / あり)", S.read("/slot_1.mis"):find("shared 1", 1, true) ~= nil, true)
eq("どちらにも無い", S.read("Felicia/slot_3.mis"), nil)
eq("  exists", S.exists("Felicia/slot_3.mis"), false)
eq("空のファイルも読める", S.read("Q-Bee/slot_3.mis"), "")

print("[6] 書く")
eq("書ける", (S.write("Felicia/slot_1.mis", "a\nb\n")), true)
eq("  移行先に入る", get(NEW .. "Felicia\\slot_1.mis"), "a\r\nb\r\n")
eq("  scripts には書かない", get(OLD .. "Felicia\\slot_1.mis"), take("OLD PLACE"))
eq("  書いたとおりに読める", S.read("Felicia/slot_1.mis"), "a\nb\n")
eq("フォルダーが無ければ作る", (S.write("Oboro/slot_1.mis", "x")), true)
eq("  入る", get(NEW .. "Oboro\\slot_1.mis"), "x")
put(NEW .. "Victor", "a file where the folder should go")
local ok = quietly(S.write, "Victor/slot_1.mis", "x")
eq("書けないときは false", ok, false)
eq("  理由を出す", out("could not write"), true)

print("[7] training_data が見つからない")
old_tree()
S, lines = start(nil)
eq("エラーなし", lines, nil)
eq("今までの場所から読む", S.read("Felicia/slot_1.mis"):find("Felicia 1", 1, true) ~= nil, true)
S.write("Felicia/slot_1.mis", "new")
eq("今までの場所へ書く", get(OLD .. "Felicia\\slot_1.mis"), "new")
eq("training_data は作らない", get(MARK), nil)

-- ---------------------------------------------------------------------------
print("[8] macro.lua と Recording Wizard から")
old_tree()
os.remove(OLD .. "Felicia\\quick_recording.mis")
S = start(DATA)
local frame_no = 0
emu = { framecount = function() return frame_no end, romname = function() return "vsavj" end,
        parentname = function() return "vsav" end, sourcename = function() return "cps2.cpp" end,
        message = function() end, registerstart = function() end }
savestate = { registersave = function() end, registerload = function() end }
input = { registerhotkey = function() end }
local pad = { {}, {} }
joypad = { get = function(p) return p and pad[p] or {} end, set = function() end, getup = function() return {} end }
memory = { readbyte = function() return 0 end, readword = function() return 0 end, writeword = function() end }
gui = { text = function() end }
fba = true
globals = {
	options = { looped_playback = false, use_character_specific_slots = true, random_playback = false },
	dummy = { p2_char = "Felicia", recording_slot = "slot_1.mis" },
	controlling_p1 = true,
	match_running = function() return true end,
}
quietly(dofile, "scripts/macro-options.lua")
quietly(dofile, "scripts/macro-modules.lua")
quietly(dofile, "scripts/macro.lua")
recording_store = S
quietly(macroLuaModule.registerStart)
local function api() globals.macroLua = macroLuaModule.registerBefore() return globals.macroLua end
local function frame(p2)
	frame_no = frame_no + 1
	pad[2] = p2 or {}
	macroLuaModule.registerAfter()
	api()
end
local function record(begin, finish)
	quietly(begin)
	frame({ ["P2 Right"] = true })
	frame({})
	frame({ ["P2 Weak Punch"] = true })
	return quietly(finish)
end
api()
eq("Quick Recording はまだ無い", api().quick_file_exists(), false)
eq("Coin の記録が書ける", record(function() api().begin_quick_recording(true) end, api().finish_quick_recording), true)
local quick = get(NEW .. "Felicia\\quick_recording.mis")
eq("  移行先に入る", quick ~= nil and quick:find("^# vsavj") ~= nil, true)
eq("  scripts には無い", get(OLD .. "Felicia\\quick_recording.mis"), nil)
eq("  有ることが分かる", api().quick_file_exists(), true)
eq("Copy to Slot", (quietly(api().copy_quick_to_slot, 3)), true)
eq("  移行先のスロットに同じ中身", get(NEW .. "Felicia\\slot_3.mis"), quick)
globals.dummy.recording_slot = "slot_3.mis"
quietly(api().playcontrol)
eq("そのスロットを再生できる", api().playing, true)
quietly(api().playcontrol)
globals.dummy.recording_slot = "slot_4.mis"
quietly(api().playcontrol)
eq("無いスロットは再生しない", api().playing == true, false)
eq("  場所を出す", out("unable to open"), true)
globals.options.use_character_specific_slots = false
globals.dummy.recording_slot = "slot_1.mis"
S.write("slot_1.mis", "1.\n2.\n")
quietly(api().playcontrol)
eq("共通スロットを再生できる", api().playing, true)
quietly(api().playcontrol)
globals.options.use_character_specific_slots = true

eq("ウィザードの仮の記録", record(begin_temporary_recording, stop_temporary_recording), true)
eq("  移行先に入る", get(NEW .. "wizard_temp.mis") ~= nil, true)
eq("  確認の再生ができる", (quietly(play_temporary_recording)), true)
quietly(end_temporary_playback)

globals.dummy.p2_char = "Oboro"
eq("フォルダーの無いキャラでも書ける", record(function() api().begin_quick_recording(true) end, api().finish_quick_recording), true)
globals.dummy.p2_char = "Victor"
put(NEW .. "Victor", "a file where the folder should go")
local okw, why = record(function() api().begin_quick_recording(true) end, api().finish_quick_recording)
eq("書けないとき、スクリプトは止まらず false", okw, false)
eq("  理由は write", why, "write")

-- The wizard's own reads and its save, through its module.
globals.dummy.p2_char = "Felicia"
package.preload["./scripts/utilities"] = function() return {} end
local W = quietly(dofile, "scripts/recordingWizard.lua")
local stamp = type(W) == "table" and W.slot_stamp or nil
eq("ウィザードの日時の関数がある", type(stamp), "function")
if stamp then
	S.write("Felicia/slot_2.mis", "# vsavj 2026/12/22 21:05:49\n\n1.\n")
	eq("  移行先の日時", stamp(2), "2026/12/22 21:05:49")
	eq("  無いスロット", stamp(4), "Empty")
	S.write("Felicia/slot_4.mis", "")
	eq("  見出しの無いファイル", stamp(4), "Saved")
end

-- ---------------------------------------------------------------------------
print("[9] つなぎ込み")
local function slurp(p) return (assert(get(p), p):gsub("\r\n", "\n")) end
local ms = slurp("scripts/vsav_training_master_script.lua")
local at_store = ms:find("recording_store          = require './scripts/recordingStore'", 1, true)
local at_set = ms:find("training_settings_store.set_master_source(", 1, true)
local at_macro = ms:find('local macroLuaModule     = require "./scripts/macro"', 1, true)
eq("master が起動時に、設定の後・macro.lua の前に読む",
	at_store ~= nil and at_set < at_store and at_store < at_macro, true)
eq("  始める", ms:find("recording_store.start(training_settings_store.paths().dir, path)", at_store or 1, true) ~= nil, true)
eq("  失敗を画面に出す", ms:find("training_settings_store.report(lines)", at_store or 1, true) ~= nil, true)
local F = dofile("scripts/settingsFile.lua")
quietly(F.report, { "one", "two" })
eq("  画面の行に入る", table.concat(F.error_lines() or {}, ","), "one,two")
for _, f in ipairs({ "macro", "recordingWizard" }) do
	local src = slurp("scripts/" .. f .. ".lua")
	eq(f .. ".lua は自分で記録のファイルを開かない", src:find("path:gsub", 1, true) or src:find("io.output(", 1, true), nil)
end
local listed = slurp("scripts/recordingStore.lua"):match("local CHARACTERS = {(.-)\n}")
local missing = {}
for name in slurp("scripts/dummyState.lua"):match("local function get_character.-\nend"):gmatch('return "([^"]+)"') do
	if not listed:find('"' .. name .. '"', 1, true) then missing[#missing + 1] = name end
end
eq("P2 の名前がすべて一覧にある", table.concat(missing, ","), "")

rmtree(ROOT)
print("")
print(fails == 0 and "ALL OK" or (fails .. " NG"))
os.exit(fails == 0 and 0 or 1)
