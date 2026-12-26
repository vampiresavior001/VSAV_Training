-- NOTHING FROM A PATTERN REACHES THE COMMAND LINE.
--
-- io.popen goes through cmd.exe, which expands %...% inside quotes. A pattern
-- name out of someone else's file used to be pasted into that line, and could
-- run a command of its own when Rename was opened (reproduced 2026-12-22 with
-- a harmless echo). The values travel in a file now. Pinned here:
--   [1][2] the command line is the same whatever the values are, and the
--          values arrive in the file, one per line, and the file is removed;
--   [3][4] on Windows, the REAL .ps1 files read them back unchanged. Only the
--          line that would open the window is replaced, in a copy.
--   [5]    with the menu in Japanese the windows are too: one constant word more
--          on the command line, and the letters come through whole.
--
-- Run from scripts/ - the dofile below is relative.
-- Needs Windows: the .ps1 helpers are really run.
--   cd scripts && lua5.1 ../analysis/test_dialog_request.lua
memory={readbyte=function() return 0 end}
gui={text=function() end, box=function() end}
emu={framecount=function() return 0 end}
local dirty = 0
function mark_training_settings_dirty() dirty = dirty + 1 end
player_objects={{input={pressed={},down={}}}}
function check_input_down_autofire() return false end
training_settings={action_sequences={}, action_patterns={}}
local E=dofile("actionSequenceEditor.lua")

local fails=0
local function eq(what,got,want)
  if got==want then print("  ok "..what) else
    fails=fails+1
    print("  NG "..what)
    print("     got  ["..tostring(got).."]")
    print("     want ["..tostring(want).."]")
  end
end

local REQUEST="action_patterns_request.txt"
local function slurp(p)
  local f=io.open(p,"rb") if f==nil then return nil end
  local s=f:read("*a") f:close() return s
end

local real_popen=io.popen
local cmd, req, reply = nil, nil, ""
local function fake_popen(c)
  cmd=c req=slurp(REQUEST)
  return { read=function() return reply end, close=function() end }
end

local NAMES={ "100%", "%OS%", "a & b", "back\\", 'say "hi"', "x|y>z<w^v",
              "%CMDCMDLINE:~5,1%&echo MARK&rem " }

print("[1] 名前 - コマンド行は名前によらず同じ、名前はファイルで渡る")
io.popen=fake_popen
reply="VSAV_NAME_BEGIN\nOK\nnew name\nVSAV_NAME_END\n"
eq("普通の名前", E.prompt_name("plain"), "new name")
local base=cmd
for _,n in ipairs(NAMES) do
  E.prompt_name(n)
  eq("コマンド行が同じ ["..n.."]", cmd, base)
  eq("ファイルの中身 ["..n.."]", req, (n:gsub("%s+$","")).."\n")
end
eq("終わったら消える", slurp(REQUEST), nil)
reply="VSAV_NAME_BEGIN\nCANCELLED\n\nVSAV_NAME_END\n"
eq("取り消しは nil", E.prompt_name("plain"), nil)
io.popen=function() return nil end
eq("起動できなければ nil", E.prompt_name("plain"), nil)
eq("そのときも残らない", slurp(REQUEST), nil)

print("[2] ファイル窓 - 保存先と名前も同じ")
io.popen=fake_popen
reply="VSAV_PATTERN_BEGIN\nOK\n10\nD:\\\nVSAV_PATTERN_END\n"
local st,dir=E.transfer_file("save","Morrigan","a.json","C:\\x")
eq("状態", st, "OK") eq("フォルダー", dir, "D:\\")
base=cmd
E.transfer_file("save","%OS%",'"&echo MARK&"',"D:\\")
eq("コマンド行が同じ", cmd, base)
eq("3 行で渡る", req, '%OS%\n"&echo MARK&"\nD:\\\n')
training_settings.pattern_dir="D:\\%OS%\\"
E.transfer_file("save","Morrigan")
eq("設定の保存先もファイルで渡る", req, "Morrigan\n\nD:\\%OS%\\\n")
eq("コマンド行は同じまま", cmd, base)
E.transfer_file('open" & echo MARK & "',"Morrigan")
eq("mode は決まった語だけ", cmd, (base:gsub(" save "," open ")))
eq("終わったら消える", slurp(REQUEST), nil)
training_settings.pattern_dir=nil

local WINDOWS=(package.config:sub(1,1)=="\\")
if not WINDOWS then
  print("[3][4] Windows ではないので飛ばす (.ps1 を実際に動かす試験)")
else
  -- A copy of the real .ps1 with one line replaced; the command line the tool
  -- built is run as it is, but for the script's name.
  local COPY="test_dialog_request_tmp.ps1"
  local function through(ps1, from, to)
    local src=slurp(ps1)
    local a,b=src:find(from,1,true)
    assert(a and not src:find(from,b+1,true), "差し替える行が "..ps1.." に 1 つだけ無い")
    local f=assert(io.open(COPY,"wb"))
    f:write(src:sub(1,a-1),to,src:sub(b+1)) f:close()
    io.popen=function(c,m)
      local s,e=c:find(ps1,1,true)
      return real_popen(c:sub(1,s-1)..COPY..c:sub(e+1),m)
    end
  end

  print("[3] name_prompt.ps1 - 名前が文字どおり窓に入り、そのまま返る")
  through("name_prompt.ps1", "$answer = $f.ShowDialog()",
    "$answer = [System.Windows.Forms.DialogResult]::OK")
  for _,n in ipairs(NAMES) do
    eq("["..n.."]", E.prompt_name(n), (n:gsub("%s+$","")))
  end

  print("[4] pattern_file.ps1 - 保存先が往復する")
  -- Built from code points so this file's own encoding plays no part. U+8868
  -- ends in a backslash byte in cp932.
  local JP="(Join-Path $env:TEMP ('vsav ' + [char]0x8868 + [char]0x7DF4 + [char]0x7FD2))"
  through("pattern_file.ps1", "$result = $d.ShowDialog($owner)",
    "$jp = "..JP.."; [void](New-Item -ItemType Directory -Force $jp); "
    .."$d.FileName = Join-Path $jp $d.FileName; "
    .."$result = [System.Windows.Forms.DialogResult]::OK")
  local f=assert(io.open("action_patterns_transfer.json","wb"))
  f:write("{}") f:close()
  local s4,d4=E.transfer_file("save","Morrigan","a b.json","")
  os.remove("action_patterns_transfer.json")
  eq("日本語のフォルダーへ保存", s4, "OK")
  -- The second window has to open in the folder the first one ended in, and the
  -- file has to be there under the suggested name. A console whose code page
  -- cannot spell the folder (437, an English Windows) hands back "?" for it and
  -- the window falls back to its usual place, as it always did: expected there.
  through("pattern_file.ps1", "$result = $d.ShowDialog($owner)",
    "$jp = "..JP.."; $there = Test-Path -LiteralPath (Join-Path $jp 'a b.json'); "
    .."Remove-Item -LiteralPath $jp -Recurse; "
    .."$e = [Console]::OutputEncoding; $can = $e.GetString($e.GetBytes($jp)) -ceq $jp; "
    .."throw ('dir ' + (($d.InitialDirectory -ceq $jp) -eq $can) + ' file ' + $there)")
  eq("次はそのフォルダーで開く", E.transfer_file("open","Morrigan",nil,d4),
     "ERROR: dir True file True")
  through("pattern_file.ps1", "$result = $d.ShowDialog($owner)",
    "throw ($d.InitialDirectory + '|' + $d.FileName)")
  eq("ドライブ直下", E.transfer_file("save","Morrigan","x.json","D:\\"),
     "ERROR: D:\\|x.json")
  eq("% の入ったフォルダー", E.transfer_file("save","Morrigan",nil,"D:\\%OS%\\"),
     "ERROR: D:\\%OS%\\|vsav_action_patterns(Morrigan).json")

  print("[5] メニューが日本語なら、窓も日本語")
  -- The expected words from code points as well: a .ps1 that lost its BOM would
  -- have the same wrong letters on both sides otherwise.
  local function ps(points)
    return "(-join [char[]]("..points.."))"
  end
  local NAME=ps("0x30D1,0x30BF,0x30FC,0x30F3,0x306E,0x540D,0x524D") -- the name of the pattern
  local CANCEL=ps("0x30AD,0x30E3,0x30F3,0x30BB,0x30EB")
  local TITLE=ps("0x30D1,0x30BF,0x30FC,0x30F3,0x3092") -- pattern, and the particle after it
  local LETTERS=ps("0x0036,0x0036,0x6587,0x5B57") -- 66 letters
  local name_window="$box.Text = 'title ' + $f.Text.EndsWith("..NAME..") + ' limit ' + $lab.Text.Contains("..LETTERS
    ..") + ' cancel ' + ($no.Text -ceq "..CANCEL.."); $answer = [System.Windows.Forms.DialogResult]::OK"
  local file_window="throw ('title ' + $d.Title.Contains("..TITLE.."))"
  through("name_prompt.ps1", "$answer = $f.ShowDialog()", name_window)
  eq("英語のとき、名前の窓", E.prompt_name("x"), "title False limit False cancel False")
  through("pattern_file.ps1", "$result = $d.ShowDialog($owner)", file_window)
  eq("英語のとき、ファイルの窓", E.transfer_file("open","Morrigan"), "ERROR: title False")
  menu_ja=function() return {} end
  through("name_prompt.ps1", "$answer = $f.ShowDialog()", name_window)
  eq("名前の窓", E.prompt_name("x"), "title True limit True cancel True")
  through("pattern_file.ps1", "$result = $d.ShowDialog($owner)", file_window)
  eq("ファイルの窓", E.transfer_file("open","Morrigan"), "ERROR: title True")
  io.popen=fake_popen
  E.transfer_file("save","Morrigan","a.json","C:\\x")
  eq("コマンド行は決まった 1 語が増えるだけ", cmd, (base:gsub(" 2>&1", " -Ja 2>&1")))
  menu_ja=nil
  os.remove(COPY)
end
io.popen=real_popen
eq("設定は汚れない", dirty, 0)

print("")
if fails==0 then print("ALL OK") else print("NG "..fails) os.exit(1) end
