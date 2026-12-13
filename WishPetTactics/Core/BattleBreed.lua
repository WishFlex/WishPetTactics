local ADDON_NAME, ns = ...
local BREED_NAMES = ns._engineParts.BREED_NAMES
local CalculatePetBreed = ns._engineParts.CalculatePetBreed

-- ==================== 4. 宠物对战中「无框体纯文本头像下方属性显示」组件（单框体精准刷新） ====================
local speciesBreedSummaries = {}
function ns:GetSpeciesBreedSummary(speciesID)
    local cached = speciesID and speciesBreedSummaries[speciesID]
    if cached then return cached end
    local pool = self.BreedSpeciesPools and self.BreedSpeciesPools[speciesID]
    local names, seen = {}, {}
    for _, id in ipairs(pool or {}) do
        local name = BREED_NAMES[id]
        if name and not seen[name] then
            names[#names + 1] = name
            seen[name] = true
        end
    end
    local text
    if #names == 0 then
        text = self:T("可有属性：暂无数据")
    else
        text = self:TF("可有属性：共 %d 种", #names) .. "\n|cff38bdf8" .. table.concat(names, "  ") .. "|r"
    end
    if speciesID then speciesBreedSummaries[speciesID] = text end
    return text
end

function ns:UpdateBattleBreedTooltip(tip, owner, index)
    local speciesID = C_PetBattles.GetPetSpeciesID(owner, index)
    -- The native tooltip puts collection counts below the portrait. Keep the
    -- current breed beside the portrait, on its own line below the pet name.
    if tip.wishBreedText and tip.Name then
        local breedText = tip.wishBreedText
        breedText:ClearAllPoints()
        -- Name has a fixed 33px box; its BOTTOM is below the visible name.
        breedText:SetPoint("TOPLEFT", tip.Name, "TOPLEFT", 0, -(tip.Name:GetStringHeight() + 3))
        breedText:SetJustifyH("LEFT")
        breedText._anchoredTo = nil
    end
    if not tip.wishPossibleBreeds then
        local text = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetJustifyH("LEFT")
        text:SetWordWrap(true)
        tip.wishPossibleBreeds = text
    end
    local text = tip.wishPossibleBreeds
    -- Blizzard resets the base height before this post-hook runs.
    local height = tip:GetHeight()
    text:ClearAllPoints()
    text:SetPoint("TOPLEFT", tip, "TOPLEFT", 12, -height + 4)
    text:SetWidth(math.max(80, tip:GetWidth() - 24))
    text:SetText(self:GetSpeciesBreedSummary(speciesID))
    text:Show()
    tip:SetHeight(height + text:GetStringHeight() + 10)
end

local function UpdateSingleUnitFrameBreed(unitFrame, owner, slotIndex, isMainHeader)
    if not unitFrame or not owner or not slotIndex then return end
    if not C_PetBattles or not C_PetBattles.IsInBattle() then return end
    local psf = PetBattleFrame and PetBattleFrame.BottomFrame and PetBattleFrame.BottomFrame.PetSelectionFrame
    if psf and unitFrame:GetParent() == psf then
        if unitFrame.wishBreedText then unitFrame.wishBreedText:Hide() end
        return
    end

    local speciesID = C_PetBattles.GetPetSpeciesID(owner, slotIndex)
    if not speciesID then
        if unitFrame.wishBreedText then unitFrame.wishBreedText:Hide() end
        return
    end

    local speed = C_PetBattles.GetSpeed(owner, slotIndex) or 10
    -- C_PetBattles.GetBreedQuality is zero-based relative to the normal
    -- pet quality APIs. BattlePetBreedID applies this same +1 conversion.
    local rawRarity = C_PetBattles.GetBreedQuality(owner, slotIndex)
    local rarity = (rawRarity or 0) + 1

    local isEnemy = owner == ((Enum and Enum.BattlePetOwner and Enum.BattlePetOwner.Enemy) or LE_BATTLE_PET_ENEMY or 2)
    local breed
    -- The battle APIs expose modified stats. For an owned pet in the
    -- matching loadout slot, use the same unmodified stats as the pet list.
    if not isEnemy and C_PetJournal and C_PetJournal.GetPetLoadOutInfo then
        local petID = C_PetJournal.GetPetLoadOutInfo(slotIndex)
        if petID then
            local journalSpecies, _, journalLevel = C_PetJournal.GetPetInfoByPetID(petID)
            if journalSpecies == speciesID then
                local _, journalMaxHP, journalPower, journalSpeed, journalRarity = C_PetJournal.GetPetStats(petID)
                breed = ns.SearchFilter:GetPetBreed(petID, journalSpecies, journalMaxHP, journalPower,
                    journalSpeed, journalLevel, journalRarity)
            end
        end
    end
    if not breed then
        local level = C_PetBattles.GetLevel(owner, slotIndex)
        local maxHP = C_PetBattles.GetMaxHealth(owner, slotIndex)
        local power = C_PetBattles.GetPower(owner, slotIndex)
        local wild = isEnemy and C_PetBattles.IsWildBattle and C_PetBattles.IsWildBattle()
        local flying = C_PetBattles.GetPetType(owner, slotIndex) == 3
        if flying and not isEnemy then
            local health = C_PetBattles.GetHealth(owner, slotIndex) or 0
            flying = health / math.max(1, maxHP or 0) > 0.5
        end
        local breedID = CalculatePetBreed(speciesID, rarity, level, maxHP, power, speed, wild, flying)
        breed = BREED_NAMES[breedID] or "?"
    end
    local qCol = ns.Theme.QualityColors[rarity] or ns.Theme.QualityColors[2]
    local hexCol = string.sub(qCol[4], 1, 10)

    if not unitFrame.wishBreedText then
        local txt = unitFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        local fontPath, fontSize = txt:GetFont()
        if fontPath then
            txt:SetFont(fontPath, fontSize or 12, "OUTLINE")
        end
        ns.Theme:HookLocalizedFontString(txt)
        unitFrame.wishBreedText = txt
    end

    local txt = unitFrame.wishBreedText
    local isTooltip = unitFrame.CollectedText and unitFrame.Name
    local anchorIcon = isTooltip and unitFrame.Name
        or (not isMainHeader and (unitFrame.wishHealthBarBackground or unitFrame.ActualHealthBar))
        or unitFrame.Icon or unitFrame
    if txt._anchoredTo ~= anchorIcon or txt._isMain ~= isMainHeader then
        txt._anchoredTo = anchorIcon
        txt._isMain = isMainHeader
        txt:ClearAllPoints()
        if isTooltip then
            txt:SetPoint("TOPLEFT", anchorIcon, "TOPLEFT", 0, -(anchorIcon:GetStringHeight() + 3))
            txt:SetJustifyH("LEFT")
        else
            txt:SetPoint("TOP", anchorIcon, "BOTTOM", 0, isMainHeader and -3 or -2)
        end
    end

    local newStr = isMainHeader
        and ns:TF("%s%s|r |cff38bdf8%d速|r", hexCol, breed, speed)
        or string.format("%s%s|r", hexCol, breed)

    if txt._lastBreedStr ~= newStr then
        txt._lastBreedStr = newStr
        txt:SetText(newStr)
    end
    txt:Show()
end

function ns:UpdateBattleEnemyBreedDisplay()
    if not C_PetBattles or not C_PetBattles.IsInBattle() or not PetBattleFrame then return end
    local ally = Enum.BattlePetOwner.Ally
    local enemy = Enum.BattlePetOwner.Enemy
    UpdateSingleUnitFrameBreed(PetBattleFrame.ActiveAlly, ally, C_PetBattles.GetActivePet(ally), true)
    UpdateSingleUnitFrameBreed(PetBattleFrame.ActiveEnemy, enemy, C_PetBattles.GetActivePet(enemy), true)
    UpdateSingleUnitFrameBreed(PetBattleFrame.Ally2, ally, PetBattleFrame.Ally2.petIndex, false)
    UpdateSingleUnitFrameBreed(PetBattleFrame.Ally3, ally, PetBattleFrame.Ally3.petIndex, false)
    UpdateSingleUnitFrameBreed(PetBattleFrame.Enemy2, enemy, PetBattleFrame.Enemy2.petIndex, false)
    UpdateSingleUnitFrameBreed(PetBattleFrame.Enemy3, enemy, PetBattleFrame.Enemy3.petIndex, false)
end

function ns:SetupBattleEnemyBreedHUD()
    if not self.battleBreedTooltipHooked and PetBattleUnitTooltip_UpdateForUnit then
        hooksecurefunc("PetBattleUnitTooltip_UpdateForUnit", function(tip, owner, index)
            ns:UpdateBattleBreedTooltip(tip, owner, index)
        end)
        self.battleBreedTooltipHooked = true
    end
    if ns.battleBreedHooked then return end
    if PetBattleUnitFrame_UpdateDisplay then
        hooksecurefunc("PetBattleUnitFrame_UpdateDisplay", function(unitFrame)
            if not unitFrame or not PetBattleFrame then return end
            if not C_PetBattles or not C_PetBattles.IsInBattle() then return end
            if unitFrame.petOwner and unitFrame.petIndex then
                local isMain = (unitFrame == PetBattleFrame.ActiveAlly or unitFrame == PetBattleFrame.ActiveEnemy)
                UpdateSingleUnitFrameBreed(unitFrame, unitFrame.petOwner, unitFrame.petIndex, isMain)
            end
        end)
        ns.battleBreedHooked = true
    end
end
