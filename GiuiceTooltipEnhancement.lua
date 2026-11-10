-- Create addon namespace
local addonName, GHP = ...

-- Check for Hunter class first
if (select(3, UnitClass("player")) ~= 3) then return end

local L = LibStub("AceLocale-3.0"):GetLocale("GiuiceHunterPets")

-- Beast creature type ID from UnitCreatureType's second return (locale independent)
local CREATURE_TYPE_BEAST = 1

-- Midnight (12.0+) secret values: tainted code must not compare, index or
-- parse them, so any secret value means "skip quietly".
local function IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

local function IsPlayerBeastMastery()
    -- Get current specialization
    local currentSpec = C_SpecializationInfo.GetSpecialization()
    if not currentSpec then return false end

    -- Beast Mastery is spec 1 for hunters
    return currentSpec == 1
end

-- Create frame for events
local f = CreateFrame("Frame")


local function IsInTameableList(creatureID)
    if not creatureID then
        return false
    end

    GHP.tameableCreatureIndex = GHP.tameableCreatureIndex or GHP.BuildTameableCreatureIndex(GHP.pet_by_zones)
    return GHP.tameableCreatureIndex[creatureID] == true
end

-- Function to enhance tooltip
local function EnhanceTooltip(tooltip, data)
    if tooltip ~= GameTooltip then return end

    -- "Show pet info in unit tooltips" setting, read here so a change applies at once; only false turns it off
    if GHP_SavedVars and GHP_SavedVars.tooltips == false then return end

    -- Get the unit directly from the tooltip (resolved from data.guid by Blizzard)
    local _, unit = tooltip:GetUnit()
    if not unit or IsSecret(unit) then return end

    -- Inside instances creature identity is secret; skip instead of erroring
    if C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret(unit) then return end

    -- Get GUID and extract creature ID
    local guid = UnitGUID(unit)
    if IsSecret(guid) then return end
    local creatureID
    if guid then
        local type, _, _, _, _, id = strsplit("-", guid)
        if type == "Creature" then
            creatureID = tonumber(id)
        end
    end

    -- Check if it's a beast
    local _, creatureTypeID = UnitCreatureType(unit)
    if IsSecret(creatureTypeID) or creatureTypeID ~= CREATURE_TYPE_BEAST then return end

    -- Get family information (the ID, not the localised name, decides exotic status)
    local family, familyID = UnitCreatureFamily(unit)
    if IsSecret(family) or IsSecret(familyID) then return end

    -- Check if the creature is in our tameable list
    local isTameable = IsInTameableList(creatureID)

    -- Get classification as a readable label (GetClassificationLabel returns UNKNOWN for secret or unknown tokens)
    local classificationLabel = GHP.GetClassificationLabel(UnitClassification(unit))


    -- Add our custom lines
    tooltip:AddLine(" ") -- Blank line for spacing
    tooltip:AddLine(L["UNIT_TOOLTIP_HEADER"], 1, 0.82, 0)
    tooltip:AddLine(STABLE_PET_INFO_FAMILY_LABEL:format(family or UNKNOWN), 1, 1, 1)
    tooltip:AddLine(L["UNIT_CLASSIFICATION"]:format(classificationLabel), 1, 1, 1)

    local tameableValue
    if isTameable then
        if GHP.IsExoticFamily(familyID) then
            if not IsPlayerBeastMastery() then
                tameableValue = "|cFFFFFF00" .. L["TAMEABLE_YES_REQUIRES_BM"] .. "|r"
            else
                tameableValue = "|cFF00FF00" .. L["TAMEABLE_YES_EXOTIC"] .. "|r"
            end
        else
            tameableValue = "|cFF00FF00" .. YES .. "|r"
        end
    else
        tameableValue = "|cFFFF0000" .. NO .. "|r"
    end
    tooltip:AddLine(L["UNIT_TAMEABLE"]:format(tameableValue))

    -- Add creature ID if it exists
    if creatureID then
        tooltip:AddLine(L["CREATURE_ID"]:format(creatureID), 0.7, 0.7, 0.7)
    end
end

-- Initialize function
local function Init()
    -- Register our tooltip processor
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, EnhanceTooltip)
end

-- Register events
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        Init()
    end
end)
