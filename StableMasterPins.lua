local addonName, addonTable = ...

local GHP = addonTable or _G.GHP or {}
_G.GHP = GHP

local stableMasterPins = LibStub("HereBeDragons-Pins-2.0")

if select(3, UnitClass("player")) ~= 3 then
    return
end

local WORLD_MAP_PIN_KEY = "GiuiceHunterPetsStableMasterIcons"
local MINIMAP_PIN_KEY = "GiuiceHunterPetsStableMasterMinimapIcons"
local STABLE_MASTER_ICON = "Interface\\Icons\\INV_Misc_Horseshoe_01"

local lastWorldMapPinKey
local lastMinimapPinKey

-- Pin frames are never garbage collected, so they are pooled and reused across refreshes.
local worldMapPinPool, worldMapPinsUsed = {}, 0
local minimapPinPool, minimapPinsUsed = {}, 0

local function IsStableMasterPinsEnabled()
    return GHP_SavedVars.stableMasterPins ~= false
end

local function EnsureStableMasterIndex()
    if GHP.EnsureStableMasterIndex then
        return GHP.EnsureStableMasterIndex()
    end
end

local function GetStableMastersForMap(mapID)
    local index = EnsureStableMasterIndex()

    if not GHP.GetStableMastersForMap then
        return {}
    end

    return GHP.GetStableMastersForMap(index, mapID)
end

-- nil inside instances (see GHP.GetPlayerPinMapID in MapPetIndex.lua).
local function GetPlayerMapID()
    if GHP.GetPlayerPinMapID then
        return GHP.GetPlayerPinMapID(EnsureStableMasterIndex())
    end

    return C_Map.GetBestMapForUnit("player")
end

local function IsStableMasterVisibleForPlayer(stableMasterData)
    local playerFaction = UnitFactionGroup("player")
    local stableMasterFaction = stableMasterData.faction

    if stableMasterFaction == "Neutral" then
        return true
    end

    return stableMasterFaction == playerFaction
end

local function ClearWorldMapPins()
    stableMasterPins:RemoveAllWorldMapIcons(WORLD_MAP_PIN_KEY)
    worldMapPinsUsed = 0
    lastWorldMapPinKey = nil
end

local function ClearMinimapPins()
    stableMasterPins:RemoveAllMinimapIcons(MINIMAP_PIN_KEY)
    minimapPinsUsed = 0
    lastMinimapPinKey = nil
end

local function SetStableMasterTooltip(pin, stableMasterData)
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    local stableMasterName = stableMasterData.name or MINIMAP_TRACKING_STABLEMASTER
    if GHP.GetLocalizedCreatureName then
        stableMasterName = GHP.GetLocalizedCreatureName(stableMasterData.npcID, stableMasterName)
    end
    GameTooltip:SetText(stableMasterName)
    GameTooltip:AddLine(MINIMAP_TRACKING_STABLEMASTER, 1, 1, 1)

    if stableMasterData.zone_name then
        local zoneName = stableMasterData.zone_name
        if GHP.GetLocalizedZoneName then
            zoneName = GHP.GetLocalizedZoneName(stableMasterData)
        end
        GameTooltip:AddLine(zoneName, 0.7, 0.7, 0.7)
    end

    if stableMasterData.faction then
        -- Data holds "Alliance", "Horde" or "Neutral"; FACTION_ALLIANCE/FACTION_HORDE/FACTION_NEUTRAL are the client-localised names
        local factionName = _G["FACTION_" .. stableMasterData.faction:upper()] or stableMasterData.faction
        GameTooltip:AddLine(FACTION .. ": " .. factionName, 0.7, 0.7, 0.7)
    end

    GameTooltip:Show()
end

local function StableMasterPin_OnEnter(self)
    SetStableMasterTooltip(self, self.stableMasterData)
end

local function StableMasterPin_OnLeave()
    GameTooltip:Hide()
end

local function CreateStableMasterPin(parent, size, frameStrata, frameLevel)
    local pin = CreateFrame("Button", nil, parent)
    pin:SetSize(size, size)

    if frameStrata then
        pin:SetFrameStrata(frameStrata)
    end

    if frameLevel then
        pin:SetFrameLevel(frameLevel)
    end

    local texture = pin:CreateTexture(nil, "OVERLAY")
    texture:SetAllPoints()
    texture:SetTexture(STABLE_MASTER_ICON)

    pin:SetScript("OnEnter", StableMasterPin_OnEnter)
    pin:SetScript("OnLeave", StableMasterPin_OnLeave)

    return pin
end

local function AcquireWorldMapPin(stableMasterData)
    worldMapPinsUsed = worldMapPinsUsed + 1
    local pin = worldMapPinPool[worldMapPinsUsed]
    if not pin then
        pin = CreateStableMasterPin(WorldMapFrame:GetCanvas(), 24, nil, 2801)
        worldMapPinPool[worldMapPinsUsed] = pin
    end
    pin.stableMasterData = stableMasterData
    return pin
end

local function AcquireMinimapPin(stableMasterData)
    minimapPinsUsed = minimapPinsUsed + 1
    local pin = minimapPinPool[minimapPinsUsed]
    if not pin then
        pin = CreateStableMasterPin(Minimap, 16, Minimap:GetFrameStrata(), Minimap:GetFrameLevel() + 6)
        minimapPinPool[minimapPinsUsed] = pin
    end
    pin.stableMasterData = stableMasterData
    return pin
end

local function DisplayWorldMapStableMasters()
    if not IsStableMasterPinsEnabled() then
        ClearWorldMapPins()
        return
    end

    if not WorldMapFrame or not WorldMapFrame:GetCanvas() then
        return
    end

    local mapID = GetPlayerMapID()
    if not mapID then
        return
    end

    local pinKey = tostring(mapID) .. ":" .. tostring(GHP.stable_masters)
    if lastWorldMapPinKey == pinKey then
        return
    end

    ClearWorldMapPins()
    lastWorldMapPinKey = pinKey

    for _, stableMasterData in ipairs(GetStableMastersForMap(mapID)) do
        if IsStableMasterVisibleForPlayer(stableMasterData) then
            for _, coords in ipairs(stableMasterData.coords or {}) do
                local x, y = unpack(coords)
                local pin = AcquireWorldMapPin(stableMasterData)
                stableMasterPins:AddWorldMapIconMap(
                    WORLD_MAP_PIN_KEY,
                    pin,
                    mapID,
                    tonumber(x) / 100,
                    tonumber(y) / 100,
                    HBD_PINS_WORLDMAP_SHOW_WORLD
                )
            end
        end
    end
end

local function UpdateMinimapStableMasters()
    if not IsStableMasterPinsEnabled() then
        ClearMinimapPins()
        return
    end

    if not Minimap:IsVisible() then
        return
    end

    local mapID = GetPlayerMapID()
    if not mapID then
        ClearMinimapPins()
        return
    end

    local pinKey = tostring(mapID) .. ":" .. tostring(GHP.stable_masters)
    if lastMinimapPinKey == pinKey then
        return
    end

    ClearMinimapPins()
    lastMinimapPinKey = pinKey

    for _, stableMasterData in ipairs(GetStableMastersForMap(mapID)) do
        if IsStableMasterVisibleForPlayer(stableMasterData) then
            for _, coords in ipairs(stableMasterData.coords or {}) do
                local x, y = unpack(coords)
                local pin = AcquireMinimapPin(stableMasterData)
                stableMasterPins:AddMinimapIconMap(MINIMAP_PIN_KEY, pin, mapID, tonumber(x) / 100, tonumber(y) / 100, true)
            end
        end
    end
end

local stableMasterEventFrame = CreateFrame("Frame")
stableMasterEventFrame:RegisterEvent("ADDON_LOADED")
stableMasterEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
stableMasterEventFrame:RegisterEvent("ZONE_CHANGED")
stableMasterEventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
stableMasterEventFrame:RegisterEvent("ZONE_CHANGED_INDOORS")

stableMasterEventFrame:SetScript("OnEvent", function(_, event, loadedAddonName)
    if event == "ADDON_LOADED" and loadedAddonName ~= addonName then
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(4, function()
            DisplayWorldMapStableMasters()
            UpdateMinimapStableMasters()
        end)
        return
    end

    -- Both are no-ops unless the player's map changed.
    DisplayWorldMapStableMasters()
    UpdateMinimapStableMasters()
end)

WorldMapFrame:HookScript("OnShow", DisplayWorldMapStableMasters)

Minimap:HookScript("OnShow", UpdateMinimapStableMasters)

function GHP.OnStableMasterPinsSettingChanged(setting, value)
    GHP_SavedVars.stableMasterPins = value

    if value then
        DisplayWorldMapStableMasters()
        UpdateMinimapStableMasters()
    else
        ClearWorldMapPins()
        ClearMinimapPins()
    end
end
