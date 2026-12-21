local addonName, GHP = ...
local HBD = LibStub("HereBeDragons-2.0");
local petPins = LibStub("HereBeDragons-Pins-2.0");
if (select(3, UnitClass("player")) ~= 3) then return end
local L = LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")

local function EnsurePetIndexes()
    if not GHP.pet_by_zones then
        return
    end

    if GHP.mapPetIndexSource ~= GHP.pet_by_zones then
        GHP.mapPetIndex = GHP.BuildMapPetIndex(GHP.pet_by_zones)
        GHP.tameableCreatureIndex = GHP.BuildTameableCreatureIndex(GHP.pet_by_zones)
        GHP.mapPetIndexSource = GHP.pet_by_zones
    end
end

EnsurePetIndexes()

local petTooltipModel

local WORLD_MAP_PIN_KEY = "GiuiceHunterPetsIcons"
local HOVER_MARKER_KEY = "GiuiceHunterPetsHoverMarkers"
local MINIMAP_PIN_KEY = "GiuiceHunterPetsMinimapIcons"
local FINDER_PIN_KEY = "GiuiceHunterPetsFinderIcons"
local PET_ICON_PATH = "Interface\\AddOns\\GiuiceHunterPets\\icons\\PetIcons\\32x32\\"
local PET_HIGHLIGHT_TEXTURE = PET_ICON_PATH .. "HighLight.blp"
local FALLBACK_PET_ICON = "Interface\\Icons\\Ability_Hunter_BeastTaming"

-- Families that have a file in icons/PetIcons/32x32. SetTexture cannot report a missing file,
-- so families without one (e.g. Waterfowl, Hopper, Camel, Mammoth, Lesser Dragonkin) use the fallback.
local PET_ICON_FAMILIES = {}
for _, familyName in ipairs({
    "Aqiri", "Basilisk", "Bat", "Bear", "Beetle", "Bird of Prey", "Blood Beast", "Boar", "Carapid",
    "Carrion Bird", "Cat", "Chimaera", "Clefthoof", "Core Hound", "Courser", "Crab", "Crane", "Crocolisk",
    "Devilsaur", "Direhorn", "Dog", "Dragonhawk", "Feathermane", "Fox", "Goat", "Gorilla", "Gruffhorn",
    "Hound", "Hydra", "Hyena", "Krolusk", "Lizard", "Mechanical", "Monkey", "Moth", "Oxen", "Pterrordax",
    "Quilen", "Raptor", "Ravager", "Ray", "Riverbeast", "Rodent", "Scalehide", "Scorpid", "Serpent",
    "Shale Beast", "Shale Spider", "Silithid", "Spider", "Spirit Beast", "Sporebat", "Stag", "Stone Hound",
    "Tallstrider", "Toad", "Turtle", "Warp Stalker", "Wasp", "Water Strider", "Wind Serpent", "Wolf", "Worm",
}) do
    PET_ICON_FAMILIES[familyName] = true
end

-- HereBeDragons reparents every minimap pin to Minimap, and a zone can have thousands of coordinates,
-- so only pins around the player are registered (minimap button collectors iterate Minimap's children).
local MINIMAP_PIN_RANGE = 500         -- yards; larger than the minimap view radius at any zoom
local MINIMAP_RECENTER_DISTANCE = 150 -- yards the player moves before the nearby pins are rebuilt
local MAX_MINIMAP_PINS = 300

-- Pin frames are never garbage collected, so they are pooled and reused across refreshes.
local worldMapPinPool, worldMapPinsUsed = {}, 0
local minimapPinPool, minimapPinsUsed = {}, 0
-- Markers for the other spawn points of the hovered world-map pin. Cleared before every hover,
-- so the pool never grows past the largest coordinate count of a single pet.
local hoverMarkerPool, hoverMarkersUsed = {}, 0
local hoveredPin
-- Pins of the pet chosen in the pet finder, one per spawn point, on that pet's map only.
-- The pool never grows past the largest coordinate count of a single pet.
local finderPinPool, finderPinsUsed = {}, 0
local finderMapID           -- map the finder pins are placed on; nil when none are placed
local pendingFinderRequest  -- { mapID, entry } waiting for the world map to show mapID

local function GetPetIconTexture(familyName)
    if familyName and PET_ICON_FAMILIES[familyName] then
        return PET_ICON_PATH .. familyName .. ".blp"
    end
    return FALLBACK_PET_ICON
end
-- Also used by the pet finder rows (PetFinderView.lua).
GHP.GetPetIconTexture = GetPetIconTexture

local function GetPetDisplayName(petData)
    if GHP.GetLocalizedCreatureName then
        return GHP.GetLocalizedCreatureName(petData.NpcId, petData.name)
    end
    return petData.name
end

local function GetFamilyDisplayName(petData)
    local family = type(petData.family) == "table" and petData.family or {}
    if GHP.GetLocalizedFamilyName then
        return GHP.GetLocalizedFamilyName(family[1], family[2])
    end
    return family[2]
end

local function ClearHoverMarkers()
    hoveredPin = nil
    if hoverMarkersUsed > 0 then
        petPins:RemoveAllWorldMapIcons(HOVER_MARKER_KEY)
        hoverMarkersUsed = 0
    end
end

local function ClearHoverMarkersIfUnhovered()
    if not hoveredPin then
        ClearHoverMarkers()
    end
end

local function ClearFinderPins()
    finderMapID = nil
    if finderPinsUsed > 0 then
        petPins:RemoveAllWorldMapIcons(FINDER_PIN_KEY)
        finderPinsUsed = 0
    end
end

-- Function to remove all existing pins
local function RemoveAllPins()
    ClearHoverMarkers()
    ClearFinderPins()
    petPins:RemoveAllWorldMapIcons(WORLD_MAP_PIN_KEY)
    worldMapPinsUsed = 0
end

local petTooltipExtrasShown = false
local creatureTooltipModel -- PlayerModel for records without a display ID, created on first use
local pendingCreatureID    -- NPC ID whose model is requested but not shown yet; nil once shown or reset

-- GameTooltip is shared: drop the model and its padding as soon as it is cleared or hidden,
-- so they never carry over to unit or item tooltips.
local function ResetPetTooltipExtras()
    if not petTooltipExtrasShown then
        return
    end
    petTooltipExtrasShown = false
    pendingCreatureID = nil
    GameTooltip:SetPadding(0, 0)
    if petTooltipModel then
        petTooltipModel:Hide()
    end
    if creatureTooltipModel then
        creatureTooltipModel:Hide()
    end
end

GameTooltip:HookScript("OnTooltipCleared", ResetPetTooltipExtras)
GameTooltip:HookScript("OnHide", ResetPetTooltipExtras)

-- The 130px model sits at the tooltip's top right (4px in, 30px down): pad the right edge to make room
-- for it beside the text, and pad the bottom of short tooltips so it fits.
local MODEL_RIGHT_PADDING = 138
local MODEL_MIN_TOOLTIP_HEIGHT = 164

-- Returns true when the model is shown.
local function SetupTooltipModel(displayId)
    -- Most entries in Data.lua have displayId 0 (unknown model).
    if not displayId or displayId == 0 then
        if petTooltipModel then
            petTooltipModel:Hide()
        end
        return false
    end

    if not petTooltipModel then
        petTooltipModel = CreateFrame("ModelScene", "GHPTooltipModel", GameTooltip, "PanningModelSceneMixinTemplate")
        petTooltipModel:SetSize(130, 130)
        petTooltipModel:SetFrameStrata("TOOLTIP")
    end

    petTooltipModel:ClearAllPoints()
    petTooltipModel:SetPoint("TOPRIGHT", GameTooltip, "TOPRIGHT", -4, -30)
    petTooltipModel:ClearScene()
    petTooltipModel:TransitionToModelSceneID(718, CAMERA_TRANSITION_TYPE_IMMEDIATE, CAMERA_MODIFICATION_TYPE_DISCARD, true)

    local actor = petTooltipModel:GetActorByTag("pet")
    if not actor then
        actor = petTooltipModel:AcquireActor()
    end

    if actor then
        actor:SetModelByCreatureDisplayID(displayId)
        actor:SetScale(0.8)
        actor:Show()
    end

    petTooltipModel:Show()
    return true
end

local function ReserveTooltipModelSpace()
    GameTooltip:SetPadding(MODEL_RIGHT_PADDING, math.max(0, MODEL_MIN_TOOLTIP_HEIGHT - GameTooltip:GetHeight()))
    GameTooltip:Show()
end

-- The client may not have the creature cached yet; the first request makes it ask the server.
local CREATURE_MODEL_RETRY_DELAY = 1

-- Shows the requested creature model and makes room for it, but only once a model file is loaded.
local function RevealCreatureModelIfLoaded()
    if not pendingCreatureID then
        return
    end
    local fileID = creatureTooltipModel:GetModelFileID()
    if not fileID or fileID == 0 then
        return
    end
    pendingCreatureID = nil
    creatureTooltipModel:SetAlpha(1)
    ReserveTooltipModelSpace()
end

local function RequestCreatureModel()
    pcall(creatureTooltipModel.SetCreature, creatureTooltipModel, pendingCreatureID)
    RevealCreatureModelIfLoaded()
end

-- For records without a display ID: asks the client for the creature's model by NPC ID (PlayerModel:SetCreature).
-- The model may load later or never, so the frame stays invisible and the tooltip unpadded until a model file
-- is loaded. Returns true when a model was requested.
local function SetupCreatureTooltipModel(npcId)
    if type(npcId) ~= "number" or npcId <= 0 then
        return false
    end

    if not creatureTooltipModel then
        creatureTooltipModel = CreateFrame("PlayerModel", nil, GameTooltip)
        creatureTooltipModel:SetSize(130, 130)
        creatureTooltipModel:SetFrameStrata("TOOLTIP")
        creatureTooltipModel:SetPoint("TOPRIGHT", GameTooltip, "TOPRIGHT", -4, -30)
        creatureTooltipModel:SetScript("OnModelLoaded", RevealCreatureModelIfLoaded)
    end

    creatureTooltipModel:ClearModel()
    creatureTooltipModel:SetAlpha(0)
    creatureTooltipModel:Show()
    pendingCreatureID = npcId
    RequestCreatureModel()
    if pendingCreatureID then
        C_Timer.After(CREATURE_MODEL_RETRY_DELAY, function()
            if pendingCreatureID == npcId then
                RequestCreatureModel()
            end
        end)
    end
    return true
end

-- "spirit-mend" -> "Spirit Mend": ability name when the client has no spell for the ID.
local function PrettifyAbilitySlug(slug)
    return (slug:gsub("-", " "):gsub("^%l", string.upper):gsub(" %l", string.upper))
end
GHP.PrettifyAbilitySlug = PrettifyAbilitySlug

local function getMinimapData()

    local frameLevel = Minimap:GetFrameLevel() + 5
    local frameStrata = Minimap:GetFrameStrata()
    return frameLevel, frameStrata
end

local function PetPin_OnLeave()
    GameTooltip:Hide()
end

local function MinimapPin_OnEnter(pin)
    local tooltip = GameTooltip
    tooltip:SetOwner(pin, "ANCHOR_TOP")
    tooltip:SetText(pin.petName)
    tooltip:Show()
end

local function AcquireHoverMarker()
    hoverMarkersUsed = hoverMarkersUsed + 1
    local marker = hoverMarkerPool[hoverMarkersUsed]
    if not marker then
        marker = CreateFrame("Frame", nil, WorldMapFrame:GetCanvas())
        marker:SetSize(12, 12)
        marker:SetAlpha(0.7)
        marker:EnableMouse(false)
        marker.texture = marker:CreateTexture(nil, "OVERLAY")
        marker.texture:SetAllPoints()
        marker:Hide() -- HereBeDragons shows it when it is placed on the map
        hoverMarkerPool[hoverMarkersUsed] = marker
    end
    return marker
end

-- Small, non-interactive copies of the pin icon on the pet's other spawn points, on the same map as the pin.
local function ShowHoverMarkers(pin)
    ClearHoverMarkers()
    local entry = pin.pinEntry
    if not entry or not pin.mapID then
        return
    end

    hoveredPin = pin
    for i, coords in ipairs(entry.coords) do
        if i ~= entry.representativeIndex then
            local marker = AcquireHoverMarker()
            marker.texture:SetTexture(pin.texturePath)
            petPins:AddWorldMapIconMap(HOVER_MARKER_KEY, marker, pin.mapID, coords[1] / 100, coords[2] / 100,
                HBD_PINS_WORLDMAP_SHOW_PARENT)
        end
    end
end

local function WorldMapPin_OnLeave(self)
    GameTooltip:Hide()
    if hoveredPin == self then
        ClearHoverMarkers()
    end
end

-- HereBeDragons hides pin frames while it releases them (map change, map hide), possibly without OnLeave.
-- Removing icons from inside that release would re-enter its pin pool, so the markers go on the next frame.
local function WorldMapPin_OnHide(self)
    if hoveredPin == self then
        hoveredPin = nil
        C_Timer.After(0, ClearHoverMarkersIfUnhovered)
    end
end

local function WorldMapPin_OnEnter(self)
    local petData = self.petData
    if not petData then
        return
    end

    ShowHoverMarkers(self)

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    -- Title with class color
    local classColor = (petData.class == "Elite" or petData.class == "Rare Elite") and "|cFFFFD100" or "|cFFFFFFFF"
    GameTooltip:SetText(classColor .. GetPetDisplayName(petData) .. " (" .. GetFamilyDisplayName(petData) .. ")|r")

    -- Basic info
    GameTooltip:AddLine(string.format(L["PIN_LEVEL_RANGE"], petData.minlevel, petData.maxlevel), 1, 1, 1)
    GameTooltip:AddLine(GHP.GetClassificationLabel(petData.class), 0.7, 0.7, 0.7)
    if self.pinEntry and #self.pinEntry.coords > 1 then
        GameTooltip:AddLine(string.format(L["PIN_SPAWN_POINTS"], #self.pinEntry.coords), 0.7, 0.7, 0.7)
    end

    -- Family info
    local familyInfo = GHP.FAMILY_DATA and GHP.FAMILY_DATA[petData.family[1]]
    if familyInfo then
        GameTooltip:AddLine(" ")
        if familyInfo.exotic == 1 then
            GameTooltip:AddLine(STABLE_EXOTIC_TYPE_LABEL, 1, 0.8, 0)
        end
        -- Empty for families that do not eat (Mechanical).
        if familyInfo.diet and familyInfo.diet ~= "" then
            GameTooltip:AddLine(PET_DIET_TEMPLATE:format(GHP.GetDietLabel(familyInfo.diet)), 1, 1, 1)
        end

        -- Each ability shows the client spell name and icon; the data slug only when the client has no such spell.
        if familyInfo.abilities and #familyInfo.abilities > 0 then
            GameTooltip:AddLine(L["PIN_ABILITIES"], 1, 0.82, 0)
            for _, ability in ipairs(familyInfo.abilities) do
                local name = C_Spell.GetSpellName(ability.spell_id)
                local icon = C_Spell.GetSpellTexture(ability.spell_id)
                if name and icon then
                    name = "|T" .. icon .. ":0|t " .. name
                end
                GameTooltip:AddLine(name or PrettifyAbilitySlug(ability.name), 1, 1, 1)
            end
        end
    end

    GameTooltip:AddLine(L["PIN_CLICK_WAYPOINT"], 0.125, 1, 0.125)
    GameTooltip:Show()

    -- Set after SetOwner/SetText, which clear the tooltip and reset these extras.
    if SetupTooltipModel(petData.displayId) then
        petTooltipExtrasShown = true
        ReserveTooltipModelSpace()
    else
        petTooltipExtrasShown = SetupCreatureTooltipModel(petData.NpcId)
    end
end

-- Sets the game's user waypoint at x, y (0-100 map units, as in Data.lua) on mapID and tracks it.
-- Maps that do not allow a user waypoint only get an error message. Returns true when the waypoint was set.
function GHP.SetPetWaypoint(mapID, x, y)
    if not mapID or not x or not y or not C_Map.CanSetUserWaypointOnMap(mapID) then
        UIErrorsFrame:AddMessage(L["PIN_WAYPOINT_INVALID_MAP"], 1, 0.1, 0.1, 1)
        return false
    end
    if not C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapID, x / 100, y / 100)) then
        return false
    end
    C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    return true
end

-- New Buttons only receive LeftButtonUp clicks by default.
local function WorldMapPin_OnClick(self, button)
    if button ~= "LeftButton" or not self.pinEntry then
        return
    end
    GHP.SetPetWaypoint(self.mapID, self.pinEntry.x, self.pinEntry.y)
end

local function AcquireWorldMapPin()
    worldMapPinsUsed = worldMapPinsUsed + 1
    local pin = worldMapPinPool[worldMapPinsUsed]
    if not pin then
        pin = CreateFrame("Button", nil, WorldMapFrame:GetCanvas())
        pin:SetFrameLevel(2800)
        pin:SetSize(24, 24)
        pin.texture = pin:CreateTexture(nil, "OVERLAY")
        pin.texture:SetAllPoints()
        pin:SetHighlightTexture(PET_HIGHLIGHT_TEXTURE, "ADD")
        pin:SetScript("OnEnter", WorldMapPin_OnEnter)
        pin:SetScript("OnLeave", WorldMapPin_OnLeave)
        pin:SetScript("OnHide", WorldMapPin_OnHide)
        pin:SetScript("OnClick", WorldMapPin_OnClick)
        pin:Hide() -- HereBeDragons shows it when it is placed on the map
        worldMapPinPool[worldMapPinsUsed] = pin
    end
    return pin
end

-- Pet finder pins: each one is a spawn point of the chosen pet, so the click sets the waypoint on it.
local function FinderPin_OnClick(self, button)
    if button ~= "LeftButton" then
        return
    end
    GHP.SetPetWaypoint(self.mapID, self.waypointX, self.waypointY)
end

-- Same tooltip as the zone pins; without a pinEntry it shows no hover markers (every spawn point is a pin).
local function AcquireFinderPin()
    finderPinsUsed = finderPinsUsed + 1
    local pin = finderPinPool[finderPinsUsed]
    if not pin then
        pin = CreateFrame("Button", nil, WorldMapFrame:GetCanvas())
        pin:SetSize(30, 30)
        -- Always-on glow (the pin highlight art) marks the searched pet.
        pin.glow = pin:CreateTexture(nil, "BACKGROUND")
        pin.glow:SetPoint("CENTER")
        pin.glow:SetSize(44, 44)
        pin.glow:SetTexture(PET_HIGHLIGHT_TEXTURE)
        pin.glow:SetBlendMode("ADD")
        pin.texture = pin:CreateTexture(nil, "OVERLAY")
        pin.texture:SetAllPoints()
        pin:SetHighlightTexture(PET_HIGHLIGHT_TEXTURE, "ADD")
        pin:SetScript("OnEnter", WorldMapPin_OnEnter)
        pin:SetScript("OnLeave", WorldMapPin_OnLeave)
        pin:SetScript("OnClick", FinderPin_OnClick)
        pin:Hide() -- HereBeDragons shows it when it is placed on the map
        finderPinPool[finderPinsUsed] = pin
    end
    return pin
end

local function PlaceFinderPins(request)
    local petData = request.entry.petData
    local texturePath = GetPetIconTexture(petData.family[2])
    for _, coords in ipairs(request.entry.coords) do
        local pin = AcquireFinderPin()
        pin.petData = petData
        pin.mapID = request.mapID
        pin.waypointX, pin.waypointY = coords[1], coords[2]
        pin.texture:SetTexture(texturePath)
        -- No show flag: only on the pet's own map, never on its parents. The gossip frame level
        -- is just above the zone pins (area POI level), so the finder pins stay on top of them.
        petPins:AddWorldMapIconMap(FINDER_PIN_KEY, pin, request.mapID, coords[1] / 100, coords[2] / 100,
            nil, "PIN_FRAME_LEVEL_GOSSIP")
    end
    finderMapID = request.mapID
end

-- Finder pins live only while the world map shows their map: they are removed once the map closes
-- or shows another map, and a pending request is placed once the map shows its map.
local function SyncFinderPins()
    local shownMapID = WorldMapFrame:IsShown() and WorldMapFrame:GetMapID() or nil
    if finderMapID and finderMapID ~= shownMapID then
        ClearFinderPins()
    end
    local request = pendingFinderRequest
    if request and request.mapID == shownMapID then
        pendingFinderRequest = nil
        ClearFinderPins()
        PlaceFinderPins(request)
    end
end

-- Map hooks run while the map is changing (and before the zone pin OnShow refresh, which clears
-- finder pins), so the sync runs on the next frame, outside any HereBeDragons pin release.
local function ScheduleFinderSync()
    C_Timer.After(0, SyncFinderPins)
end

hooksecurefunc(WorldMapFrame, "OnMapChanged", ScheduleFinderSync)
WorldMapFrame:HookScript("OnShow", ScheduleFinderSync)
WorldMapFrame:HookScript("OnHide", ScheduleFinderSync)

-- A request the map never fulfils (e.g. the map failed to open) is dropped after this many seconds.
local FINDER_REQUEST_TIMEOUT = 2

local function MapExists(mapID)
    return C_Map.GetMapInfo(mapID) ~= nil
end

-- Pet finder "Show on map": opens the world map on the record's zone and shows that pet's spawn
-- points there (every record with its NpcId on that map), even when the character is elsewhere.
-- The main window is hidden so it does not cover the map; it keeps the finder state for reopening.
-- Returns false, with a chat message, when the location is unknown or the player is in combat.
function GHP.ShowPetOnMap(record)
    local mapID = GHP.ResolvePetFinderMapID(record, MapExists)
    local entry
    if mapID then
        EnsurePetIndexes()
        local mapRecords = GHP.mapPetIndex and GHP.mapPetIndex[mapID]
        entry = GHP.BuildMapPinEntries(GHP.GetPetFinderMapRecords(mapRecords, record))[1]
    end
    if not entry then
        print(L["UNKNOWN_LOCATION"])
        return false
    end

    -- C_Map.OpenWorldMap opens the map without tainting it, but cannot be called in combat.
    if InCombatLockdown() then
        print(L["FINDER_MAP_IN_COMBAT"])
        return false
    end

    ClearFinderPins()
    local request = { mapID = mapID, entry = entry }
    pendingFinderRequest = request
    C_Timer.After(FINDER_REQUEST_TIMEOUT, function()
        if pendingFinderRequest == request then
            pendingFinderRequest = nil
        end
    end)

    C_Map.OpenWorldMap(mapID)
    -- Already showing that map (no map change follows), or opened synchronously.
    SyncFinderPins()

    if GHP.frames and GHP.frames.mainFrame then
        GHP.frames.mainFrame:Hide()
    end
    return true
end

local function AcquireMinimapPin()
    minimapPinsUsed = minimapPinsUsed + 1
    local pin = minimapPinPool[minimapPinsUsed]
    if not pin then
        local frameLevel, frameStrata = getMinimapData()
        -- Unnamed on purpose: minimap button collectors (e.g. MinimapButtonButton) look for named Minimap children.
        pin = CreateFrame("Button", nil, Minimap)
        pin:EnableMouse(true)
        pin:SetSize(16, 16)
        pin:SetFrameStrata(frameStrata)
        pin:SetFrameLevel(frameLevel)
        pin.texture = pin:CreateTexture(nil, "OVERLAY")
        pin.texture:SetAllPoints()
        pin:SetScript("OnEnter", MinimapPin_OnEnter)
        pin:SetScript("OnLeave", PetPin_OnLeave)
        pin:Hide() -- HereBeDragons shows it when it is in range
        minimapPinPool[minimapPinsUsed] = pin
    end
    return pin
end

local lastMinimapMapID, lastMinimapSetting, lastMinimapX, lastMinimapY

local function ClearMinimapPins()
    petPins:RemoveAllMinimapIcons(MINIMAP_PIN_KEY)
    minimapPinsUsed = 0
    lastMinimapMapID = nil
end

-- nil (never saved) means enabled, matching the default shown in the settings panel.
local function IsMinimapPinsEnabled()
    return GHP_SavedVars.minimapPins ~= false
end

local function UpdateMinimapPins(force)
    if not IsMinimapPinsEnabled() then
        ClearMinimapPins()
        return
    end

    if not Minimap:IsVisible() then return end

    EnsurePetIndexes()

    -- nil inside instances (no pet data there, and position/map APIs are restricted).
    local playerMapID = GHP.GetPlayerPinMapID(GHP.mapPetIndex)
    local playerX, playerY, instanceID
    if playerMapID then
        playerX, playerY, instanceID = HBD:GetPlayerWorldPosition()
    end
    if not playerX or not playerY then
        ClearMinimapPins()
        return
    end

    local currentSetting = GHP_SavedVars.worldMapPins or 1

    -- Nothing relevant changed: keep the current pins.
    if not force and lastMinimapMapID == playerMapID and lastMinimapSetting == currentSetting then
        local dx, dy = playerX - lastMinimapX, playerY - lastMinimapY
        if dx * dx + dy * dy < MINIMAP_RECENTER_DISTANCE * MINIMAP_RECENTER_DISTANCE then
            return
        end
    end

    ClearMinimapPins()
    lastMinimapMapID, lastMinimapSetting = playerMapID, currentSetting
    lastMinimapX, lastMinimapY = playerX, playerY

    local rangeSquared = MINIMAP_PIN_RANGE * MINIMAP_PIN_RANGE
    local filteredPets = GHP.GetPetsForMap(GHP.mapPetIndex, playerMapID, currentSetting)

    for _, petData in ipairs(filteredPets) do
        local texturePath = GetPetIconTexture(petData.family[2])
        for _, coords in ipairs(petData.coords) do
            local x, y, pinInstanceID = HBD:GetWorldCoordinatesFromZone(coords[1] / 100, coords[2] / 100, playerMapID)
            if x and pinInstanceID == instanceID then
                local dx, dy = x - playerX, y - playerY
                if dx * dx + dy * dy <= rangeSquared then
                    if minimapPinsUsed >= MAX_MINIMAP_PINS then
                        return
                    end
                    local pin = AcquireMinimapPin()
                    pin.petName = GetPetDisplayName(petData)
                    pin.texture:SetTexture(texturePath)
                    -- World-coordinate version: no uiMapID, so pins stay visible inside caves and buildings (micro maps).
                    petPins:AddMinimapIconWorld(MINIMAP_PIN_KEY, pin, instanceID, x, y)
                end
            end
        end
    end
end

local lastWorldMapPinKey

local function DisplayPetIcons()
    local currentSetting = GHP_SavedVars.worldMapPins or 1

    if currentSetting == 4 then
        lastWorldMapPinKey = nil
        RemoveAllPins()
        return
    end

    EnsurePetIndexes()

    -- nil inside instances (no pet data there, and map APIs are restricted).
    local playerMapID = GHP.GetPlayerPinMapID(GHP.mapPetIndex)
    if not playerMapID then
        return
    end

    local pinKey = playerMapID .. ":" .. currentSetting
    if lastWorldMapPinKey == pinKey then
        return
    end

    RemoveAllPins()
    lastWorldMapPinKey = pinKey

    local filteredPets = GHP.GetPetsForMap(GHP.mapPetIndex, playerMapID, currentSetting)

    -- One pin per pet, on its representative spawn point; hovering it shows the other spawn points.
    for _, entry in ipairs(GHP.BuildMapPinEntries(filteredPets)) do
        local petData = entry.petData
        if petData.zoneID == playerMapID then
            local pin = AcquireWorldMapPin()
            pin.petData = petData
            pin.pinEntry = entry
            pin.mapID = playerMapID
            pin.texturePath = GetPetIconTexture(petData.family[2])
            pin.texture:SetTexture(pin.texturePath)

            -- Zone and parent zone maps only: on continent/world maps a zone's pins
            -- would only form one unreadable blob while costing a pin each.
            petPins:AddWorldMapIconMap(WORLD_MAP_PIN_KEY, pin, playerMapID, entry.x / 100, entry.y / 100,
                HBD_PINS_WORLDMAP_SHOW_PARENT)
        end
    end
end


-- Zone changes only rebuild while the map is open; otherwise the next OnShow does it.
local worldMapEventFrame = CreateFrame("Frame")
worldMapEventFrame:SetScript("OnEvent", function()
    if WorldMapFrame:IsShown() then
        DisplayPetIcons()
    end
end)

-- Function to manage events based on setting
local worldMapHooksRegistered = false

local function ManageWorldMapEvents(value)
    if value ~= 4 then
        worldMapEventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")

        if not worldMapHooksRegistered then
            WorldMapFrame:HookScript("OnShow", function()
                DisplayPetIcons()
            end)
            WorldMapFrame:HookScript("OnHide", function()
                ClearHoverMarkers()
            end)
            worldMapHooksRegistered = true
        end
    else
        worldMapEventFrame:UnregisterEvent("ZONE_CHANGED_NEW_AREA")
        lastWorldMapPinKey = nil
    end
end

-- Settings change handler
GHP.OnWorldMapPinsSettingChanged = function(setting, value)
    GHP_SavedVars["worldMapPins"] = value

    lastWorldMapPinKey = nil
    RemoveAllPins()
    ManageWorldMapEvents(value)
    if value ~= 4 and WorldMapFrame:IsShown() then
        DisplayPetIcons()
    end

    -- Minimap pins use the same pet filter.
    UpdateMinimapPins(true)
end

-- Minimap pins follow zone changes and, through the ticker, player movement.
local minimapFrame = CreateFrame("Frame")
minimapFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
minimapFrame:RegisterEvent("ZONE_CHANGED")
minimapFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
minimapFrame:RegisterEvent("ZONE_CHANGED_INDOORS")

local minimapTicker

minimapFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_ENTERING_WORLD" then
        if not minimapTicker then
            -- Cheap no-op unless the player moved far enough or changed zone.
            minimapTicker = C_Timer.NewTicker(2, function()
                UpdateMinimapPins()
            end)
        end

        -- Delay slightly to ensure map data is ready
        C_Timer.After(4, function()
            UpdateMinimapPins(true)
        end)
    else
        UpdateMinimapPins()
    end
end)

-- Add minimap show hook
Minimap:HookScript("OnShow", function()
    UpdateMinimapPins()
end)

-- Update minimap setting handler
function GHP.OnMinimapPinsSettingChanged(setting, value)
    GHP_SavedVars["minimapPins"] = value
    if value then
        UpdateMinimapPins(true)
    else
        ClearMinimapPins()
    end
end

-- Rebuild the minimap pins so their tooltips use the current database name language.
function GHP.RefreshMinimapPins()
    UpdateMinimapPins(true)
end

-- Initialize
local function InitializeWorldMapPins()
    -- Setup initial state based on saved setting
    local currentSetting = GHP_SavedVars.worldMapPins or 1
    ManageWorldMapEvents(currentSetting)
    if WorldMapFrame:IsShown() then
        DisplayPetIcons()
    end
end

local initializeModule = function()
    InitializeWorldMapPins()
end




-- Register for ADDON_LOADED
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(self, event, loadedAddonName)
    if loadedAddonName == addonName then
        initializeModule()
    end
end)
