-- THE DUMMY'S FRAME HISTORY STAYS AT 100 FRAMES (vsav_training_master_script.lua).
--
-- Character select stops the recording while the frame count runs on. The old
-- clean-up dropped one frame per frame and left the last hundred of every
-- match behind.
--
--   lua5.1 analysis/test_dummy_history.lua
--
--   [1] match, gap, match: never more than graph_data_max
--   [2] what the readers use is there: now and the three frames before
--       (guardCancel.lua), and the whole hundred while a match runs
--   [3] a state load takes the frame count back: the old future goes
local fails = 0
local function eq(what, got, want)
	if got == want then print("  ok " .. what .. " = " .. tostring(got))
	else
		fails = fails + 1
		print("  NG " .. what .. "   got [" .. tostring(got) .. "]  want [" .. tostring(want) .. "]")
	end
end

-- The real lines out of the master script, from the store to the end of its if.
local fh = assert(io.open("../scripts/vsav_training_master_script.lua")
                  or io.open("scripts/vsav_training_master_script.lua"))
local src = fh:read("*a"):gsub("\r\n", "\n") fh:close()
local a = src:find("\t\tlast_dummy_config[globals.current_frame] = globals.parsed_dummy_state", 1, true)
local b = a and src:find("\n\tend\n", a, true)
assert(a and b, "履歴を積む行が master に見つからない")
local step = assert(loadstring(src:sub(a, b)))

local keep = nil
-- Set twice in the table; Lua keeps the last one.
for v in src:gmatch("\n\tgraph_data_max = (%d+)") do keep = tonumber(v) end
eq("残す数", keep, 100)

local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
util = { tablelength = count }
globals = { current_frame = 0, graph_data_max = keep }
last_dummy_config, last_dummy_dict = {}, {}
local function frame(n)
	globals.current_frame = n
	globals.parsed_dummy_state = { n = n }
	globals.dummy = { n = n }
	step()
end

print("[1] 600 フレームの試合と 900 フレームの空白を 20 回")
local now, most, most_dict = 0, 0, 0
for _ = 1, 20 do
	for _ = 1, 600 do
		now = now + 1
		frame(now)
		most = math.max(most, count(last_dummy_config))
		most_dict = math.max(most_dict, count(last_dummy_dict))
	end
	now = now + 900
end
eq("config のいちばん多いとき", most, keep)
eq("dict のいちばん多いとき", most_dict, keep)

print("[2] 読む側が使うフレームは残っている")
for _ = 1, 3 do now = now + 1 frame(now) end
eq("空白の直後、いま", last_dummy_dict[now].n, now)
eq("  1 つ前", last_dummy_dict[now - 1].n, now - 1)
for _ = 1, 200 do now = now + 1 frame(now) end
local missing = 0
for i = 0, keep - 1 do if last_dummy_dict[now - i] == nil then missing = missing + 1 end end
eq("試合中、直近 100 の抜け", missing, 0)

print("[3] 状態の読み込みでフレーム番号が戻る")
local back = now - 50
frame(back)
eq("先の番号は消える", last_dummy_dict[back + 1], nil)
eq("いまの分", last_dummy_dict[back].n, back)
eq("1 つ前は残る", last_dummy_dict[back - 1].n, back - 1)
back = back - 5000
frame(back)
eq("大きく戻ると、いまの分だけ", count(last_dummy_dict), 1)

print("")
if fails == 0 then print("ALL OK") else print("NG " .. fails) os.exit(1) end
