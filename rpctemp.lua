--[[
    Discord Rich Presence
    Client-side resource for Multi Theft Auto: San Andreas (MTA:SA 1.6.0+)

    Shows the player's active character, vehicle/zone activity and server name on
    their Discord profile.

    Setup:
      1. Create an application at https://discord.com/developers/applications
         and copy its Application ID into CONFIG.APPLICATION_ID below.
      2. Adjust SERVER_NAME, the optional button and the element data keys to
         match your gamemode.
      3. Restart this resource.

    Your gamemode only needs to set the configured element data keys on the
    local player (for example "characterName" or "characterPlayerName").
]]

local CONFIG = {
    -- Required: Discord application ID (numeric ID from the Developer Portal).
    APPLICATION_ID = "",

    -- Name shown in the presence when no character name is available.
    SERVER_NAME = "My MTA Server",

    -- Optional presence button. Leave BUTTON_URL empty to hide the button.
    BUTTON_LABEL = "Join Discord Server",
    BUTTON_URL = "",

    -- Appends "Development Build" to the presence status when true.
    DEVELOPMENT_BUILD = false,

    -- Resource that must be running before character data is read.
    -- Set to nil to read element data regardless of which resource set it.
    ACCOUNTS_RESOURCE = nil,

    -- Element data keys set on the local player by your gamemode.
    CHARACTER_NAME_DATA = "characterName",
    CHARACTER_PLAYER_NAME_DATA = "characterPlayerName",

    -- How often (milliseconds) to refresh the presence and retry Discord.
    UPDATE_INTERVAL = 15000,

    -- Set to false to silence debug output.
    DEBUG_OUTPUT = true,
}

local LOG_PREFIX = "[DiscordRPC] "
local MAX_TEXT_BYTES = 128

local accountsResource = CONFIG.ACCOUNTS_RESOURCE
    and getResourceFromName(CONFIG.ACCOUNTS_RESOURCE)
    or nil
local enabled = false
local updatePending = false
local warnedAboutInit = false
local warnedAboutConfig = false
local lastDetails = nil
local lastState = nil
local maintenanceTimer = nil

local function log(message, level)
    if CONFIG.DEBUG_OUTPUT then
        outputDebugString(LOG_PREFIX .. tostring(message), level or 3)
    end
end

local function isValidApplicationId()
    return type(CONFIG.APPLICATION_ID) == "string"
        and CONFIG.APPLICATION_ID:match("^%d+$") ~= nil
end

-- Truncates to a UTF-8 safe byte length and strips trailing whitespace.
local function truncateUtf8(text, maxBytes)
    if #text <= maxBytes then
        return text
    end

    local cut = maxBytes
    while cut > 0 do
        local byte = text:byte(cut + 1)
        if not byte or byte < 128 or byte >= 192 then
            break
        end
        cut = cut - 1
    end

    return (text:sub(1, cut):gsub("%s+$", ""))
end

local function cleanText(value)
    if type(value) ~= "string" then
        return nil
    end

    local text = value:gsub("%s+", " "):match("^%s*(.-)%s*$")
    if not text or text == "" then
        return nil
    end

    return truncateUtf8(text, MAX_TEXT_BYTES)
end

local function getActiveCharacterName()
    if CONFIG.ACCOUNTS_RESOURCE
        and (not accountsResource or getResourceState(accountsResource) ~= "running")
    then
        return nil
    end

    local fullName = cleanText(getElementData(localPlayer, CONFIG.CHARACTER_NAME_DATA))
    if fullName then
        return fullName
    end

    local playerName = cleanText(getElementData(localPlayer, CONFIG.CHARACTER_PLAYER_NAME_DATA))
    if playerName then
        return (playerName:gsub("_", " "))
    end

    return nil
end

local function getActivity()
    if not isElement(localPlayer) then
        return nil
    end

    local x, y, z = getElementPosition(localPlayer)
    local zone = cleanText(getZoneName(x, y, z)) or cleanText(CONFIG.SERVER_NAME) or "San Andreas"

    if isPedDead(localPlayer) then
        return "Wasted in " .. zone
    end

    local vehicle = getPedOccupiedVehicle(localPlayer)
    if vehicle and isElement(vehicle) then
        local vehicleName = cleanText(getVehicleName(vehicle)) or "vehicle"
        local seat = getPedOccupiedVehicleSeat(localPlayer)

        if seat == 0 then
            return "Driving - " .. vehicleName
        end

        return "Riding - " .. vehicleName
    end

    if isElementInWater(localPlayer) then
        return "Swimming in " .. zone
    end

    return "Exploring " .. zone
end

local function buildPresence()
    local serverName = cleanText(CONFIG.SERVER_NAME) or "MTA Server"
    local characterName = getActiveCharacterName()
    local details
    local stateParts = {}

    if characterName then
        details = characterName
        stateParts[#stateParts + 1] = serverName
        if CONFIG.DEVELOPMENT_BUILD then
            stateParts[#stateParts + 1] = "Development Build"
        end

        local activity = getActivity()
        if activity then
            stateParts[#stateParts + 1] = activity
        end
    else
        details = serverName
        if CONFIG.DEVELOPMENT_BUILD then
            stateParts[#stateParts + 1] = "Development Build"
        end
        stateParts[#stateParts + 1] = "Selecting character"
    end

    return truncateUtf8(details, MAX_TEXT_BYTES),
        truncateUtf8(table.concat(stateParts, " | "), MAX_TEXT_BYTES)
end

local function applyPresence()
    if not enabled or not isElement(localPlayer) then
        return
    end

    if not isDiscordRichPresenceConnected() then
        lastDetails = nil
        lastState = nil
        return
    end

    local details, state = buildPresence()
    if details == lastDetails and state == lastState then
        return
    end

    local detailsSet = setDiscordRichPresenceDetails(details)
    local stateSet = setDiscordRichPresenceState(state)

    if detailsSet and stateSet then
        lastDetails = details
        lastState = state
        log("Presence updated for " .. details .. ".", 4)
    end
end

local function queuePresenceUpdate()
    if not enabled or updatePending then
        return
    end

    updatePending = true
    setTimer(function()
        updatePending = false
        applyPresence()
    end, 150, 1)
end

local function initializePresence()
    if enabled then
        return true
    end

    if not isValidApplicationId() then
        if not warnedAboutConfig then
            log("Discord Rich Presence is disabled: set CONFIG.APPLICATION_ID to your Discord application ID.", 3)
            warnedAboutConfig = true
        end
        return false
    end

    if not setDiscordApplicationID(CONFIG.APPLICATION_ID) then
        if not warnedAboutInit then
            log("Discord Rich Presence is unavailable; retrying in the background.", 3)
            warnedAboutInit = true
        end
        return false
    end

    enabled = true
    warnedAboutInit = false
    lastDetails = nil
    lastState = nil

    if type(CONFIG.BUTTON_URL) == "string" and CONFIG.BUTTON_URL ~= "" then
        setDiscordRichPresenceButton(
            1,
            cleanText(CONFIG.BUTTON_LABEL) or "Join Discord Server",
            CONFIG.BUTTON_URL
        )
    end

    applyPresence()
    log("Discord Rich Presence initialized.", 3)
    return true
end

local function clearPresence()
    enabled = false
    updatePending = false
    lastDetails = nil
    lastState = nil
    resetDiscordRichPresenceData()
end

local function maintainPresence()
    initializePresence()
    queuePresenceUpdate()
end

local function onActivityChanged()
    queuePresenceUpdate()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    initializePresence()

    if maintenanceTimer and isTimer(maintenanceTimer) then
        killTimer(maintenanceTimer)
    end
    maintenanceTimer = setTimer(maintainPresence, CONFIG.UPDATE_INTERVAL, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if maintenanceTimer and isTimer(maintenanceTimer) then
        killTimer(maintenanceTimer)
    end
    maintenanceTimer = nil
    clearPresence()
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if source ~= localPlayer then
        return
    end

    if key == CONFIG.CHARACTER_NAME_DATA or key == CONFIG.CHARACTER_PLAYER_NAME_DATA then
        queuePresenceUpdate()
    end
end)

addEventHandler("onClientPlayerVehicleEnter", root, onActivityChanged)
addEventHandler("onClientPlayerVehicleExit", root, onActivityChanged)
addEventHandler("onClientPlayerWasted", root, onActivityChanged)
addEventHandler("onClientPlayerSpawn", root, onActivityChanged)
