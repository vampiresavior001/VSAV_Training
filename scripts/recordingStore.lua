-- WHERE THE RECORDINGS LIVE (2026-12-22, user).
--
-- <FBNeo>\training_data\macro\<character>\slot_1.mis .. slot_5.mis and
-- quick_recording.mis, outside scripts\. scripts\ is what an update replaces,
-- and the download carries its own slot_1 to slot_5: every update wrote them
-- over the player's. Only the place moved; the .mis format is as before.
--
--   SAVING goes to the new place, always.
--   READING takes the new place's file, and where there is none, the one in
--   scripts\macro - the samples the download carries.
--
-- MOVING OVER. Once, at the first start: every slot and quick recording in
-- scripts\macro is copied byte for byte and the copy is read back. The files in
-- scripts\macro stay as they were, and a file already in the new place is never
-- written over. DONE below marks it finished; it is written only when every
-- copy went through, so a start that was cut off or could not write goes on
-- with the rest next time. Until then those recordings are still read from
-- scripts\macro.
--
-- training_data\ is found by settingsFile.lua. Where it could not find it,
-- recordings stay in scripts\macro, read and written there as before.

local M = {}

local WINDOWS = (package.config or "\\"):sub(1, 1) == "\\"
local DONE = "copied_from_scripts.txt"

-- The folder names are dummyState.lua's get_character(): the names P2 can have.
local CHARACTERS = {
	"Anakaris", "Aulbath", "Bishamon", "Bulleta", "Dark Gallon", "Demitri", "Felicia",
	"Gallon", "Jedah", "Lei-Lei", "Lilith", "Morrigan", "Oboro", "Q-Bee",
	"Random Select", "Sasquatch", "Victor", "Zabel",
}

-- Folders with "/" at the end. new_dir is nil where training_data\ was not found.
local new_dir, old_dir = nil, nil

-- "/slot_1.mis" is a shared slot (Use Character Specific Slots off).
local function clean(name)
	return (name:gsub("\\", "/"):gsub("^/+", ""))
end

local function read_all(path, mode)
	local f, err = io.open(path, mode)
	if f == nil then return nil, err end
	local text = f:read("*a")
	f:close()
	return text
end

local function exists(path)
	local f = io.open(path, "rb")
	if f == nil then return false end
	f:close()
	return true
end

local function write_all(path, text, mode)
	local f, err = io.open(path, mode)
	if f == nil then return false, tostring(err) end
	local wok, werr = f:write(text)
	local cok, cerr = f:close()
	if not wok then return false, tostring(werr) end
	if cok == false or cerr ~= nil then return false, tostring(cerr) end
	return true
end

-- One command for all of them: each os.execute puts a console window up.
local function make_folders(list)
	if #list == 0 then return end
	local quoted = {}
	for i, dir in ipairs(list) do
		if WINDOWS then dir = dir:gsub("/", "\\") end
		quoted[i] = '"' .. dir .. '"'
	end
	local all = table.concat(quoted, " ")
	if WINDOWS then
		os.execute("mkdir " .. all .. " >nul 2>nul")
	else
		os.execute("mkdir -p " .. all .. " >/dev/null 2>&1")
	end
end

local function folder_of(path)
	return path:match("^(.*)/[^/]*$")
end

-- ---------------------------------------------------------------------------
-- The copy

local function recording_names()
	local out = {}
	for i = 1, 5 do out[#out + 1] = "slot_" .. i .. ".mis" end
	for _, c in ipairs(CHARACTERS) do
		for i = 1, 5 do out[#out + 1] = c .. "/slot_" .. i .. ".mis" end
		out[#out + 1] = c .. "/quick_recording.mis"
	end
	return out
end

-- Through a .tmp, so a copy that was cut off is never taken for a recording.
local function copy_one(name)
	local text, err = read_all(old_dir .. name, "rb")
	if text == nil then return false, tostring(err) end
	local target = new_dir .. name
	local tmp = target .. ".tmp"
	local ok
	ok, err = write_all(tmp, text, "wb")
	if ok and read_all(tmp, "rb") ~= text then
		ok, err = false, "the copy read back different"
	end
	if ok then ok, err = os.rename(tmp, target) end
	if not ok then
		os.remove(tmp)
		return false, tostring(err)
	end
	return true
end

local function copy_over()
	if exists(new_dir .. DONE) then return end
	local todo, folders, seen = {}, { folder_of(new_dir .. DONE) }, {}
	for _, name in ipairs(recording_names()) do
		if exists(old_dir .. name) and not exists(new_dir .. name) then
			todo[#todo + 1] = name
			local dir = folder_of(new_dir .. name)
			if not seen[dir] then
				seen[dir] = true
				folders[#folders + 1] = dir
			end
		end
	end
	make_folders(folders)
	local failed, why = 0, nil
	for _, name in ipairs(todo) do
		local ok, err = copy_one(name)
		if not ok then
			failed = failed + 1
			why = why or (name .. ": " .. err)
		end
	end
	if failed == 0 then
		local ok, err = write_all(new_dir .. DONE,
			"The recordings in scripts/macro were copied here once. They are saved here from now on.\n", "w")
		if not ok then failed, why = 1, DONE .. ": " .. err end
	end
	if failed > 0 then
		return {
			"Could not copy every recording to its new place (the originals are unchanged):",
			new_dir, why, "The copy is tried again the next time FBNeo starts.",
		}
	end
	print("[recordings] " .. #todo .. " recordings copied to " .. new_dir
		.. ". The ones in scripts/macro stay as they were and are no longer updated.")
end

-- ---------------------------------------------------------------------------
-- The API. Names are as macro.lua makes them: "Felicia/slot_1.mis".

-- training_dir: settingsFile.lua's paths().dir, or nil. scripts_macro: the
-- `path` of macro-options.lua. Returns lines to show when the copy failed.
function M.start(training_dir, scripts_macro)
	old_dir = (scripts_macro:gsub("\\", "/"))
	new_dir = training_dir ~= nil and ((training_dir:gsub("\\", "/")) .. "/macro/") or nil
	if new_dir == nil then return nil end
	return copy_over()
end

-- The file a read of this name opens.
function M.read_path(name)
	name = clean(name)
	if new_dir ~= nil and exists(new_dir .. name) then return new_dir .. name end
	return old_dir .. name
end

function M.exists(name)
	return exists(M.read_path(name))
end

-- The whole file, or nil and the reason.
function M.read(name)
	return read_all(M.read_path(name), "r")
end

-- true, or false and the reason. The folder is made when it is not there.
function M.write(name, text)
	local target = (new_dir or old_dir) .. clean(name)
	local ok, err = write_all(target, text, "w")
	if not ok and not exists(target) then
		make_folders({ folder_of(target) })
		ok, err = write_all(target, text, "w")
	end
	if not ok then print("Error: could not write '" .. target .. "': " .. tostring(err)) end
	return ok, err
end

return M
