-- The mod on the server as an admin meets it: the server-wide switch, its settings file, and what Vintage Doctor says about the mod.
-- Commands are typed at the server's console and their answers read from the server's log, so the whole way is tested. The switch and its
-- file belong to all tests: a test that changes them does so without a wait in between, and puts them back.

local MOD = "automaticclayformer"
local BROKEN = '{ "AllowAutomaticForming": true,'
local ON, OFF = '"AllowAutomaticForming": true', '"AllowAutomaticForming": false'
local UNREADABLE = "[Automatic Clay Former] Could not read ModConfig/AutomaticClayFormerServer.json, using default settings: "

local function has(text, piece) return string.find(text, piece, 1, true) ~= nil end

local function mod() return call(get(c, "Sapi.ModLoader"), "GetModSystem", "AutomaticClayFormer.ClayFormerModSystem") end

-- The server's log is open for writing, so it has to be read with that allowed
local function log_open()
  return class("System.IO.FileStream").__new(class("Vintagestory.API.Config.GamePaths").Logs .. "/server-main.log",
    class("System.IO.FileMode").Open, class("System.IO.FileAccess").Read, class("System.IO.FileShare").ReadWrite)
end
local function log_length()
  local file = log_open()
  local length = file.Length
  file:Dispose()
  return length
end
local function log_since(from)
  local file = log_open()
  set(file, "Position", from)
  local reader = class("System.IO.StreamReader").__new(file)
  local text = reader:ReadToEnd()
  reader:Dispose()
  return text
end

-- Types a line at the server's console and gives what the log says to it
local function typed(line)
  local from = log_length()
  c.Sapi:InjectConsole(line)
  return log_since(from)
end

local function settings_path() return class("Vintagestory.API.Config.GamePaths").ModConfig .. "/AutomaticClayFormerServer.json" end
local function read_settings() return class("System.IO.File").ReadAllText(settings_path()) end
local function write_settings(text) class("System.IO.File").WriteAllText(settings_path(), text) end

-- Does something with the switch or its file, and puts both back whatever happens in it
local function put_back_after(body)
  local file, allowed = read_settings(), get(mod(), "AllowAutomaticForming")
  local went, err = pcall(body)
  set(mod(), "serverConfig.AllowAutomaticForming", allowed)
  write_settings(file)
  if not went then error(err, 0) end
end

-- The mod reads a broken settings file, as at a start of the server. Gives the settings it took and what it logged.
-- (the note is what lets one such error through in the check of the whole log: DoctorTests.cs)
local function load_broken()
  note("the server's settings file is broken on purpose")
  local from = log_length()
  write_settings(BROKEN)
  local config = call(mod(), "LoadServerConfig", c.Sapi)
  return config, log_since(from)
end

test("server: /clayformer server switches automatic forming off and on for everyone, and keeps it", function()
  put_back_after(function()
    local said = typed("/clayformer server off")
    check("off: the answer says so", has(said, "Automatic clay forming is now off for everyone on this server."), said)
    check("off: the mod goes by it", get(mod(), "AllowAutomaticForming") == false)
    check("off: it is saved", has(read_settings(), OFF), read_settings())
    check("off: the next start reads it", get(call(mod(), "LoadServerConfig", c.Sapi), "AllowAutomaticForming") == false)

    said = typed("/clayformer server on")
    check("on: the answer says so", has(said, "Automatic clay forming is allowed again on this server."), said)
    check("on: the mod goes by it", get(mod(), "AllowAutomaticForming") == true)
    check("on: it is saved", has(read_settings(), ON), read_settings())

    typed("/clayformer server")
    check("without a word it changes over", get(mod(), "AllowAutomaticForming") == false)
  end)
  check("the switch is as it was", has(read_settings(), get(mod(), "AllowAutomaticForming") and ON or OFF), read_settings())
end)

test("server: a broken settings file is left alone, and a missing one written", function()
  put_back_after(function()
    local config, logged = load_broken()
    check("broken: the default is used, forming is allowed", get(config, "AllowAutomaticForming") == true)
    check("broken: the log has the error", has(logged, "[Error] " .. UNREADABLE), logged)
    check("broken: what the admin wrote is still there", read_settings() == BROKEN, read_settings())

    class("System.IO.File").Delete(settings_path())
    config = call(mod(), "LoadServerConfig", c.Sapi)
    check("missing: the default is used, forming is allowed", get(config, "AllowAutomaticForming") == true)
    check("missing: the file is there again", class("System.IO.File").Exists(settings_path()) and has(read_settings(), ON))
  end)
end)

test("doctor: what Vintage Doctor says about the mod, asked at the console", function()
  local sapi = c.Sapi
  if not sapi.ModLoader:IsModEnabled("vintagedoctor") then
    -- Nobody to ask. Then nothing of the mod may listen for it either
    local question = class("TreeAttribute").__new()
    question:SetString("side", "server")
    question:SetString("topic", "clayformer")
    for _, event in ipairs({ "collect", "topics", "page" }) do sapi.Event:PushEvent("vintagedoctor:" .. event, question) end
    check("without Vintage Doctor the mod doesn't answer its questions", question.Count == 2, question:ToJsonToken())
    return
  end

  local function made_last() return string.match(log_since(0), "Checked %d+ clay forming recipes for Vintage Doctor in [^\n]*the longest, ([^ ,]+),") end
  wait_until("the server ran the recipe check", 60, function() return made_last() ~= nil end)
  local made = made_last()
  local version = sapi.ModLoader:GetMod(MOD).Info.Version
  local function says(name, answer, piece) check(name, has(answer, piece), 'no "' .. piece .. '" in: ' .. answer) end

  put_back_after(function()
    local file = read_settings()
    load_broken()
    write_settings(file)

    local checkup = typed("/doctor")
    says("the check-up has the clay charging card", checkup, "Automatic forming takes clay like forming by hand")
    says("the check-up has the server switch card", checkup, "Players may form clay automatically on this server")
    says("the recipe check finished every recipe", checkup, "clay forming recipes can be finished by automatic forming")
    says("the doctor explains the mod's broken server settings file (JSON known problem)", checkup, "couldn't read the server's settings file")
    says("the mod's page is listed as a question", checkup, "Automatic Clay Former isn't shaping my clay")

    says("the page of its own is built on the server", typed("/doctor clayformer"), "Automatic Clay Former on this server")

    local about = typed("/doctor mod " .. MOD)
    says("the doctor sees this version, demonic69 first", about, "Automatic Clay Former " .. version .. ", by demonic69")
    says("the mod's file is named after its version", about, "file " .. MOD .. "_" .. version .. ".zip")

    says("the item page has the mod's card (" .. made .. ")", typed("/doctor item " .. made), "Automatic Clay Former can make this")
    says("the doctor lists the mod's page for mod authors", typed("/doctor api"), "Page from Automatic Clay Former: /doctor clayformer")

    typed("/clayformer server off")
    check("the switch is off in the settings file before the fix", has(read_settings(), OFF), read_settings())
    local off = typed("/doctor clayformer")
    says("the switch turned off shows on the page", off, "Automatic forming is turned off on this server")
    says("the switched-off card offers the fix", off, "Allow automatic forming again")
    says("the fix over the event bus switches it back on", typed("/doctor fix bus:automaticclayformer:server-on"), "Automatic clay forming is allowed again on this server")
    check("after the fix the mod allows forming", get(mod(), "AllowAutomaticForming") == true)
    check("the fix saved the server's settings", has(read_settings(), ON), read_settings())
    says("after the fix the page says it is on", typed("/doctor clayformer"), "Players may form clay automatically on this server")
  end)
end)
