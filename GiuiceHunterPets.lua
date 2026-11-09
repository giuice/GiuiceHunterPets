local addonName, GHP = ...

-- Initialize addon table with necessary functions
GHP.utils = GHP.utils or {}
GHP.frames = GHP.frames or {}

-- Check for Hunter class first
if (select(3, UnitClass("player")) ~= 3) then return end

-- Check for required libraries
assert(LibStub, "GiuiceHunterPets requires LibStub")
local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
assert(LDB, "GiuiceHunterPets requires LibDataBroker-1.1")
local LibDBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)
assert(LibDBIcon, "GiuiceHunterPets requires LibDBIcon-1.0")


local backgroundForPetSpec = {
	[STABLE_PET_SPEC_CUNNING] = "hunter-stable-bg-art_cunning",
	[STABLE_PET_SPEC_FEROCITY] = "hunter-stable-bg-art_ferocity",
	[STABLE_PET_SPEC_TENACITY] = "hunter-stable-bg-art_tenacity",
};

local MAIN_FRAME_WIDTH, MAIN_FRAME_HEIGHT = 1200, 700
local DEFAULT_PET_MODEL_SCENE_ID = 718 -- PetInfo.uiModelSceneID default in StableInfoDocumentation

local function ToggleMainFrame()
    local mainFrame = GHP.frames.mainFrame
    if not mainFrame then return end
    -- OnShow refreshes the list
    mainFrame:SetShown(not mainFrame:IsShown())
end

-- Create the LibDataBroker object
local minimapLDB = LDB:NewDataObject("GiuiceHunterPets", {
    type = "launcher",
    icon = "Interface\\Icons\\Ability_Hunter_Pet_Devilsaur",
    OnClick = function(self, button)
        if button == "LeftButton" then
            ToggleMainFrame()
        elseif button == "RightButton" then
            Settings.OpenToCategory(GHP.category_id)
        end
    end,
    OnTooltipShow = function(tooltip)
        tooltip:AddLine("GiuiceHunterPets", 1, 0.82, 0)
        tooltip:AddLine("Left Click: Toggle pet window", 1, 1, 1)
        tooltip:AddLine("Right Click: Open settings", 1, 1, 1)
    end,
})

-- Function to initialize minimap button
local function InitializeMinimapButton()
    GHP_SavedVars.minimap = GHP_SavedVars.minimap or { hide = false }
    LibDBIcon:Register("GiuiceHunterPets", minimapLDB, GHP_SavedVars.minimap)
end

-- Saved position is { point, relativePoint, x, y } relative to UIParent.
-- Older versions saved { point, relativeTo, relativePoint, x, y }; salvage its numbers if present.
local function RestorePosition(frame)
    local pos = GHP_SavedVars.position
    frame:ClearAllPoints()
    if type(pos) == "table" and type(pos.point) == "string" then
        frame:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, tonumber(pos.x) or 0, tonumber(pos.y) or 0)
    elseif type(pos) == "table" and type(pos[1]) == "string" and tonumber(pos[4]) and tonumber(pos[5]) then
        local relativePoint = type(pos[3]) == "string" and pos[3] or pos[1]
        frame:SetPoint(pos[1], UIParent, relativePoint, pos[4], pos[5])
    else
        frame:SetPoint("CENTER")
    end
end

local function SavePosition(frame)
    local point, _, relativePoint, x, y = frame:GetPoint()
    GHP_SavedVars.position = { point = point, relativePoint = relativePoint, x = x, y = y }
end

local function CreateMainFrame()
    local frame = CreateFrame("Frame", "GiuiceHunterPetsFrame", UIParent,  "PortraitFrameTemplate")
    frame:SetSize(MAIN_FRAME_WIDTH, MAIN_FRAME_HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    tinsert(UISpecialFrames, frame:GetName()) -- close with Escape

    -- Set saved position or default
    RestorePosition(frame)

    -- Add hunter icon
    local hunterIcon = "Interface\\Icons\\ClassIcon_Hunter"
    frame.portraitIcon = hunterIcon
     -- Portrait and title (correct method)
    if frame.SetPortraitToAsset then
        frame:SetPortraitToAsset(hunterIcon)
    elseif frame.PortraitContainer and frame.PortraitContainer.portrait then
        frame.PortraitContainer.portrait:SetTexture(hunterIcon)
    end
    --SetPortraitToTexture(frame.PortraitContainer.portrait, "Interface\\Icons\\ClassIcon_Hunter")
        -- Title text
    frame.TitleContainer.TitleText:SetText("Giuice's hunter pets viewer")

    -- Movement handling
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition(self)
    end)

    local titleBar = CreateFrame("Frame", nil, frame)
    titleBar:SetHeight(24)
    titleBar:SetPoint("TOPLEFT", 0, 0)
    titleBar:SetPoint("TOPRIGHT", 0, 0)

    -- Create detail panel on right side
    local detailPanel = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate")
    detailPanel:SetPoint("TOPLEFT", 450, -32)
    detailPanel:SetPoint("BOTTOMRIGHT", -8, 8)
    detailPanel:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    detailPanel:SetBackdropColor(0.1, 0.1, 0.1, 0.8)

    -- Search container frame for better organization
    local searchContainer = CreateFrame("Frame", nil, frame)
    searchContainer:SetHeight(30) -- Height for search elements
    searchContainer:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT", 0, 0)
    searchContainer:SetPoint("TOPRIGHT", titleBar, "BOTTOMRIGHT", 0, 0)

    -- Search box
    local searchBox = CreateFrame("EditBox", nil, searchContainer, "SearchBoxTemplate")
    searchBox:SetSize(200, 20)
    searchBox:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT", 65, -5)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(50)
    -- HookScript keeps SearchBoxTemplate's own placeholder/clear-button handler
    searchBox:HookScript("OnTextChanged", function(self)
        GHP.utils.UpdatePetList(frame, self:GetText())
    end)

    -- Search options dropdown
    local Dropdown = CreateFrame("DropdownButton", "GiuiceHunterPetsSearchOptions", searchContainer, "WowStyle1DropdownTemplate")
    Dropdown:SetDefaultText("Name")
    Dropdown:SetPoint("LEFT", searchBox, "RIGHT", 0, -2)

    local searchType = "name" -- Default search type

    Dropdown:SetupMenu(function(dropdown, rootDescription)
        rootDescription:CreateTitle("Search Options")
        rootDescription:CreateButton("Name", function()
            searchType = "name"
            Dropdown:SetDefaultText("Name")
            GHP.utils.UpdatePetList(frame, searchBox:GetText())
        end)
        rootDescription:CreateButton("Family", function()
            searchType = "family"
            Dropdown:SetDefaultText("Family")
            GHP.utils.UpdatePetList(frame, searchBox:GetText())
        end)
        rootDescription:CreateButton("Level", function()
            searchType = "level"
            Dropdown:SetDefaultText("Level")
            GHP.utils.UpdatePetList(frame, searchBox:GetText())
        end)
    end)

    -- Scroll frame
    local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", searchContainer, "BOTTOMLEFT", 8, -8)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 450 - 28, 8)

    -- Scroll child adjustment
    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollFrame:SetScrollChild(scrollChild)
    scrollChild:SetSize(450 - 36, 1)

    frame.searchBox = searchBox
    frame.searchType = function() return searchType end

    frame.scrollChild = scrollChild
    frame.rows = {}

    local emptyState = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    emptyState:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 16, -16)
    emptyState:SetWidth(450 - 36 - 32)
    emptyState:SetJustifyH("LEFT")
    emptyState:SetJustifyV("TOP")
    emptyState:SetWordWrap(true)
    emptyState:SetText("")
    emptyState:Hide()

    frame.emptyState = emptyState
    frame.detailPanel = detailPanel

    -- Fit the window on small screens / high UI scale, and refresh whenever it opens
    frame:SetScript("OnShow", function(self)
        local fitScale = math.min(1, (UIParent:GetWidth() - 20) / MAIN_FRAME_WIDTH, (UIParent:GetHeight() - 20) / MAIN_FRAME_HEIGHT)
        self:SetScale(math.max(fitScale, 0.5))
        GHP.utils.UpdatePetList(self, self.searchBox:GetText())
    end)
    frame:Hide()

    -- Build the detail panel once, while hidden, so its children get OnShow when the window opens
    GHP.utils.ShowPetDetails(detailPanel, nil)

    GHP.frames.mainFrame = frame
    return frame
end


function GHP.utils.CreatePetEntry(scrollChild, petInfo)
    local petContainer = CreateFrame("Button", nil, scrollChild, "GiuiceHunterPetListItemTemplate")
    petContainer:SetPetInfo(petInfo)
    return petContainer
end

local function GetPetKey(petInfo)
    return petInfo and (petInfo.petNumber or petInfo.slotID)
end

local function FindPetByKey(pets, key)
    if key == nil then return nil end
    for _, petInfo in ipairs(pets or {}) do
        if GetPetKey(petInfo) == key then
            return petInfo
        end
    end
end

local function UpdateRowSelection(frame)
    for _, row in ipairs(frame.rows or {}) do
        row:SetSelected(row:IsShown() and frame.selectedPetKey ~= nil and GetPetKey(row.petInfo) == frame.selectedPetKey)
    end
end

-- Function to update pet list
function GHP.utils.UpdatePetList(frame, searchText)
    local scrollChild = frame.scrollChild
    frame.rows = frame.rows or {}

    local stabledPets = C_StableInfo.GetStabledPetList()
    local activePets = C_StableInfo.GetActivePetList() or {}
    local isAtStableMaster = C_StableInfo.IsAtStableMaster and C_StableInfo.IsAtStableMaster()
    local state = GHP.utils.GetStablePetListState(stabledPets, isAtStableMaster)
    local filteredPets = GHP.utils.FilterStablePets(state.pets, searchText, frame.searchType())
    local listTopOffset = 0

    if frame.emptyState then
        local message
        if #filteredPets == 0 then
            if state.message then
                message = state.message
                if #activePets > 0 then
                    message = message .. "\n\nYour active pets are shown at the bottom of the right-hand panel. Click one to see its details."
                end
            elseif searchText and searchText ~= "" then
                message = "No pets match your search."
            end
        end
        frame.emptyState:SetText(message or "")
        frame.emptyState:SetShown(message ~= nil)
    end

    local totalHeight = 0

    for i, petInfo in ipairs(filteredPets) do
        local petContainer = frame.rows[i]
        if petContainer then
            petContainer:SetPetInfo(petInfo)
        else
            petContainer = GHP.utils.CreatePetEntry(scrollChild, petInfo)
            petContainer:SetSize(scrollChild:GetWidth() - 8, 70)
            if i > 1 then
                petContainer:SetPoint("TOPLEFT", frame.rows[i - 1], "BOTTOMLEFT", 0, -2)
            else
                petContainer:SetPoint("TOPLEFT", 0, listTopOffset)
            end
            frame.rows[i] = petContainer
        end
        petContainer:Show()
        totalHeight = totalHeight + 72
    end

    for i = #filteredPets + 1, #frame.rows do
        frame.rows[i]:Hide()
        frame.rows[i].petInfo = nil
    end

    -- Keep the current selection (even if hidden by the search); otherwise pick a sensible default
    local selectedPet = FindPetByKey(state.pets, frame.selectedPetKey)
        or FindPetByKey(activePets, frame.selectedPetKey)
        or filteredPets[1] or state.pets[1] or activePets[1]
    GHP.utils.ShowPetDetails(frame.detailPanel, selectedPet)

    scrollChild:SetHeight(math.max(totalHeight + math.abs(listTopOffset), scrollChild:GetParent():GetHeight()))
end

-- Detail panel widgets are created once and updated in place
local function GetDetailWidgets(detailPanel)
    if detailPanel.widgets then
        return detailPanel.widgets
    end

    local w = {}

    w.emptyText = detailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    w.emptyText:SetPoint("TOPLEFT", 24, -24)
    w.emptyText:SetPoint("RIGHT", -24, 0)
    w.emptyText:SetJustifyH("LEFT")
    w.emptyText:SetText("No pet to show yet. Pets will appear here once the game returns your active or stabled pets.")

    local modelViewer = CreateFrame("ModelScene", nil, detailPanel, "PanningModelSceneMixinTemplate")
    modelViewer:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 20, -20)
    modelViewer:SetPoint("BOTTOMRIGHT", detailPanel, "BOTTOMRIGHT", -20, 20)
    w.modelViewer = modelViewer
    -- Force a model reload the next time the scene is shown
    modelViewer:HookScript("OnHide", function()
        w.modelPetKey = nil
        w.modelDisplayID = nil
    end)

    -- Add abilities list header
    w.header = modelViewer:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge2")
    w.header:SetPoint("TOPLEFT", modelViewer, "TOPLEFT", 20, -20)
    w.header:SetText(STABLE_PET_ABILITIES_LIST_HEADER)

    w.abilities = {}

    -- Basic info below abilities (anchored in ShowPetDetails)
    w.infoContainer = CreateFrame("Frame", nil, modelViewer)
    w.infoContainer:SetSize(250, 200)

    w.infoLines = {}
    local previousLine
    for i, label in ipairs({ "Family", "Specialization", "Diet", "Status" }) do
        local container = CreateFrame("Frame", nil, w.infoContainer)
        container:SetHeight(20)
        if previousLine then
            container:SetPoint("TOPLEFT", previousLine, "BOTTOMLEFT", 0, -5)
        else
            container:SetPoint("TOPLEFT", w.infoContainer, "TOPLEFT")
        end
        container:SetWidth(250)

        local labelText = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        labelText:SetPoint("LEFT")
        labelText:SetText(label .. ":")
        labelText:SetTextColor(0.8, 0.8, 0.8)

        local valueText = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        valueText:SetPoint("LEFT", labelText, "RIGHT", 5, 0)

        w.infoLines[i] = valueText
        previousLine = container
    end

    -- Add background layer
    w.background = modelViewer:CreateTexture(nil, "BACKGROUND")
    w.background:SetPoint("TOPLEFT")
    w.background:SetPoint("BOTTOMRIGHT")
    w.background:SetAlpha(0.8)

    -- Add pet shadow
    local shadow = modelViewer:CreateTexture(nil, "ARTWORK")
    shadow:SetAtlas("perks-char-shadow")
    shadow:SetAlpha(0.6)
    shadow:SetSize(410, 90)
    shadow:SetPoint("CENTER", modelViewer, "CENTER", -8, -145)

    -- Add control frame
    local controlFrame = CreateFrame("Frame", nil, modelViewer, "ModelSceneControlFrameTemplate")
    controlFrame:SetPoint("BOTTOM", modelViewer, "BOTTOM", 0, 90)
    controlFrame:SetModelScene(modelViewer)

    -- Set up mouse wheel zoom
    modelViewer:SetScript("OnMouseWheel", function(self, delta)
        local actor = self:GetActorByTag("pet")
        if not actor then return end
        local zoomChange = delta * 0.5
        local actorScale = actor:GetScale()
        actorScale = math.max(0.1, math.min(3.0, actorScale + zoomChange))
        actor:SetScale(actorScale)
    end)

    -- Active pets bar (refreshes itself while shown; see GiuiceHunterActivePetListMixin)
    w.activePetList = CreateFrame("Frame", nil, detailPanel, "GiuiceHunterActivePetListTemplate")
    w.activePetList:SetPoint("TOPLEFT", modelViewer, "BOTTOMLEFT", 0, 45)
    w.activePetList:SetPoint("TOPRIGHT", modelViewer, "BOTTOMRIGHT", 0, 45)

    detailPanel.widgets = w
    return w
end

local function GetAbilityRow(w, index)
    local ability = w.abilities[index]
    if ability then
        return ability
    end

    ability = CreateFrame("Frame", nil, w.modelViewer)
    ability:SetSize(250, 22)
    if index == 1 then
        ability:SetPoint("TOPLEFT", w.header, "BOTTOMLEFT", 0, -4)
    else
        ability:SetPoint("TOPLEFT", w.abilities[index - 1], "BOTTOMLEFT", 0, -4)
    end

    -- Create icon texture
    ability.icon = ability:CreateTexture(nil, "ARTWORK")
    ability.icon:SetSize(22, 22)
    ability.icon:SetPoint("LEFT", 0, 0)

    -- Create name text
    ability.name = ability:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    ability.name:SetPoint("LEFT", ability.icon, "RIGHT", 8, 0)
    ability.name:SetJustifyH("LEFT")

    -- Setup tooltip
    ability:EnableMouse(true)
    ability:SetScript("OnEnter", function(self)
        if not self.abilityID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(self.abilityID)
        GameTooltip:Show()
    end)
    ability:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    w.abilities[index] = ability
    return ability
end

function GHP.utils.ShowPetDetails(detailPanel, petInfo)
    local w = GetDetailWidgets(detailPanel)
    local frame = detailPanel:GetParent()

    frame.selectedPetKey = GetPetKey(petInfo)
    UpdateRowSelection(frame)

    w.emptyText:SetShown(petInfo == nil)
    w.modelViewer:SetShown(petInfo ~= nil)
    if not petInfo then
        return
    end

    local abilities = GHP.utils.GetPetDisplayAbilities(petInfo)

    -- Abilities list
    for i, abilityID in ipairs(abilities) do
        local ability = GetAbilityRow(w, i)
        local spellInfo = C_Spell.GetSpellInfo(abilityID)
        ability.abilityID = abilityID
        ability.icon:SetTexture(spellInfo and spellInfo.iconID or "Interface\\Icons\\INV_Misc_QuestionMark")
        ability.name:SetText(spellInfo and spellInfo.name or tostring(abilityID))
        ability:Show()
    end
    for i = #abilities + 1, #w.abilities do
        w.abilities[i].abilityID = nil
        w.abilities[i]:Hide()
    end

    -- Info block sits below the last visible ability
    w.infoContainer:ClearAllPoints()
    w.infoContainer:SetPoint("TOPLEFT", abilities[1] and w.abilities[#abilities] or w.header, "BOTTOMLEFT", 0, -16)

    local foodTypes
    local ok, result = pcall(C_StableInfo.GetStablePetFoodTypes, petInfo.slotID)
    if ok then
        foodTypes = result
    end
    w.infoLines[1]:SetText(petInfo.familyName)
    w.infoLines[2]:SetText(petInfo.specialization)
    w.infoLines[3]:SetText(foodTypes and table.concat(foodTypes, ", ") or "Unknown")
    w.infoLines[4]:SetText(petInfo.isExotic and "Exotic" or "Normal")

    w.background:SetAtlas(backgroundForPetSpec[petInfo.specialization] or "hunter-stable-bg-art_cunning")

    -- Only reload the model when a different pet/model is shown (search keystrokes keep the camera as is)
    if w.modelPetKey == frame.selectedPetKey and w.modelDisplayID == petInfo.displayID then
        return
    end
    w.modelPetKey = frame.selectedPetKey
    w.modelDisplayID = petInfo.displayID

    -- Setup model scene with proper camera
    local modelViewer = w.modelViewer
    local forceSceneChange = true
    modelViewer:TransitionToModelSceneID(petInfo.uiModelSceneID or DEFAULT_PET_MODEL_SCENE_ID, CAMERA_TRANSITION_TYPE_IMMEDIATE, CAMERA_MODIFICATION_TYPE_DISCARD, forceSceneChange)

    -- The "pet" actor comes from the model scene definition
    local actor = modelViewer:GetActorByTag("pet")
    if actor then
        actor:SetModelByCreatureDisplayID(petInfo.displayID)
        actor:SetSpellVisualKit(0)
        actor:Show()
    end
end



-- Create and initialize the addon
local function InitializeAddon()
    local mainFrame = CreateMainFrame()
    InitializeMinimapButton()

    -- Event handling
    local eventFrame = CreateFrame("Frame")
    eventFrame:RegisterEvent("PET_STABLE_SHOW")
    eventFrame:RegisterEvent("PET_STABLE_UPDATE")

    eventFrame:SetScript("OnEvent", function(self, event)
        if mainFrame:IsShown() then
            GHP.utils.UpdatePetList(mainFrame, mainFrame.searchBox:GetText())
        end
    end)

    -- Slash command
    SLASH_HUNTERPETLIST1 = "/hunterpets"
    SlashCmdList["HUNTERPETLIST"] = ToggleMainFrame
end

-- Register for ADDON_LOADED
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(self, event, loadedAddonName)
    if loadedAddonName == addonName then
        InitializeAddon()
        print("GiuiceHunterPets loaded successfully!")
    end
end)
