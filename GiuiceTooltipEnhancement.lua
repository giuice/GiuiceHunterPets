-- Create addon namespace
local addonName, GHP = ...

-- Check for Hunter class first
if (select(3, UnitClass("player")) ~= 3) then return end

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

local function IsExoticFamily(family)
    return family and GHP.exoticFamilies[family] or false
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

    -- Get family information
    local family = UnitCreatureFamily(unit)
    if IsSecret(family) then return end

    -- Check if the creature is in our tameable list
    local isTameable = IsInTameableList(creatureID)

    -- Get classification
    local classification = UnitClassification(unit)


    -- Add our custom lines
    tooltip:AddLine(" ") -- Blank line for spacing
    tooltip:AddLine("Hunter Pet Information:", 1, 0.82, 0)
    tooltip:AddLine("Family: " .. (family or "Unknown"), 1, 1, 1)
    tooltip:AddLine("Classification: " .. (classification or "normal"), 1, 1, 1)

    local tameableText = "Tamable: "
    if isTameable then
        if IsExoticFamily(family) then
            if not IsPlayerBeastMastery() then
                tameableText = tameableText .. "|cFFFFFF00Yes - Requires Beast Mastery|r"
            else
                tameableText = tameableText .. "|cFF00FF00Yes (Exotic)|r"
            end
        else
            tameableText = tameableText .. "|cFF00FF00Yes|r"
        end
    else
        tameableText = tameableText .. "|cFFFF0000No|r"
    end
    tooltip:AddLine(tameableText)

    -- Add creature ID if it exists
    if creatureID then
        tooltip:AddLine("Creature ID: " .. creatureID, 0.7, 0.7, 0.7)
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
