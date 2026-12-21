local addonName, GHP = ...

if (select(3, UnitClass("player")) ~= 3) then return end

-- Pet finder view of the main window: the stable/finder view tabs, the finder list (left column)
-- and the finder detail (right column). The list reads only GHP.pet_by_zones through the pure
-- helpers in PetFinder.lua, never the stable. Every frame here is created once and reused; the
-- result rows are pooled by a ScrollBox, so only the visible rows exist as frames.
local L = LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")

local ROW_HEIGHT = 60
local SEARCH_DELAY = 0.2 -- seconds of typing pause before the list is filtered again
local PET_MODEL_SCENE_ID = 718 -- same scene as the stable detail and the pin tooltip
-- The stable detail's backdrop for a pet without specialization; wild beasts have none.
local MODEL_BACKGROUND_ATLAS = "hunter-stable-bg-art_cunning"
local CREATURE_MODEL_RETRY_DELAY = 1
local FALLBACK_PET_ICON = "Interface\\Icons\\Ability_Hunter_BeastTaming"
local LEFT_COLUMN_WIDTH = 450

local CLASS_LABEL_KEYS = {
    all = "FINDER_CLASS_ALL",
    rare = "FINDER_CLASS_RARE",
    elite = "FINDER_CLASS_ELITE",
    rareelite = "FINDER_CLASS_RARE_AND_ELITE",
}

-- Data names are shown in the selected database name language (English by default).
local function GetRawFamilyName(record)
    local family = type(record.family) == "table" and record.family or {}
    return type(family[2]) == "string" and family[2] or UNKNOWN
end

local function GetFamilyName(record)
    local family = type(record.family) == "table" and record.family or {}
    local fallback = GetRawFamilyName(record)
    if GHP.GetLocalizedFamilyName then
        return GHP.GetLocalizedFamilyName(family[1], fallback)
    end
    return fallback
end

local function GetPetName(record)
    if GHP.GetLocalizedCreatureName then
        return GHP.GetLocalizedCreatureName(record.NpcId, record.name)
    end
    return record.name
end

local function GetZoneText(record)
    local zoneName = record.zone_name
    if GHP.GetLocalizedZoneName then
        zoneName = GHP.GetLocalizedZoneName(record)
    end
    if type(zoneName) == "string" and zoneName ~= "" then
        return zoneName
    end
    return L["UNKNOWN_LOCATION"]
end

local function GetLevelText(record)
    local minLevel, maxLevel = tonumber(record.minlevel), tonumber(record.maxlevel)
    if not minLevel then
        return ""
    end
    if not maxLevel or maxLevel == minLevel then
        return UNIT_LEVEL_TEMPLATE:format(minLevel)
    end
    return L["PIN_LEVEL_RANGE"]:format(minLevel, maxLevel)
end

local function GetIconTexture(record)
    return GHP.GetPetIconTexture and GHP.GetPetIconTexture(GetRawFamilyName(record)) or FALLBACK_PET_ICON
end

---------------------------------------------------------------------------------------------------
-- Finder detail (right column)
---------------------------------------------------------------------------------------------------

-- Every pet is drawn by the detail's ModelScene with the "pet" actor of scene 718, as in the stable
-- detail: the scene sizes the pet to fit, its camera rotates it on left-drag and zooms on the wheel.
local function ShowPetActor(detail, displayID)
    local actor = detail.content:GetActorByTag("pet")
    if actor then
        actor:SetModelByCreatureDisplayID(displayID)
        actor:Show()
        detail.modelShadow:Show()
    end
end

-- Records without a display ID go through the invisible PlayerModel, used only to turn the NPC ID
-- into its creature display ID. GetDisplayInfo stays 0 until the client knows the creature, which may
-- be later (OnModelLoaded, the retry) or never; a pending NPC ID that was replaced is never shown.
local function ResolveCreatureDisplay(detail)
    if not detail.pendingCreatureID then
        return
    end
    local displayID = detail.displayResolver:GetDisplayInfo()
    if not displayID or displayID == 0 then
        return
    end
    detail.pendingCreatureID = nil
    detail.displayResolver:ClearModel()
    ShowPetActor(detail, displayID)
end

local function RequestCreatureDisplay(detail)
    local resolver = detail.displayResolver
    -- Reset first, so a creature the client does not know yet cannot return the previous display ID.
    resolver:SetDisplayInfo(0)
    pcall(resolver.SetCreature, resolver, detail.pendingCreatureID)
    ResolveCreatureDisplay(detail)
end

local function ShowFinderModel(detail, record)
    detail.pendingCreatureID = nil
    detail.displayResolver:ClearModel()
    detail.modelShadow:Hide()

    -- ClearScene drops the previous pet's model; the forced transition resets the camera (rotation, zoom).
    local scene = detail.content
    scene:ClearScene()
    scene:TransitionToModelSceneID(PET_MODEL_SCENE_ID, CAMERA_TRANSITION_TYPE_IMMEDIATE, CAMERA_MODIFICATION_TYPE_DISCARD, true)

    local displayId = tonumber(record.displayId)
    if displayId and displayId > 0 then
        ShowPetActor(detail, displayId)
        return
    end

    local npcId = tonumber(record.NpcId)
    if not npcId or npcId <= 0 then
        return
    end
    detail.pendingCreatureID = npcId
    RequestCreatureDisplay(detail)
    if detail.pendingCreatureID then
        C_Timer.After(CREATURE_MODEL_RETRY_DELAY, function()
            if detail.pendingCreatureID == npcId and detail:IsVisible() then
                RequestCreatureDisplay(detail)
            end
        end)
    end
end

local function AbilityRow_OnEnter(self)
    if not self.spellID then
        return
    end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(self.spellID)
    GameTooltip:Show()
end

local function AbilityRow_OnLeave()
    GameTooltip:Hide()
end

local function GetAbilityRow(detail, index)
    local row = detail.abilityRows[index]
    if row then
        return row
    end
    row = CreateFrame("Frame", nil, detail.content)
    row:SetSize(320, 22)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(20, 20)
    row.icon:SetPoint("LEFT")
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.name:SetJustifyH("LEFT")
    row:EnableMouse(true)
    row:SetScript("OnEnter", AbilityRow_OnEnter)
    row:SetScript("OnLeave", AbilityRow_OnLeave)
    detail.abilityRows[index] = row
    return row
end

local function CreateFinderDetail(frame)
    local detail = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate")
    detail:SetAllPoints(frame.detailPanel)
    detail:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    detail:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
    detail:Hide()

    detail.hint = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    detail.hint:SetPoint("TOPLEFT", 24, -24)
    detail.hint:SetPoint("RIGHT", -24, 0)
    detail.hint:SetJustifyH("LEFT")
    detail.hint:SetText(L["FINDER_SELECT_HINT"])

    -- The content is a ModelScene filling the panel, laid out like the stable detail (GetDetailWidgets in
    -- GiuiceHunterPets.lua): the pet is drawn behind the text, and the ability rows and the button are
    -- child frames, so they stay above the scene and keep their mouse input. The scene takes the mouse
    -- elsewhere, so a left-drag rotates the pet instead of moving the window.
    local content = CreateFrame("ModelScene", nil, detail, "PanningModelSceneMixinTemplate")
    content:SetPoint("TOPLEFT", 20, -20)
    content:SetPoint("BOTTOMRIGHT", -20, 20)
    content:Hide()
    -- A drag cut short by hiding never gets its mouse-up: release it so the camera stops following the cursor.
    content:HookScript("OnHide", function(self) self:OnMouseUp("LeftButton") end)
    detail.content = content

    -- Backdrop and floor shadow of the stable detail.
    local background = content:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetAtlas(MODEL_BACKGROUND_ATLAS)
    background:SetAlpha(0.8)
    detail.modelShadow = content:CreateTexture(nil, "ARTWORK")
    detail.modelShadow:SetAtlas("perks-char-shadow")
    detail.modelShadow:SetAlpha(0.6)
    detail.modelShadow:SetSize(410, 90)
    detail.modelShadow:SetPoint("CENTER", -8, -145)

    -- Never shown: alpha 0 and no mouse input (see RequestCreatureDisplay).
    detail.displayResolver = CreateFrame("PlayerModel", nil, detail)
    detail.displayResolver:SetAllPoints()
    detail.displayResolver:SetAlpha(0)
    detail.displayResolver:SetScript("OnModelLoaded", function() ResolveCreatureDisplay(detail) end)

    detail.title = content:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge2")
    detail.title:SetPoint("TOPLEFT", 20, -20)
    detail.title:SetWidth(330)
    detail.title:SetJustifyH("LEFT")

    -- Info lines, laid out top to bottom under the title; empty lines are skipped.
    detail.lines = {}
    for i = 1, 6 do
        local line = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        line:SetWidth(330)
        line:SetJustifyH("LEFT")
        detail.lines[i] = line
    end

    detail.abilitiesHeader = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    detail.abilitiesHeader:SetText(L["PIN_ABILITIES"])
    detail.abilityRows = {}

    -- GHP.ShowPetOnMap(record) (GiuiceWorldMapButton.lua) opens the world map on the pet's zone with its pins.
    detail.showOnMapButton = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    detail.showOnMapButton:SetSize(180, 24)
    detail.showOnMapButton:SetPoint("BOTTOMLEFT", 20, 20)
    detail.showOnMapButton:SetText(L["FINDER_SHOW_ON_MAP"])
    detail.showOnMapButton:SetScript("OnClick", function()
        if detail.record and GHP.ShowPetOnMap then
            GHP.ShowPetOnMap(detail.record)
        end
    end)

    -- Shown instead of the button: the unknown-location text, or the no-map note for instance-only pets.
    detail.unknownLocation = content:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    detail.unknownLocation:SetPoint("BOTTOMLEFT", 20, 26)
    detail.unknownLocation:SetText(L["UNKNOWN_LOCATION"])

    -- Models may be dropped while hidden: reload the selected pet's model whenever the panel shows.
    detail:SetScript("OnShow", function(self)
        if self.record then
            ShowFinderModel(self, self.record)
        end
    end)
    detail:SetScript("OnHide", function(self)
        self.pendingCreatureID = nil
    end)

    return detail
end

local function ShowFinderDetail(detail, record)
    detail.record = record
    detail.hint:SetShown(record == nil)
    detail.content:SetShown(record ~= nil)
    if not record then
        detail.pendingCreatureID = nil
        return
    end

    detail.title:SetText(GetPetName(record))

    local familyInfo = GHP.FAMILY_DATA and type(record.family) == "table" and GHP.FAMILY_DATA[record.family[1]]
    local texts = {
        L["FAMILY"] .. ": " .. GetFamilyName(record),
        L["UNIT_CLASSIFICATION"]:format(GHP.GetClassificationLabel(record.class)),
        GetLevelText(record),
        L["FINDER_ZONE"]:format(GetZoneText(record)),
        GHP.IsExoticFamily(type(record.family) == "table" and record.family[1] or nil) and STABLE_EXOTIC_TYPE_LABEL or "",
        -- Empty for families that do not eat (Mechanical).
        familyInfo and familyInfo.diet and familyInfo.diet ~= "" and PET_DIET_TEMPLATE:format(GHP.GetDietLabel(familyInfo.diet)) or "",
    }

    local previous = detail.title
    for i, line in ipairs(detail.lines) do
        local text = texts[i]
        line:SetText(text)
        line:SetShown(text ~= "")
        if text ~= "" then
            line:ClearAllPoints()
            line:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, previous == detail.title and -12 or -6)
            previous = line
        end
    end
    -- Exotic line in gold, as in the pin tooltip.
    detail.lines[5]:SetTextColor(1, 0.8, 0)

    -- Abilities: client spell name and icon; the data slug only when the client has no such spell.
    local abilities = familyInfo and familyInfo.abilities or {}
    detail.abilitiesHeader:SetShown(#abilities > 0)
    detail.abilitiesHeader:ClearAllPoints()
    detail.abilitiesHeader:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -16)
    local anchor = detail.abilitiesHeader
    for i, ability in ipairs(abilities) do
        local row = GetAbilityRow(detail, i)
        local name = C_Spell.GetSpellName(ability.spell_id)
        row.spellID = name and ability.spell_id or nil
        row.icon:SetTexture(name and C_Spell.GetSpellTexture(ability.spell_id) or "Interface\\Icons\\INV_Misc_QuestionMark")
        row.name:SetText(name or GHP.PrettifyAbilitySlug(ability.name or ""))
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
        row:Show()
        anchor = row
    end
    for i = #abilities + 1, #detail.abilityRows do
        detail.abilityRows[i].spellID = nil
        detail.abilityRows[i]:Hide()
    end

    local hasMap = GHP.PetHasKnownMap(record)
    detail.showOnMapButton:SetShown(hasMap)
    -- Instance-only pets already show the instance name on the zone line.
    detail.unknownLocation:SetText(GHP.PetIsInInstance(record) and L["FINDER_INSTANCE_NO_MAP"] or L["UNKNOWN_LOCATION"])
    detail.unknownLocation:SetShown(not hasMap)

    if detail:IsVisible() then
        ShowFinderModel(detail, record)
    end
end

---------------------------------------------------------------------------------------------------
-- Finder list (left column) and view switching
---------------------------------------------------------------------------------------------------

-- Builds the tabs, the finder list and the finder detail once, inside the main window.
-- frame.activeView is "stable" (default, the existing stable list) or "finder".
function GHP.CreatePetFinderView(frame)
    local finder = CreateFrame("Frame", nil, frame)
    finder:SetPoint("TOPLEFT", frame.searchContainer, "TOPLEFT", 0, 0)
    finder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", LEFT_COLUMN_WIDTH, 0)
    finder:Hide()
    frame.finder = finder

    local detail = CreateFinderDetail(frame)
    frame.finderDetail = detail

    local classFilter = GHP.NormalizePetFinderClass(GHP_SavedVars.finderClass)
    local selectedRecord

    local searchBox = CreateFrame("EditBox", nil, finder, "SearchBoxTemplate")
    searchBox:SetSize(200, 20)
    searchBox:SetPoint("TOPLEFT", finder, "TOPLEFT", 65, -5)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(50)
    finder.searchBox = searchBox

    local classDropdown = CreateFrame("DropdownButton", "GiuiceHunterPetsFinderClassFilter", finder, "WowStyle1DropdownTemplate")
    classDropdown:SetPoint("LEFT", searchBox, "RIGHT", 0, -2)
    classDropdown:SetDefaultText(L[CLASS_LABEL_KEYS[classFilter]])

    local countText = finder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    countText:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", -5, -12)
    countText:SetJustifyH("LEFT")

    local scrollBox = CreateFrame("Frame", nil, finder, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", finder, "TOPLEFT", 8, -68)
    scrollBox:SetPoint("BOTTOMRIGHT", finder, "BOTTOMRIGHT", -28, 8)

    local scrollBar = CreateFrame("EventFrame", nil, finder, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 8, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 8, 0)

    local emptyText = finder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    emptyText:SetPoint("TOPLEFT", scrollBox, "TOPLEFT", 16, -16)
    emptyText:SetPoint("RIGHT", scrollBox, "RIGHT", -16, 0)
    emptyText:SetJustifyH("LEFT")
    emptyText:SetText(L["FINDER_NO_MATCH"])
    emptyText:Hide()

    local function UpdateRowSelection(row)
        row.Selected:SetShown(row.record ~= nil and row.record == selectedRecord)
    end

    local function SelectRecord(record)
        selectedRecord = record
        scrollBox:ForEachFrame(UpdateRowSelection)
        ShowFinderDetail(detail, record)
    end

    local function Row_OnClick(row)
        SelectRecord(row.record)
    end

    local function InitRow(row, record)
        if not row.ghpInitialized then
            row.ghpInitialized = true
            row:SetScript("OnClick", Row_OnClick)
        end
        row.record = record
        row.Icon:SetTexture(GetIconTexture(record))
        row.Name:SetText(GetPetName(record))
        row.Level:SetText(GetLevelText(record))
        row.Info:SetText(GetFamilyName(record) .. " - " .. GHP.GetClassificationLabel(record.class))
        row.Zone:SetText(GetZoneText(record))
        UpdateRowSelection(row)
    end

    -- Blizzard ScrollBox list: fixed row extent, rows pooled and re-initialised as they scroll in.
    local view = CreateScrollBoxListLinearView()
    view:SetElementExtent(ROW_HEIGHT)
    view:SetElementInitializer("GiuiceHunterPetFinderRowTemplate", InitRow)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

    -- Re-runs the query; the index over GHP.pet_by_zones is built on the first call.
    local function Refresh()
        local index = GHP.GetPetFinderIndex(L["UNKNOWN_LOCATION"])
        local results = GHP.QueryPetFinder(index, searchBox:GetText(), classFilter)
        scrollBox:SetDataProvider(CreateDataProvider(results))
        countText:SetText(L["FINDER_RESULT_COUNT"]:format(#results))
        emptyText:SetShown(#results == 0)
        finder.needsRefresh = nil
    end

    finder.Refresh = Refresh
    finder.RefreshForLanguage = function()
        Refresh()
        if selectedRecord then
            ShowFinderDetail(detail, selectedRecord)
        end
    end

    -- Typing is debounced: the list refreshes once the text has not changed for SEARCH_DELAY.
    local pendingDelay = 0
    local function DebounceOnUpdate(self, elapsed)
        pendingDelay = pendingDelay - elapsed
        if pendingDelay <= 0 then
            self:SetScript("OnUpdate", nil)
            Refresh()
        end
    end

    -- HookScript keeps SearchBoxTemplate's own placeholder/clear-button handler
    searchBox:HookScript("OnTextChanged", function()
        pendingDelay = SEARCH_DELAY
        finder:SetScript("OnUpdate", DebounceOnUpdate)
    end)

    local function SetClassFilter(value)
        classFilter = GHP.NormalizePetFinderClass(value)
        GHP_SavedVars.finderClass = classFilter
        classDropdown:SetDefaultText(L[CLASS_LABEL_KEYS[classFilter]])
        Refresh()
    end

    classDropdown:SetupMenu(function(dropdown, rootDescription)
        rootDescription:CreateTitle(L["FINDER_CLASSIFICATION"])
        for _, value in ipairs(GHP.PET_FINDER_CLASSES) do
            rootDescription:CreateButton(L[CLASS_LABEL_KEYS[value]], function() SetClassFilter(value) end)
        end
    end)

    -- The list is filled the first time the finder is shown (not at load: Data.lua loads late).
    finder.needsRefresh = true
    finder:SetScript("OnShow", function()
        if finder.needsRefresh then
            Refresh()
        end
    end)

    -- Tabs
    local tabBar = frame.tabBar
    tabBar.minTabWidth = 100
    tabBar.maxTabWidth = 190

    local stableTab = CreateFrame("Button", nil, tabBar, "PanelTopTabButtonTemplate")
    stableTab:SetText(L["TAB_MY_PETS"])
    stableTab:SetPoint("BOTTOMLEFT", tabBar, "BOTTOMLEFT", 0, 0)

    local finderTab = CreateFrame("Button", nil, tabBar, "PanelTopTabButtonTemplate")
    finderTab:SetText(L["TAB_PET_FINDER"])
    finderTab:SetPoint("LEFT", stableTab, "RIGHT", 4, 0)

    local function SetView(viewName)
        local isFinder = viewName == "finder"
        frame.activeView = isFinder and "finder" or "stable"

        frame.searchBox:ClearFocus()
        searchBox:ClearFocus()
        frame.searchContainer:SetShown(not isFinder)
        frame.scrollFrame:SetShown(not isFinder)
        frame.detailPanel:SetShown(not isFinder) -- also hides the active pet bar in finder mode
        finder:SetShown(isFinder)
        detail:SetShown(isFinder)

        if isFinder then
            PanelTemplates_SelectTab(finderTab)
            PanelTemplates_DeselectTab(stableTab)
        else
            PanelTemplates_SelectTab(stableTab)
            PanelTemplates_DeselectTab(finderTab)
            -- PET_STABLE_UPDATE may have refreshed the stable detail while it was hidden:
            -- force its model to reload now that it is visible again.
            local widgets = frame.detailPanel.widgets
            if widgets then
                widgets.modelPetKey = nil
            end
            GHP.utils.UpdatePetList(frame, frame.searchBox:GetText())
        end
    end

    stableTab:SetScript("OnClick", function()
        PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
        SetView("stable")
    end)
    finderTab:SetScript("OnClick", function()
        PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
        SetView("finder")
    end)

    frame.activeView = "stable"
    PanelTemplates_SelectTab(stableTab)
    PanelTemplates_DeselectTab(finderTab)

    frame.SetPetView = function(_, viewName) SetView(viewName) end
    frame.SelectFinderRecord = function(_, record) SelectRecord(record) end
end
