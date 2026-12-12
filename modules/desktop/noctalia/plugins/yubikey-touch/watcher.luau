-- Drives the "osd" layer from yubikey-touch-detector's D-Bus state.

local LAYER = "osd"
local BUS = "com.github.maximbaz.YubikeyTouchDetector"
local OBJECT = "/com/github/maximbaz/YubikeyTouchDetector"
local INTERFACE = "com.github.maximbaz.YubikeyTouchDetector"
local KEYS = { "GPGState", "U2FState", "HMACState" }
local LABELS = { GPGState = "GPG", U2FState = "U2F", HMACState = "HMAC" }

local function zeroed()
  return { GPGState = 0, U2FState = 0, HMACState = 0 }
end

local counters = zeroed()

local function pendingLabel()
  for _, key in ipairs(KEYS) do
    if counters[key] > 0 then
      return LABELS[key]
    end
  end
  return nil
end

-- show and hide are idempotent, so every state change asserts the full desired state
local function sync()
  local name = pendingLabel()
  if name ~= nil then
    noctalia.state.set("label", name)
    noctalia.layer.show(LAYER)
  else
    noctalia.layer.hide(LAYER)
  end
end

function probe()
  noctalia.runAsync({ "busctl", "--user", "--json=short", "get-property", BUS, OBJECT, INTERFACE, "GPGState", "U2FState", "HMACState" }, function(result)
    local fresh = zeroed()
    if result.exitCode == 0 then
      local index = 0
      for line in result.stdout:gmatch("[^\n]+") do
        local value = noctalia.json.decode(line)
        if type(value) == "table" and type(value.data) == "number" then
          index = index + 1
          if KEYS[index] ~= nil then
            fresh[KEYS[index]] = value.data
          end
        end
      end
    end
    counters = fresh
    sync()
  end)
end

function onLine(line)
  local message = noctalia.json.decode(line)
  if type(message) ~= "table" or message.type ~= "signal" or type(message.payload) ~= "table" then
    return
  end
  local data = message.payload.data
  if message.member == "PropertiesChanged" and message.interface == "org.freedesktop.DBus.Properties" and message.path == OBJECT then
    if type(data) ~= "table" or data[1] ~= INTERFACE or type(data[2]) ~= "table" then
      return
    end
    for _, key in ipairs(KEYS) do
      local value = data[2][key]
      if type(value) == "table" and type(value.data) == "number" then
        counters[key] = value.data
      end
    end
    sync()
  elseif message.member == "NameOwnerChanged" and type(data) == "table" and data[1] == BUS then
    if data[3] == "" then
      -- the detector exited, so nothing can be waiting on it
      counters = zeroed()
      sync()
    else
      probe()
    end
  end
end

function onIpc(event, payload)
  if event == "probe" then
    probe()
  elseif event == "feed" and type(payload) == "string" then
    onLine(payload)
  end
end

if not noctalia.commandExists("busctl") then
  noctalia.notifyError("YubiKey touch OSD", "busctl is not on PATH, touch prompts will not be shown")
  return
end

local changed = "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='" .. OBJECT .. "'"
-- dbus-broker delivers no NameOwnerChanged to a monitor matched on both sender and arg0
local owner = "type='signal',interface='org.freedesktop.DBus',member='NameOwnerChanged',arg0='" .. BUS .. "'"
if not noctalia.runStream("busctl --user --json=short monitor --match '" .. changed .. "' --match '" .. owner .. "'", onLine) then
  noctalia.notifyError("YubiKey touch OSD", "could not start busctl monitor, touch prompts will not be shown")
end

-- the layer starts hidden; this re-shows a prompt that is already pending
probe()
