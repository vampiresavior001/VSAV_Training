-- JAPANESE ON THE SCREEN, WHICH gui.text CANNOT DRAW (user, 2026-12-26).
--
-- gui.text has one font, ASCII only: anything else comes out blank. gui.image
-- takes a picture as a string in gd's own format, so the text is turned into one
-- here, from the glyphs in jaFont.lua. gd.dll itself is not called: it brings a
-- second Lua along, and its garbage collector crashes FBNeo (master script, NO
-- GARBAGE COLLECTION).
--
-- A character is ten dots wide, ASCII five, and a line takes twelve. The menu and
-- its help use it, with the texts of menuJa.lua and helpJa.lua.
local M = {}

local FONT = require "./scripts/jaFont"

M.line_height = 12
local ROWS = 11 -- of a glyph
local CHAR = "[%z\1-\127\194-\244][\128-\191]*" -- one UTF-8 character

local function char_width(_c)
  return #_c == 1 and 5 or 10
end

-- A full stop and a comma have their dots in the left half, so at the end of a
-- line they may hang half out of it.
local HANGS = { ["。"] = true, ["、"] = true }
-- What a line may not start with, and what it may not end with.
local NOT_FIRST, NOT_LAST = {}, {}
for _c in ("、。，．・：；？！゛゜ヽヾゝゞ々ー〜）」』】％ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮヵヶ"):gmatch(CHAR) do
  NOT_FIRST[_c] = true
end
for _c in ("（「『【"):gmatch(CHAR) do NOT_LAST[_c] = true end

-- The dots one line takes.
function M.width(_text)
  local _w = 0
  for _c in _text:gmatch(CHAR) do _w = _w + char_width(_c) end
  return _w
end

-- As much of a line as fits in _width dots, two of them for what was cut.
function M.cut(_text, _width)
  if M.width(_text) <= _width then return _text end
  local _out, _w = "", M.width("..")
  for _c in _text:gmatch(CHAR) do
    _w = _w + char_width(_c)
    if _w > _width then break end
    _out = _out .. _c
  end
  return _out .. ".."
end

-- The same for a line of running text, whose last full stop may hang.
local function width_of(_text)
  local _w, _last = 0, ""
  for _c in _text:gmatch(CHAR) do
    _w = _w + char_width(_c)
    _last = _c
  end
  return HANGS[_last] and _w - 6 or _w
end

-- The pieces a line is made of: an ASCII word, or one character with whatever
-- has to stay beside it. Spaces are pieces of their own.
local function pieces(_text)
  local _out = {}
  local _joined = true -- the next character belongs to the piece before it
  local _word = false
  for _c in _text:gmatch(CHAR) do
    if _c == " " then
      _out[#_out + 1] = " "
      _joined, _word = true, false
      _out[#_out + 1] = ""
    else
      local _ascii = #_c == 1
      if #_out == 0 then _out[1] = "" end
      if _joined or NOT_FIRST[_c] or (_ascii and _word) then
        _out[#_out] = _out[#_out] .. _c
      else
        _out[#_out + 1] = _c
      end
      _joined, _word = NOT_LAST[_c] == true, _ascii
    end
  end
  return _out
end

-- Broken into lines of at most _width dots. A line break in the text stays one.
function M.lines(_text, _width)
  local _lines = {}
  for _paragraph in (_text .. "\n"):gmatch("(.-)\n") do
    local _line = ""
    for _, _piece in ipairs(pieces(_paragraph)) do
      if width_of(_line .. _piece) <= _width then
        if not (_line == "" and _piece == " ") then _line = _line .. _piece end
      else
        if _line ~= "" then _lines[#_lines + 1] = (_line:gsub(" +$", "")) end
        _line = _piece == " " and "" or _piece
        -- Longer than a line by itself, a file name say: cut where it is full.
        while width_of(_line) > _width do
          local _head, _rest = "", ""
          for _c in _line:gmatch(CHAR) do
            if _rest == "" and width_of(_head .. _c) <= _width then _head = _head .. _c else _rest = _rest .. _c end
          end
          _lines[#_lines + 1] = _head
          _line = _rest
        end
      end
    end
    _lines[#_lines + 1] = (_line:gsub(" +$", ""))
  end
  return _lines
end

-- Whether every character of a text has a glyph; the ones that do not, if any.
function M.missing(_text)
  local _out = {}
  for _c in _text:gmatch(CHAR) do
    if _c ~= "\n" and FONT[_c] == nil then _out[#_out + 1] = _c end
  end
  return _out
end

-- The dots of a glyph as x, y, x, y ... - worked out once for each.
local dots_of = {}
local function dots(_c)
  local _d = dots_of[_c]
  if _d == nil then
    _d = {}
    local _hex = FONT[_c] or FONT["?"]
    for _row = 0, ROWS - 1 do
      local _bits = tonumber(_hex:sub(_row * 3 + 1, _row * 3 + 3), 16)
      for _x = 9, 0, -1 do
        if _bits % 2 == 1 then
          _d[#_d + 1] = _x
          _d[#_d + 1] = _row
        end
        _bits = math.floor(_bits / 2)
      end
    end
    dots_of[_c] = _d
  end
  return _d
end

-- 0xRRGGBBAA or "#RRGGBB", the two ways the menu writes a colour, as one opaque
-- pixel of gd's: its alpha runs the other way, 0 solid and 127 clear.
local function pixel(_colour)
  if type(_colour) == "string" then _colour = tonumber(_colour:match("^#(%x%x%x%x%x%x)$") .. "FF", 16) end
  return string.char(0, math.floor(_colour / 0x1000000) % 256, math.floor(_colour / 0x10000) % 256,
    math.floor(_colour / 0x100) % 256)
end
local CLEAR = string.char(127, 0, 0, 0)

local function word(_n) return string.char(math.floor(_n / 256), _n % 256) end

-- The lines as one picture, one dot of outline round every character like
-- gui.text's. Returns the string gui.image takes, its width and its height.
function M.image(_lines, _colour, _outline)
  local _w = 0
  for _, _line in ipairs(_lines) do
    local _lw = M.width(_line)
    -- Half of a hanging full stop is empty, and it is the half past the edge.
    local _hangs = _line:match("[\194-\244][\128-\191]*$")
    if HANGS[_hangs] then _lw = _lw - 5 end
    if _lw > _w then _w = _lw end
  end
  _w = _w + 2
  local _h = #_lines * M.line_height + 1
  local _ink, _edge = pixel(_colour), pixel(_outline)
  local _px = {}
  for _i = 1, _w * _h do _px[_i] = CLEAR end
  local _on = {}
  for _n, _line in ipairs(_lines) do
    local _x0, _y0 = 1, (_n - 1) * M.line_height + 1
    for _c in _line:gmatch(CHAR) do
      local _d = dots(_c)
      for _i = 1, #_d, 2 do
        local _at = (_y0 + _d[_i + 1]) * _w + _x0 + _d[_i] + 1
        _on[#_on + 1] = _at
        _px[_at - _w - 1], _px[_at - _w], _px[_at - _w + 1] = _edge, _edge, _edge
        _px[_at - 1], _px[_at + 1] = _edge, _edge
        _px[_at + _w - 1], _px[_at + _w], _px[_at + _w + 1] = _edge, _edge, _edge
      end
      _x0 = _x0 + char_width(_c)
    end
  end
  for _i = 1, #_on do _px[_on[_i]] = _ink end
  -- "\255\254": true colour. Then the size, true colour once more, and no
  -- transparent colour (-1): the alpha says what is clear.
  return "\255\254" .. word(_w) .. word(_h) .. "\1\255\255\255\255" .. table.concat(_px, "", 1, _w * _h), _w, _h
end

-- Drawn every frame, made only when the text is another one than last time.
local drawn, drawn_image = nil, nil
function M.draw(_x, _y, _text, _width, _colour, _outline)
  local _key = table.concat({ _width, _colour, _outline, _text }, " ")
  if _key ~= drawn then
    drawn, drawn_image = _key, (M.image(M.lines(_text, _width), _colour, _outline))
  end
  gui.image(_x - 1, _y - 1, drawn_image)
end

-- ONE LINE, AS gui.text PUTS ONE, with the colours it has when none are given. The
-- menu shows the same lines frame after frame, so their pictures are kept: a
-- screen of them is about forty.
local kept, kept_count = {}, 0
function M.put(_x, _y, _text, _colour, _outline)
  _colour, _outline = _colour or 0xFFFFFFFF, _outline or 0x000000FF
  local _key = table.concat({ _colour, _outline, _text }, " ")
  local _image = kept[_key]
  if _image == nil then
    if kept_count >= 256 then kept, kept_count = {}, 0 end
    _image = (M.image({ _text }, _colour, _outline))
    kept[_key], kept_count = _image, kept_count + 1
  end
  gui.image(_x - 1, _y - 1, _image)
end

return M
