-- menu
-- Centralized palette. The layout is menu_layout, further down.
local MENU_STYLE = {
  text = 0xF7FFF7FF,
  text_outline = 0x101008FF,
  selected_text = 0xFFFF00FF,
  disabled_text = 0x909090FF,
  panel_fill = 0x101018E8,
  panel_outline = 0x606878FF,
  scroll_track = 0xFFFFFF30,
  scroll_thumb = 0xFFFFFFC0,
}
text_default_color = MENU_STYLE.text
text_default_border_color = MENU_STYLE.text_outline
text_selected_color = MENU_STYLE.selected_text
text_disabled_color = MENU_STYLE.disabled_text
-- The panel colours are exported the same way the text ones are, so a module
-- that draws its own full-screen panel (the action sequence editor) matches
-- this one without copying the values and drifting from them.
panel_fill_color = MENU_STYLE.panel_fill
panel_outline_color = MENU_STYLE.panel_outline
charMovesModule   = require "./scripts/charMoves"
actionSequenceEditorModule = require "./scripts/actionSequenceEditor"
actionSequenceRunnerModule = require "./scripts/actionSequenceRunner"
positionModule    = require "./scripts/position"
-- THE MENU IN JAPANESE (user, 2026-12-26): menuJa.lua while Display > Language says
-- so, nil while it is in English. The step editor and the recording wizard ask here
-- too.
function menu_ja()
  if training_settings ~= nil and training_settings.help_language == 2 and globals ~= nil then
    return globals.menuJa
  end
  return nil
end
-- What stays English in either language goes straight to the screen. Everything else
-- in this file that says gui.text passes menuJa.lua on its way there.
local function draw_english(...) return gui.text(...) end
local gui = setmetatable({
  text = function(...) return (menu_ja() or gui).text(...) end,
}, { __index = function(_, _k) return gui[_k] end })
-- The dots a line takes, in the language it is drawn in.
local function drawn_width(_text)
  local _ja = menu_ja() ~= nil and menu_ja().of(_text) or nil
  return _ja ~= nil and globals.jaText.width(_ja) or #_text * 4
end
-- A DIAGONAL IS NOT A MENU DIRECTION.
--
-- The four direction blocks in the menu are independent and they do different
-- jobs: a vertical moves the cursor down the rows, a horizontal changes the
-- value ON the row. Held together they both fire on the same frame, so a stick
-- passing through down-right walks the list AND edits a setting in one motion,
-- with nothing on screen to say the second thing happened (user, 2026-09-23).
--
-- So a direction counts only while its own axis is the only one held. Both are
-- dropped while the stick sits on a diagonal, and coming back to a cardinal is
-- what lets one through again.
--
-- PER PAD, NOT ACROSS THE TWO. 1P holding Down while 2P pushes Right is two
-- players, not a diagonal - either stick drives this menu, and testing them
-- together would let one player's hold lock the other one out.
--
-- BUTTONS ARE NOT FILTERED. Confirm and cancel still answer with the stick on
-- a diagonal. Only what moves the cursor is dropped.
local MENU_CROSS_AXIS = {
  up    = { "left", "right" },
  down  = { "left", "right" },
  left  = { "up",   "down"  },
  right = { "up",   "down"  },
}
function menu_input_crossed(_player_object, _input)
  local _other = MENU_CROSS_AXIS[_input]
  if _other == nil then return false end
  local _down = _player_object and _player_object.input
                and _player_object.input.down
  if _down == nil then return false end
  -- == true rather than truthiness: the offline harnesses build these sets
  -- with the keys they are driving and leave every other one nil.
  return _down[_other[1]] == true or _down[_other[2]] == true
end
function check_input_down_autofire(_player_object, _input, _autofire_rate, _autofire_time)
  if menu_input_crossed(_player_object, _input) then return false end
  _autofire_rate = _autofire_rate or 4
  -- A RATE OF ZERO TURNED THE HOLD OFF, SILENTLY.
  --
  -- The test below is `state_time % rate == 0`, and in Lua 5.1 `23 % 0` is nan.
  -- nan equals nothing, not even zero, so the branch could never be taken: the
  -- row moved one step per press and holding did nothing at all. Five rows were
  -- built with a 0 - Loop Wait, Guard Action Delay, GC Input Delay, Scroll
  -- Input Viewer and Game Speed - and every one of them had no hold.
  --
  -- Zero reads as "as fast as it goes", which is the only thing it can sensibly
  -- have meant on a row that runs to 120. One is that: a step every frame once
  -- the hold has been held long enough to count as one.
  if _autofire_rate < 1 then _autofire_rate = 1 end
  _autofire_time = _autofire_time or 23
  if _player_object.input.pressed[_input] or (_player_object.input.down[_input] and _player_object.input.state_time[_input] > _autofire_time and (_player_object.input.state_time[_input] % _autofire_rate) == 0) then
    return true
  end
  return false
end

-- A ROW THAT DOES SOMETHING ANSWERS A PRESS, NOT A HOLD.
--
-- The repeat above is for numbers. Play Recording toggles, so a Right held on it
-- went on, off, on, off every 4 frames; Save State's box lands on Yes, so the
-- Right that opened it said Yes too once it had been held for 24. Three rows kept
-- a last_fired of their own against this, and it never held once: menu =
-- get_menu() makes every row again each drawn frame, so the row that asked was
-- never the row that had written it.
--
-- True only for the repeats of a hold. A call with no pad behind it is not one.
local function right_is_repeat()
  local _held = false
  for _i = 1, 2 do
    local _p = player_objects ~= nil and player_objects[_i] or nil
    local _in = _p ~= nil and _p.input or nil
    if _in ~= nil and _in.pressed ~= nil and _in.down ~= nil then
      if _in.pressed.right == true then return false end
      if _in.down.right == true then _held = true end
    end
  end
  return _held
end

-- THE FIRST 15 FRAMES AFTER _at, for the boxes that open on Right.
--
-- Loading a state sets emu.framecount() back to the count it was saved with
-- (FBNeo, burner/state.cpp). "now - _at < 15" alone reads every frame until the
-- count has caught up again as one of the fifteen, so a Save State box closed
-- with No before a restore could not be opened again for as long as the play in
-- between had lasted.
local function just_opened(_at)
  if _at == nil then return false end
  local _since = emu.framecount() - _at
  return _since >= 0 and _since < 15
end

-- THE RIGHT THAT OPENED A BOX, STILL HELD. The fifteen frames above end before
-- the auto-repeat has even begun (23), so a box that lands on a number needs
-- this as well: held on Loop Interval, Right opened the box and then ran Before
-- up by itself. Pressed again inside the box it counts, and repeats, as usual.
local function right_held_since(_at)
  if _at == nil then return false end
  local _since = emu.framecount() - _at
  if _since < 0 then return false end
  for _i = 1, 2 do
    local _p = player_objects ~= nil and player_objects[_i] or nil
    local _in = _p ~= nil and _p.input or nil
    if _in ~= nil and _in.down ~= nil and _in.down.right == true
       and _in.state_time ~= nil and (_in.state_time.right or 0) >= _since then
      return true
    end
  end
  return false
end

function gauge_menu_item(_name, _object, _property_name, _unit, _fill_color, _gauge_max, _subdivision_count)
  local _o = {}
  _o.name = _name
  _o.object = _object
  _o.property_name = _property_name
  _o.player_id = _player_id
  _o.autofire_rate = 1
  _o.unit = _unit or 2
  _o.gauge_max = _gauge_max or 0
  _o.subdivision_count = _subdivision_count or 1
  _o.fill_color = _fill_color or 0x0000FFFF

  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix = ""
    local _suffix = ""
    if _selected then
      _c = text_selected_color
      _prefix = "< "
      _suffix = " >"
    end
    gui.text(_x, _y, _prefix..self.name.." : ", _c, text_default_border_color)

    local _box_width = self.gauge_max / self.unit
    local _box_top = _y + 1
    local _box_left = _x + get_text_width("< "..self.name.." : ") - 1
    local _box_right = _box_left + _box_width
    local _box_bottom = _box_top + 4
    gui.box(_box_left, _box_top, _box_right, _box_bottom, text_default_color, text_default_border_color)
    local _content_width = self.object[self.property_name] / self.unit
    gui.box(_box_left, _box_top, _box_left + _content_width, _box_bottom, self.fill_color, 0x00000000)
    for _i = 1, self.subdivision_count - 1 do
      local _line_x = _box_left + _i * self.gauge_max / (self.subdivision_count * self.unit)
      gui.line(_line_x, _box_top, _line_x, _box_bottom, text_default_border_color)
    end

    gui.text(_box_right + 2, _y, _suffix, _c, text_default_border_color)
  end

  function _o:left()
    self.object[self.property_name] = math.max(self.object[self.property_name] - self.unit, 0)
  end

  function _o:right()
    self.object[self.property_name] = math.min(self.object[self.property_name] + self.unit, self.gauge_max)
  end

  function _o:reset()
    self.object[self.property_name] = 0
  end

  function _o:legend()
    return "MP: Reset to default"
  end

  return _o
end

available_characters = {
  " ",
  "A",
  "B",
  "C",
  "D",
  "E",
  "F",
  "G",
  "H",
  "I",
  "J",
  "K",
  "L",
  "M",
  "N",
  "O",
  "P",
  "Q",
  "R",
  "S",
  "T",
  "U",
  "V",
  "X",
  "Y",
  "Z",
  "0",
  "1",
  "2",
  "3",
  "4",
  "5",
  "6",
  "7",
  "8",
  "9",
  "-",
  "_",
}

function textfield_menu_item(_name, _object, _property_name, _default_value, _max_length)
  _default_value = _default_value or ""
  _max_length = _max_length or 16
  local _o = {}
  _o.name = _name
  _o.object = _object
  _o.property_name = _property_name
  _o.default_value = _default_value
  _o.max_length = _max_length
  _o.edition_index = 0
  _o.is_in_edition = false
  _o.content = {}

  function _o:sync_to_var()
    local _str = ""
    for i = 1, #self.content do
      _str = _str..available_characters[self.content[i]]
    end
    self.object[self.property_name] = _str
  end

  function _o:sync_from_var()
    self.content = {}
    for i = 1, #self.object[self.property_name] do
      local _c = self.object[self.property_name]:sub(i,i)
      for j = 1, #available_characters do
        if available_characters[j] == _c then
          table.insert(self.content, j)
          break
        end
      end
    end
  end

  function _o:crop_char_table()
    local _last_empty_index = 0
    for i = 1, #self.content do
      if self.content[i] == 1 then
        _last_empty_index = i
      else
        _last_empty_index = 0
      end
    end

    if _last_empty_index > 0 then
      for i = _last_empty_index, #self.content do
        table.remove(self.content, _last_empty_index)
      end
    end
  end

  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix = ""
    local _suffix = ""
    if self.is_in_edition then
      _c =  0xFFFF00FF
    elseif _selected then
      _c = text_selected_color
    end

    local _value = self.object[self.property_name]

    if self.is_in_edition then
      local _cycle = 100
      if ((frame_number % _cycle) / _cycle) < 0.5 then
        gui.text(_x + (#self.name + 3 + #self.content - 1) * 4, _y + 2, "_", _c, text_default_border_color)
      end
    end

    gui.text(_x, _y, _prefix..self.name.." : ".._value.._suffix, _c, text_default_border_color)
  end

  function _o:left()
    if self.is_in_edition then
      self:reset()
    end
  end

  function _o:right()
    if self.is_in_edition then
      self:validate()
    end
  end

  function _o:up()
    if self.is_in_edition then
      self.content[self.edition_index] = self.content[self.edition_index] + 1
      if self.content[self.edition_index] > #available_characters then
        self.content[self.edition_index] = 1
      end
      self:sync_to_var()
      return true
    else
      return false
    end
  end

  function _o:down()
    if self.is_in_edition then
      self.content[self.edition_index] = self.content[self.edition_index] - 1
      if self.content[self.edition_index] == 0 then
        self.content[self.edition_index] = #available_characters
      end
      self:sync_to_var()
      return true
    else
      return false
    end
  end

  function _o:validate()
    if not self.is_in_edition then
      self:sync_from_var()
      if #self.content < self.max_length then
        table.insert(self.content, 1)
      end
      self.edition_index = #self.content
      self.is_in_edition = true
    else
      if self.content[self.edition_index] ~= 1 then
        if #self.content < self.max_length then
          table.insert(self.content, 1)
          self.edition_index = #self.content
        end
      end
    end
    self:sync_to_var()
  end

  function _o:reset()
    if not self.is_in_edition then
      _o.content = {}
      self.edition_index = 0
    else
      if #self.content > 1 then
        table.remove(self.content, #self.content)
        self.edition_index = #self.content
      else
        self.content[1] = 1
      end
    end
    self:sync_to_var()
  end

  function _o:cancel()
    if self.is_in_edition then
      self:crop_char_table()
      self:sync_to_var()
      self.is_in_edition = false
    end
  end

  function _o:legend()
    if self.is_in_edition then
      return "LP/Right: Next   MP/Left: Previous   LK: Leave edition"
    else
      return "LP: Edit   MP: Reset to default"
    end
  end

  _o:sync_from_var()
  return _o
end

-- A CHECKBOX IS A BOOLEAN, AND 0 IS TRUE IN LUA.
--
-- These rows were built with 1 / 0 / true / false as the default at different
-- times, and one was built with its help text there by mistake. reset() wrote
-- that literal straight back, so MP could leave a row holding 1 - which draws
-- as "yes" while every consumer, all of which ask for == true, sees it as off.
-- The Scrolling Input rows disappeared that way: the parent read "yes" and the
-- three rows under it were hidden (user, 2026-09-14).
local function as_switch(_v)
  return _v ~= nil and _v ~= false and _v ~= 0
end

function checkbox_menu_item(_name, _object, _property_name, _default_value, description)
  _default_value = as_switch(_default_value)
  local _o = {}
  _o.name = _name
  _o.object = _object
  _o.property_name = _property_name
  _o.default_value = _default_value

  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix = ""
    local _suffix = ""
    if _selected then
      _c = text_selected_color
      _prefix = "< "
      _suffix = " >"
    end

    -- Settings files written before the coercion above still carry 1 and 0, so
    -- the row heals what it is about to draw rather than drawing a lie.
    local _held = self.object[self.property_name]
    if type(_held) ~= "boolean" then
      _held = as_switch(_held)
      self.object[self.property_name] = _held
    end
    local _value = ""
    if _held then
      _value = "yes"
    else
      _value = "no"
    end
    gui.text(_x, _y, _prefix..self.name.." : ".._value.._suffix, _c, text_default_border_color)
  end

  function _o:left()
    self.object[self.property_name] = not self.object[self.property_name]
  end

  function _o:right()
    self.object[self.property_name] = not self.object[self.property_name]
  end

  function _o:reset()
    self.object[self.property_name] = self.default_value
  end

  function _o:legend()
    return "MP: Reset to default"
  end
  function _o:description()
    if description then
      return description
    else
      return ""
    end
  end
  return _o
end

function list_menu_item(_name, _object, _property_name, _list, _default_value, _item_description, _default_description )
  if _default_value == nil then _default_value = 1 end
  local _o = {}
  _o.name = _name
  _o.object = _object
  _o.property_name = _property_name
  _o.list = _list
  _o.default_value = _default_value

  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix = ""
    local _suffix = ""
    if _selected then
      _c = text_selected_color
      _prefix = "< "
      _suffix = " >"
    end
    -- A VALUE OUTSIDE THE LIST HEALS ITSELF HERE.
    --
    -- pb_type_rec shipped as 0 against a 1-based list, so the row read
    -- "Push Block Type (PB Recording) : nil" and Left took it to -1, -2, ... -
    -- the wrap below only fires on exactly 0. Every settings file written
    -- before this carries that 0, so the fix has to be on the way out, not
    -- only in config.lua.
    local _v = self.object[self.property_name]
    if type(_v) ~= "number" or _v < 1 or _v > #self.list
       or (self.skip ~= nil and self.skip(_v)) then
      _v = self.default_value
      self.object[self.property_name] = _v
    end
    -- Orange while this row's value stops what another row selected (see
    -- ZERO_RATE_COLOR). Not under the cursor: there the brackets and the
    -- legend line say it.
    if not _selected and self.warn ~= nil and self.warn() then
      _c = ZERO_RATE_COLOR
    end
    gui.text(_x, _y, _prefix..self.name.." : "..tostring(self.list[_v]).._suffix, _c, text_default_border_color)
  end

  -- skip(position), where an item has one, says a row is not offered. It keeps
  -- its position, so the saved numbers behind it still mean what they did.
  local function step(self, by)
    local _v = self.object[self.property_name]
    for _ = 1, #self.list do
      _v = _v + by
      if _v < 1 then _v = #self.list elseif _v > #self.list then _v = 1 end
      if self.skip == nil or not self.skip(_v) then break end
    end
    self.object[self.property_name] = _v
  end

  function _o:left()
    step(self, -1)
  end

  function _o:right()
    step(self, 1)
  end

  function _o:reset()
    self.object[self.property_name] = self.default_value
  end

  function _o:legend()
    return "MP: Reset to default"
  end

  function _o:description()
    if type(_item_description) == "table" then
      if _item_description[self.object[self.property_name]] ~= nil then
        return _item_description[self.object[self.property_name]]
      elseif _default_description then
        return _default_description
      else 
        return "" 
      end
    elseif type(_item_description) == "string" then
      return _item_description
    elseif not _item_description and _default_description then
      return _default_description
    else
      return ""
    end
  end
  return _o
end

function integer_menu_item(_name, _object, _property_name, _min, _max, _loop, _default_value, _autofire_rate, description)
  if _default_value == nil then _default_value = _min end
  local _o = {}
  _o.name = _name
  _o.object = _object
  _o.property_name = _property_name
  _o.min = _min
  _o.max = _max
  _o.loop = _loop
  _o.default_value = _default_value
  _o.autofire_rate = _autofire_rate

  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix = ""
    local _suffix = ""
    if _selected then
      _c = text_selected_color
      _prefix = "< "
      _suffix = " >"
    end
    gui.text(_x, _y, _prefix..self.name.." : "..tostring(self.object[self.property_name]).._suffix, _c, text_default_border_color)
  end

  function _o:left()
    self.object[self.property_name] = self.object[self.property_name] - 1
    if self.object[self.property_name] < self.min then
      if self.loop then
        self.object[self.property_name] = self.max
      else
        self.object[self.property_name] = self.min
      end
    end
  end

  function _o:right()
    self.object[self.property_name] = self.object[self.property_name] + 1
    if self.object[self.property_name] > self.max then
      if self.loop then
        self.object[self.property_name] = self.min
      else
        self.object[self.property_name] = self.max
      end
    end
  end

  function _o:reset()
    self.object[self.property_name] = self.default_value
  end

  function _o:legend()
    return "MP: Reset to default"
  end
  function _o:description()
    if description then
      return description
    else
      return ""
    end
  end
  return _o
end

function map_menu_item(_name, _object, _property_name, _map_object, _map_property)
  local _o = {}
  _o.name = _name
  _o.object = _object
  _o.property_name = _property_name
  _o.map_object = _map_object
  _o.map_property = _map_property

  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix = ""
    local _suffix = ""
    if _selected then
      _c = text_selected_color
      _prefix = "< "
      _suffix = " >"
    end

    local _str = string.format("%s%s : %s%s", _prefix, self.name, self.object[self.property_name], _suffix)
    gui.text(_x, _y, _str, _c, text_default_border_color)
  end

  function _o:left()
    if self.map_property == nil or self.map_object == nil or self.map_object[self.map_property] == nil then
      return
    end

    if self.object[self.property_name] == "" then
      for _key, _value in pairs(self.map_object[self.map_property]) do
        self.object[self.property_name] = _key
      end
    else
      local _previous_key = ""
      for _key, _value in pairs(self.map_object[self.map_property]) do
        if _key == self.object[self.property_name] then
          self.object[self.property_name] = _previous_key
          return
        end
        _previous_key = _key
      end
      self.object[self.property_name] = ""
    end
  end

  function _o:right()
    if self.map_property == nil or self.map_object == nil or self.map_object[self.map_property] == nil then
      return
    end

    if self.object[self.property_name] == "" then
      for _key, _value in pairs(self.map_object[self.map_property]) do
        self.object[self.property_name] = _key
        return
      end
    else
      local _previous_key = ""
      for _key, _value in pairs(self.map_object[self.map_property]) do
        if _previous_key == self.object[self.property_name] then
          self.object[self.property_name] = _key
          return
        end
        _previous_key = _key
      end
      self.object[self.property_name] = ""
    end
  end

  function _o:reset()
    self.object[self.property_name] = ""
  end

  function _o:legend()
    return "MP: Reset to default"
  end

  return _o
end

function button_menu_item(_name, _validate_function)
  local _o = {}
  _o.name = _name
  _o.validate_function = _validate_function
  _o.last_frame_validated = 0

  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    if _selected then
      _c = text_selected_color

      if (frame_number - self.last_frame_validated < 5 ) then
        _c = 0xFFFF00FF
      end
    end

    gui.text(_x, _y,self.name, _c, text_default_border_color)
  end

  function _o:validate()
    self.last_frame_validated = frame_number
    if self.validate_function then
      self.validate_function()
    end
  end

  function _o:legend()
    return "LP: Validate"
  end

  return _o
end


-- A parent row whose Right action opens a child popup. The asymmetric
-- chevron is intentional: Left changes menu level upward; Right enters the
-- selected row's detail level.
--
-- Inside the popup the stick alone is enough: Left and Right are the value,
-- Up and Down are the row. Leaving is a row of its own rather than a direction,
-- because Left is spoken for. It sits at the bottom, where the wizard's slot
-- list already puts its way out, and so that opening the popup lands on a
-- value rather than on the exit.
function interval_popup_menu_item(_object)
  local _o = {}
  _o.name = "Loop Interval (Frames)"

  local function close_popup() current_popup = nil end

  -- Right is what opens this popup, and Right auto-repeats while held. Without
  -- a guard the same press that opens the child carries straight on into the
  -- row it lands on and starts adding to Before.
  local opened_at = nil
  local function right_locked()
    return just_opened(opened_at) or right_held_since(opened_at)
  end

  local function child(name, property, description)
    -- Left and Right are integer_menu_item's own decrement and increment, and
    -- MP its reset. Only the open guard is added.
    local item = integer_menu_item(name, _object, property, 0, 300, false, 0, nil, description)
    local _increase = item.right
    function item:right()
      if right_locked() then return end
      _increase(self)
    end
    function item:legend() return "Left: -   Right: +   MP: Reset" end
    return item
  end

  local function back_row()
    local _b = {}
    _b.name = "Back"
    function _b:draw(_x, _y, _selected)
      local c = _selected and text_selected_color or text_default_color
      gui.text(_x, _y, (_selected and "< " or "") .. self.name, c, text_default_border_color)
    end
    function _b:validate() close_popup() end
    function _b:left() close_popup() end
    -- Deliberately no Right. Right auto-repeats, and the parent row reopens on
    -- Right, so a held direction here would close the popup and open it again
    -- on the next repeat. Right also keeps one meaning that way: further in, or
    -- larger. Leaving is Left or LP.
    function _b:legend() return "Left or LP: Back" end
    function _b:description() return "Return to the menu." end
    return _b
  end

  function _o:draw(_x,_y,_selected)
    local c = _selected and text_selected_color or text_default_color
    local prefix = _selected and "< " or ""
    local before = tonumber(_object.loop_interval_before_frames) or 0
    local after = tonumber(_object.loop_interval_after_frames) or 0
    gui.text(_x,_y,prefix .. self.name .. " : (" .. before .. "/" .. after .. ")  >",c,text_default_border_color)
  end
  function _o:right()
    opened_at = emu.framecount()
    current_popup = make_popup(8,76,224,152,{
      child("Before", "loop_interval_before_frames", "Wait after Reset Distance Each Loop restores the recorded spacing,\nbefore the next playback begins."),
      child("After", "loop_interval_after_frames", "Wait after the previous playback and recovery, before spacing is reset."),
      back_row(),
    }, self.name)
    current_popup.selected_index = 1
  end
  function _o:validate() self:right() end
  function _o:left() end
  function _o:legend() return "Right/LP: Open details" end
  function _o:description()
    return "Repeat interval shown as (Before/After).\nRight opens the child settings, where the stick alone sets both\nvalues. Before is counted after Reset Distance Each Loop warps\nthe characters back."
  end
  return _o
end

-- _title is the name of the parent row. A popup on its own says Before and
-- After and nothing about what they belong to, which is fine while opening it
-- is still fresh and useless a moment later.
--
-- Over the list (x 8-224), not over the help beside it: the row's help is what
-- explains the popup.
function make_popup(_left, _top, _right, _bottom, _entries, _title)
  local _p = {}
  _p.left = _left
  _p.top = _top
  _p.right = _right
  _p.bottom = _bottom
  _p.entries = _entries
  _p.title = _title

  return _p
end

dummy_neutral = {
    "None",
    "Down Back",
    "Down",
    "Down Forward",
    "Back",
    "Forward",
    "Up Back",
    "Up",
    "Up Forward"
}
gc_button = {
    "None",
    "Punch",
    "Kick",
    "Three Punch",
    "Three Kick"
}

roll_direction = {
    "None",
    "Towards",
    "Away",
    "Random (All)",
    "Random (Left/Right Only)"
}
guard_action_type = {
    "None",
    "Guard Cancel",
    "Push Block",
    -- "Char." and "Counter" for the row's 51 characters (menu_layout).
    "Reversal - Char. Specific",
    "Reversal - Recording",
    "Reversal - Specified",
    "Counter - Char. Specific",
    "Counter Attack - Specified",
    "Counter Attack - Recording",
    "PB Recording",
    -- Appended, never inserted: the index is what the settings file stores.
    "Reversal - Action Steps",
    "Reversal - Action Patterns",
}

_push_block_type = {
    -- The six presses and their order are in the help: with them here the PB
    -- Recording row ran past its 51 characters (menu_layout).
    "None",
    "All Light",
    "All Medium",
    "All Heavy",
    "Ascending",
    "Descending"
}
-- WHAT THE LEVER IS DOING WHEN THE BUTTON GOES IN.
--
-- The fourth part of the input description, beside Motion, Delay and Button.
-- The motion's own direction used to be whatever was still held at the press,
-- so a dash could only ever produce the dash attack - Bulleta's dash-neutral
-- MP had no way to come out at all. Neutral is the entry that unlocks that;
-- the eight directions cover things like Zabel's back jump into down MK.
--
-- Forward and Back are facing-relative and resolved at the moment of the
-- press, so playing on the right side needs no separate entries.
--
-- Character Specific reads a per-character table in guardCancel.lua, for the
-- cases where one lever is simply the answer for that character.
--
-- "As Is" is the default and changes nothing.
local counter_attack_lever = {
    "As Is",
    "Neutral",
    "Up",
    "Up Forward",
    "Forward",
    "Down Forward",
    "Down",
    "Down Back",
    "Back",
    "Up Back",
    -- Appended, never inserted: this setting is stored as an INDEX into this
    -- table, so anything added in the middle silently turns a saved choice
    -- into its neighbour.
}

local counter_attack_button = {
  "None",
  "LP",
  "LK",
  "MP",
  "MK",
  "HP",
  "HK",
  "MP+HP",
  "MK+HK",
  "LP+LK",
  "MP+MK",
  "HP+HK",
}

local counter_attack_stick = {
  "None",
  "Up",
  "Up Back",
  "Down Back",
  "Up Forward",
  "Down Forward",
  "QCF",
  "QCB",
  "HCF",
  "HCB",
  "DPF",
  "DPB",
  "360",
  -- "DQCF",
  "720",
  -- Forward before back. The pair used to read back-first, which is the wrong
  -- way round for a list people scan. Note this is an INDEX list: the chain in
  -- dummyState.lua that turns the index back into a string was swapped to
  -- match, and a saved "Back Dash" therefore reads as "Forward Dash" once.
  "Forward Dash",
  "Forward Dash Cancel",
  "Back Dash",
  "Back Dash Cancel",
  -- Down, then up - the direction rides on the UP half, which is what makes
  -- it a forward or back super jump. Placed here on purpose, next to the
  -- jumps and dashes. This is an INDEX list, so everything from Character
  -- Specific onwards shifted by three; utilities.lua migrates saved settings
  -- once, keyed on settings_version.
  "Super Jump Forward",
  "Super Jump",
  "Super Jump Back",
  "Character Specific",
  -- APPENDED, NOT INSERTED (v141).
  --
  -- The plain directions were missing from this list even though
  -- make_input_sequence has always handled them - so there was no way to ask
  -- for a bare forward+button or a crouching normal without a diagonal.
  --
  -- They go on the END on purpose: this setting is stored as an INDEX into
  -- this table, so inserting them anywhere else would silently turn a saved
  -- "QCF" into something adjacent and the next test would measure the wrong
  -- move without anyone noticing.
  "Forward",
  "Back",
  "Down"
  -- "HCharge",
  -- "VCharge",
  -- "Shun Goku Ratsu", -- Gouki hidden SA1
  -- "Kongou Kokuretsu Zan", -- Gouki hidden SA2
}

local counter_attack_random_upback = {
  "None",
  "25%",
  "50%",
  "75%",
  "100%",
}

-- 0%, NOT None, ON THE THREE RATE ROWS (UI review, 2026-09-29).
--
-- They are the only rows where the player types a percentage, and None read
-- as "not randomised" - which is the opposite of what index 1 does: every
-- reader (shouldGC, get_block_chance, rolled_tech) returns false for it. The
-- index is what the settings file stores, so only the word changes. None stays
-- where it means no action at all, such as Guard Action Type = None.
gc_freq = {
    "0%",
    "25%",
    "50%",
    "75%",
    "100%",
}
-- Same five as Random Guard Action % and Random Guard %, because it is the
-- same question asked about a different reaction, and the Dummy tab already
-- teaches the reader what 0/25/50/75/100 means.
p2_throw_tech_chance = {
  "0%",
  "25%",
  "50%",
  "75%",
  "100%",
}
p2_block_chance = {
  "0%",
  "25%",
  "50%",
  "75%",
  "100%",
}
-- Drawn as the stage rather than described in words: 1 is you, 2 is the
-- dummy, | is the wall. Left/right on the lever walks along the stage.
stage_position = {
    "Off",
    "|12------|",
    "|21------|",
    "|---12---|",
    "|---21---|",
    "|------12|",
    "|------21|",
}
-- THE POSITION ROW'S BUTTONS (user, 2026-09-21).
--
-- Returning to the arrangement already stored meant picking another one and
-- back: the row changes the value to re-place, and position.lua's watcher
-- acts only on a CHANGE. So the row gets two shortcuts. LP is free on a list
-- row (there is no child to open); HP is free menu-wide (nothing dispatched
-- on it). MP keeps its reset. Off means leave everyone alone, so neither
-- shortcut does anything there - which is why reapply answers for the close
-- decision: no move, no menu close.
local position_menu_item = list_menu_item("Position", training_settings, "stage_position", stage_position, 1, "Places both characters on the stage. 1 is you, 2 is the dummy, | is the wall.\nWalls put the two touching; the middle puts them exactly where a round starts.\nOff leaves everyone alone. Left/Right pick an arrangement; the move starts\nonce the value has settled.\nLP places the pair at this setting again - practice walks them out of it.\nHP also closes the menu. Both do nothing on Off. MP resets to Off.")
function position_menu_item:validate() positionModule.reapply() end
function position_menu_item:hp()
	if positionModule.reapply() then togglemenu() end
end
function position_menu_item:legend()
	return "LP: Place again   MP: Reset   HP: Place + close"
end
guard = {
    "None",
    "Stand Block",
    "Auto Guard",
    "All Guard",
    -- Appended, never inserted: stored as an INDEX.
    --
    -- Push block belongs with HOW the dummy defends, not with what it does
    -- afterwards. Sitting in Guard Action Type it was exclusive with the
    -- counters, so "push block, then see what punishes" could not be set up at
    -- all - and that question (is a dash attack guaranteed after a push
    -- block?) is answered from the attacking side anyway, which is why this
    -- needs nothing from Guard Action Type.
    --
    -- The strength is part of the entry rather than a second row. The menu is
    -- only so wide, and a separate Push Block Type line for it was a row spent
    -- on three values.
    "Push Block (All Light)",
    "Push Block (All Medium)",
    "Push Block (All Heavy)",
    -- AFTER HIT GUARD / FIRST GUARD ONLY (autoguard.lua; user, 2026-10-24:
    -- the names, and "ガード行に入れるべき" - how the dummy guards, not a roll).
    -- Both guard as All Guard does, heights included. The 3rd Strike training
    -- mode has them as "after first hit" / "first hit" on its Blocking row.
    "After Hit Guard",
    "First Guard Only"
}
input_event_type = {
  "None",
  "Guard Cancel",
  "Push Block"
}
-- The Playback Slot's list (v11.7.28: "Last Recording" went - nothing writes it).
recording_slot = {
  "Slot 1",
  "Slot 2",
  "Slot 3",
  "Slot 4",
  "Slot 5",
}
anak_projectile = {
  "None",
  "Bulleta St.Hk",
  "Bulleta Missile",
  "Demitri Chaos Flare",
  "Morrigan Soul Fist",
  "Morrigan Air Soul Fist",
  "Anakaris Curse",
  "Aulbath Sonic Wave",
  "Lei-Lei Anki Oh",
  "Lilith Soul Flash",
  "Jedah Dio Sega"
}

-- This is for button or stick
local function check_for_counter_attack_disabled()
  return training_settings.guard_action ~= 6 and
          training_settings.guard_action ~= 8
end

local function check_for_gc_disabled()
  return training_settings.guard_action ~= 2 -- GC
end

local function check_for_pb_disabled_rev()
  return training_settings.guard_action ~= 0xA -- PB
end
local function check_for_pb_disabled()
  -- Only for the guard-action version. The Guard entries carry their own
  -- strength, so this row stays out of their way.
  return training_settings.guard_action ~= 0x3 -- PB
end

local pb_button_menu_item = list_menu_item("Push Block Type", training_settings, "pb_type", _push_block_type, 1, {
  "No push block will be performed",
  "A light Push block will be input.\n(lp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window.",
  "A medium Push block will be input.\n(mp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window.",
  "A heavy Push block will be input.\n(hp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window.",
  "An ascending push block will be input.\nSix presses, light up to heavy: LP, LK, MP, MK, HP, HK.",
  "A descending push block will be input.\nSix presses, heavy down to light: HP, HK, MP, MK, LP, LK."
})
pb_button_menu_item.is_disabled = check_for_pb_disabled

local pb_rev_button_menu_item = list_menu_item("Push Block Type (PB Recording)", training_settings, "pb_type_rec", _push_block_type, 1, {
  "No push block will be performed",
  "A light Push block will be input.\n(lp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window.",
  "A medium Push block will be input.\n(mp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window.",
  "A heavy Push block will be input.\n(hp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window.",
  "An ascending push block will be input.\nSix presses, light up to heavy: LP, LK, MP, MK, HP, HK.",
  "A descending push block will be input.\nSix presses, heavy down to light: HP, HK, MP, MK, LP, LK."
})
pb_rev_button_menu_item.is_disabled = check_for_pb_disabled_rev

local gc_button_menu_item = list_menu_item("Guard Cancel Button", training_settings, "gc_button", gc_button, 1,
      "The button the dummy presses for the guard cancel.\nThree Punch and Three Kick are the two button-pair guard cancels.")
gc_button_menu_item.is_disabled = check_for_gc_disabled

local counter_attack_stick_menu_item = list_menu_item("Input Motion", training_settings, "counter_attack_stick", counter_attack_stick, 1, "The motion to be input on reversal or counters.\nPlaced by the tick hook so the last entry lands on the actionable Tick,\nwhichever motion is chosen - it is no longer late by the number of inputs.")
counter_attack_stick_menu_item.is_disabled = check_for_counter_attack_disabled

local counter_attack_button_menu_item = list_menu_item("Button", training_settings, "counter_attack_button", counter_attack_button, 1, "In general the strength of move used.\nIf stick is set to none this can be used as a counterpoke.")
local counter_attack_lever_menu_item = list_menu_item("Button Lever", training_settings, "counter_attack_lever", counter_attack_lever, 1, "The lever held at the moment the BUTTON goes in. The motion itself is untouched.\nAs Is keeps whatever the motion ended on - for a dash that is the dash attack.\nNeutral releases it, which is how a dash-neutral normal comes out.\nOn a dash cancel this replaces the reverse direction, so the cancel will not\nhappen. With Button None it replaces the motion's last direction instead;\nNeutral is ignored then, so the motion goes in as it is (Up still jumps).")
counter_attack_button_menu_item.is_disabled = check_for_counter_attack_disabled
counter_attack_lever_menu_item.is_disabled = check_for_counter_attack_disabled

-- -1 IS "Auto" (v198).
--
-- The range starts one below zero so the item can carry a value that is not a
-- tick count. Auto means "use the character's own dash attack timing", which
-- only exists for a dash - for every other guard action it behaves as 0. The
-- point is that a dash attack works without the user looking anything up,
-- while still being a number they can take over at any time.
--
-- RENAMED IN v11.7.21.2, from Guard Action Delay (Ticks). That name read as
-- "the whole guard action starts later", which is Random Start Wait's job; what
-- this does is wait in front of the BUTTON - after the motion for Specified,
-- before the presses for Push Block and PB Recording, which read the same
-- setting - so it is named after the button, and as a Wait, the word the step
-- editor uses for the same thing. One name for every type (user, 2026-10-03).
-- The key stays gc_delay so saved settings read as before. The top is 60 like
-- every other timing row (it was 50 here against 30 in guardCancel).
local GAD_NAME = "Button Wait"
local guard_action_delay_menu_item = integer_menu_item(
      GAD_NAME, training_settings, "gc_delay", -1, 60, false, -1, 0,
      "How long after the MOTION the button is pressed, in game Ticks. The motion still\ncomes out at the earliest moment: Forward Dash + HP with 14 gives the fastest\ndash, then HP 14 Ticks later.\nAuto uses the character's own dash attack timing, and only means anything for a\ndash - anything else treats it as 0. Three displayed frames are four Ticks.\nMeasured after a GUARD; after a HIT it is not always enough (Morrigan, Jedah)."
    )
-- Auto EXISTS ONLY FOR THE FOUR DASH MOTIONS (v199).
--
-- It fills in a per-character dash timing, so on anything else there is
-- nothing for it to mean. Rather than show a setting that does nothing, the
-- item stops at 0 unless one of the dashes is selected, and a stored -1 left
-- over from a dash reads as 0 while some other motion is chosen.
--
-- Derived from the list by NAME rather than written as numbers. The setting is
-- stored as an index, so a hand-written index here would silently point at the
-- wrong motion the next time an entry is added - which is the same trap the
-- list's own comment warns about.
local AUTO_DASH_NAMES = {
  ["Back Dash"] = true, ["Back Dash Cancel"] = true,
  ["Forward Dash"] = true, ["Forward Dash Cancel"] = true,
}
local AUTO_DASH_INDEX = {}
for _i, _name in ipairs(counter_attack_stick) do
  if AUTO_DASH_NAMES[_name] then AUTO_DASH_INDEX[_i] = true end
end
local function auto_delay_available()
  return AUTO_DASH_INDEX[training_settings.counter_attack_stick] == true
end

-- integer_menu_item prints the raw number, and "-1" is not what -1 means here.
local _gad_draw = guard_action_delay_menu_item.draw
guard_action_delay_menu_item.draw = function(self, _x, _y, _selected)
  local _v = self.object[self.property_name] or 0
  if _v >= 0 then return _gad_draw(self, _x, _y, _selected) end
  local _c = text_default_color
  local _prefix, _suffix = "", ""
  if _selected then
    _c = text_selected_color
    _prefix, _suffix = "< ", " >"
  end
  -- NEVER SHOW THE RAW -1.
  --
  -- It is the stored value for Auto, not a delay, and it only means anything
  -- on a dash. On anything else the setting BEHAVES as 0 (kd_delay_ticks
  -- treats it that way), so 0 is what it has to read - a menu that says -1
  -- while the tool uses 0 is just wrong on screen. This is the state the tool
  -- starts in, since the default motion is not a dash.
  local _label = auto_delay_available() and "Auto" or "0"
  gui.text(_x, _y, _prefix..self.name.." : ".._label.._suffix, _c,
           text_default_border_color)
end

-- Stop at 0 rather than stepping onto Auto when it is not on offer.
local _gad_left = guard_action_delay_menu_item.left
guard_action_delay_menu_item.left = function(self)
  _gad_left(self)
  if not auto_delay_available() and (self.object[self.property_name] or 0) < 0 then
    self.object[self.property_name] = 0
  end
end

guard_action_delay_menu_item.is_disabled = function()
  return  training_settings.guard_action == 1 or -- None
          training_settings.guard_action == 9 or -- CA Record
          training_settings.guard_action == 5 or -- REV record
          training_settings.guard_action == 7 or -- CA char Specific
          training_settings.guard_action == 4 or -- REV char Specific
          training_settings.guard_action == 2 or -- GC (see gc_input_delay_menu_item below)
          -- A sequence carries its own waits, one per step. Two places to set
          -- the same thing is how they end up disagreeing.
          training_settings.guard_action == 0xB or
          training_settings.guard_action == 0xC
end

-- RANDOM DELAY ON THE BUTTON (v11.7.21.2; user: press dash attacks and jump
-- attacks later). A fresh 0..N on top of the row above for every reversal or
-- counter; the motion is not moved. Indented under that row (indent 2 in
-- get_menu), the way the step editor puts its Random Delay under Wait, and
-- written 0-N like Random Start Wait. Specified only: Push Block reads the
-- row above too, but nothing asked for its presses to wander.
local button_random_delay_item = integer_menu_item("Random Delay", training_settings,
      "button_random_delay", 0, 60, false, 0, nil,
      "A random 0 to this many Ticks on top of the Button Wait above, drawn again\nfor every reversal or counter. 0 is off. The motion still goes in at once and\nonly the button moves, so a dash or jump attack lands at a different point.\nToo late and the game decides: a special's motion is kept 14-19 Ticks, then a\nnormal comes out; once a dash or jump is over there is no dash or jump attack.")
function button_random_delay_item:draw(_x, _y, _selected)
  local _c = text_default_color
  local _prefix, _suffix = "", ""
  if _selected then
    _c = text_selected_color
    _prefix, _suffix = "< ", " >"
  end
  local _v = tonumber(self.object[self.property_name]) or 0
  local _label = (_v > 0) and ("0-" .. _v) or "0"
  gui.text(_x, _y, _prefix .. self.name .. " : " .. _label .. _suffix, _c,
           text_default_border_color)
end
button_random_delay_item.is_disabled = function()
  local _ga = training_settings.guard_action
  return _ga ~= 6 and _ga ~= 8
end

-- LOOP FOR THE TWO SPECIFIED TYPES (handoff 2026-10-14, 14). A dash and an
-- attack set up here can be repeated for a PB / GC drill without building the
-- same thing again in Action Steps. One switch for both types; when the next
-- one starts is not a choice here - always as Auto (Landing) does, which on the
-- ground means once the dummy can act again (actionSequenceRunner,
-- loop_refill). The Action Steps rows keep their own keys.
local specified_loop_item = checkbox_menu_item("Loop", training_settings, "specified_loop", false,
      "Runs the same reversal or counter again after it ends, until the guard\naction changes or a new one arms. The first still needs its usual chance.\nAn airborne action comes back on the landing, as Auto (Landing) does; one\non the ground comes back when the dummy can act again.\nButton Wait, Random Delay and Random Start Wait apply to every repeat.")
specified_loop_item.is_disabled = button_random_delay_item.is_disabled

-- GC専用の任意フレーム入力ディレイ。共用の guard_action_delay_menu_item
-- (gc_delay) は「シーケンス先頭に Neutral を挿入する」方式で、GC 分岐は
-- 常に最速で queue されるため入力開始自体は遅らせられない - 詳細は
-- guardCancel.lua の service_gc_input_delay() の note を参照。
local gc_input_delay_menu_item = integer_menu_item(
      "GC Input Delay (Ticks)", training_settings, "gc_input_delay", 0, 50, false, 0, 0,
      "Holds the guard cancel back by this many game Ticks,\nto simulate human input speed. Not a frame count."
    )
gc_input_delay_menu_item.is_disabled = check_for_gc_disabled

-- GALLON'S BEAST CANNON TURNS AFTER A GUARD CANCEL (user, 2026-11-08).
--
-- Gallon's guard cancel is a Beast Cannon, which turns on any direction + P:
-- once for the normal one, four times for ES (user). Each turn is a direction
-- and a wait in Ticks - turn 1 from the Tick the cannon came out, each later
-- one from the Tick the turn before came out. guardCancel.lua GA.bc_turn_tick
-- puts them in, and only while the cannon is out. Rows for Gallon only, and
-- only as many as the
-- Guard Cancel Button allows; a turn set to None closes the ones after it.
local _bc_turn_dirs = {
  "None", "Up", "Up Forward", "Forward", "Down Forward",
  "Down", "Down Back", "Back", "Up Back",
}
local function bc_turns_allowed()
  if training_settings.guard_action ~= 2 then return 0 end
  local _c = memory.readbyte(0xFF8B82)
  if _c ~= 0x02 and _c ~= 0x12 then return 0 end
  -- 2 is Punch (one P), 4 Three Punch (the ES): dummyState.lua get_gc_button.
  if training_settings.gc_button == 2 then return 1 end
  if training_settings.gc_button == 4 then return 4 end
  return 0
end
local function bc_turn_disabled(_n)
  if _n > bc_turns_allowed() then return true end
  for _k = 1, _n - 1 do
    if (training_settings["bc_turn" .. _k] or 1) == 1 then return true end
  end
  return false
end
local bc_turn_items = {}
for _n = 1, 4 do
  local _turn = list_menu_item(_n == 1 and "Beast Cannon Turn 1" or ("Turn " .. _n), training_settings,
    "bc_turn" .. _n, _bc_turn_dirs, 1,
    "Gallon's Beast Cannon after the guard cancel turns this way: the direction\n+ LP, put in only while the cannon is out. Forward is the way Gallon faces\nthen. One turn for the normal cannon (Punch), four for ES (Three Punch).")
  _turn.is_disabled = function() return bc_turn_disabled(_n) end
  local _delay = integer_menu_item("Turn " .. _n .. " Delay (Ticks)", training_settings,
    "bc_turn" .. _n .. "_delay", 1, 60, false, 10, 0,
    _n == 1 and "Ticks from the Tick the Beast Cannon came out to this turn."
      or "Ticks from the Tick the turn before came out to this turn.")
  _delay.is_disabled = function()
    return bc_turn_disabled(_n) or (training_settings["bc_turn" .. _n] or 1) == 1
  end
  -- The field indent() sets; indent() itself is defined further down.
  _turn.indent = 2
  _delay.indent = 3
  bc_turn_items[#bc_turn_items + 1] = _turn
  bc_turn_items[#bc_turn_items + 1] = _delay
end

local guard_action_frequency_menu_item = list_menu_item("Random Guard Action %", training_settings, "gc_freq", gc_freq,1, "How often the dummy does what Guard Action Type is set to, rolled once per\nchance. 0% never does it: while a Guard Action Type is set, this row is\norange when the cursor is on another row, and the bottom line says why.")
guard_action_frequency_menu_item.is_disabled = function() return training_settings.guard_action == 1 end

-- GUARDS BEFORE ACTION (user, 2026-12-28: as in Street Fighter 6, the fastest
-- answer after a set number of guards). Right under Random Guard Action %: the
-- count decides which guard is a chance, the percentage then whether the dummy
-- takes it. guardCancel.lua (gc_guards) says what is counted and when it starts
-- over.
local guards_before_action_item = integer_menu_item("Guards Before Action", training_settings,
      "guards_before_action", 1, 20, false, 1, nil,
  "How many hits in a row the dummy guards before its guard action answers a\n"
  .. "guard. 1 answers every guard. A Reversal or Counter Attack needs a gap after\n"
  .. "that hit: with none, the next hit can catch the dummy's input.\n"
  .. "Starts over when the dummy is hit, once it has acted, and 12 Ticks after it\n"
  .. "can act (later while the attacker is still in an attack).\n"
  .. "After a hit and on wake-up the count holds nothing back.")
guards_before_action_item.is_disabled = function() return training_settings.guard_action == 1 end

-- AFTER AIR GUARD (user, 2026-12-30). A guard in the air opens none of the windows
-- a guard on the ground does, so a guard action never answered one. The row says
-- whether it does, and where: guardCancel.lua, GA.air_chance.
local after_air_guard_item = list_menu_item("After Air Guard", training_settings,
      "after_air_guard", { "No Action", "In the Air", "On Landing" }, 1,
  "Whether Guard Action Type also answers a guard in the air.\n"
  .. "No Action: it does not.\n"
  .. "In the Air: on the first Tick the dummy can act, before it lands. What the\n"
  .. "character cannot do in the air does not come out.\n"
  .. "On Landing: on the first Tick back on the ground.\n"
  .. "Char. Specific: once the dummy stands after the landing, on both.")
-- Guard Cancel and the push blocks answer a guard on the ground only.
after_air_guard_item.is_disabled = function()
  local _ga = training_settings.guard_action
  return _ga == 1 or _ga == 2 or _ga == 3 or _ga == 10
end

-- RANDOM START WAIT (user, 2026-10-02). One setting, two rows: here under the two
-- rows above - whether it acts is drawn first, then how long it
-- waits - and on the Recording tab under Loop Interval. Same property, so the
-- two always read the same. randomStartWait.lua says what waits and what not.
local function random_start_wait_item(description)
  local item = integer_menu_item("Random Start Wait", training_settings,
        "random_start_wait", 0, 60, false, 0, nil, description)
  -- 0 to N, because that is what is drawn. 0 alone is off.
  function item:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix, _suffix = "", ""
    if _selected then
      _c = text_selected_color
      _prefix, _suffix = "< ", " >"
    end
    local _v = tonumber(self.object[self.property_name]) or 0
    local _label = (_v > 0) and ("0-" .. _v) or "0"
    gui.text(_x, _y, _prefix .. self.name .. " : " .. _label .. _suffix, _c,
             text_default_border_color)
  end
  return item
end
local dummy_random_start_wait_item = random_start_wait_item(
  "Waits a random number of game Ticks, 0 up to this, before the dummy's own\n"
  .. "action starts - drawn again every time. 0 is off: as fast as before.\n"
  .. "Reversal and Counter Attack of every kind, and each Loop Steps lap.\n"
  .. "Defence never waits: Guard, Push Block, Guard Cancel, throw tech.\n"
  .. "A reversal that waits goes in once the dummy can act, so it is never sooner\n"
  .. "than its input takes. The same setting as Recording > Random Start Wait.")
-- Shown where it does something: not for None, Guard Cancel or Push Block,
-- which are defence.
dummy_random_start_wait_item.is_disabled = function()
  local _ga = training_settings.guard_action
  return _ga == 1 or _ga == 2 or _ga == 3
end
local recording_random_start_wait_item = random_start_wait_item(
  "Waits a random number of game Ticks, 0 up to this, before a recording starts\n"
  .. "playing - drawn again every time. 0 is off.\n"
  .. "Play Recording, the playback hotkey, every Looped Playback pass (after Loop\n"
  .. "Interval), and the Recording guard actions on the Dummy tab.\n"
  .. "The Recording Wizard's check playback does not wait.\n"
  .. "The same setting as Dummy > Random Start Wait.")

-- AUTO-FLIP INPUTS ON SIDE SWITCH (user, 2026-10-09). One setting, two rows, as
-- Random Start Wait: on the Dummy tab after the guard action rows, and on the
-- Recording tab under Reset Distance Each Loop. inputOrientation.lua says what
-- a run is and when its facing is taken.
local AUTO_FLIP_HELP =
  "On: the dummy's recordings, Action Steps and Specified inputs swap left and\n"
  .. "right when the characters switch sides. Off: each playback, run or loop lap\n"
  .. "uses the orientation at its first input, with no automatic left/right swap.\n"
  .. "Direction changes in the recording or Steps still occur as defined.\n"
  .. "Use Off to test cross-up option selects. The dummy's guard is unaffected.\n"
local dummy_auto_flip_item = checkbox_menu_item("Auto-Flip Inputs on Side Switch",
  training_settings, "auto_flip_inputs", true,
  AUTO_FLIP_HELP .. "The same setting as Recording > Auto-Flip Inputs on Side Switch.")
local recording_auto_flip_item = checkbox_menu_item("Auto-Flip Inputs on Side Switch",
  training_settings, "auto_flip_inputs", true,
  AUTO_FLIP_HELP .. "The same setting as Dummy > Auto-Flip Inputs on Side Switch.")

function set_p1_reversal_names()
  return charMovesModule.get_player_movelists().P1.reversal_names
end
function set_p2_reversal_names()
  return charMovesModule.get_player_movelists().P2.reversal_names
end
-- NEITHER OF THESE TWO IS ON A TAB. get_menu() never lists them, so the P1
-- reversal hack has no way in from the menu at all - the settings exist and
-- charMoves fills the list, but nothing draws it. Left in place because the
-- feature is wired up everywhere else; it just needs an entry.
local p1_reversal_names = set_p1_reversal_names()
local p1_reversal_list_menu_item = list_menu_item("P1 Reversal List", training_settings, "p1_reversal_list", p1_reversal_names, 1)
local p1_reversal_strength_menu_item = list_menu_item("Reversal Strength", training_settings, "p1_reversal_strength", { "Light", "Medium","Heavy","ES"}, 1)

local function char_specific_reversal_is_disabled()
  return  training_settings.guard_action ~= 4 and
          training_settings.guard_action ~= 7
end
-- Why the tool will not run the chosen row now, or nil (charMoves.lua, in front
-- of get_moves_Anakaris). Said the way a 0% is said: ZERO_RATE_COLOR below.
local function p2_reversal_refusal()
  local _rows = charMovesModule.get_player_movelists().P2.reversals
  local _move = _rows and _rows[training_settings.p2_reversal_list]
  return _move and _move.refusal and _move.refusal() or nil
end
local function p2_reversal_unlisted(_position)
  local _rows = charMovesModule.get_player_movelists().P2.reversals
  local _move = _rows and _rows[_position]
  return _move ~= nil and _move.unlisted == true
end
-- THE LIVE ONE IS IN guiRegister, NOT HERE. It rebuilds this item every frame
-- from the current character's move list and reassigns this same local BEFORE
-- calling get_menu(), so the name and description written here are never the
-- ones on screen - the tab shows "P2 Reversal List" with the code-hack
-- warning. Keep the two in step or edits here look like they did nothing.
local p2_reversal_names = set_p2_reversal_names()
local p2_reversal_list_menu_item = list_menu_item("P2 Reversal List", training_settings, "p2_reversal_list", p2_reversal_names, 1, nil, "These are 1f reversals triggered with code hacks. The inputs are not performed.\nPlease use caution! For instance throws cannot be done with lights.\nEX should be done with the ES value.")
p2_reversal_list_menu_item.is_disabled = char_specific_reversal_is_disabled
p2_reversal_list_menu_item.skip = p2_reversal_unlisted
p2_reversal_list_menu_item.warn = p2_reversal_refusal
p2_reversal_list_menu_item.warning = p2_reversal_refusal
local p2_reversal_strength_menu_item = list_menu_item("Reversal Strength", training_settings, "p2_reversal_strength", { "Light", "Medium","Heavy","ES"}, 1, nil, "The strength of the reversal.\nPlease use normal game values (e.g. EX for EX moves)")
p2_reversal_strength_menu_item.is_disabled = char_specific_reversal_is_disabled
local p2_block_chance_menu_item = list_menu_item("Random Guard %", training_settings, "p2_block_chance", p2_block_chance, 1, "How often the dummy blocks. 0% never blocks.\nRead by Stand Block, All Guard and Push Block (Guard row). While one of those\nis set and this is 0%, the dummy will not block at all: this row is orange\nwhen the cursor is on another row, and the bottom line says why.")
-- ENABLED EXACTLY WHERE THE VALUE IS STILL READ.
--
-- It was hidden on anything but Stand Block (2) and All Guard (4), but
-- autoguard.lua routes 2 and EVERYTHING FROM 4 UP through the same
-- dummy_guard, and that consults this chance before it holds Back:
--
--   if globals.options.guard == 2 or globals.options.guard >= 4 then
--
-- So Push Block (5/6/7) was being throttled by a row the player could not
-- see, and with the shipped default of "None" it never guarded and so never
-- pushed - reported as "push block does not happen when All Guard's random
-- guard is 0" (user, 2026-09-12). Hiding the row did not remove the
-- dependency, it only hid it.
p2_block_chance_menu_item.is_disabled = function()
	-- After Hit Guard / First Guard Only (8, 9) guard by the hit, not a roll.
	return (training_settings.guard ~= 2 and training_settings.guard < 4) or training_settings.guard >= 8
end

-- A 0% THAT STOPS WHAT ANOTHER ROW PICKED IS SAID, NOT CHANGED
-- (UI review, 2026-09-29).
--
-- Guard and Guard Action Type pick WHAT the dummy does; these two rows say HOW
-- OFTEN, and both ship at 0%. Picking All Guard or a guard action with the
-- rate still at 0% looked like switching it on and did nothing. A 0% can be
-- deliberate, so the value is left alone: the rate row turns orange, and with
-- the cursor on any of the rows involved the legend line says why. The same
-- orange as the Action Steps warning, which says this about its own screen.
ZERO_RATE_COLOR = "#FF7F00"
local function block_rate_stops_guard()
	return not p2_block_chance_menu_item.is_disabled()
	   and training_settings.p2_block_chance == 1
end
local function action_rate_stops_action()
	return training_settings.guard_action ~= nil and training_settings.guard_action ~= 1
	   and training_settings.gc_freq == 1
end
local function block_rate_warning()
	if block_rate_stops_guard() then return "Random Guard % is 0%: the dummy never blocks." end
	return nil
end
local function action_rate_warning()
	if action_rate_stops_action() then return "Random Guard Action % is 0%: it never runs." end
	return nil
end
p2_block_chance_menu_item.warn = block_rate_stops_guard
p2_block_chance_menu_item.warning = block_rate_warning
guard_action_frequency_menu_item.warn = action_rate_stops_action
guard_action_frequency_menu_item.warning = action_rate_warning
-- THE SAME FOR A PUSH BLOCK TYPE LEFT AT NONE (user, 2026-12-29).
--
-- Both Push Block Type rows ship at None: Push Block then does nothing at all,
-- and PB Recording plays the recording without pushing first. Guard = Push Block
-- (All ...) pushes by itself, whatever these rows say, so nothing is stopped
-- there (measured 2026-12-29 with every Guard value). 0 is what older settings
-- files hold for the second row (config.lua), and it reads as None too.
local function push_type_stops_push()
	local _guard, _type = training_settings.guard or 1, nil
	if _guard >= 5 and _guard <= 7 then return false end
	if training_settings.guard_action == 0x3 then _type = training_settings.pb_type
	elseif training_settings.guard_action == 0xA then _type = training_settings.pb_type_rec end
	return _type ~= nil and _type <= 1
end
local function push_type_warning()
	if push_type_stops_push() then return "Push Block Type is None: no push block." end
	return nil
end
pb_button_menu_item.warn = push_type_stops_push
pb_button_menu_item.warning = push_type_warning
pb_rev_button_menu_item.warn = push_type_stops_push
pb_rev_button_menu_item.warning = push_type_warning
-- On Guard Action Type: what stops all of it first, then the push block.
local function guard_action_warning()
	return action_rate_warning() or push_type_warning()
end
local function with_warning(_item, _fn)
	_item.warning = _fn
	return _item
end
-- On the legend line, right-aligned: the legend is short on these rows.
function draw_entry_warning(_entry, _right, _y)
	if _entry == nil or _entry.warning == nil then return end
	local _w = _entry.warning()
	if _w == nil then return end
	gui.text(_right - drawn_width(_w), _y, _w, ZERO_RATE_COLOR, text_default_border_color)
end

-- SHOWN ONLY WHEN GUARD ACTION TYPE IS "Reversal - Action Steps" (0xB).
--
-- The row used to carry no is_disabled at all, so it sat at the end of the
-- Dummy tab whatever the guard action was - and with the longer lists it was
-- the row that overflowed onto the second column. The menu hides disabled rows
-- and navigation skips them, so gating here removes the row from the list
-- instead of greying it. The saved list itself survives the switch: this gates
-- the ROW, not the data, and Guard Action Type = Reversal - Action Steps is
-- what shows it and runs it again.
local reversal_action_steps_item = actionSequenceEditorModule.parent_item("reversal", "Reversal Action Steps")
reversal_action_steps_item.is_disabled = function()
	return training_settings.guard_action ~= 0xB
end

-- THE LIBRARY SITS BESIDE THE LIST, GATED THE SAME WAY.
--
-- Same reason the row above is gated: the menu hides disabled rows and
-- navigation skips them, so this removes the row rather than greying it. The
-- saved patterns survive the switch - this gates the ROW, not the data.
local reversal_action_patterns_item =
	actionSequenceEditorModule.patterns_parent_item("reversal", "Reversal Action Patterns")
reversal_action_patterns_item.is_disabled = function()
	return training_settings.guard_action ~= 0xC
end

-- LOOP: THE LIST STARTS AGAIN WHEN IT ENDS.
--
-- Two rows, because they are two questions. Whether it repeats is a switch;
-- when the next pass starts is the same "when" a step's Wait answers, and it
-- keeps that row's vocabulary - Auto one step below zero, then a count.
local action_steps_loop_switch = checkbox_menu_item(
      "Loop Steps", training_settings, "action_steps_loop", false,
      "Runs the list again when it ends, until the guard action changes or a\nnew reversal arms.\nLoop Wait below says how long after the last step the first one comes\nback round."
    )

-- The ceiling is the editor's own WAIT_MAX: this value IS step one's wait on
-- every pass after the first (see the runner's LOOP_AUTO note).
-- Mirrors LOOP_LANDING in actionSequenceRunner. Named here so the row and
-- the runner cannot drift apart silently.
local LOOP_WAIT_LANDING = -2
local action_steps_loop_wait_item = integer_menu_item(
      "Loop Wait", training_settings, "action_steps_loop_wait", -2, 120, false, -1, 0,
      "How long after the last step the first one starts again, in game Ticks.\nAuto (After) starts it when the dummy can act - fine for a blocking drill,\nbut NOT the fastest: the input begins then, so a dash is three Ticks later.\nAuto (Landing) starts it so the first step arrives ON the touchdown, which\nis what a hop into an air normal needs to loop at full speed.\nA number lands the first step on that Tick, counted from the last one."
    )

-- Zero is not a supported loop boundary. Keep Auto at -1, but make Left and
-- Right move directly between Auto and 1 so zero cannot be selected in the UI.
local _aslw_left = action_steps_loop_wait_item.left
action_steps_loop_wait_item.left = function(self)
  _aslw_left(self)
  if self.object[self.property_name] == 0 then
    self.object[self.property_name] = -1
  end
end
local _aslw_right = action_steps_loop_wait_item.right
action_steps_loop_wait_item.right = function(self)
  _aslw_right(self)
  if self.object[self.property_name] == 0 then
    self.object[self.property_name] = 1
  end
end

-- integer_menu_item prints the raw number, and -1 is not a number of ticks.
-- Auto's bracket is the same question the editor's Wait row answers - the step
-- before the loop's first step is the LAST step of the list - so it carries a
-- count where there is one and After where there is not. Saying After over a
-- number would promise something the row does not do.
-- PIT OF BLAME IS NOT A REVERSAL, SO IT IS NOT A GUARD ACTION.
--
-- It is used while ANAKARIS is down, to swallow a follow-up hit, and the
-- ordinary reversal window opens far too late for that - which is why it has
-- had a trigger of its own in guardCancel from the start. Until now the only
-- way to reach that trigger was to pick the move in Character Specific
-- Reversal, which also meant giving up whatever else that setting was for.
--
-- One row of its own, so it can be on at the same time as any guard action.
-- Anakaris only: on anyone else the row would be a choice that changes
-- nothing, which is the rule the Air Dash list already follows.
local _pit_of_blame_type = {
    "None",
    "Normal",
    "ES",
    -- Appended: stored as an index.
    "Random",
}
local pit_of_blame_item = list_menu_item("Pit of Blame", training_settings, "pit_of_blame", _pit_of_blame_type, 1, {
  "Off.",
  "While down, Anakaris swallows the opponent's follow-up hit.\nOne kick.",
  "The ES version. Two kicks.\nCosts meter, and is the one that catches more.",
  "None, Normal or ES, picked at random once per knockdown - so whether it comes\nat all is part of the guess.",
})
pit_of_blame_item.is_disabled = function()
	-- $382 is the character id the rest of the tool reads P2 by. 0x06 is
	-- Anakaris; Oboro and the boss forms are not him and get no row.
	return memory.readbyte(0xFF8B82) ~= 0x06
end

local _aslw_draw = action_steps_loop_wait_item.draw
action_steps_loop_wait_item.draw = function(self, _x, _y, _selected)
  local _v = self.object[self.property_name] or -1
  if _v >= 0 then return _aslw_draw(self, _x, _y, _selected) end
  -- -2 is Auto (Landing): the restart is timed off the touchdown rather than
  -- off the dummy becoming able to act. Kept above the Auto (After) branch
  -- because that one answers for every negative value.
  if _v == LOOP_WAIT_LANDING then
    local _cl = _selected and text_selected_color or text_default_color
    local _pl = _selected and "< " or ""
    local _sl = _selected and " >" or ""
    gui.text(_x, _y, _pl..self.name.." : Auto (Landing)".._sl, _cl,
             text_default_border_color)
    return
  end
  local _c = text_default_color
  local _prefix, _suffix = "", ""
  if _selected then
    _c = text_selected_color
    _prefix, _suffix = "< ", " >"
  end
  local _n = actionSequenceRunnerModule.loop_auto_ticks("reversal")
  local _label = (_n ~= nil) and ("Auto (".._n..")") or "Auto (After)"
  gui.text(_x, _y, _prefix..self.name.." : ".._label.._suffix, _c,
           text_default_border_color)
end

-- Gated with the row they belong to: the list is only reachable, and only runs,
-- under Reversal - Action Steps.
local function action_steps_rows_disabled()
	-- Both sources run the same list machinery, so the loop belongs to both.
	return training_settings.guard_action ~= 0xB
		and training_settings.guard_action ~= 0xC
end
action_steps_loop_switch.is_disabled = action_steps_rows_disabled
action_steps_loop_wait_item.is_disabled = action_steps_rows_disabled

--1 "None",
--2 "Guard Cancel",
--3 "Push Block",
--4 "Reversal - Char. Specific",
--5 "Reversal - Recording",
--6 "Reversal - Specified",
--7 "Counter - Char. Specific",
--8 "Counter Attack - Specified",
--9 "Counter Attack - Recording",


local anak_menu_item = list_menu_item("Anak Projectile", training_settings, "anak_projectile", anak_projectile ,1, "Choose Which Projectile Anakaris has eaten")
anak_menu_item.is_disabled = function()
  return globals and globals.getCharacter(0xFF8400) ~= "Anakaris"
end
local lei_lei_stun_menu_item = checkbox_menu_item("Lei-Lei Always Stun Item", training_settings, "lei_lei_stun_item", false, "Lei-Lei will always toss a stun item")
lei_lei_stun_menu_item.is_disabled = function()
  return globals and globals.getCharacter(0xFF8400) ~= "Lei-Lei"
end
local lilith_gps_menu_item = integer_menu_item("Gloomy Puppet Show", training_settings, "lilith_gps", 0, 6, false, 0, nil, "Select which Gloomy Puppet Show Lilith will perform.\n0 = random")
lilith_gps_menu_item.is_disabled = function()
	return globals and globals.getCharacter(0xFF8400) ~= "Lilith"
end

local is_random_playback_on = function() return training_settings.random_playback == false end
local enable_slot_1_menu_item = checkbox_menu_item("Enable Slot 1", training_settings, "enable_slot_1", 0, "Enable this slot for random recording")
enable_slot_1_menu_item.is_disabled = is_random_playback_on 
local enable_slot_2_menu_item = checkbox_menu_item("Enable Slot 2", training_settings, "enable_slot_2", 0, "Enable this slot for random recording")
enable_slot_2_menu_item.is_disabled = is_random_playback_on
local enable_slot_3_menu_item = checkbox_menu_item("Enable Slot 3", training_settings, "enable_slot_3", 0, "Enable this slot for random recording")
enable_slot_3_menu_item.is_disabled = is_random_playback_on
local enable_slot_4_menu_item = checkbox_menu_item("Enable Slot 4", training_settings, "enable_slot_4", 0, "Enable this slot for random recording")
enable_slot_4_menu_item.is_disabled = is_random_playback_on
local enable_slot_5_menu_item = checkbox_menu_item("Enable Slot 5", training_settings, "enable_slot_5", 0, "Enable this slot for random recording")
local enable_slot_items = { enable_slot_1_menu_item, enable_slot_2_menu_item, enable_slot_3_menu_item,
                            enable_slot_4_menu_item, enable_slot_5_menu_item }
enable_slot_5_menu_item.is_disabled = is_random_playback_on

-- A ROW THAT ONLY MATTERS WHILE ANOTHER ROW IS ON.
--
-- Five settings do nothing at all unless their parent is on: the three that
-- live inside the scrolling input bar, the pushbox axis inside the hitbox
-- display, and the dummy's input column inside the HUD. Leaving them visible
-- while they cannot act is what made the Display tab read as a wall of
-- switches, and the draw loop already hides is_disabled rows and navigation
-- already skips them (see the Reversal Action Steps row on the Dummy tab).
--
-- The test is ~= true rather than a falsy check because that is how each
-- parent's OWN consumer reads it - hud() and render_hitboxes() and the
-- master script all ask for == true, so a leftover 1 in a settings file is
-- off for them and has to be off here too, or the row would be offered for a
-- parent that is not actually running.
local function child_of(_parent_property, _item)
  _item.is_disabled = function() return training_settings[_parent_property] ~= true end
  _item.indent = 1
  return _item
end

-- A ROW THAT BELONGS TO THE ROW ABOVE IS INDENTED UNDER IT (user, 2026-10-04).
--
-- The Frame Meter's four rows opened under it and read as four more switches
-- on the tab; nothing said they were its. Same for every row that appears
-- because of the row above it, on every tab. One level is two characters, the
-- step editor's "  Random Delay". Two levels is a row that belongs to a child:
-- Random Delay under Button Wait, Loop Wait under Loop Steps.
--
-- A FIELD, NOT A WRAPPED draw(). get_menu() runs every frame over rows that
-- live outside it, so a wrapper would stack one more indent per frame. The
-- draw loop reads the field through menu_row_x, and so does test_menu_layout,
-- so the width it measures is the one on screen. test_menu_children pins
-- which rows are indented and that each sits under its parent.
local MENU_INDENT_PX = 8
function menu_row_x(_entry, _column_x)
  return _column_x + (_entry.indent or 0) * MENU_INDENT_PX
end
local function indent(_level, _item)
  _item.indent = _level
  return _item
end

-- THE LANGUAGE OF THE MENU, first on the Display tab: nobody can be asked to look
-- for it in the language they do not read, and its help says how in both. The
-- setting is still called help_language, from when only the help had two.
local function language_item()
  local _o = list_menu_item("Language", training_settings, "help_language", { "English", "Japanese" }, 1,
    "The language of the menu: its rows, their values and this help. What the trainers show during play stays in English.\n"
    .. "日本語にするには、右を押してJapaneseを選ぶ。")
  _o.keep_on_reset = true
  return _o
end

-- A child of a child: offered only while every row above it in the chain is
-- on, and indented one level per row. Same ~= true test as child_of.
local function grandchild_of(_parents, _item)
  _item.is_disabled = function()
    for _, _p in ipairs(_parents) do
      if training_settings[_p] ~= true then return true end
    end
    return false
  end
  _item.indent = #_parents
  return _item
end


-- RESET A WHOLE TAB, AND IT FINDS OUT WHICH TAB IT IS ON BY ITSELF.
--
-- Every row here already resets on MP; what was missing was doing it to the
-- lot. The place for that is the tab it belongs to, not one tab that owns the
-- others - a tab that resets itself needs no owner, and the rows change in
-- front of you when you press it (user, 2026-09-23).
--
-- NO LIST OF ROWS. It is told which TAB it is on and resets whatever that
-- tab holds at the time, so a row added later is covered without anyone
-- remembering to add it anywhere. Naming the rows would be a second list to
-- keep in step, which is how the test list drifted and left four unrun.
--
-- THE TAB IS NAMED, NOT FOUND. It used to look itself up in menu, which
-- reads better and does not work: menu = get_menu() sits inside guiRegister,
-- so every row object is thrown away and remade EVERY DRAWN FRAME. The popup
-- is answered on a later frame than the one that opened it, and the row held
-- across that gap was an object that no longer existed anywhere in menu -
-- the lookup returned nil and the reset did nothing at all, silently (user,
-- 2026-09-23: the GC Frequency Counter row stayed on). A name survives the
-- rebuild. test_menu_reset_tab.lua checks each row's name against the tab it
-- actually sits in, so a renamed tab fails there rather than in front of
-- someone.
--
-- IT ASKS FIRST, ON EVERY WAY IN. Right, LP and MP all open the same two-row
-- popup rather than doing anything - MP included, because MP resets a single
-- row everywhere else in this menu and the muscle memory that goes with it
-- would wipe a tab (user, 2026-09-23).
--
-- THE STICK ALONE IS ENOUGH. Right opens it, Up/Down choose, Right confirms
-- and Left cancels, so nothing here needs a button. Right keeps its one
-- meaning throughout: further in.
--
-- IT LANDS ON CANCEL, AND RIGHT IS HELD OFF FOR FIFTEEN FRAMES. Right auto-
-- repeats while held, so the press that opens the popup would otherwise
-- carry straight on into the row it lands on - the same guard Play Recording
-- and the Loop Interval popup use. Landing on Cancel means even a repeat
-- that got through would close the popup rather than wipe the tab.
--
-- HIDDEN ROWS ARE RESET TOO. A row behind a parent switch still holds a
-- value and shows it again the moment the parent comes back on, so leaving
-- it alone would make the reset depend on what happened to be on screen.
--
-- THE LANGUAGE IS NOT (keep_on_reset): who asks for the tab's settings back does
-- not ask for a menu in English. MP on its own row still resets it.
-- COPY THE QUICK TAKE INTO A SLOT, PICKED IN A WINDOW (user, 2026-10-16: "別
-- ウィンドウを出して決定する形がいい、いまは１しか選べない"). The row's own number
-- reset every frame - menu = get_menu() remakes every row each drawn frame
-- (see reset_tab_item below) - so only Slot 1 could ever be picked. The
-- window holds its own rows: Slot 1 to 5 with the date of the take in each,
-- and Cancel. Up / Down choose, Right or LP copies into the slot (its take is
-- replaced) and closes, Left or Cancel closes. It lands on Cancel and Right is
-- held off for fifteen frames, as the reset's: the press that opens it
-- auto-repeats.
function copy_quick_item()
  local _o = { name = "Copy to Slot" }
  local opened_at = nil
  local function right_locked()
    return just_opened(opened_at)
  end
  local function slot_row(_i)
    local _r = {}
    local _wiz = globals.recordingWizard
    local _stamp = (_wiz ~= nil and _wiz.slot_stamp ~= nil) and _wiz.slot_stamp(_i) or nil
    _r.name = "Slot " .. _i .. "  " .. ((_stamp == nil or _stamp == "Empty") and "(empty)"
      or _stamp:gsub("(%d+:%d+):%d+", "%1"))
    function _r:draw(_x, _y, _selected)
      local c = _selected and text_selected_color or text_default_color
      gui.text(_x, _y, (_selected and "< " or "") .. self.name, c, text_default_border_color)
    end
    function _r:validate()
      current_popup = nil
      local _m = globals.macroLua
      if _m == nil or _m.copy_quick_to_slot == nil then return end
      local _ok, _what = _m.copy_quick_to_slot(_i)
      emu.message(_ok and ("Copied the quick take to " .. _what) or ("Not copied: " .. tostring(_what)))
    end
    function _r:right() if right_locked() then return end self:validate() end
    function _r:left() current_popup = nil end
    function _r:legend() return "Right or LP: copy here (replaces it)  Left: back" end
    function _r:description() return "" end
    return _r
  end
  local function rows()
    local _list = {}
    for _i = 1, 5 do _list[_i] = slot_row(_i) end
    local _no = { name = "Cancel" }
    function _no:draw(_x, _y, _selected)
      local c = _selected and text_selected_color or text_default_color
      gui.text(_x, _y, (_selected and "< " or "") .. self.name, c, text_default_border_color)
    end
    function _no:validate() current_popup = nil end
    function _no:left() current_popup = nil end
    function _no:legend() return "Left or LP: leave the slots alone" end
    function _no:description() return "" end
    _list[#_list + 1] = _no
    return _list
  end
  local function open()
    if right_locked() then return end
    local _m = globals.macroLua
    if _m == nil or _m.quick_file_exists == nil or not _m.quick_file_exists() then
      emu.message("No quick recording for this dummy yet")
      return
    end
    opened_at = emu.framecount()
    current_popup = make_popup(8, 60, 224, 168, rows(), "Copy the quick take to")
    current_popup.selected_index = 6
  end
  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _label = self.name
    if _selected then
      _c = text_selected_color
      _label = "< " .. _label .. " >"
    end
    gui.text(_x, _y, _label, _c, text_default_border_color)
  end
  function _o:validate() open() end
  function _o:right() open() end
  function _o:description()
    return "Copies this dummy's quick take into a numbered slot. A window lists Slot 1\nto 5 with the date of each take: Up / Down choose, Right or LP copies (that\nslot's take is replaced), Left goes back. Coin Saves To above can do it at\nevery Coin instead."
  end
  return _o
end

local function reset_tab_item(_tab_name)
  local _o = {}
  _o.name = "Reset This Tab"
  -- Exposed so the test can hold it against the tab it is in.
  _o.tab_name = _tab_name
  local opened_at = nil
  local function right_locked()
    return just_opened(opened_at)
  end
  -- BY NAME, BECAUSE THE ROWS DO NOT SURVIVE THE FRAME.
  --
  -- menu = get_menu() runs inside guiRegister, which runs every drawn frame,
  -- so every row object is rebuilt each frame. The popup is answered on a
  -- LATER frame than the one that opened it, and holding the row itself over
  -- that gap meant looking for an object that no longer existed anywhere in
  -- menu: tab_of returned nil and the reset did nothing at all, silently
  -- (user, 2026-09-23 - the GC Frequency Counter row stayed on).
  --
  -- The lookup still happens by identity, but on the frame of the press,
  -- where the row IS the one in menu. Only the tab's name crosses the gap.
  local function do_reset(_tab_name)
    for _, _tab in ipairs(menu) do
      if _tab.name == _tab_name then
        for _, _r in ipairs(_tab.entries) do
          if _r.name ~= "Reset This Tab" and _r.reset ~= nil and not _r.keep_on_reset then
            _r:reset()
          end
        end
        return
      end
    end
  end
  local function confirm_rows(_tab_name)
    local _ok = {}
    _ok.name = "OK"
    function _ok:draw(_x, _y, _selected)
      local c = _selected and text_selected_color or text_default_color
      gui.text(_x, _y, (_selected and "< " or "") .. self.name, c, text_default_border_color)
    end
    -- CLOSED FIRST, THEN THE WORK. Closing afterwards hid whether the reset
    -- touched this row too: its own reset opens the box, and clearing the
    -- popup on the way out threw that second box away again, so a reset that
    -- included itself was invisible. This way it would be left standing.
    function _ok:validate() current_popup = nil do_reset(_tab_name) end
    function _ok:right() if right_locked() then return end self:validate() end
    function _ok:legend() return "Right or LP: Reset the tab" end
    function _ok:description() return "" end
    local _no = {}
    _no.name = "Cancel"
    function _no:draw(_x, _y, _selected)
      local c = _selected and text_selected_color or text_default_color
      gui.text(_x, _y, (_selected and "< " or "") .. self.name, c, text_default_border_color)
    end
    function _no:validate() current_popup = nil end
    function _no:left() current_popup = nil end
    function _no:legend() return "Left or LP: Leave it alone" end
    function _no:description() return "" end
    return { _ok, _no }
  end
  local function ask()
    if right_locked() then return end
    opened_at = emu.framecount()
    current_popup = make_popup(16, 84, 216, 144, confirm_rows(_tab_name),
      "Reset " .. (_tab_name or "this tab") .. " to defaults?")
    -- Lands on Cancel. See the note above.
    current_popup.selected_index = 2
  end
  function _o:draw(_x, _y, _selected)
    local _c = text_default_color
    local _prefix, _suffix = "", ""
    if _selected then
      _c = text_selected_color
      _prefix, _suffix = "< ", " >"
    end
    gui.text(_x, _y, _prefix .. self.name .. _suffix, _c, text_default_border_color)
  end
  function _o:right() ask() end
  function _o:validate() ask() end
  -- MP asks as well. Everywhere else in this menu MP resets the row under the
  -- cursor outright, and that habit is the one that would cost a tab.
  function _o:reset() ask() end
  function _o:legend() return "Right / LP / MP: Asks before resetting" end
  function _o:description()
    return "Puts every row on this tab back to the value it ships with. It asks first -"
        .. "\nRight, LP and MP all open the same OK / Cancel box, which lands on Cancel."
        .. "\nIn the box: Up/Down choose, Right or LP confirms, Left cancels."
        .. "\nOnly this tab. The others and Language are left alone."
        .. "\nRows hidden behind another setting are reset too - they are still holding a"
        .. "\nvalue, and it comes back into view when that setting is turned on."
  end
  return _o
end

-- SAVE STATE ASKS FIRST (user, 2026-10-16: "右を選んでYesで保存とかにしたい").
-- Yes / No, landing on Yes. The rows are rebuilt every drawn frame, so the
-- popup holds its own two rows; the Right that opened it does not answer it
-- (15 frames, as Reset This Tab).
local save_state_opened_at = nil
local function save_state_locked()
  return just_opened(save_state_opened_at)
end
local function save_state_ask()
  if save_state_locked() then return end
  save_state_opened_at = emu.framecount()
  local _yes, _no = { name = "Yes" }, { name = "No" }
  local function draw_row(self, _x, _y, _selected)
    local c = _selected and text_selected_color or text_default_color
    gui.text(_x, _y, (_selected and "< " or "") .. self.name, c, text_default_border_color)
  end
  _yes.draw, _no.draw = draw_row, draw_row
  function _yes:validate()
    if save_state_locked() then return end
    current_popup = nil
    if globals.trainingState ~= nil then globals.trainingState.save() end
  end
  function _yes:right()
    if right_is_repeat() then return end
    self:validate()
  end
  function _yes:left() current_popup = nil end
  function _yes:legend() return "Right or LP: Save   Left: Back" end
  function _yes:description() return "" end
  function _no:validate() current_popup = nil end
  function _no:left() current_popup = nil end
  function _no:legend() return "Left or LP: Do not save" end
  function _no:description() return "" end
  current_popup = make_popup(36, 84, 196, 144, { _yes, _no }, "Save the state here?")
  current_popup.selected_index = 1
end

local function get_menu() 
-- COMMAND TRAINER'S VALUES AND HELP (commandTrainer.lua, user 2026-10-11): one
-- line per command - its name, character and inputs - with the same rules
-- under each. Names and inputs are commandLog.lua's PROFILES in order, grouped
-- by character; analysis/test_command_trainer.lua holds the two equal. The
-- settings file keeps the index, so the order is fixed once released.
local _ct = {
  { "Darkness Illusion",  "Morrigan", "LP LP forward LK HP" },
  { "Finishing Shower",   "Morrigan", "MP LP back LK MK" },
  { "Cryptic Needle",     "Morrigan", "forward HP MP LP forward" },
  { "Luminous Illusion",  "Lilith",   "LP LP forward LK HP" },
  { "Midnight Pleasure",  "Demitri",  "LP MP forward MK MK" },
  { "Moment Slice",       "Gallon",   "LP MP forward LK MK" },
  { "Pharaoh Magic",      "Anakaris", "MK LP down LK MP" },
  { "Pharaoh Salvation",  "Anakaris", "HK MP down MK HP" },
  { "Pharaoh Decoration", "Anakaris", "HK MP LK down LP MK HP" },
  { "Tenraiha",           "Lei-Lei",  "LK HK MP MP up" },
}
local _ct_rules = "A press counts only when it is the step waited for and nothing else starts\n"
  .. "that tick: LK+F is not forward. A held input does not count - press it anew.\n"
  .. "The next step must come within 13 to 18 ticks of the last, rolled at random:\n"
  .. "13 or less always gets through, 14 or more only on the roll - shown orange.\n"
  .. "Red x: where it expired. Beside a step: what was pressed instead (F forward)."
local _ct_names = { "Off" }
local _ct_help = { "What the game's own command recognizer took, step by step, for one command\n"
  .. "P1 can do: the ticks between the inputs it accepted and how the attempt ended.\n"
  .. "Left / right: Off and P1's character's commands. Picking one turns it on.\n"
  .. "GC Command Trainer is hidden only while this trainer is displayed." }
for _, _c in ipairs(_ct) do
  _ct_names[#_ct_names + 1] = _c[1]
  _ct_help[#_ct_help + 1] = _c[1] .. ", " .. _c[2] .. ": " .. _c[3] .. ".\n" .. _ct_rules
end
local _ct_item = list_menu_item("Seq. Command Trainer", training_settings, "command_trainer", _ct_names, 1, _ct_help)
-- Left and right stop at Off and P1's own commands only (user, 2026-10-11):
-- commandTrainer.step. Looked up when pressed, not required here - the master
-- script has it loaded by then, and the menu tests load this file without it,
-- in which case the row goes round the whole list as before.
local _ct_left, _ct_right = _ct_item.left, _ct_item.right
local function _ct_press(self, d, plain)
  local _m = package.loaded["./scripts/commandTrainer"]
  if type(_m) ~= "table" or _m.step == nil then return plain(self) end
  self.object[self.property_name] = _m.step(self.object[self.property_name], d, memory.readbyte(0xFF8782))
end
_ct_item.left = function(self) _ct_press(self, -1, _ct_left) end
_ct_item.right = function(self) _ct_press(self, 1, _ct_right) end
return {
    {
        name = "Recording",
        entries = {
          -- QUICK RECORDING (quickRecording.lua, v11.7.28). On by default. Auto Trim,
          -- Play and Copy are its rows: indented under it, hidden while it is off
          -- (user, 2026-10-16: "クイックレコーディング関係のメニュー...子供ではない？").
          checkbox_menu_item("Quick Recording", training_settings, "quick_recording", true, "Coin: you take P2 and a take begins (its own slot, not the numbered ones).\nCoin again: it ends, P1 is yours and the take plays (Looped Playback and the\nstart wait apply). Coin while anything plays stops it and starts a take.\nOff: Coin only swaps sides. Not in the Recording Wizard."),
          child_of("quick_recording", checkbox_menu_item("Auto Trim", training_settings, "quick_auto_trim", true, "Cuts the frames before the first input and after the last of a quick take.\nThe take starts where that first input was made from (Reset Distance Each\nLoop uses it). Pauses and held inputs in the middle are kept.")),
          -- COIN SAVES TO (quickRecording.lua; user, 2026-10-21, from a player's
          -- request): Playback Slot writes the take over that slot as well, with
          -- no Copy to Slot. Own Slot (the default) is how it was.
          child_of("quick_recording", list_menu_item("Coin Saves To", training_settings, "coin_saves_to", { "Own Slot", "Playback Slot" }, 1, "Own Slot: a take stays in this dummy's quick slot. Copy to Slot puts it in a\nnumbered one.\nPlayback Slot: Coin to finish also writes the take over the Playback Slot\nbelow - WITHOUT ASKING. What was in that slot is lost.")),
          child_of("quick_recording", { name = "Play Quick Recording",
            draw = function(_self, _x, _y, _selected)
              local _c = text_default_color
              local _label = _self.name
              local _m = globals.macroLua
              if _m ~= nil and _m.quick_playing ~= nil and _m.quick_playing() then _label = _label .. "  (playing)" end
              if _selected then
                _c = text_selected_color
                _label = "< " .. _label .. " >"
              end
              gui.text(_x, _y, _label, _c, text_default_border_color)
            end,
            validate = function(_self)
              local _m = globals.macroLua
              if _m == nil or _m.play_quick == nil then return end
              if _m.quick_playing() then _m.stop_all_playback()
              elseif not _m.play_quick() then emu.message("No quick recording for this dummy yet") end
            end,
            -- One per press (right_is_repeat): this toggles.
            right = function(_self) if not right_is_repeat() then _self:validate() end end,
            description = function()
              return "Plays this dummy's quick take, the way it plays after Coin. Press again\nto stop it. Volume Down stops it too."
            end }),
          child_of("quick_recording", copy_quick_item()),
          -- RECORDING P1 GUARD (autoguard.lua; user, 2026-10-22, from a player's
          -- request; named shorter than proposed to fit the first column). Not under Quick Recording: the wizard's take
          -- uses it too.
          list_menu_item("Recording P1 Guard", training_settings, "p1_guard_while_recording", { "Off", "Auto Guard" }, 1, "While you record P2 (Coin or the Recording Wizard), P1 guards with the game's\nown Auto Guard, as Dummy > Guard = Auto Guard does for P2. No input is sent,\nso nothing of P1 goes into the take. It ends with the take.\nAuto Guard needs no lever and blocks highs and lows alike. Not throws."),
          -- SAVE A STATE BY HAND (trainingState.lua, v11.7.28): what Volume Up twice
          -- does. It asks first, Yes / No, landing on Yes (user, 2026-10-16: "右を
          -- 選んでYesで保存とかにしたい"): the game stands under the menu now
          -- (gameFreeze.lua), so this saves the scene as it stands. Restore State
          -- under it closes the menu, then loads ("ステートロードはメニューを閉じて
          -- ロード").
          { name = "Save State",
            draw = function(_self, _x, _y, _selected)
              local _c = text_default_color
              local _label = _self.name
              if _selected then
                _c = text_selected_color
                _label = "< " .. _label .. " >"
              end
              gui.text(_x, _y, _label, _c, text_default_border_color)
            end,
            validate = function(_self) save_state_ask() end,
            right = function(_self) save_state_ask() end,
            legend = function() return "Right or LP: Asks, then saves" end,
            description = function()
              return "Saves the game as it stands (Volume Up twice). Asks first: Yes saves. One\nstate, for this match and these characters. A playback or Action Steps keep\nrunning. Not while recording."
            end },
          { name = "Restore State",
            draw = function(_self, _x, _y, _selected)
              local _c = text_default_color
              local _label = _self.name
              if _selected then
                _c = text_selected_color
                _label = "< " .. _label .. " >"
              end
              gui.text(_x, _y, _label, _c, text_default_border_color)
            end,
            validate = function(_self)
              -- Loaded at the frame's end, with the menu closed first
              -- (trainingState.request_restore).
              if globals.trainingState ~= nil then globals.trainingState.request_restore() end
            end,
            right = function(_self) if not right_is_repeat() then _self:validate() end end,
            legend = function() return "Right or LP: Closes the menu, then restores" end,
            description = function()
              return "Closes the menu and goes back to the state saved with Save State (Volume Up\nonce). What runs is stopped first. Not a state from another character select\nor game speed."
            end },
          -- PLAY AFTER RESTORE (trainingState.lua; user, 2026-10-21, from a
          -- player's request): restore, then play, in one press.
          checkbox_menu_item("Play After Restore", training_settings, "play_after_restore", false, "A restore (Volume Up once, or Restore State) starts the recording you played\nlast from its start: the quick take or the Playback Slot. Nothing played\nsince the character select: nothing starts.\nRandom Start Wait and Looped Playback apply. A loop restores no state."),
          { name = "Play Recording",
            draw = function(_self, _x, _y, _selected)
              local _c = text_default_color
              local _label = _self.name
              local _st = globals.macroLua ~= nil and globals.macroLua.get_recording_status ~= nil
                          and globals.macroLua.get_recording_status() or nil
              -- starting: waiting out its Random Start Wait. Pressing again
              -- stops it there too, so it reads the same.
              if _st ~= nil and (_st.playing or _st.starting) then _label = _label .. "  (playing)" end
              if _selected then
                _c = text_selected_color
                _label = "< " .. _label .. " >"
              end
              gui.text(_x, _y, _label, _c, text_default_border_color)
            end,
            validate = function(_self)
              -- user_play() is playcontrol(), the same entry the playback hotkey
              -- uses, and it toggles: pressing this again while a macro runs
              -- stops it. It also keeps the start for Play After Restore.
              if globals.macroLua ~= nil and globals.macroLua.user_play ~= nil then
                globals.macroLua.user_play()
              end
            end,
            -- Right activates as well as LP, since Right is how you go into
            -- things elsewhere in this menu. One activation per press: Right
            -- auto-repeats while held and playcontrol() TOGGLES (right_is_repeat).
            right = function(_self) if not right_is_repeat() then _self:validate() end end,
            description = function()
              return "Play back the current recording slot, the same as the playback hotkey\n(Volume Down). LP or Right starts it; press again while running to stop it.\nWhich slot is used follows Playback Slot and Use Random Recording Slot below."
            end },
          checkbox_menu_item("Use Character Specific Slots", training_settings, "use_character_specific_slots", true, "Recording slots are kept per dummy character, so picking a different dummy\ngives you a different set of five.\nOff uses one set of five for everybody."),
          list_menu_item("Playback Slot", training_settings, "recording_slot", recording_slot,1,"The slot Volume Down and Play Recording play, and Reversal / Counter Attack -\nRecording uses. Use Random Recording Slot picks among the enabled ones instead.\nRecording is Coin (Quick Recording, then Copy to Slot) or the Recording Wizard,\nwhich pick their own slot."),
          checkbox_menu_item("Looped Playback", training_settings, "looped_playback", 0, "The playback slot will be played back when the current recording ends.\nThis works with random playback slots enabled below\nas well as with guard actions"),
          interval_popup_menu_item(training_settings),
          recording_random_start_wait_item,
          checkbox_menu_item("Reset Distance Each Loop", training_settings, "restore_recorded_position", 0, "Puts both characters back to the distance the recording was made from, at the\nstart of every loop. Without it the two drift apart over the passes and the\nsetup you were practising stops happening.\nOnly works on recordings made from v11.4.1 on - the distance is stored in the\nrecording itself. A quick take stores where its first input was made from."),
          recording_auto_flip_item,
          checkbox_menu_item("Use Random Recording Slot", training_settings, "random_playback", 0, "This can be used in two ways:\n 1) Random playback file on reversal.\n 2) Using looped playback mode a random playback file will be \n    played back when the current recording ends"),
          indent(1, enable_slot_1_menu_item),
          indent(1, enable_slot_2_menu_item),
          indent(1, enable_slot_3_menu_item),
          indent(1, enable_slot_4_menu_item),
          indent(1, enable_slot_5_menu_item),
          { name = "Recording Wizard",
            draw = function(_self, _x, _y, _selected)
              local _c = text_default_color
              local _prefix, _suffix = "", ""
              if _selected then
                _c = text_selected_color
                _prefix, _suffix = "< ", " >"
              end
              gui.text(_x, _y, _prefix .. _self.name .. _suffix, _c, text_default_border_color)
            end,
            validate = function()
              if globals.recordingWizard ~= nil then globals.recordingWizard.start() end
            end,
            -- Right goes in, same as LP. No repeat guard needed: start() does
            -- nothing unless the wizard is idle, and it closes the menu.
            right = function(_self) _self:validate() end,
            description = function()
              return "Guided dummy recording. LP or Right to begin. Pick a slot, control switches to\nP2, and recording starts on your first input.\nIt auto-stops after 2 seconds of the dummy standing still, then plays it back\nonce so you can check it.\nAt the prompt: LP saves, MP records again, LK plays again. Lua key 1 cancels.\nBoth return to their starting positions first, inputs mirrored if facing flips."
            end },
        }
      },
      {
        name = "Gauge",
        entries = {
          integer_menu_item("P1 Max Life", training_settings, "p1_max_life", 0, 288, false, 288, nil, "The value written to both life bars when the refill timer fires.\n288 is what the game itself starts a round with on the standard VITALITY\nsetting: it reads $FF815A, filled from a four entry table at ROM 0x0092B6\n(144 / 288 / 432 / 576) chosen by the cabinet's VITALITY dip.\nTwo bats is 288. A cabinet set to another entry starts somewhere else."),
          integer_menu_item("P1 Refill Timer (seconds)", training_settings, "p1_refill_timer", 0, 20, false, 1, nil,"This timer controls when the life meter will be refilled.\nOccurs this many seconds after being hit"),
          checkbox_menu_item("P1 Infinite Dark Force", training_settings, "p1_infinite_df", 0, "The darkforce timer will be held at a value.\nDeactivate to end!"),
          integer_menu_item("P2 Max Life", training_settings, "p2_max_life", 0, 288, false, 288, nil, "The value written to both life bars when the refill timer fires.\n288 is what the game itself starts a round with on the standard VITALITY\nsetting: it reads $FF815A, filled from a four entry table at ROM 0x0092B6\n(144 / 288 / 432 / 576) chosen by the cabinet's VITALITY dip.\nTwo bats is 288. A cabinet set to another entry starts somewhere else."),
          integer_menu_item("P2 Refill Timer (seconds)", training_settings, "p2_refill_timer", 0, 20, false, 1, nil, "This timer controls when the life meter will be refilled.\nOccurs this many seconds after being hit"),
          checkbox_menu_item("P2 Infinite Dark Force", training_settings, "p2_infinite_df", 0, "The darkforce timer will be held at a value.\nDeactivate to end!"),
        }
      },
    {
        name = "Dummy",
        entries = {
            position_menu_item,
            list_menu_item("Pose", training_settings, "dummy_neutral", dummy_neutral,1,"The dummy will hold this direction."),
            list_menu_item("Wakeup", training_settings, "roll_direction", roll_direction,1, "Determines which direction the dummy will roll on knockdown"),
            anak_menu_item,
            lilith_gps_menu_item,
            lei_lei_stun_menu_item,
            list_menu_item("Random Throw Tech %", training_settings, "p2_throw_tech", p2_throw_tech_chance, 5, "How often the dummy escapes a throw.\nRolled once per throw, not per frame - a roll every frame would come out as\n100% whatever this said, which is what Random Guard Action % used to do.\n0% leaves the throw alone."),
            -- AUTO MASH (grabMashing.lua, user 2026-10-19; was Grab Mashing).
            list_menu_item("Auto Mash", training_settings, "grab_mashing", { "Off", "Normal", "Fast", "Fastest" }, 1, "Mashes while grabbing, grabbed, or in a special hit reaction that mashing\nshortens: PPP + up and KKK + down by turns, never forward or back, so it\ndoes not tech the throw. Normal every 7 Ticks, Fast every 4, Fastest every\nTick: the most the game counts, not the fastest escape (random).\nNot while you control P2, a recording plays or records, in the wizard, or in\nthe menu. Show Mash Meter on the Display tab works even with this Off."),
            with_warning(list_menu_item("Guard", training_settings, "guard", guard,1, {
              -- One line set per value (2026-10-24): with After Hit Guard and First
              -- Guard Only the one text for all of them ran past the help box.
              "The dummy does not guard.",
              "Stand Block holds Back while an attack is in range, by the game's own\nproximity check - projectiles too. Standing only.",
              "Auto Guard writes the game's own guard flag: it blocks without holding Back,\nhighs and lows alike. Not throws.",
              "All Guard holds Back while an attack is in range and picks the height each\nhit needs: down for lows, standing for overheads and jump attacks, the Pose\nfor everything else.",
              "Push Block (All ...) guards like All Guard and pushes, at that strength,\nwithout needing Guard Action Type - so that stays free for what you test next.",
              "Push Block (All ...) guards like All Guard and pushes, at that strength,\nwithout needing Guard Action Type - so that stays free for what you test next.",
              "Push Block (All ...) guards like All Guard and pushes, at that strength,\nwithout needing Guard Action Type - so that stays free for what you test next.",
              "After Hit Guard takes the first hit, then guards as All Guard does - a gap in\na combo is guarded. It starts over 12 Ticks after the dummy can act (later\nwhile the attacker is still in an attack).",
              "First Guard Only guards the first attack as All Guard does, then takes the\nrest. It starts over 12 Ticks after the dummy can act (later while the\nattacker is still in an attack).",
            }), block_rate_warning),
            -- integer_menu_item("# Guard Frames", training_settings, "p2_refill_timer", 0, 20, false, 0, nil, "This timer controls when the life meter will be refilled.\nOccurs this many seconds after being hit"),

            indent(1, p2_block_chance_menu_item),
            with_warning(list_menu_item("Guard Action Type", training_settings, "guard_action", guard_action_type, 1, {
              --1 "None",
              --2 "Guard Cancel",
              --3 "Push Block",
              --4 "Reversal - Char. Specific",
              --5 "Reversal - Recording",
              --6 "Reversal - Specified",
              --7 "Counter - Char. Specific",
              --8 "Counter Attack - Specified",
              --9 "Counter Attack - Recording",
              "No Guard Action will be performed",
              "The dummy will input a guard cancel manually.\nYou can delay this with the delay option in order to get later GC's.\nRandom Guard Action % sets how often it is performed.",
              "The dummy will input a push block manually.\nThe game counts button presses inside a 14 Tick window from the block\n($1AB, set to 14 at ROM 0x023966) and rolls on each: presses 1-2 never,\n3rd 25%, 4th 50%, 5th 75%, 6th always (the table at ROM 0x028D50).\nYou can delay this with the delay option in order to get later PB's.\nRandom Guard Action % sets how often it is performed.",
              "Specify a character specific special move\nto be performed after the dummy hurt, block, or wakeup.",
              "A recording will be played after the opponent guards, is hurt,\nor wakes up.\nThe recording played can be set in the 'Recording' tab.\nThis can be specified or random.",
              "Specify an input to be performed after the dummy hurt, block,\nor wakeup.",
              "USE AT YOUR OWN RISK (OFTEN CRASHES).\nA character specific special move, after the dummy blocks or is hit.",
              "Specify an action to be performed after the dummy blocks or is hit.\nSame timing machinery as Reversal, minus the wake-up.",
              "A recording will be played after the dummy guards or is hurt on the ground.\nNot after an air hit, a knockdown or a throw. After Air Guard says what\nhappens after a guard in the air.\nThe recording played can be set in the 'Recording' tab.\nThis can be specified or random.",
              "After it guards, the dummy does the push block set in Push Block Type (none if\nthat is None), then a recording is played.\nAfter it is hurt or wakes up, the recording is played without a push block.\nThe recording played can be set in the 'Recording' tab.\nThis can be specified or random.",
              "Runs the list of steps set in 'Reversal Action Steps', in order.\nEach step is one action and one answer to when it starts.\nThe first step's Wait replaces Button Wait, so that row is off.",
              -- 12, Reversal - Action Patterns. Without it the row fell back to
              -- the default line below, which says nothing about patterns.
              "Runs one of the patterns ticked in 'Reversal Action Patterns'.\nWith several ticked, one is picked at random each time.\nRandom Guard Action % decides whether it runs at all.",

            }, "Use this to set up various counter attacks."), guard_action_warning),
            -- Everything from here to Loop Wait is opened by Guard Action Type.
            -- Pit of Blame is not: it is Anakaris's, alongside any guard action.
            indent(1, guard_action_frequency_menu_item),
            indent(1, guards_before_action_item),
            indent(1, after_air_guard_item),
            indent(1, dummy_random_start_wait_item),
            indent(1, counter_attack_stick_menu_item),
            indent(1, counter_attack_button_menu_item),
            indent(1, counter_attack_lever_menu_item),
            indent(1, gc_button_menu_item),
            indent(1, pb_button_menu_item),
            indent(1, pb_rev_button_menu_item),
            indent(1, guard_action_delay_menu_item),
            indent(2, button_random_delay_item),
            indent(1, specified_loop_item),
            indent(1, gc_input_delay_menu_item),
            bc_turn_items[1], bc_turn_items[2], bc_turn_items[3], bc_turn_items[4],
            bc_turn_items[5], bc_turn_items[6], bc_turn_items[7], bc_turn_items[8],
            indent(1, p2_reversal_list_menu_item),
            indent(1, p2_reversal_strength_menu_item),
            indent(1, reversal_action_patterns_item),
            indent(1, reversal_action_steps_item),
            indent(1, action_steps_loop_switch),
            indent(2, action_steps_loop_wait_item),
            dummy_auto_flip_item,
            pit_of_blame_item,
        }
    },
    {
      name = "Game",
      entries = {
        integer_menu_item("Game Speed", training_settings, "game_speed", 0, 3, false, 3, 0, "Change the game speed.\n0 = normal, 1-3 = turbo 1-3."),
        checkbox_menu_item("BGM On", training_settings, "bgm_on", false, "Background music on or off.\nIt only takes proper effect after a trip through character select - switch it\nhere and the music comes back quiet. Return to Character Select below does\nthat, and so does Lua Hotkey 4."),
        -- MUTE IDLE SOUNDS (idleSound.lua, user 2026-10-06). Next to BGM On:
        -- both are about what you hear, and neither changes the game.
        checkbox_menu_item("Mute Idle Sounds", training_settings, "mute_idle_sounds", false, "Stops the sounds a character makes over and over while standing idle - Gallon's\ngrowl, Jedah's dripping. Attacks, guards, hits and BGM are left alone, and the\nidle animation still plays. Both players. A sound already playing finishes.\nOnly the idle sounds found so far are covered - see the manual."),
        list_menu_item("P1 Min PB Presses", training_settings, "min_pb_inputs", { "Normal", "4", "5", "6" }, 1, "How many presses YOU must make before a push block is allowed. P1 only - it\ndoes not make the dummy work harder.\nNormal leaves the game alone: it counts presses in a 14 Tick window and rolls\nper press - never on 1-2, then 25/50/75%, and the 6th always pushes.\n4/5/6 rewrite the count the game reads to zero whenever you pressed fewer than\nthat (ROM 0x02760E), so it rolls as if you had not pressed at all."),
        { name = "Return to Character Select",
          draw = function(_self, _x, _y, _selected)
            local _c = text_default_color
            local _prefix, _suffix = "", ""
            if _selected then
              _c = text_selected_color
              _prefix, _suffix = "< ", " >"
            end
            gui.text(_x, _y, _prefix .. _self.name .. _suffix, _c, text_default_border_color)
          end,
          validate = function(_self)
            if globals ~= nil and globals.return_to_css ~= nil then globals.return_to_css() end
          end,
          -- One go per press (right_is_repeat): this tears the match down.
          right = function(_self) if not right_is_repeat() then _self:validate() end end,
          description = function()
            return "Ends the match and goes back to the character select screen, the same as\nLua Hotkey 4. LP or Right does it.\nRecordings stop, the saved state can no longer be restored, and the trainer\nreadouts are cleared - none of them describe the next match."
          end },
      }
    },
    {
      name = "Display",
      entries = {
        -- checkbox_menu_item("Use Custom Palettes *at your own risk*", training_settings, "enable_custom_palette", "Shows Health and Meter values"),
        -- integer_menu_item("P1 Char Palette", training_settings, "p1_char_palette", 0, 255, false, 0,0,"Scroll through these on char select to see if you like one\nMany do not look good"),
        -- integer_menu_item("P2 Char Palette", training_settings, "p2_char_palette", 0, 255, false, 0,0,"Scroll through these on char select to see if you like one\nMany do not look good"),

        language_item(),
        checkbox_menu_item("HUD (Life / Meter)", training_settings, "display_hud", true, "Red and white life for both players at the top of the screen, the meter, and\nthe character specific readouts - curse, Dark Force timer, and the count left\non P2 in Aulbath's Water Jail (Bubble).\nTech hit has its own row under this one.\nThe trainers and the input bar are not part of this; they have their own rows."),
        child_of("display_hud", checkbox_menu_item("Show Tech Hit Mash", training_settings, "display_tech_hit", false, "Timer and Mash under the characters while the tech hit window is open - the\nraw $1AB and $170, straight from the game.\nShow PB Counter on the Trainer tab reads the same two bytes and draws them as a\nhistory, so this is the same information twice.\nPart of the HUD row above - it comes off with that as well.")),
        -- Moved up from below Show P2 Inputs (2026-10-04): indented, a child
        -- has to sit under its parent or the indent points at the wrong row.
        child_of("display_hud", checkbox_menu_item("Show Character Specific", training_settings, "display_char_specific", false, "Two readouts that exist for one character each, from before this menu had rows\nfor them: Anakaris's swallowed projectile, and Aulbath's Direct Scissors with\nits command lighting up green as 2,2 + PP goes in.\nNothing on screen says what either one is, which is why they ship off.\nPart of the HUD row above - it comes off with that as well.")),
        checkbox_menu_item("Movelist", training_settings, "display_movelist", false,"Shows a character specific move list"),
        checkbox_menu_item("Display Hitboxes", training_settings, "display_hitbox_default",1, "Display hitboxes for P1 and P2"),
        child_of("display_hitbox_default", checkbox_menu_item("Display Pushbox X Center", training_settings, "display_pushbox_axis", false, "Display the x center of the pushbox")),
        -- "Show" dropped (2026-10-04): with two columns, "< Show Pushbox
        -- Distance : X,Y,Triangle >" ran into the second one.
        list_menu_item("Pushbox Distance", training_settings, "show_x_distance", { "Off", "X Only", "X,Y,Triangle"},1,"Gives a numerical / visual representation of the distances between characters"),
        checkbox_menu_item("Show Damage Calc (on P2)", training_settings, "show_damage_calc", false, "This shows a damage calculation.\nDamage calculations are recalculated on hit"),
        checkbox_menu_item("Recording GUI", training_settings, "display_recording_gui", false, "Top left: what records or plays (Slot n or Quick: Recording / Playing /\nPaused). Under it, for about two seconds, what a state save or restore and\nQuick Recording just did (State saved, State not saved: playback, ...)."),
        checkbox_menu_item("Show Scrolling Input", training_settings, "show_scrolling_input",1, "The input bar along the bottom of the screen: YOUR inputs, newest at the right.\nShow P2 Inputs is the same thing for the dummy, down the right edge.\nThe four rows under this one all draw into this bar and come off with it."),
        child_of("show_scrolling_input", integer_menu_item("Scrolling Input History", training_settings, "inp_history_scroll", 0, 80, false, 0,0,"How far back into the Scrolling Input bar above to look. 0 is the newest input.\nRaising it slides the bar along so inputs that have gone off the left come\nback into view. It does not pause anything - new inputs still arrive.")),
        child_of("show_scrolling_input", checkbox_menu_item("Show Button Releases", training_settings, "show_button_releases", true, "Draws a hollow marker on the frame a button is let go, in its own one-frame\ncolumn. Off leaves presses and holds only, and a release just ends the column\nthe button was held in - the way the input bar read before the marker existed.\nHide Negative Edge Inputs below does not touch these columns.")),
        child_of("show_scrolling_input", checkbox_menu_item("Hide Negative Edge Inputs", training_settings, "skip_nedge_displays", true, "Hides the columns that carry nothing new: same direction as the one before and\nno button newly pressed - the clutter a release leaves behind.\nNot the release marker itself. Show Button Releases above owns that, and this\nrow leaves those columns alone.")),
        child_of("show_scrolling_input", checkbox_menu_item("Show GC Trainer", training_settings, "show_gc_trainer", true,"This option shows the GC window in the input viewer.\nThe Green GC shows when the window begins,\nand Red when it is performed or ends.\nG / GP n on the tick before it: the block landed there\n(GP n: tick n of the persistence, the tick back is let go being 1).")),
        checkbox_menu_item("Show P2 Inputs", training_settings, "display_p2_inputs", 1, "The dummy's inputs, as icons down the right edge of the screen.\nShow Scrolling Input above is the same thing for YOUR side, along the bottom.\nThis used to come off only with the whole HUD."),
        -- FRAME METER (2026-10-04), from tirsod/VSAV_FrameMeter. framemeter.lua
        -- is his file with the local changes marked; these rows are the hook.
        -- Last on the tab (before Reset Tab), so its four rows open right under
        -- it and push nothing else around (user, 2026-10-04).
        checkbox_menu_item("Frame Meter", training_settings, "display_frame_meter", false, "Both players, one tile per game Tick, along the bottom: green startup, red\nactive, blue recovery, yellow hurt, orange projectile. White bottom: invuln.\nStartup / Total / Recovery / Advantage of the last action: P1 above, P2 below.\nA black dot each side of a border: those two Ticks shared one frame (turbo).\nMagenta top: reversal-only tick. Gray top: frozen in hitstop, not counted.\nOnce it stops, hold down-back or down-forward to scroll it."),
        child_of("display_frame_meter", checkbox_menu_item("Show Throw Invulnerability", training_settings, "fm_no_throw", true, "Marks the Ticks a character cannot be thrown ($143): red and white stripes on\nthe lower half of the tile, over its own colour. Display only - the numbers\ndo not change, and the meter keeps recording while it lasts either way.\nA fully invulnerable Tick shows solid white instead; neither while hit or down.")),
        child_of("display_frame_meter", checkbox_menu_item("Include Jumps / Dashes", training_settings, "fm_movement_data", true, "Puts jumps and dashes on the Frame Meter, as light blue tiles. Off: attacks and\nreactions only. Walking is not shown either way.")),
        child_of("display_frame_meter", checkbox_menu_item("Show P1 Inputs", training_settings, "fm_input_p1", false, "Draws YOUR inputs over the P1 row of the Frame Meter, one icon per change.\nHitstop Ticks and the AG window are shown with them: inputs are taken during\nhitstop, and this is for seeing when they went in. A gray top marks a Tick a\ncharacter spent frozen - it is not counted, so the numbers stay the same.")),
        checkbox_menu_item("Show Blocking Direction", training_settings, "show_blocking_direction", false, "Over a player's head, the lever they held when a guard landed - added when it\ndiffers from the last, stacked, each up for about two seconds. Either player.\nAuto Guard holds no lever and shows none."),
        checkbox_menu_item("Show Mash Meter", training_settings, "show_mash_timer", false, "The remaining mash count over the character who is grabbed (Mash Escape)\nor in a hit that mashing shortens (Mash Recovery). A fixed-width cyan bar\nand the count the game is using - not seconds left. Works with Auto Mash Off.\nMoved here from Analysis; the old setting is kept."),
        reset_tab_item("Display"),
      }
    },
    {
      name = "Trainer",
      entries = {
        checkbox_menu_item("Tick Data", training_settings, "mo_enable_frame_data", false, "Startup, active, recovery, advantage, total, hitstun, hitfreeze - in Ticks.\nThe first three come from the ATTACK HITBOX, so they do not move with distance.\nStartup and active share the tick the box appears: 4 + 3 + 7 - 1 = 13 Total.\nTotal includes gaps between hits, minus the attacker's hitfreeze; * = not frozen.\nACTION TIMELINE (third row, green): one action on a clock, each entry stamped\nwith its Tick. LP..HK and Action Steps names. 1t PreJump > 4t Air > 10t MP."),
        child_of("mo_enable_frame_data", list_menu_item("Tick Data Side", training_settings, "mo_frame_data_side", { "P1", "P2" }, 1, "WHICH PLAYER the rows above measure. P1 is you.\nP2 measures the DUMMY: its move gets Startup / Active / Recovery, the Action\nTimeline follows what the DUMMY did, and YOUR side supplies the hit or guard\nit ran into. This is how to see what a recorded Action Steps pattern really\ncame out as.\nOne side at a time. Both readouts say P2 while it is on.")),
        -- SHOW MEATY TIMING (user, 2026-10-07). Its row sits between the Tick
        -- Data rows and the Action Timeline on screen, so it sits there here.
        child_of("mo_enable_frame_data", checkbox_menu_item("Show Meaty Timing", training_settings, "display_meaty_timing", true, "After a wake-up, guard, hit or air recovery: how many Ticks after the\nopponent's reversal Tick your attack touched them, and on which Tick of its\nactive frames (2:3t = 3rd Tick of the 2nd run; - : projectile or throw).\nWake-up only: Landed Rev+2t = your jump landed 2 Ticks after their reversal\nTick, hitstop left out. P2 Hit First: their attack landed first.\nFirst hit or guard from +0 to +30t. Q-Bee: Actionable +Nt. Not a verdict.")),
        -- SHOW ACTION TIMELINE (user, 2026-10-05). Off hides the green row
        -- only; framedata.lua stops handing it to the HUD. Same key as
        -- tirsod's fork, which has this switch too, so a setting carries
        -- between the two. On by default: the row has always been shown.
        child_of("mo_enable_frame_data", checkbox_menu_item("Show Action Timeline", training_settings, "display_action_timeline", true, "The green row under Tick Data: one action on a clock, each entry stamped with\nits Tick, as in 1t PreJump > 4t Air > 10t MP. Off hides that row only - the\nTick Data rows above stay, and Timeline Cut below is hidden with it.")),
        -- TIMELINE CUT (user, 2026-10-04). How long the Action Timeline waits
        -- through a pause before it ends the row - actionRoute's gap, which
        -- was a fixed 10. 60 is the ceiling the other Tick rows on the menu use.
        grandchild_of({ "mo_enable_frame_data", "display_action_timeline" }, integer_menu_item("Timeline Cut (Free Ticks)", training_settings, "mo_route_gap", 0, 60, false, 10, nil, "How many Ticks the character stands free, doing nothing, before the Action\nTimeline (green row) is cut. A shorter pause joins what comes next onto the\nsame row; at this length the next action starts a new row. 10 by default.\n0 cuts it on the first free Tick. Walking does not count as standing.\nThe Free entry is the first free Tick either way.")),
        checkbox_menu_item("Show Step Wait Ticks", training_settings, "display_step_wait_ticks", false,"Shows what each Action Step actually waited, in game Ticks.\nThe Wait row names a mode - Auto (After), Auto (Chain) - without saying how\nlong it came to. This measures it: Step.2 Wait:13 is step two connecting 13 Ticks\nafter step one. Act is the Ticks that step spends entering its own inputs.\nLoop Wait is the gap a loop restart waited, which is not step one own wait.\nMeasured only - what the row is set to is on the row."),
        checkbox_menu_item("Show PB Counter", training_settings, "display_pb_counter",1, "Push block presses the game counted ($170), plus any after it grants - a lucky\nthree would read three however hard you mash. Green once granted; the count\ncarries a blocked string. Right: the TICK timeline of the last window (Guard\nopens it, | closes it, digit = buttons that tick; 2+ red is simultaneous).\nMultiPush counts those. LateMash: buttons pressed AFTER the 14 ticks - they\nLEAK A NORMAL when guard stun ends. Cap 14t. The dummy shows as P2."),
        checkbox_menu_item("Show PB Stats", training_settings, "display_pb_stats", false,"Push block, over every touch on the ground you pressed a button in: Total.\nPass: it pushed. Fail: it did not, or you were hit. Unpressed touches: ignored.\nAvg: the PB Count line's own values, over the touches you pressed in and guarded.\nMulti / Late: its MultiPush and LateMash. A blocked string is one touch.\nA guard cancel that came out is left out. Counts stop at 99999.\nOff and on starts at 0."),
        checkbox_menu_item("Show GC Command Trainer", training_settings, "display_gc_command_trace", false, "Every direction the GAME TOOK on the way to a guard cancel, with the tick it\ntook it, the button that finished it, and how it ended.\nDrawn once a guard happens - the motion is followed before that, so a command\nstarted early still shows. Numbers count from the input above, or from the\nguard or expiry once one of those cut the count. GC Expired is the 14 tick\nwindow running out. Cmd Expired is the motion not staying together."),
        -- SHOW GC STATS (gcStats.lua, user 2026-10-01). The help has to say what
        -- the side is, that both averages are over OKs only and what each one
        -- measures, and that neither is a score. Its words are PB Stats' (user,
        -- 2026-10-01: 表記がPBとぶれてる). No Reset row: going back to the
        -- character select clears it (user, 2026-10-01: キャラ選択に戻ればクリア
        -- だから要らない).
        checkbox_menu_item("Show GC Stats", training_settings, "display_gc_stats", false, "Guard cancels, one per blocked string in which the game took a direction of your\nGC motion (begun before the block counts too). Pass: a GC came out. Fail: none.\n1P / 2P: the side your character was on - on the left, facing right, is 1P.\nAverages of ticks to the GC, over Passes only. Smaller is a faster GC.\nGC t: from the window opening. Input t: from the final motion's first direction.\nOff and on starts at 0. Counts stop at 99999."),
        -- CHAIN TRAINER (chainTrainer.lua, 2026-10-14; layout approved from a
        -- mockup). Off / P1 / P2: the side measured. Above Show Air Guard Gaps:
        -- Command Trainer stays right under Air Guard Gaps as asked. Drawn where
        -- Air Guard Gaps is (user, 2026-10-15).
        list_menu_item("Chain Trainer", training_settings, "chain_trainer", { "Off", "P1", "P2" }, 1, "What the game's chain check did with your presses after each hit of a normal.\nOne mark per tick from 1t, the first tick a new press counts:\n- hit stop (the press is held and judged when it ends).\n= judged on the tick.\n. outside it.\nP/K: your presses.\n|: the cancel came out.\nCHAIN 6t: taken from the 6t press.\nLATE/EARLY: outside it.\nMULTI: 2+ buttons pending.\nNO CHAIN: not from the move.\nLINK 2t/4t: linked from your 2nd free tick, up to 4t would.\nGAP/EARLY: did not."),
        checkbox_menu_item("Show Air Guard Gaps", training_settings, "display_air_guard_gap", false,"After each hit of an air chain you BLOCKED. Gap: the ticks you could act before\nthe next hit (|) or your landing (L). 1t is your first tick. A press before it:\nIn Blockstun 14t at 9,13t and P/K after | (row above): thrown away. * your hit.\nPress>Hit: LP 1t>5t (5t) = LP pressed on tick 1, hit on tick 5. (nt) is startup\nas Tick Data counts it. LATE 4t: 4t past the last winning press. NO GAP: (nt)>Gap.\nDash > 12t J.LK(5t): theirs, Auto (10) in Action Steps. PreJump > Guard: yours."),
        -- COMMAND TRAINER (commandTrainer.lua, user 2026-10-11). One row: picking
        -- a command turns it on (analysis/COMMAND_TRAINER_DESIGN.ja.md, section
        -- 5). Under Show Air Guard Gaps (user, 2026-10-11). Values and help: _ct
        -- at the top of get_menu().
        _ct_item,
        -- REVERSAL TRAINER (reversalTrainer.lua; user, 2026-12-24). Off / P1 / P2
        -- as Chain Trainer: the side measured.
        list_menu_item("Reversal Trainer", training_settings, "reversal_trainer", { "Off", "P1", "P2" }, 1, "How many Ticks early or late you pressed, after a wake-up, a guard, a hit, an air recovery or a throw escape.\n-2t: 2 Ticks early.\n0t: the first Tick the move can come out on.\n+3t: 3 Ticks late.\nSP: a special, ES or EX. Its 0t is the reversal Tick, magenta on Frame Meter.\nLP to HK, DF, Dash: 0t is the Tick after that.\nBar: one mark a Tick, | is 0t, P/K your presses, the judged one in colour.\nLP to HK though you did a motion: the command was not completed.\n?: no move came out."),
        checkbox_menu_item("Show Frame Trap Trainer", training_settings, "display_frame_trap_trainer", false,"Shows the gap between p2 recovering from hit or block stun\nand the next one, in game Ticks."),
        checkbox_menu_item("Show IAD Trainer", training_settings, "display_airdash_trainer", 0,"This option shows the HEIGHT of your last few air dashes.\nGreen is best! Red is Worst!"),
        checkbox_menu_item("Show Dashes Interval", training_settings, "display_dash_interval_trainer", 0,"Shows how many DISPLAYED frames between dashes - not game Ticks.\nGreen is best! Red is Worst!"),
        checkbox_menu_item("Show Dash Time", training_settings, "display_dash_length_trainer", 0,"Shows how many DISPLAYED frames you dashed for - not game Ticks.\nIf Sas then Smileys describe short hop success.\nGreen is best! Red is Worst!"),
        checkbox_menu_item("Show Dash Attack Cancel Trainer", training_settings, "display_dash_attack_cancel_trainer", false,"Shows the DISPLAYED frames between starting a dash\nand the start of an attack - not game Ticks.\nThis is printed under Dash ATK in the gui."),
        checkbox_menu_item("Show Attack Dash Gap Trainer", training_settings, "display_attack_dash_gap_trainer", false,"Shows the DISPLAYED frames between an attack recovering\nand the start of a dash - not game Ticks.\nThis is printed under Gap BTW ATK Dash in the gui."),
        -- UNBLOCKABLE (unblockable.lua; user, 2026-12-24: "ザベルのガード不能の時に
        -- Unblockableと表示", then the rest of the unblockable attacks players know).
        checkbox_menu_item("Show Unblockable", training_settings, "display_unblockable", false, "Shows \"Unblockable\" over the side just hit when the game did not let it guard: no guard pose allowed in time, the pose dropped with back still held, or an attack no guard stops (Water Jail).\nAny character and move, by the game's own guard rules.\nNothing for a hit that could have been guarded, a throw, the rest of a combo, or a ground attack that hits it in the air.\nStays until that side is next hit, guards or is thrown."),
        checkbox_menu_item("Show Short Hop Counter (Sas)", training_settings, "display_short_hop_counter", false,"Shows how many short hops you\nhave done in a row on Sasquatch"),
        -- Its line on the ground (shadowGuide.lua, v11.7.28) comes with it: no
        -- switch of its own. A Shadow Guide row under it made the tab one row
        -- longer and put Reset This Tab beside Seq. Command Trainer's long value,
        -- and the row is kept here, after the other trainers (user, 2026-10-16:
        -- "以前の位置にしてください", the row dropped rather than the overlap).
        checkbox_menu_item("Show Bishamon UBK Trainer", training_settings, "display_bishamon_ubk_trainer", false,"While you play Bishamon: over P2, Both, Standing (blue) or Crouching\n(yellow) when the push box distance is unblockable for Karame Dama or\nBricks against that opponent, else No UBK. On the ground, a line in the\nsame colours shows where the tip of your shadow has to be."),
        reset_tab_item("Trainer"),
      }
    },
    {
      name = "Analysis",
      entries = {
        checkbox_menu_item("Show Invuln Timer", training_settings, "show_invuln_timer", false,"The invulnerability timer ($147), over each character's head: a green bar and\nthe number, labelled Inv. Counts down while the character cannot be hit.\nA raw value read straight from the game, not a measurement."),
        checkbox_menu_item("Show Throw Invuln Timer", training_settings, "show_throw_invuln_timer", false,"The throw invulnerability timer ($143), over each character's head, labelled\nThrow Inv. Counts down while a throw cannot connect.\nA raw value read straight from the game, not a measurement."),
        checkbox_menu_item("Show Curse Timer", training_settings, "show_curse_timer", false,"The curse timer ($156), over each character's head, labelled Curse.\nCounts down while the character is cursed.\nA raw value read straight from the game, not a measurement."),
        checkbox_menu_item("Show PB Timer", training_settings, "show_pb_timer", false,"The push block window ($1AB), over each character's head, labelled PB.\nA blocked hit sets it to 14 (ROM 0x023966) and it counts down from there;\npresses are only counted while it is above zero.\nA raw value read straight from the game, not a measurement."),
        checkbox_menu_item("Show PB PushBack Timer", training_settings, "show_pb_pushback_timer", false,"The push block pushback timer ($1B0), over each character's head, labelled\nPB PushBack.\nA raw value read straight from the game. Show Hit Strength + PB PushBack\nprints the same two numbers at the top left instead of over the heads."),
        checkbox_menu_item("Show Pursuit Indicator", training_settings, "show_pursuit_indicator", false,"Opponent OK at the top left, from the game's pursuit (OTG) state.\nINCOMPLETE. Two of its three lines have never been drawn - the option that\nguards them exists nowhere - and the labels on the other two disagree about\nwhich side they describe.\nSee ISSUE-PURSUIT-INDICATOR-001.md in analysis before trusting it."),
        -- SHOW JUMP IN TRAINER, MOVED FROM TRAINER (user, 2026-11-21). With Tick
        -- Data and Action Timeline on, Timeline Cut pushed the Trainer tab one
        -- row past its room and Reset This Tab was drawn over the help text.
        -- This one went: it counts displayed frames, has a known bug, and
        -- Meaty Timing's Landed now reads a wake-up jump's landing in Ticks.
        checkbox_menu_item("Show Jump In Trainer", training_settings, "display_jump_in_trainer", false,"Displays the gap between p2 being hit or guarding and your character landing,\nin DISPLAYED frames - not game Ticks. A landing that touched nothing is left\nout. For a jump on a wake-up, Meaty Timing's Landed (Trainer, under Tick\nData) gives the landing in Ticks."),
        checkbox_menu_item("Show Hit Strength + PB PushBack", training_settings, "show_move_strength", false,"Four lines at the top left: the strength of the attack each character was last\nhit by ($59), and each one's push block pushback timer ($1B0).\nAdded while chasing a delayed-pushback bug. Raw values, no measurement."),
        checkbox_menu_item("Show Projectile Allocation", training_settings, "show_projectile_count_limiter", false,"The projectile allocation value ($FFF9BE) in hex, near the top of the screen.\nThe game's own budget for what can be on screen at once.\nA readout, not a limiter - nothing here changes the value."),
        -- A CHECK ON THE TOOL, NOT PRACTICE (user, 2026-09-28): it counts
        -- whether the dummy's Random Guard Action % acts as often as set,
        -- so it sits with the diagnostics and ships off. Was "Show GC
        -- Frequency Counter" on the Trainer tab; the property keeps its name
        -- so a saved setting still reaches it.
        checkbox_menu_item("Random Guard Action % Check", training_settings, "display_gc_freq_counter", false, "The dummy's Random Guard Action %, counted: does it act as often as set?\nopp = chances the dummy had, roll+ = how many the roll allowed,\narm = guard actions started, seq = later sequence steps sent.\nGreen when roll+/opp matches the setting. seq above opp means\nleftover steps from an earlier chance are still coming out."),
        checkbox_menu_item("Knockdown Logger", training_settings, "knockdown_logger_enable", false,"Writes a JSON trace of every recovery to scripts/reversal_logs.\nFor investigating timing. Leave it off unless you are measuring something -\nit writes a file per recovery.\nAir guards go to airg_s01..s30.json, one file per air-blocked chain.\nIdle sound requests (Game > Mute Idle Sounds) go to idle_sound.json.\nInvulnerability bytes and Q-Bee's wake-up, tick by tick: invuln_log.jsonl."),
        reset_tab_item("Analysis"),
      }
    }
}
end


-- ONE COLUMN THAT SCROLLS, AND THE HELP BESIDE IT (user, 2026-12-24).
--
-- Two fixed columns of eleven held 22 rows. The Trainer tab was at 22 with Tick
-- Data and Action Timeline on, so a new row meant taking another one off, and a
-- row's help was read at the foot of the panel. The list scrolls now, so a tab
-- has no upper limit, and the help stands next to the rows.
--
-- WHAT THE STICK DOES IS UNTOUCHED: up and down step through the rows in their
-- order, left and right change the value. Only which rows are drawn is new.
--
-- Glyphs are 4px. A row has 51 characters, counting its indent and the "< " and
-- " >" of the cursor; the help has 36. test_menu_layout.lua holds every row in
-- every value, and every help text, against these numbers.
menu_layout = {
  left = 6, top = 15, right = 378, bottom = 207, -- actionSequenceEditor.lua draws the same frame
  tabs_y = 21, tab_mark = 8, tab_gap = 20, -- the "< " of the tab with the cursor
  x = 16, y = 38, row_height = 10, rows = 16, cols = 51,
  bar_x = 222, bar_width = 2,
  help_x = 229, help_cols = 36, help_height = 8, help_lines = 20,
  legend_y = 199,
}
-- In Japanese a line is twelve dots high, and an ASCII character five wide.
menu_layout_ja = setmetatable({
  tabs_y = 19, tab_mark = 10, tab_gap = 24, row_height = 12, rows = 13, legend_y = 195,
}, { __index = menu_layout })
local function layout() return menu_ja() ~= nil and menu_layout_ja or menu_layout end

-- How many rows are scrolled off above the first one drawn. The list stands
-- still until the cursor comes within two rows of an edge with more behind it,
-- so the next rows are always in sight. _cursor is its place among the rows
-- shown, nil on the tab bar - which shows a tab from its top.
local MENU_ROWS_AHEAD = 2
function menu_scrolled_to(_scrolled, _cursor, _count)
  if _cursor == nil then return 0 end
  local _rows = layout().rows
  _scrolled = math.min(_scrolled, _cursor - MENU_ROWS_AHEAD - 1)
  _scrolled = math.max(_scrolled, _cursor + MENU_ROWS_AHEAD - _rows)
  return math.max(0, math.min(_scrolled, _count - _rows))
end

-- THE HELP IS WRAPPED HERE, NOT IN THE TEXTS.
--
-- They were broken by hand for the 79 characters of the block they used to sit
-- in. A break after a full stop, a colon, ! or ? is meant and stays; any other
-- was only there to fit, and the line runs on. So a text needs no breaks of its
-- own: end a line with a full stop where a new one has to start.
--
-- A mark of the screen standing by itself (. * |) goes with the word after it:
-- "* your hit" broken after the * reads as nothing at all. \1 stands for the
-- space between them until the lines are made.
local _help_in, _help_out = nil, nil
function menu_help_text(_text)
  if _text == _help_in then return _help_out end
  local _joined = _text:gsub("([^%.:!%?\n]) *\n *", "%1 "):gsub(" ([%.%*|]) ", " %1\1")
  local _lines = {}
  for _paragraph in (_joined .. "\n"):gmatch("(.-)\n") do
    local _line = ""
    for _word in _paragraph:gmatch("%S+") do
      if _line == "" then
        _line = _word
      elseif #_line + 1 + #_word <= menu_layout.help_cols then
        _line = _line .. " " .. _word
      else
        _lines[#_lines + 1] = _line
        _line = _word
      end
    end
    _lines[#_lines + 1] = _line
  end
  _help_in = _text
  _help_out = table.concat(_lines, "\n"):gsub("\1", " ")
  return _help_out
end

-- IN JAPANESE, WITH WHAT THE ROW IS CALLED IN ENGLISH ABOVE IT: videos and other
-- players use that name. A text helpJa.lua does not have stays in English. What is
-- not ASCII goes through jaText.lua, gui.text having no glyphs for it - the row that
-- sets the language is, in either one.
local ENGLISH_NAME_COLOR = 0x6890B0FF
local function draw_menu_help(_entry)
  local _l = menu_layout
  local _text = _entry:description()
  if menu_ja() ~= nil then
    if menu_ja().of(_entry.name) ~= nil then
      draw_english(_l.help_x, _l.y - 8, _entry.name, ENGLISH_NAME_COLOR, text_default_border_color)
    end
    _text = globals.helpJa ~= nil and globals.helpJa.of(_text) or _text
  end
  if globals.jaText ~= nil and _text:find("[\128-\255]") then
    globals.jaText.draw(_l.help_x, _l.y, _text, _l.help_cols * 4, text_disabled_color, text_default_border_color)
  else
    draw_english(_l.help_x, _l.y, menu_help_text(_text), text_disabled_color, text_default_border_color)
  end
end

-- Rows scrolled off above the first one drawn. One number for every tab: the
-- tab only changes on the tab bar, and there each one is shown from its top.
local menu_scrolled = 0

main_menu_selected_index = 1
is_main_menu_selected = true
sub_menu_selected_index = 1
current_popup = nil

-- Put each slot's capture time on its line. Read when the menu opens rather
-- than every frame: this touches five files, and the rows redraw at 60fps.
-- The seconds are dropped to keep the line short - os.date() is locale
-- dependent, so the stamp is otherwise shown exactly as the .mis header has
-- it ("1/10/2021 11:13 AM" or "2026/08/26 21:05").
local function refresh_slot_names()
	if enable_slot_items == nil then return end
	local wiz = globals.recordingWizard
	for i, item in ipairs(enable_slot_items) do
		local stamp = (wiz ~= nil and wiz.slot_stamp ~= nil) and wiz.slot_stamp(i) or nil
		if stamp == nil or stamp == "Empty" then
			item.name = "Enable Slot " .. i
		else
			item.name = "Enable Slot " .. i .. "  " .. stamp:gsub("(%d+:%d+):%d+", "%1")
		end
	end
end

function togglemenu()
	-- THE STEP EDITOR GETS TO ANSWER FIRST.
	--
	-- A draft only reaches training_settings on Save, so the root screen's two
	-- rows were the whole contract - Save keeps it, Back Without Saving drops
	-- it. This button went past both and dropped the edit silently. The editor
	-- raises its own screen and says it took the close; the rows on that screen
	-- come back through here after close(), when this guard no longer fires.
	if globals.show_menu and actionSequenceEditorModule.is_active()
	   and actionSequenceEditorModule.request_close ~= nil
	   and actionSequenceEditorModule.request_close() then
		return
	end
	-- Opening or closing the menu leaves the top level, so a child popup left
	-- open would still be there on the way back in.
	current_popup = nil
	globals.show_menu =  not globals.show_menu
	if globals.show_menu then
		refresh_slot_names()
		globals.controllerModule.disable_both_players()
	else 
		globals.controllerModule.enable_both_players()
		globals.inpHistoryModule.reset_inp_history_scroll()
		save_training_data_if_dirty()
	end
end
function togglegraphmenu()
  globals.show_graph_menu =  not globals.show_graph_menu
  if globals.show_graph_menu then
    globals.graph_data_index = 0
    globals.update_graph_data()
  end
end
function inc_graph()
  if globals.show_graph_menu then
    globals.graph_data_index = globals.graph_data_index + 1   
    globals.update_graph_data()
  end
end
function dec_graph()
  if globals.show_graph_menu then
      globals.graph_data_index = globals.graph_data_index - 1   
      globals.update_graph_data()
  end
end
local is_main_menu_selected = true

-- A DIRECTION HELD AS THE CURSOR COMES TO THE TAB BAR LEAVES IT THERE.
--
-- The hold repeats, so it stepped off the bar again within four frames and into
-- the list from the other end. Let go and pressed again, it steps in as always.
local tab_bar_held = { up = false, down = false }
local function menu_way_down(_way)
  return P1.input.down[_way] == true or P2.input.down[_way] == true
end
local function rest_on_tab_bar()
  is_main_menu_selected = true
  for _way in pairs(tab_bar_held) do tab_bar_held[_way] = menu_way_down(_way) end
end

menuModule = {
    ["registerStart"] = function()
      return{
        togglemenu = togglemenu,
        togglegraphmenu = togglegraphmenu,
        inc_graph = inc_graph,
        dec_graph = dec_graph
      }
    end,
    ["guiRegister"] = function()
      p1_reversal_names = set_p1_reversal_names()
      p2_reversal_names = set_p2_reversal_names()
      -- dummyState.lua reads these two every frame, menu or not.
      if globals then
        globals.p1_current_move_list = p1_reversal_names
        globals.p2_current_move_list = p2_reversal_names
      end

      -- NO ROWS FOR A MENU THAT IS NOT ON SCREEN.
      --
      -- Every row was made again on every drawn frame with the menu closed too:
      -- about 100 KB a frame for the collector, more than the rest of the tool
      -- together, and nothing reads them until the menu opens - when they are
      -- made again anyway, on that same frame. The first call makes them either
      -- way, so that menu is a table from the start.
      if menu ~= nil and not (globals and globals.show_menu) then
        gui.box(0,0,0,0,0,0) -- if we don't draw something, what we drawed from last frame won't be cleared
        return
      end

      p1_reversal_list_menu_item = list_menu_item("P1 Reversal List", training_settings, "p1_reversal_list", p1_reversal_names, 1, nil, "These are 1f reversals triggered with code hacks. The inputs are not performed.\nPlease use caution! For instance throws cannot be done with lights.\nEX should be done with the ES value." )
      p2_reversal_list_menu_item = list_menu_item("P2 Reversal List", training_settings, "p2_reversal_list", p2_reversal_names, 1, nil, "These are 1f reversals triggered with code hacks. The inputs are not performed.\nPlease use caution! For instance throws cannot be done with lights.\nEX should be done with the ES value.")
      p2_reversal_list_menu_item.is_disabled = char_specific_reversal_is_disabled
      p2_reversal_list_menu_item.skip = p2_reversal_unlisted
      p2_reversal_list_menu_item.warn = p2_reversal_refusal
      p2_reversal_list_menu_item.warning = p2_reversal_refusal

      p2_reversal_strength_menu_item = list_menu_item("Reversal Strength", training_settings, "p2_reversal_strength", { "Light", "Medium","Heavy","ES"}, 1, nil, "The strength of the reversal.\nPlease use normal game values (e.g. EX for EX moves)")
      p2_reversal_strength_menu_item.is_disabled = char_specific_reversal_is_disabled
      
      menu = get_menu()

        -- THE EDITOR REPLACES THIS PANEL WHILE IT IS OPEN.
        --
        -- Handled here rather than from the master's frame hook so the two read
        -- the pad at the same point in the frame. Reading it in both places
        -- would move the cursor twice for one press.
        if globals.show_menu and actionSequenceEditorModule.is_active() then
          actionSequenceEditorModule.registerBefore()
          actionSequenceEditorModule.guiRegister()
          gui.box(0,0,0,0,0,0)
          return
        end

        -- globals.show_menu = true
        if globals.show_menu then
          local _current_entry = menu[main_menu_selected_index].entries[sub_menu_selected_index]
      
          if current_popup then
            _current_entry = current_popup.entries[current_popup.selected_index]
          end
          local _horizontal_autofire_rate = 4
          local _vertical_autofire_rate = 4
          if not is_main_menu_selected then
            if _current_entry.autofire_rate then
              _horizontal_autofire_rate = _current_entry.autofire_rate
            end
          end
      
          for _way, _held in pairs(tab_bar_held) do
            tab_bar_held[_way] = _held and menu_way_down(_way)
          end

          function _sub_menu_down()
            sub_menu_selected_index = sub_menu_selected_index + 1
            _current_entry = menu[main_menu_selected_index].entries[sub_menu_selected_index]
            if sub_menu_selected_index > #menu[main_menu_selected_index].entries then
              rest_on_tab_bar()
            elseif _current_entry.is_disabled ~= nil and _current_entry.is_disabled() then
              _sub_menu_down()
            end
          end
      
          function _sub_menu_up()
            sub_menu_selected_index = sub_menu_selected_index - 1
            _current_entry = menu[main_menu_selected_index].entries[sub_menu_selected_index]
            if sub_menu_selected_index == 0 then
              rest_on_tab_bar()
            elseif _current_entry.is_disabled ~= nil and _current_entry.is_disabled() then
              _sub_menu_up()
            end
          end
      
          if check_input_down_autofire(player_objects[1], "down", _vertical_autofire_rate) or check_input_down_autofire(player_objects[2], "down", _vertical_autofire_rate) then
            if is_main_menu_selected and tab_bar_held.down then
            elseif is_main_menu_selected then
              is_main_menu_selected = false
              sub_menu_selected_index = 0
              _sub_menu_down()
            elseif _current_entry.down and _current_entry:down() then
              mark_training_settings_dirty()
            elseif current_popup then
              current_popup.selected_index = current_popup.selected_index + 1
              if current_popup.selected_index > #current_popup.entries then
                current_popup.selected_index = 1
              end
            else
              _sub_menu_down()
            end
          end
      
          if check_input_down_autofire(player_objects[1], "up", _vertical_autofire_rate) or check_input_down_autofire(player_objects[2], "up", _vertical_autofire_rate) then
            if is_main_menu_selected and tab_bar_held.up then
            elseif is_main_menu_selected then
              is_main_menu_selected = false
              sub_menu_selected_index = #menu[main_menu_selected_index].entries + 1
              _sub_menu_up()
            elseif _current_entry.up and _current_entry:up() then
                mark_training_settings_dirty()
            elseif current_popup then
              current_popup.selected_index = current_popup.selected_index - 1
              if current_popup.selected_index == 0 then
                current_popup.selected_index = #current_popup.entries
              end
            else
              _sub_menu_up()
            end
          end
      
          if check_input_down_autofire(player_objects[1], "left", _horizontal_autofire_rate) or check_input_down_autofire(player_objects[2], "left", _horizontal_autofire_rate) then
            if is_main_menu_selected then
              main_menu_selected_index = main_menu_selected_index - 1
              if main_menu_selected_index == 0 then
                main_menu_selected_index = #menu
              end
            elseif _current_entry.left then
              _current_entry:left()
              mark_training_settings_dirty()
            end
          end
      
          if check_input_down_autofire(player_objects[1], "right", _horizontal_autofire_rate) or check_input_down_autofire(player_objects[2], "right", _horizontal_autofire_rate) then
            if is_main_menu_selected then
              main_menu_selected_index = main_menu_selected_index + 1
              if main_menu_selected_index > #menu then
                main_menu_selected_index = 1
              end
            elseif _current_entry.right then
              _current_entry:right()
              mark_training_settings_dirty()
            end
          end
      
          if P1.input.pressed.LP or P2.input.pressed.LP then
            if is_main_menu_selected then
            elseif _current_entry.validate then
              _current_entry:validate()
              mark_training_settings_dirty()
            end
          end
      
          if P1.input.pressed.MP or P2.input.pressed.MP then
            if is_main_menu_selected then
            elseif _current_entry.reset then
              _current_entry:reset()
              mark_training_settings_dirty()
            end
          end
      
          if P1.input.pressed.LK or P2.input.pressed.LK then
            if is_main_menu_selected then
            elseif _current_entry.cancel then
              _current_entry:cancel()
              mark_training_settings_dirty()
            end
          end

      -- HP GOES BACK TO THE TABS (user, 2026-12-24). A tab can be twenty-four
      -- rows long, and the way up was a press a row, or a hold that ran on over
      -- the tab bar to the last row. Position keeps the HP of its own: it is the
      -- row right under the bar. A box keeps the buttons it says it has.
      if P1.input.pressed.HP or P2.input.pressed.HP then
        if is_main_menu_selected then
        elseif _current_entry.hp then
          _current_entry:hp()
          mark_training_settings_dirty()
        elseif not current_popup then
          rest_on_tab_bar()
        end
      end
      
          -- screen size 383,223
          local _layout = layout()
          local _gui_box_bg_color = MENU_STYLE.panel_fill
          local _gui_box_outline_color = MENU_STYLE.panel_outline
          gui.box(_layout.left, _layout.top, _layout.right, _layout.bottom, _gui_box_bg_color, _gui_box_outline_color)
      
          local _bar_x = _layout.left + 10
          local _base_offset = 0
          for i = 1, #menu do
            local _offset = 0
            local _c = text_disabled_color
            local _t = menu[i].name
            if is_main_menu_selected and i == main_menu_selected_index then
              _t = "< ".._t.." >"
              _c = text_selected_color
            elseif i == main_menu_selected_index then
              _c = text_default_color
              _offset = _layout.tab_mark
            else
              _offset = _layout.tab_mark
            end
            gui.text(_bar_x + _offset + _base_offset, _layout.tabs_y, _t, _c, text_default_border_color)
            _base_offset = _base_offset + drawn_width(menu[i].name) + _layout.tab_gap
          end
      
      
          -- The rows a condition hides are not in the list at all, so the cursor's
          -- place in it is not sub_menu_selected_index. Should the row under the
          -- cursor be one of them, the last one shown before it stands for it.
          local _entries = menu[main_menu_selected_index].entries
          local _shown, _cursor = {}, nil
          for i = 1, #_entries do
            if _entries[i].is_disabled == nil or not _entries[i].is_disabled() then
              _shown[#_shown + 1] = i
              if not is_main_menu_selected and i <= sub_menu_selected_index then _cursor = #_shown end
            end
          end
          menu_scrolled = menu_scrolled_to(menu_scrolled, _cursor, #_shown)
          for n = 1, math.min(_layout.rows, #_shown - menu_scrolled) do
            local i = _shown[menu_scrolled + n]
            _entries[i]:draw(menu_row_x(_entries[i], _layout.x), _layout.y + _layout.row_height * (n - 1),
              not is_main_menu_selected and not current_popup and sub_menu_selected_index == i)
          end

          -- Where the rows drawn are among all of them, when they do not all fit.
          if #_shown > _layout.rows then
            local _height = _layout.row_height * _layout.rows - 4
            local _thumb = math.floor(_height * _layout.rows / #_shown)
            local _thumb_y = _layout.y + math.floor((_height - _thumb) * menu_scrolled / (#_shown - _layout.rows))
            local _bar_right = _layout.bar_x + _layout.bar_width
            gui.box(_layout.bar_x, _layout.y, _bar_right, _layout.y + _height, MENU_STYLE.scroll_track, MENU_STYLE.scroll_track)
            gui.box(_layout.bar_x, _thumb_y, _bar_right, _thumb_y + _thumb, MENU_STYLE.scroll_thumb, MENU_STYLE.scroll_thumb)
          end
      
          -- recording slots special display
          -- if main_menu_selected_index == 3 then
          --   local _t = string.format("%d frames", #recording_slots[training_settings.current_recording_slot].inputs)
          --   gui.text(_menu_box_left + 83, _menu_y + 2 * _menu_y_interval, _t, text_disabled_color, text_default_border_color)
          -- end
      
          if not is_main_menu_selected then
            local _selected_entry = _entries[sub_menu_selected_index]
            local _legend = _selected_entry.legend and _selected_entry:legend() or nil
            if _selected_entry.hp == nil and not current_popup then
              _legend = (_legend and _legend .. "   " or "") .. "HP: Back to tabs"
            end
            if _legend then
              gui.text(_layout.x, _layout.legend_y, _legend, text_disabled_color, text_default_border_color)
            end
            draw_entry_warning(_selected_entry, _layout.right - 10, _layout.legend_y)
            if _selected_entry.description then
              draw_menu_help(_selected_entry)
            end
          end
      
          -- popup
          if current_popup then
            gui.box(current_popup.left, current_popup.top, current_popup.right, current_popup.bottom, _gui_box_bg_color, _gui_box_outline_color)
      
            local _menu_x = current_popup.left + 10
            local _menu_y = current_popup.top + 9
            local _menu_y_interval = _layout.row_height
            local _draw_index = 0

            if current_popup.title then
              gui.text(_menu_x, _menu_y, current_popup.title, text_selected_color, text_default_border_color)
              _menu_y = _menu_y + _menu_y_interval + 2
            end
      
            for i = 1, #current_popup.entries do
              if current_popup.entries[i].is_disabled == nil or not current_popup.entries[i].is_disabled() then
                current_popup.entries[i]:draw(_menu_x, _menu_y + _menu_y_interval * _draw_index, current_popup.selected_index == i)
                _draw_index = _draw_index + 1
              end
            end
      
            if current_popup.entries[current_popup.selected_index].legend then
              gui.text(_menu_x, current_popup.bottom - 12, current_popup.entries[current_popup.selected_index]:legend(), text_disabled_color, text_default_border_color)
            end
          end
      
        else
          gui.box(0,0,0,0,0,0) -- if we don't draw something, what we drawed from last frame won't be cleared
        end
    end
}

return menuModule
