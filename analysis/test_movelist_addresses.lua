-- THE MOVELIST'S GREEN LINE READS ITS OWN COMMAND (vsavscriptv2.lua).
--
-- Display > Movelist lights a command up in green for as long as the game keeps
-- the finished motion. Each command is a block of eight bytes: the step the
-- motion is on, and at +4 the Ticks it has left. The step is read to draw the
-- motion as it goes in; the line that turns the whole of it green reads the
-- Ticks. Three commands read another command's Ticks there - Anakaris's Mummy
-- Drop and two more - so they lit up, or did not, with something else.
--
-- Read from the source: every "is it on step 0" is followed by the line that
-- reads the Ticks, and the two have to be the same block.
--
-- Run from scripts/ - the reads below are relative.
--   cd scripts && lua5.1 ../analysis/test_movelist_addresses.lua
local fails, pairs_seen, line_no = 0, 0, 0
local step, step_line = nil, nil
for line in assert(io.open("vsavscriptv2.lua")):lines() do
	line_no = line_no + 1
	local s = line:match("readbyte%((0x[fF][fF]8%x+)%)%s*==%s*0x00%s*then")
	if s ~= nil then step, step_line = tonumber(s), line_no end
	local t = line:match("readword%(0x[fF][fF]8%x+%)%s*==%s*0x%x+%s*and%s*memory%.readbyte%((0x%x+)%)%s*>%s*0")
	if t ~= nil and step ~= nil and line_no - step_line <= 6 then
		pairs_seen = pairs_seen + 1
		local want = step - step % 8 + 4
		if tonumber(t) ~= want then
			fails = fails + 1
			print(("  NG %d 行目: コマンドは %06X、残り Tick は %s を読んでいる (%06X のはず)"):format(line_no, step, t, want))
		end
	end
end
print(("  -- 調べたコマンド %d 件"):format(pairs_seen))
if pairs_seen < 100 then
	fails = fails + 1
	print("  NG コマンドが拾えていない")
end
print(fails == 0 and "\n全て通った" or ("\n" .. fails .. " 件 NG"))
os.exit(fails == 0 and 0 or 1)
