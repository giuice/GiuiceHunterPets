local addonName, GHP = ...

if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end

-- Initialize addon table with necessary functions
GHP.utils = GHP.utils or {}
GHP.frames = GHP.frames or {}


local CALL_PET_SPELL_IDS = { -- Each "active" pet slot corresponds to a "call pet" spell (with the exception of the secondary pet)
	0883,
	83242,
	83243,
	83244,
	83245,
};

local PET_STABLE_DEFAULT_ACTOR_TAG = "pet";
-- Constants.PetConsts_PostCata.EXTRA_PET_STABLE_SLOT is 5 in 12.x; guarded in case the table is renamed
local PET_CONSTS = Constants and Constants.PetConsts_PostCata;
local EXTRA_PET_STABLE_SLOT_LUA_INDEX = ((PET_CONSTS and PET_CONSTS.EXTRA_PET_STABLE_SLOT) or 5) + 1;

local listBackgroundForPetSpec = {
    [STABLE_PET_SPEC_CUNNING] = "pet-list-bg-cunning-default",
    [STABLE_PET_SPEC_FEROCITY] = "pet-list-bg-ferocity-default",
    [STABLE_PET_SPEC_TENACITY] = "pet-list-bg-tenacity-default",
};

local selectedListBackgroundForPetSpec = {
    [STABLE_PET_SPEC_CUNNING] = "pet-list-bg-cunning-active",
    [STABLE_PET_SPEC_FEROCITY] = "pet-list-bg-ferocity-active",
    [STABLE_PET_SPEC_TENACITY] = "pet-list-bg-tenacity-active",
};

local GetListBackgroundForPetSpecialization = function(specialization)
    return listBackgroundForPetSpec[specialization] or listBackgroundForPetSpec[STABLE_PET_SPEC_FEROCITY];
end

local function GetSelectedListBackgroundForPetSpecialization(specialization)
    return selectedListBackgroundForPetSpec[specialization] or selectedListBackgroundForPetSpec[STABLE_PET_SPEC_FEROCITY];
end

local function IsActivePetSlotUnlocked(activePetSlot)
    if activePetSlot == 6 then
        return true
    end
    local spellBank = Enum.SpellBookSpellBank.Player;
    local includeOverrides = false;
    return C_SpellBook.IsSpellInSpellBook(CALL_PET_SPELL_IDS[activePetSlot], spellBank, includeOverrides);
end

local function GetBeastmasterSecondaryPet()
	return C_StableInfo.GetStablePetInfo(EXTRA_PET_STABLE_SLOT_LUA_INDEX);
end

-- Blizzard's 12.x stable UI uses C_StableInfo.IsBonusPetSlotAvailable() (added in 12.0.0)
-- instead of checking the Animal Companion talent node.
local function HasBonusPetSlot()
    return C_StableInfo.IsBonusPetSlotAvailable ~= nil and C_StableInfo.IsBonusPetSlotAvailable() == true
end

local function SetPortraitTextureFromCreatureDisplayIDFlipped(texture, creatureDisplayID)
	SetPortraitTextureFromCreatureDisplayID(texture, creatureDisplayID);
	texture:SetTexCoord(1, 0, 0, 1);
end

local function ShowPetDetails(petInfo)
    local mainFrame = GHP.frames.mainFrame
    if petInfo and mainFrame then
        GHP.utils.ShowPetDetails(mainFrame.detailPanel, petInfo);
    end
end

GiuiceHunterPetListItemMixin = {};

function GiuiceHunterPetListItemMixin:OnLoad()
    self.Background:SetAtlas(GetListBackgroundForPetSpecialization(STABLE_PET_SPEC_FEROCITY));
end

function GiuiceHunterPetListItemMixin:RefreshFavoriteIcon(petInfo)
    self.Portrait.FavoriteIcon:SetShown(petInfo ~= nil and C_StableInfo.IsPetFavorite(petInfo.slotID));
end

function GiuiceHunterPetListItemMixin:SetPetInfo(petInfo)
    -- Set name and type with clear text
    self.Name:SetText(petInfo.name);
    self.Name:SetFontObject(GameFontHighlightMed2)
    self.Type:SetText(string.format("%s %s",
        petInfo.familyName,
        petInfo.isExotic and string.format("(%s)", STABLE_EXOTIC_TYPE_LABEL) or ""));
    self.Type:SetFontObject(GameFontNormalSmall2)
    self.Level:SetText(petInfo.level and UNIT_LEVEL_TEMPLATE:format(petInfo.level) or "");
    -- isActive is set by GHP.utils.MergeActiveAndStabledPets for pets in a call-pet slot
    self.ActiveLabel:SetShown(petInfo.isActive == true);

    SetPortraitTextureFromCreatureDisplayIDFlipped(self.Portrait.Icon, petInfo.displayID);
    -- Update background based on specialization
    local atlas = GetListBackgroundForPetSpecialization(petInfo.specialization);
    if atlas then
        self.Background:SetAtlas(atlas);
    end
    self.Selected:SetAtlas(GetSelectedListBackgroundForPetSpecialization(petInfo.specialization));

    -- Store pet info for reference
    self.petInfo = petInfo;
    self:RefreshFavoriteIcon(petInfo);
end

function GiuiceHunterPetListItemMixin:SetSelected(isSelected)
    self.Selected:SetShown(isSelected);
    self.Portrait.Border:SetAtlas(isSelected and "pet-list_active-ring" or "pet-list_default-ring");
end

function GiuiceHunterPetListItemMixin:OnEnter()
    if not self.petInfo then
        return
    end

    -- Create highlight effect
    if not self.HighlightTexture then
        self.HighlightTexture = self:CreateTexture(nil, "HIGHLIGHT")
        self.HighlightTexture:SetAllPoints(self.Background)
        self.HighlightTexture:SetColorTexture(1, 1, 1, 0.1)
    end
    self.HighlightTexture:Show()

    -- Show tooltip if needed
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.petInfo.name, 1, 1, 1)
    GameTooltip:AddLine(string.format("%s %s",
        self.petInfo.familyName,
        self.petInfo.isExotic and string.format("(%s)", STABLE_EXOTIC_TYPE_LABEL) or ""),
        1, 0.82, 0)
    GameTooltip:Show()
end

function GiuiceHunterPetListItemMixin:OnLeave()
    if self.HighlightTexture then
        self.HighlightTexture:Hide()
    end
    GameTooltip:Hide()
end

function GiuiceHunterPetListItemMixin:OnClick()
    ShowPetDetails(self.petInfo);
end


GiuiceHunterActivePetButtonMixin = {};

function GiuiceHunterActivePetButtonMixin:OnLoad()
    self:RegisterForClicks("LeftButtonUp");
    self:SetEnabled(false);
end

function GiuiceHunterActivePetButtonMixin:SetDesaturated(desaturate)
	self.Border:SetDesaturated(desaturate);
	self.Icon:SetDesaturated(desaturate);
end

-- A slot is clickable only while it holds a pet; Highlight marks occupied slots.
function GiuiceHunterActivePetButtonMixin:SetPet(petData)
    self.petData = petData;
    if petData then
        SetPortraitTextureFromCreatureDisplayID(self.Icon, petData.displayID);
    else
        self.Icon:SetTexture(nil);
    end
    self.Highlight:SetShown(petData ~= nil);
    self:SetEnabled(petData ~= nil);
end

function GiuiceHunterActivePetButtonMixin:Reset()
    self:SetPet(nil);
end

function GiuiceHunterActivePetButtonMixin:SetLocked(locked)
    self.locked = locked;
    self.Lock:SetShown(locked);
    self.Icon:SetDesaturated(locked);
end

function GiuiceHunterActivePetButtonMixin:OnEnter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.petData then
        GameTooltip:SetText(self.petData.name, 1, 1, 1)
        GameTooltip:AddLine(self.petData.familyName, 1, 0.82, 0)
    elseif self.locked then
        GameTooltip:SetText(PET_STABLE_SLOT_LOCKED or "Locked", 1, 0.1, 0.1)
    else
        GameTooltip:SetText(STABLE_EMPTY_SLOT_LABEL or "Empty", 1, 1, 1)
    end
    GameTooltip:Show()
end

function GiuiceHunterActivePetButtonMixin:OnLeave()
    GameTooltip:Hide()
end

function GiuiceHunterActivePetButtonMixin:OnClick()
    ShowPetDetails(self.petData);
end


GiuiceHunterActivePetListMixin = {};

local ACTIVE_PET_LIST_EVENTS = {
    "PET_STABLE_UPDATE",
    "PLAYER_SPECIALIZATION_CHANGED",
    "SPELLS_CHANGED",
};

function GiuiceHunterActivePetListMixin:OnLoad()
    self.pets = {};
    self.PetButtons = {
        self.PetButton1,
        self.PetButton2,
        self.PetButton3,
        self.PetButton4,
        self.PetButton5,
    };
end

-- Events are only listened to while the bar is visible
function GiuiceHunterActivePetListMixin:OnShow()
    for _, event in ipairs(ACTIVE_PET_LIST_EVENTS) do
        self:RegisterEvent(event);
    end
    self:Refresh();
end

function GiuiceHunterActivePetListMixin:OnHide()
    for _, event in ipairs(ACTIVE_PET_LIST_EVENTS) do
        self:UnregisterEvent(event);
    end
end

function GiuiceHunterActivePetListMixin:OnEvent(event, ...)
    self:Refresh();
end

function GiuiceHunterActivePetListMixin:Refresh()
    self.pets = GHP.utils.IndexActivePetsBySlot(C_StableInfo.GetActivePetList(), #self.PetButtons);

    -- Update regular pet slots
    for i, button in ipairs(self.PetButtons) do
        local isUnlocked = IsActivePetSlotUnlocked(i);
        button:SetPet(isUnlocked and self.pets[i] or nil);
        button:SetLocked(not isUnlocked);
    end

    -- Secondary (bonus) pet slot is only shown when the game says it is available
    local hasBonusPetSlot = HasBonusPetSlot();
    self.BeastMasterSecondaryPetButton:SetShown(hasBonusPetSlot);
    self.Divider:SetShown(hasBonusPetSlot);
    if hasBonusPetSlot then
        self.BeastMasterSecondaryPetButton:Refresh();
    end
end

GiuiceHunterBeastMasterSecondaryPetButtonMixin = CreateFromMixins(GiuiceHunterActivePetButtonMixin);

function GiuiceHunterBeastMasterSecondaryPetButtonMixin:OnShow()
    self:Refresh();
    self:RegisterEvent("ACTIVE_COMBAT_CONFIG_CHANGED");
end

function GiuiceHunterBeastMasterSecondaryPetButtonMixin:OnHide()
    self:UnregisterEvent("ACTIVE_COMBAT_CONFIG_CHANGED");
end

function GiuiceHunterBeastMasterSecondaryPetButtonMixin:OnEvent(event, ...)
    if event == "ACTIVE_COMBAT_CONFIG_CHANGED" then
        self:Refresh();
    end
end

function GiuiceHunterBeastMasterSecondaryPetButtonMixin:Refresh()
    local isAvailable = HasBonusPetSlot();
    self:SetDesaturated(not isAvailable);
    self:SetLocked(not isAvailable);
    self:SetPet(isAvailable and GetBeastmasterSecondaryPet() or nil);

    -- Set disabled tooltip
    self.disabledTooltip = STABLE_SECONDARY_PET_DISABLED;
end

function GiuiceHunterBeastMasterSecondaryPetButtonMixin:SetDesaturated(desaturate)
    if self.Icon then
        self.Icon:SetDesaturated(desaturate);
    end
    if self.Border then
        self.Border:SetDesaturated(desaturate);
    end
end

function GiuiceHunterBeastMasterSecondaryPetButtonMixin:OnEnter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
    if self.locked then
        GameTooltip_AddErrorLine(GameTooltip, self.disabledTooltip);
    elseif self.petData then
        GameTooltip:SetText(self.petData.name, 1, 1, 1);
        GameTooltip:AddLine(self.petData.familyName, 1, 0.82, 0);
        GameTooltip:AddLine(STABLE_SECONDARY_PET_LABEL, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, true);
    else
        GameTooltip:SetText(STABLE_SECONDARY_PET_LABEL, 1, 1, 1);
    end
    GameTooltip:Show();
end
