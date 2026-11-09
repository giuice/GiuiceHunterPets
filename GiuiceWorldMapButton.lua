local addonName, GHP = ...
local HBD = LibStub("HereBeDragons-2.0");
local petPins = LibStub("HereBeDragons-Pins-2.0");
if (select(3, UnitClass("player")) ~= 3) then return end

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



local function CreateFamilyInfoWindow()
    if not GHP.familyInfoFrame then
        local frame = CreateFrame("Frame", "GHPFamilyInfoFrame", UIParent, "TooltipBorderBackdropTemplate")
        frame:SetFrameStrata("FULLSCREEN_DIALOG")
        frame:SetSize(400, 300)
        -- Create left panel for information
        frame.leftPanel = CreateFrame("Frame", nil, frame)
        frame.leftPanel:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -15)
        frame.leftPanel:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 15, 15)
        frame.leftPanel:SetWidth(frame:GetWidth() * 0.4 - 20) -- 50% width minus padding

        -- Create close button
        frame.closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
        frame.closeButton:SetPoint("TOPRIGHT", 0, 0)
        frame.closeButton:SetScript("OnClick", function()
            frame:Hide()
        end)

        -- Title
        frame.title = frame.leftPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge2")
        frame.title:SetPoint("TOPLEFT", 0, 0)

        -- Pet Type
        frame.petType = frame.leftPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        frame.petType:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -10)

        -- Diet
        frame.diet = frame.leftPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        frame.diet:SetPoint("TOPLEFT", frame.petType, "BOTTOMLEFT", 0, -5)

        -- Exotic Status
        frame.exotic = frame.leftPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        frame.exotic:SetPoint("TOPLEFT", frame.diet, "BOTTOMLEFT", 0, -5)

        -- Class Status
        frame.class = frame.leftPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        frame.class:SetPoint("TOPLEFT", frame.exotic, "BOTTOMLEFT", 0, -5)

        -- Abilities Header
        frame.abilitiesHeader = frame.leftPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge2")
        frame.abilitiesHeader:SetText("Abilities")
        frame.abilitiesHeader:SetPoint("TOPLEFT", frame.class, "BOTTOMLEFT", 0, -15)

        -- Abilities Container
        frame.abilities = CreateFrame("Frame", nil, frame.leftPanel)
        frame.abilities:SetPoint("TOPLEFT", frame.abilitiesHeader, "BOTTOMLEFT", 0, -5)
        frame.abilities:SetPoint("BOTTOMRIGHT", frame.leftPanel, "BOTTOMRIGHT", 0, 0)

        -- Create right panel with border for model viewer
        frame.rightPanel = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
        frame.rightPanel:SetPoint("TOPLEFT", frame.leftPanel, "TOPRIGHT", 10, -30)
        frame.rightPanel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -15, 15)

        

        -- Create model viewer inside right panel
        frame.modelViewer = CreateFrame("ModelScene", nil, frame.rightPanel, "PanningModelSceneMixinTemplate")
        frame.modelViewer:SetPoint("TOPLEFT", frame.rightPanel, "TOPLEFT", 4, -4)
        frame.modelViewer:SetPoint("BOTTOMRIGHT", frame.rightPanel, "BOTTOMRIGHT", -4, 4)

        -- Style the main frame
        frame:SetBackdropBorderColor(0.6, 0.6, 0.6)
        frame:SetBackdropColor(0, 0, 0, 0.8)

        -- Modal handling
        frame:SetScript("OnShow", function(self)
            GameTooltip:Hide()
        end)

        frame:SetScript("OnHide", function(self)
        end)

        GHP.familyInfoFrame = frame
    end

    return GHP.familyInfoFrame
end



local function SetModelViewer(frame, displayId)
    -- Clear previous scene and actors
    frame.modelViewer:ClearScene()

    -- Use proper transition with camera settings
    local forceSceneChange = true
    frame.modelViewer:TransitionToModelSceneID(718,
        CAMERA_TRANSITION_TYPE_IMMEDIATE,
        CAMERA_MODIFICATION_TYPE_DISCARD,
        forceSceneChange
    )

    -- Create and setup the actor using Blizzard's pattern
    local actor = frame.modelViewer:GetActorByTag("pet")
    if not actor then
        actor = frame.modelViewer:CreateActorFromScene(displayId) -- Better actor creation
        if not actor then
            actor = frame.modelViewer:AcquireActor()              -- Fallback
        end
    end



    if actor then
        actor:SetModelByCreatureDisplayID(displayId)
        actor:SetSpellVisualKit(0)
        actor:SetScale(0.8)
        actor:Show()

        -- Add drop shadow for better visuals
        frame.modelViewer:AddOrUpdateDropShadow(actor, 1.0)

    end

    -- Create control frame if not exists
    if not frame.modelViewer.ControlFrame then
        local controlFrame = CreateFrame("Frame", nil, frame.modelViewer, "ModelSceneControlFrameTemplate")
        controlFrame:SetPoint("BOTTOM", frame.modelViewer, "BOTTOM", 0, 30)
        controlFrame:SetModelScene(frame.modelViewer)
        frame.modelViewer.ControlFrame = controlFrame

        -- Show/Hide control frame on mouse over
        frame.modelViewer:SetScript("OnEnter", ModelSceneMixin.OnEnter)
        frame.modelViewer:SetScript("OnLeave", ModelSceneMixin.OnLeave)
    end

    -- Better zoom handling using proper camera controls
    frame.modelViewer:SetScript("OnMouseWheel", function(self, delta)
        local zoomChange = delta * 0.5
        local actorScale = actor:GetScale()
        actorScale = math.max(0.1, math.min(3.0, actorScale + zoomChange))
        actor:SetScale(actorScale)
    end)
end



local function ShowFamilyInfoWindow(familyData, petData, anchor)
    if not familyData then return end

    local frame = CreateFamilyInfoWindow()

    -- Update content
    frame.title:SetText((petData.name .. " (" .. petData.family[2] .. ") ") or "Unknown Family")
    frame.petType:SetText("Type: " .. (familyData.pet_type or "Unknown"))
    frame.diet:SetText("Diet: " .. (familyData.diet or "Unknown"))
    frame.exotic:SetText(familyData.exotic == 1 and "|cFFFFFF00Exotic|r" or "No Exotic")
    frame.class:SetText("Class: " .. (petData.class or "Unknown"))

    SetModelViewer(frame, petData.displayId)

    -- Clear and recreate ability buttons
    if frame.abilityButtons then
        for _, button in ipairs(frame.abilityButtons) do
            button:Hide()
        end
    end

    frame.abilityButtons = frame.abilityButtons or {}

    if familyData.abilities then
        local previousButton
        for i, ability in ipairs(familyData.abilities) do
            local button = frame.abilityButtons[i] or CreateFrame("Button", nil, frame.abilities)
            frame.abilityButtons[i] = button

            -- Style ability button
            button:SetSize(240, 24)
            if not button.texture then
                button.texture = button:CreateTexture(nil, "ARTWORK")
                button.texture:SetSize(24, 24)
                button.texture:SetPoint("LEFT")

                button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                button.text:SetPoint("LEFT", button.texture, "RIGHT", 5, 0)
            end

            -- Set ability info

            button.text:SetText(ability.name:gsub("^%l", string.upper))
            local spellInfo = C_Spell.GetSpellInfo(ability.spell_id)
            if spellInfo.iconID then
                button.texture:SetTexture(spellInfo.iconID)
            else
                button.texture:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") -- Default icon if not found
            end

            -- Position button
            button:ClearAllPoints()
            if previousButton then
                button:SetPoint("TOPLEFT", previousButton, "BOTTOMLEFT", 0, -2)
            else
                button:SetPoint("TOPLEFT", 0, 0)
            end

            button:Show()
            previousButton = button
        end
    end

    -- Position frame near anchor
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER")

    -- Show with fade animation
    frame:SetAlpha(0)
    frame:Show()
    frame:SetScript("OnUpdate", function(self)
        local alpha = self:GetAlpha() + 0.1
        if alpha >= 1.0 then
            self:SetAlpha(1.0)
            self:SetScript("OnUpdate", nil)
        else
            self:SetAlpha(alpha)
        end
    end)
end


local WORLD_MAP_PIN_KEY = "GiuiceHunterPetsIcons"
local MINIMAP_PIN_KEY = "GiuiceHunterPetsMinimapIcons"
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

local function GetPetIconTexture(familyName)
    if familyName and PET_ICON_FAMILIES[familyName] then
        return PET_ICON_PATH .. familyName .. ".blp"
    end
    return FALLBACK_PET_ICON
end

-- Function to remove all existing pins
local function RemoveAllPins()
    petPins:RemoveAllWorldMapIcons(WORLD_MAP_PIN_KEY)
    worldMapPinsUsed = 0
end

local petTooltipExtrasShown = false

-- GameTooltip is shared: drop the model and minimum width as soon as it is cleared or hidden,
-- so they never carry over to unit or item tooltips.
local function ResetPetTooltipExtras()
    if not petTooltipExtrasShown then
        return
    end
    petTooltipExtrasShown = false
    GameTooltip:SetMinimumWidth(0)
    if petTooltipModel then
        petTooltipModel:Hide()
    end
end

GameTooltip:HookScript("OnTooltipCleared", ResetPetTooltipExtras)
GameTooltip:HookScript("OnHide", ResetPetTooltipExtras)

local function SetupTooltipModel(displayId)
    -- Most entries in Data.lua have displayId 0 (unknown model).
    if not displayId or displayId == 0 then
        if petTooltipModel then
            petTooltipModel:Hide()
        end
        return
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
end

local function GetTooltipPaddingForDiet(dietText)
    local baseLength = 70  -- Length that works for "Diet: Fish, Bread, Fungus, Fruit"
    local currentLength = #("Diet: " .. dietText)
    local padding = math.max(0, baseLength - currentLength)
    return string.rep(" ", padding)
end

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

local function WorldMapPin_OnEnter(self)
    local petData = self.petData
    if not petData then
        return
    end

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    -- Title with class color
    local classColor = (petData.class == "Elite" or petData.class == "Rare Elite") and "|cFFFFD100" or "|cFFFFFFFF"
    GameTooltip:SetText(classColor .. petData.name .. " (" .. petData.family[2] .. ")|r")

    -- Basic info
    GameTooltip:AddLine(string.format("Level %d-%d", petData.minlevel, petData.maxlevel), 1, 1, 1)
    GameTooltip:AddLine(petData.class, 0.7, 0.7, 0.7)

    -- Family info
    local familyInfo = GHP.FAMILY_DATA and GHP.FAMILY_DATA[petData.family[1]]
    if familyInfo then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Type: " .. (familyInfo.pet_type or "Unknown"), 1, 1, 1)
        local dietText = familyInfo.diet or "Unknown"
        local dietPadding = GetTooltipPaddingForDiet(dietText)
        GameTooltip:AddLine("Diet: " .. dietText .. dietPadding, 1, 1, 1)
        if familyInfo.exotic == 1 then
            GameTooltip:AddLine("Exotic Pet", 1, 0.8, 0)
        end

        -- Abilities
        if familyInfo.abilities then
            GameTooltip:AddLine("Abilities:")
            for _, ability in ipairs(familyInfo.abilities) do
                local spellInfo = C_Spell.GetSpellInfo(ability.spell_id)
                if spellInfo then
                    GameTooltip:AddLine(ability.name:gsub("^%l", string.upper), 1, 1, 1)
                    GameTooltip:AddTexture(spellInfo.iconID)
                end
            end
        end
    end

    -- Set after SetOwner/SetText, which clear the tooltip and reset these extras.
    petTooltipExtrasShown = true
    GameTooltip:SetMinimumWidth(350)
    SetupTooltipModel(petData.displayId)
    GameTooltip:Show()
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
        pin:SetScript("OnLeave", PetPin_OnLeave)
        pin:Hide() -- HereBeDragons shows it when it is placed on the map
        worldMapPinPool[worldMapPinsUsed] = pin
    end
    return pin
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
                    pin.petName = petData.name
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

    for _, petData in ipairs(filteredPets) do
        if petData.zoneID == playerMapID then
            local texturePath = GetPetIconTexture(petData.family[2])
            for _, coords in ipairs(petData.coords) do
                local x, y = unpack(coords)
                local pin = AcquireWorldMapPin()
                pin.petData = petData
                pin.texture:SetTexture(texturePath)

                -- Zone and parent zone maps only: on continent/world maps a zone's thousands of pins
                -- would only form one unreadable blob while costing a pin each.
                petPins:AddWorldMapIconMap(WORLD_MAP_PIN_KEY, pin, playerMapID, tonumber(x) / 100, tonumber(y) /
                    100, HBD_PINS_WORLDMAP_SHOW_PARENT)
            end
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
