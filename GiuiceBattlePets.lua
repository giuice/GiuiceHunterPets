
if UnitClass and select(3, UnitClass("player")) ~= 3 then
    return
end


-- Create the main frame (no global name, so it cannot collide with other addons' "PetListFrame")
local petListFrame = CreateFrame("Frame", nil, UIParent, "BasicFrameTemplateWithInset")
petListFrame:SetSize(300, 400)
petListFrame:SetPoint("CENTER")
petListFrame.title = petListFrame:CreateFontString(nil, "OVERLAY")
petListFrame.title:SetFontObject("GameFontHighlightLarge")
petListFrame.title:SetPoint("TOP", 0, -10)
petListFrame.title:SetText("Your Pets")

-- Scroll Frame and Child to hold the pet list
local scrollFrame = CreateFrame("ScrollFrame", nil, petListFrame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 10, -40)
scrollFrame:SetPoint("BOTTOMRIGHT", -30, 10)

local content = CreateFrame("Frame", nil, scrollFrame)
content:SetSize(260, 380)
scrollFrame:SetScrollChild(content)

petListFrame:Hide()  -- Hide the frame initially

local petTexts = {}  -- reused between shows

-- Function to list all pets
local function ListAllPets()
    local numPets = C_PetJournal.GetNumPets()
    local yOffset = -10  -- Starting offset for pet entries
    local used = 0

    for i = 1, numPets do
        -- Retrieve pet info
        local petID, speciesID, isOwned, customName, level, favorite, isRevoked,
              speciesName, icon, petType = C_PetJournal.GetPetInfoByIndex(i)

        if isOwned then  -- Only show owned pets
            used = used + 1
            local petText = petTexts[used]
            if not petText then
                petText = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                petTexts[used] = petText
            end
            petText:SetPoint("TOPLEFT", 10, yOffset)
            petText:SetText(("%s (Level %d)"):format(customName or speciesName or "?", level or 0))
            petText:Show()

            yOffset = yOffset - 20  -- Update yOffset for next pet entry
        end
    end

    for i = used + 1, #petTexts do
        petTexts[i]:Hide()
    end

    content:SetHeight(-yOffset)  -- Set content height based on total entries
end

-- Show pets when the frame is shown
petListFrame:SetScript("OnShow", ListAllPets)

-- Toggle the frame with a slash command (unique SlashCmdList key)
SLASH_GIUICEBATTLEPETLIST1 = "/petlist"
SlashCmdList["GIUICEBATTLEPETLIST"] = function()
    if petListFrame:IsShown() then
        petListFrame:Hide()
    else
        petListFrame:Show()
    end
end
