local ADDON_NAME, ns = ...
local GetCachedJournalAbility = ns._engineParts.GetCachedJournalAbility

-- ==================== 1. 三套完全独立的过滤状态 (队伍 / 所有宠物 / 练级队列，保留存档引用) ====================

ns.teamFilterState = ns.teamFilterState or {
    keyword  = "",
    scope    = "ALL",
    category = "ALL",
    group    = "ALL",
    sortBy   = "TARGET_NAME",
}

function ns.SearchFilter:MatchPetSource(sourceText, source)
    local keyword = strlower(ns:GetLocalizedSourceKeyword(source))
    return keyword == "" or string.find(sourceText, keyword, 1, true) ~= nil
end

function ns:GetSlotThreshold(team, slotIndex)
    if team and team.slotThresholds and team.slotThresholds[slotIndex] ~= nil then
        return tonumber(team.slotThresholds[slotIndex]) or 0
    end
    if ns.db and ns.db.defaultSlotThresholds and ns.db.defaultSlotThresholds[slotIndex] ~= nil then
        return tonumber(ns.db.defaultSlotThresholds[slotIndex]) or 0
    end
    return 0
end

-- Negative internal threshold permits injured leveling pets without changing saved settings.
function ns:GetLoadoutThreshold(team, slotIndex)
    local threshold = self:GetSlotThreshold(team, slotIndex)
    if threshold <= 0 and self:IsLevelingSlot(team, slotIndex) then return -1 end
    return threshold
end

function ns:SetSlotThreshold(team, slotIndex, val)
    val = math.max(0, math.floor(tonumber(val) or 0))
    if team then
        team.slotThresholds = team.slotThresholds or { [1] = 0, [2] = 0, [3] = 0 }
        team.slotThresholds[slotIndex] = val
    end
    if ns.db then
        ns.db.defaultSlotThresholds = ns.db.defaultSlotThresholds or { [1] = 0, [2] = 0, [3] = 0 }
        ns.db.defaultSlotThresholds[slotIndex] = val
    end
end

function ns:IsPetHealthyForLoadout(hp, maxHp, threshold)
    hp = hp or 0
    maxHp = (maxHp and maxHp > 0) and maxHp or 100
    if hp <= 0 then return false end
    threshold = tonumber(threshold) or 0
    if threshold < 0 then
        return true
    elseif threshold == 0 then
        return hp >= maxHp
    elseif threshold <= 100 then
        return ((hp / maxHp) * 100) > threshold
    else
        return hp > threshold
    end
end

local function ClearFilterSearchInputs(mode)
    local main = ns.MainFrame
    local left = main and main.compactLeft
    if left and left.mode == mode and left.searchBox then
        left.offset = 0
        left.searchBox:SetText("")
        left.searchBox:ClearFocus()
    end
    local picker = main and main.minimalPicker
    if picker and picker.search and (picker.mode == mode or (mode == "PETS" and picker.mode == "ALL_PETS")) then
        picker.page = 0
        picker.search:SetText("")
        picker.search:ClearFocus()
    end
    local drawer = ns.PetPickerModal
    if drawer and drawer.mode == mode and drawer.searchBox then
        drawer.offset = 0
        drawer.searchBox:SetText("")
        drawer.searchBox:ClearFocus()
    end
end

function ns.SearchFilter:ResetPetFilters()
    self:ApplyDefaults(false, self:GetPetState())
    ClearFilterSearchInputs("PETS")
end

function ns.SearchFilter:ResetQueueFilters()
    self:ApplyDefaults(true, self:GetQueueState())
    if ns.db and ns.db.settings then ns.db.settings.levelingRule = "MANUAL" end
    ClearFilterSearchInputs("QUEUE")
end

function ns:UpdateFilterButtonState(button, activeCount)
    if not button then return end
    activeCount = tonumber(activeCount) or 0
    button._activeFilterCount = activeCount
    local active = activeCount > 0
    local icon = button.actionIcon or button.icon
    if icon and icon.SetVertexColor then
        if active or (button.IsMouseOver and button:IsMouseOver()) then
            icon:SetVertexColor(0.22, 0.88, 1.0, 1)
        else
            icon:SetVertexColor(1, 1, 1, 1)
        end
    end
    if not button.filterCountBadge and active and button.CreateFontString then
        local badge = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        badge:SetPoint("TOPRIGHT", button, "TOPRIGHT", 2, 2)
        local fontPath = badge:GetFont()
        if fontPath then badge:SetFont(fontPath, 9, "OUTLINE") end
        badge:SetTextColor(0.22, 0.88, 1.0, 1)
        badge:SetJustifyH("RIGHT")
        button.filterCountBadge = badge
    end
    if button.filterCountBadge then
        if active then
            button.filterCountBadge:SetText(tostring(activeCount))
            button.filterCountBadge:Show()
        else
            button.filterCountBadge:Hide()
        end
    end
end

function ns:ResetFiltersAndRefresh(isQueue, query)
    if self.SearchFilter:CountActive(isQueue, query) == 0 then return end
    if isQueue then
        self.SearchFilter:ResetQueueFilters()
    else
        self.SearchFilter:ResetPetFilters()
    end
    if self.HideAllPopups then self:HideAllPopups() end
    if self.PetPickerModal and self.PetPickerModal:IsShown() then
        self.PetPickerModal.offset = 0
        self.PetPickerModal:Refresh()
    end
    if self.RefreshCompactLeftPanel then self:RefreshCompactLeftPanel() end
    if self.RefreshMinimalPicker then self:RefreshMinimalPicker() end
    if self.ShowUIFeedback then
        self:ShowUIFeedback("|cff38bdf8" .. self:T("已重置全部筛选") .. "|r")
    end
end

local BREED_QUALITY_VALUES = { 0.5, 0.550000011920929, 0.600000023841858, 0.649999976158142, 0.699999988079071, 0.75 }
local BREED_OFFSETS = {
    [3] = { 5, 5, 5 }, [4] = { 0, 20, 0 }, [5] = { 0, 0, 20 },
    [6] = { 20, 0, 0 }, [7] = { 9, 9, 0 }, [8] = { 0, 9, 9 },
    [9] = { 9, 0, 9 }, [10] = { 4, 9, 4 }, [11] = { 4, 4, 9 },
    [12] = { 9, 4, 4 },
}
local BREED_NAMES = {
    [3] = "B/B", [4] = "P/P", [5] = "S/S", [6] = "H/H", [7] = "H/P",
    [8] = "P/S", [9] = "H/S", [10] = "P/B", [11] = "S/B", [12] = "H/B",
}

local speciesBreedPoolCache = {}
function ns:GetSpeciesAvailableBreeds(speciesID)
    if not speciesID or speciesID <= 0 then return {} end
    local cached = speciesBreedPoolCache[speciesID]
    if cached then return cached end
    local pool = self.BreedSpeciesPools and self.BreedSpeciesPools[speciesID]
    local out, seen = {}, {}
    for _, id in ipairs(pool or {}) do
        local name = BREED_NAMES[id]
        if name and not seen[id] then
            seen[id] = true
            out[#out + 1] = { id = id, name = name }
        end
    end
    if #out == 0 then
        out[1] = { id = 3, name = "B/B" }
    end
    speciesBreedPoolCache[speciesID] = out
    return out
end

function ns:GetSpeciesVirtualStats(speciesID, preferredBreedID, level, rarity)
    level = level or 25
    rarity = rarity or 4
    local breeds = self:GetSpeciesAvailableBreeds(speciesID)
    local chosenID = nil
    if preferredBreedID and BREED_OFFSETS[preferredBreedID] then
        chosenID = preferredBreedID
    elseif breeds[1] and BREED_OFFSETS[breeds[1].id] then
        chosenID = breeds[1].id
    else
        chosenID = 3
    end
    local breedName = BREED_NAMES[chosenID] or "B/B"
    local base = speciesID and self.BreedBaseStats and self.BreedBaseStats[speciesID]
    local qualityVal = BREED_QUALITY_VALUES[rarity] or BREED_QUALITY_VALUES[4]
    if not base or not qualityVal then
        return 1400, 280, 280, breedName, chosenID, breeds, false
    end
    local offset = BREED_OFFSETS[chosenID] or BREED_OFFSETS[3]
    local scale = qualityVal * 20 * level
    local maxHealth = math.floor(((base[1] * 10 + offset[1]) * scale * 5 + 10000) * 0.01 + 0.5)
    local power = math.floor(((base[2] * 10 + offset[2]) * scale) * 0.01 + 0.5)
    local speed = math.floor(((base[3] * 10 + offset[3]) * scale) * 0.01 + 0.5)
    return maxHealth, power, speed, breedName, chosenID, breeds, true
end

local function RoundBreedStat(value)
    return math.floor(value * 0.01 + 0.5) / 0.01
end

-- BattlePetBreedID v1.44.1 weighs HP by 1/5 and uses the lowest error.
-- Only levels 1 and 2 round before comparing and use species pools to break
-- ambiguity. Higher levels compare all breeds in ID order.
local function CalculatePetBreed(speciesID, quality, level, maxHP, power, speed, wild, flying)
    local base = ns.BreedBaseStats and ns.BreedBaseStats[speciesID]
    if not base or not quality or not level or level < 1 or not maxHP or not power or not speed then return nil end
    local minQuality, maxQuality = quality, quality
    -- The upstream Retail metadata comparison uses the text Interface field,
    -- so unknown quality is evaluated across all six rarity multipliers.
    if quality < 1 then minQuality, maxQuality = 1, #BREED_QUALITY_VALUES end
    if not BREED_QUALITY_VALUES[maxQuality] then return nil end

    local wildHPFactor = wild and 1.2 or 1
    local wildPowerFactor = wild and (level < 6 and 1.4 or 1.25) or 1
    local targetHP, targetPower, targetSpeed = maxHP * 100, power * 100, speed * 100
    if flying then targetSpeed = targetSpeed / 1.5 end
    local lowLevel = level <= 2
    local pool = lowLevel and ns.BreedSpeciesPools and ns.BreedSpeciesPools[speciesID]
    if pool and not pool[1] then pool = nil end

    local bestBreed, bestDiff
    for rarity = minQuality, maxQuality do
        local scale = BREED_QUALITY_VALUES[rarity] * 20 * level
        local closest, minDiff, tied
        for index = 1, pool and #pool or 10 do
            local breedID = pool and pool[index] or index + 2
            local offset = BREED_OFFSETS[breedID]
            local hp = ((base[1] * 10 + offset[1]) * scale * 5 + 10000) / wildHPFactor
            local attack = (base[2] * 10 + offset[2]) * scale / wildPowerFactor
            local speedStat = (base[3] * 10 + offset[3]) * scale
            if lowLevel then
                hp, attack, speedStat = RoundBreedStat(hp), RoundBreedStat(attack), RoundBreedStat(speedStat)
            end
            local diff = math.abs(hp - targetHP) / 5 + math.abs(attack - targetPower) + math.abs(speedStat - targetSpeed)
            if not minDiff or diff < minDiff then
                closest, minDiff, tied = breedID, diff, false
            elseif diff == minDiff then
                tied = true
            end
        end
        if not bestDiff or minDiff < bestDiff then
            bestDiff = minDiff
            bestBreed = closest
            if lowLevel and tied then bestBreed = nil end
        end
        if lowLevel and minDiff == 0 then break end
    end
    return bestBreed
end

function ns.SearchFilter:GetPetBreed(petID, speciesID, maxHealth, power, speed, level, rarity)
    local cache = (not ns._petCacheDirty) and ns._petCache or nil
    if petID and cache and cache.breeds then
        local cachedBreed = cache.breeds[petID]
        if cachedBreed then
            return cachedBreed
        end
    end

    local breedID = CalculatePetBreed(speciesID, rarity, level, maxHealth, power, speed, false, false)
    local computed = BREED_NAMES[breedID]
    if computed and petID and cache and cache.breeds then
        cache.breeds[petID] = computed
    end
    return computed or "?"
end

function ns.SearchFilter:GetFullPetData(petID)
    if not petID or type(petID) ~= "string" then return nil end
    local journalRevision = ns._petJournalRevision or 0
    local fullPetCache = self._fullPetDataCache
    if not fullPetCache or self._fullPetDataCacheRevision ~= journalRevision then
        fullPetCache = fullPetCache or {}
        wipe(fullPetCache)
        self._fullPetDataCache = fullPetCache
        self._fullPetDataCacheRevision = journalRevision
    end
    local cached = fullPetCache[petID]
    if cached then
        cached.marker = (ns.db and ns.db.petMarkers and ns.db.petMarkers[petID]) or nil
        cached.note = (ns.db and ns.db.petNotes and ns.db.petNotes[cached.speciesID]) or nil
        return cached
    end
    local speciesID, customName, level, xp, maxXp, displayID, isFavorite, name, icon, petType, _, sourceText, _, _, _, isTradable = C_PetJournal.GetPetInfoByPetID(petID)
    if not speciesID then return nil end

    local health, maxHealth, power, speed, rarity = C_PetJournal.GetPetStats(petID)
    health = health or 0
    maxHealth = (maxHealth and maxHealth > 0) and maxHealth or 100
    power = power or 0
    speed = speed or 0
    rarity = rarity or 1
    level = level or 1

    local hpPct = math.floor((health / maxHealth) * 100)
    if health <= 0 then hpPct = 0 end
    local breed = self:GetPetBreed(petID, speciesID, maxHealth, power, speed, level, rarity)
    local marker = (ns.db and ns.db.petMarkers and ns.db.petMarkers[petID]) or nil
    local note = (ns.db and ns.db.petNotes and ns.db.petNotes[speciesID]) or nil
    local fallbackName = name or ns:T("未知宠物")

    local pData = {
        petID       = petID,
        speciesID   = speciesID,
        displayID   = displayID,
        isCollected = true,
        name        = (customName and customName ~= "" and customName) or fallbackName,
        customName  = customName,
        speciesName = fallbackName,
        level       = level,
        xp          = xp or 0,
        maxXp       = (maxXp and maxXp > 0) and maxXp or 100,
        isFavorite  = isFavorite and true or false,
        icon        = icon or "Interface\\Icons\\INV_Misc_QuestionMark",
        petType     = petType or 1,
        sourceText  = sourceText or "",
        isTradable  = isTradable and true or false,
        health      = health,
        maxHealth   = maxHealth,
        hpPct       = hpPct,
        isDead      = (health <= 0),
        isInjured   = (health < maxHealth),
        power       = power,
        speed       = speed,
        rarity      = rarity,
        breed       = breed,
        marker      = marker,
        note        = note,
    }
    fullPetCache[petID] = pData
    return pData
end

function ns.SearchFilter:HasStrongAbilityAgainst(speciesID, targetPetType)
    if not speciesID or targetPetType == -1 then return true end
    local idTable = ns:GetSortedPetAbilities(speciesID)
    if not idTable then return false end

    for i = 1, #idTable do
        local _, _, abilityPetType = GetCachedJournalAbility(idTable[i])
        if abilityPetType and ns.Theme.StrongAgainstMap[abilityPetType] == targetPetType then
            return true
        end
    end
    return false
end

function ns.SearchFilter:IsToughAgainst(petType, enemyAttackType)
    if not petType or enemyAttackType == -1 then return true end
    return ns.Theme.ToughAgainstMap[petType] == enemyAttackType
end

local function ScoreAbilityToken(speciesID, tok)
    if not speciesID then return 0 end
    local idTable = ns:GetSortedPetAbilities(speciesID)
    if not idTable then return 0 end
    local best = 0
    local Fuzzy = ns.FuzzySearch
    for i = 1, #idTable do
        local _, abNameLower = GetCachedJournalAbility(idTable[i])
        if abNameLower then
            local s = Fuzzy:ScoreToken(abNameLower, tok)
            if s > best then
                best = s
                if best >= 1000 then return best end
            end
        end
    end
    return best
end

function ns.SearchFilter:MatchAbilityKeyword(speciesID, kw)
    if not speciesID or not kw or kw == "" then return false end
    local tCount, tokens = ns.FuzzySearch:Prepare(kw)
    if tCount == 0 then return false end
    for i = 1, tCount do
        if ScoreAbilityToken(speciesID, tokens[i]) <= 0 then
            return false
        end
    end
    return true
end

-- All pet search surfaces use the same fuzzy name/species/ability/note/source matching.
-- Returns matched (bool), totalScore (number).
function ns.SearchFilter:MatchPetKeyword(speciesID, name, speciesName, kw, noteText, sourceText)
    if not kw or kw == "" then return true, 0 end
    local Fuzzy = ns.FuzzySearch
    local tCount, tokens = Fuzzy:Prepare(kw)
    if tCount == 0 then return true, 0 end

    local nameLower = (name and name ~= "") and strlower(name) or nil
    local spLower = (speciesName and speciesName ~= "" and speciesName ~= name) and strlower(speciesName) or nil
    local noteLower, sourceLower
    local totalScore = 0

    for i = 1, tCount do
        local tok = tokens[i]
        local best = 0
        if nameLower then
            local s = Fuzzy:ScoreToken(nameLower, tok)
            if s > 0 then best = s + 200 end
        end
        if spLower and best < 1100 then
            local s = Fuzzy:ScoreToken(spLower, tok)
            if s > 0 and (s + 150) > best then best = s + 150 end
        end
        if speciesID and best < 1050 then
            local s = ScoreAbilityToken(speciesID, tok)
            if s > 0 and (s + 80) > best then best = s + 80 end
        end
        if noteText and noteText ~= "" and best < 1050 then
            if not noteLower then noteLower = strlower(noteText) end
            local s = Fuzzy:ScoreToken(noteLower, tok)
            if s > 0 and (s + 60) > best then best = s + 60 end
        end
        if sourceText and sourceText ~= "" and best < 1000 then
            if not sourceLower then sourceLower = strlower(sourceText) end
            local s = Fuzzy:ScoreToken(sourceLower, tok)
            if s > 0 and (s + 20) > best then best = s + 20 end
        end
        if best <= 0 then return false, 0 end
        totalScore = totalScore + best
    end
    return true, totalScore
end

function ns.SearchFilter:CountSharedAbilities(spA, spB)
    if not spA or not spB then return 0 end
    if spA == spB then return 6 end
    local listA = ns:GetSortedPetAbilities(spA)
    local listB = ns:GetSortedPetAbilities(spB)
    if not listA or not listB then return 0 end
    local shared = 0
    for i = 1, #listA do
        local idA = listA[i]
        for j = 1, #listB do
            if idA == listB[j] then
                shared = shared + 1
                break
            end
        end
    end
    return shared
end

function ns.SearchFilter:MatchExpansion(speciesID, expGroup)
    if not expGroup or expGroup == -1 then return true end
    if not speciesID then return false end
    if expGroup == 1 then return speciesID <= 850
    elseif expGroup == 2 then return speciesID > 850 and speciesID <= 1650
    elseif expGroup == 3 then return speciesID > 1650 and speciesID <= 2900
    elseif expGroup == 4 then return speciesID > 2900 and speciesID <= 3550
    elseif expGroup == 5 then return speciesID > 3550
    end
    return true
end

-- 对象池与临时工作表：彻底消除每次筛选/搜索分配上千张表导致的 GC 卡顿
local petRowPool        = {}
local filteredResults   = {}
local inTeamLookupPool  = {}
local activePetSortMode = "DEFAULT"
local activePetSearchActive = false
local filteredCacheJournalRevision = -1
local filteredCacheListRevision = -1
local filteredCacheRouteRevision = -1
local filteredCacheSignature = nil
local filteredResultRevision = 0

-- Filter state is mutable (including saved profiles); a small deterministic key
-- avoids rescanning the journal on scroll, page changes or repeated UI refreshes.
-- 筛选结果持续偏小才释放表池尾部，给短暂搜索保留复用机会。
local resultTrimPending = {}
local function ScheduleResultPoolTrim(pool, results)
    if resultTrimPending[pool] or #pool < (#results + 128) * 2 then return end
    resultTrimPending[pool] = true
    C_Timer.After(5, function()
        resultTrimPending[pool] = nil
        local retained = #results + 128
        if #pool < retained * 2 then return end
        for i = #pool, retained + 1, -1 do
            pool[i] = nil
        end
    end)
end

local function UpdateResultHealth(results, sortOnDeathChange, compare)
    local needsSort = false
    for _, row in ipairs(results) do
        if row.petID then
            local health, maxHealth, power, speed, rarity = C_PetJournal.GetPetStats(row.petID)
            if health == nil or ((maxHealth and maxHealth > 0) and maxHealth or 100) ~= row.maxHealth
                or (power or 0) ~= row.power or (speed or 0) ~= row.speed or (rarity or 1) ~= row.rarity then
                return false
            end
            local isDead = health <= 0
            needsSort = needsSort or (sortOnDeathChange and row.isDead ~= isDead)
            row.health = health
            row.isDead = isDead
            row.isInjured = health < row.maxHealth
            row.hpPct = isDead and 0 or math.floor((health / row.maxHealth) * 100)
            if row._cacheEntry then
                row._cacheEntry.health = health
            end
        end
    end
    if needsSort then
        table.sort(results, compare)
    end
    return true
end

local function CompareFilteredPets(a, b)
    if activePetSearchActive then
        local sa, sb = a._matchScore or 0, b._matchScore or 0
        if sa ~= sb then return sa > sb end
    end
    if a.isCollected ~= b.isCollected then return a.isCollected end
    if activePetSortMode == "NAME" then
        if a.name ~= b.name then return a.name < b.name end
        return (a.petID or "") < (b.petID or "")
    elseif activePetSortMode == "LEVEL" then
        if a.level ~= b.level then return a.level > b.level end
    elseif activePetSortMode == "RARITY" then
        if a.rarity ~= b.rarity then return a.rarity > b.rarity end
    elseif activePetSortMode == "POWER" then
        if a.power ~= b.power then return a.power > b.power end
    elseif activePetSortMode == "SPEED" then
        if a.speed ~= b.speed then return a.speed > b.speed end
    elseif activePetSortMode == "HEALTH" then
        if a.maxHealth ~= b.maxHealth then return a.maxHealth > b.maxHealth end
    end

    if a.isFavorite ~= b.isFavorite then return a.isFavorite end
    if a.level ~= b.level then return a.level > b.level end
    if a.rarity ~= b.rarity then return a.rarity > b.rarity end
    if a.isDead ~= b.isDead then return not a.isDead end
    if a.name ~= b.name then return a.name < b.name end
    return (a.petID or "") < (b.petID or "")
end

function ns.SearchFilter:GetFilteredPets(keywordOverride)
    local cache = ns:GetPetJournalCache()
    local state = self:GetPetState()
    local signature = self:Signature(false, state, keywordOverride)
    local journalRevision = ns._petJournalRevision or 0
    local listRevision = ns._petListResultRevision or 0
    local routeRevision = state.onlyInTeam and (ns._routeRevision or 0) or 0
    if not ns._petCacheDirty and filteredCacheSignature == signature
        and filteredCacheJournalRevision == journalRevision
        and filteredCacheListRevision == listRevision
        and filteredCacheRouteRevision == routeRevision then
        return filteredResults
    end
    wipe(filteredResults)

    local entries = cache and cache.entries
    local entryCount = cache and cache.entryCount or 0
    -- A local search box can replace a hidden drawer's saved keyword without
    -- changing its saved filters. Empty string deliberately means no search.
    local kw = strlower(strtrim(keywordOverride ~= nil and keywordOverride or state.keyword or ""))
    local petMarkers = ns.db and ns.db.petMarkers or nil
    local petNotes   = ns.db and ns.db.petNotes or nil
    local unknownStr = ns:T("未知宠物")
    local uncolStr   = ns:T("未收集")

    local useSourceFilter = self:IsPetFilterSelectionActive(state.source)
    local useTeamLookup = (state.onlyInTeam == true)
    if useTeamLookup then
        wipe(inTeamLookupPool)
        for _, t in ipairs(ns.db.teams or {}) do
            if t.pets then
                for s = 1, 3 do
                    if t.pets[s] then inTeamLookupPool[t.pets[s]] = true end
                end
            end
            if t.speciesLoadout then
                for s = 1, 3 do
                    if t.speciesLoadout[s] and t.speciesLoadout[s] > 0 then
                        inTeamLookupPool[t.speciesLoadout[s]] = true
                    end
                end
            end
        end
    end

    local poolIdx = 0

    for i = 1, entryCount do
        local e = entries[i]
        local petID       = e.petID
        local speciesID   = e.speciesID
        local isCollected = e.isCollected
        local customName  = e.customName
        local level       = e.level
        local isFavorite  = e.isFavorite
        local speciesName = e.speciesName
        local icon        = e.icon
        local petType     = e.petType
        local sourceText  = e.sourceText
        local isTradable  = e.isTradable

        local validCol = (isCollected and state.showCollected) or (not isCollected and state.showUncollected)
        if validCol then
            local lv = isCollected and (level or 1) or 1
            local isFav = (isCollected and isFavorite) and true or false
            local pType = petType or 1
            local tradable = (isCollected and isTradable) and true or false
            local marker = (isCollected and petID and petMarkers and petMarkers[petID]) or nil
            local note = petNotes and petNotes[speciesID] or nil
            local sText = sourceText or ""

            -- 第一阶段：纯标量零 API 开销短路过滤
            local pass = true
            if state.onlyFav and not isFav then pass = false end
            if pass and not self:MatchPetFilterSelection(state.petType, pType) then pass = false end

            if pass and state.levelType ~= "ALL" then
                if state.levelType == "MAX" and lv < 25 then pass = false
                elseif state.levelType == "LV1" and lv ~= 1 then pass = false
                elseif state.levelType == "LV_MID" and (lv <= 1 or lv >= 25) then pass = false
                elseif state.levelType == "UNLEVELED" and lv >= 25 then pass = false end
            end

            if pass and not self:MatchPetFilterSelection(state.marker, marker) then pass = false end
            if pass and useTeamLookup and not ((petID and inTeamLookupPool[petID]) or inTeamLookupPool[speciesID]) then pass = false end
            if pass and state.onlyTradable and not tradable then pass = false end
            if pass and state.hasNotes and (not note or note == "") then pass = false end
            if pass and not self:MatchPetFilterSelection(state.expansion, speciesID, self.MatchExpansion) then pass = false end

            if pass and useSourceFilter and not self:MatchPetFilterSelection(state.source, strlower(sText), self.MatchPetSource) then pass = false end

            if pass and not self:MatchPetFilterSelection(state.strongVs, speciesID, self.HasStrongAbilityAgainst) then pass = false end
            if pass and not self:MatchPetFilterSelection(state.toughVs, pType, self.IsToughAgainst) then pass = false end
            if pass and state.similarSpecies and self:CountSharedAbilities(speciesID, state.similarSpecies) < 2 then pass = false end
            if pass and state.movesetSpecies and self:CountSharedAbilities(speciesID, state.movesetSpecies) < 6 then pass = false end
            if pass and state.scriptFilter == "MULTI_COUNT" then
                local cachedList = (not ns._petCacheDirty) and cache and cache.bySpecies and cache.bySpecies[speciesID]
                local count = cachedList and #cachedList or (C_PetJournal.GetNumCollectedInfo(speciesID) or 0)
                if count < 2 then pass = false end
            end

            local matchScore = 0
            if pass and kw ~= "" then
                local spNamePre = speciesName or (isCollected and unknownStr or uncolStr)
                local dispPre = (isCollected and customName and customName ~= "" and customName) or spNamePre
                pass, matchScore = self:MatchPetKeyword(speciesID, dispPre, spNamePre, kw, note, sText)
            end

            -- 第二阶段：仅对通过前置过滤的宠物查询/复用属性与 Breed
            if pass then
                local health, maxHealth, power, speed, rarity, hpPct, isDead, isInjured, breed
                local spName, dispName

                if isCollected and petID then
                    if not e._statsLoaded then
                        local h, mh, pw, sp, rar = C_PetJournal.GetPetStats(petID)
                        e.health      = h or 0
                        e.maxHealth   = (mh and mh > 0) and mh or 100
                        e.power       = pw or 0
                        e.speed       = sp or 0
                        e.rarity      = rar or 1
                        e._statsLoaded = true
                    end
                    health    = e.health
                    maxHealth = e.maxHealth
                    power     = e.power
                    speed     = e.speed
                    rarity    = e.rarity
                    isDead    = (health <= 0)
                    isInjured = (health < maxHealth)
                    hpPct     = isDead and 0 or math.floor((health / maxHealth) * 100)
                    spName    = speciesName or unknownStr
                    dispName  = (customName and customName ~= "" and customName) or spName
                else
                    health    = 0
                    maxHealth = 100
                    power     = 0
                    speed     = 0
                    rarity    = 1
                    isDead    = false
                    isInjured = false
                    hpPct     = 0
                    breed     = uncolStr
                    spName    = speciesName or uncolStr
                    dispName  = spName
                end

                if not self:MatchPetFilterSelection(state.rarity, rarity) then pass = false end
                if pass and state.healthMode == "ALIVE" and isDead then pass = false end
                if pass and state.healthMode == "DEAD" and not isInjured then pass = false end

                if pass then
                    if not breed then
                        breed = self:GetPetBreed(petID, speciesID, maxHealth, power, speed, lv, rarity)
                    end
                end

                if pass then
                    poolIdx = poolIdx + 1
                    local row = petRowPool[poolIdx]
                    if not row then
                        row = {}
                        petRowPool[poolIdx] = row
                    end
                    row.petID       = isCollected and petID or nil
                    row.displayID   = nil -- A reused row may have cached another species' model.
                    row.speciesID   = speciesID
                    row.isCollected = isCollected and true or false
                    row.name        = dispName
                    row.nameLower   = strlower(dispName)
                    row.customName  = isCollected and customName or nil
                    row.speciesName = spName
                    row.level       = lv
                    row.xp          = 0
                    row.maxXp       = 100
                    row.isFavorite  = isFav
                    row.icon        = icon or "Interface\\Icons\\INV_Misc_QuestionMark"
                    row.petType     = pType
                    row.sourceText  = sText
                    row.isTradable  = tradable
                    row.health      = health
                    row.maxHealth   = maxHealth
                    row.hpPct       = hpPct
                    row.isDead      = isDead
                    row.isInjured   = isInjured
                    row.power       = power
                    row.speed       = speed
                    row.rarity      = rarity
                    row.breed       = breed
                    row.marker      = marker
                    row.note        = note
                    row._matchScore = matchScore
                    row._cacheEntry = isCollected and e or nil

                    filteredResults[poolIdx] = row
                end
            end
        end
    end

    activePetSortMode = state.sortBy or "DEFAULT"
    activePetSearchActive = (kw ~= "")
    table.sort(filteredResults, CompareFilteredPets)
    ScheduleResultPoolTrim(petRowPool, filteredResults)
    -- Views must also discard old rows when the journal temporarily returns zero.
    filteredResultRevision = filteredResultRevision + 1
    -- Do not cache the empty journal while login is still loading.
    if not ns._petCacheDirty and entryCount > 0 then
        filteredCacheSignature = signature
        filteredCacheJournalRevision = journalRevision
        filteredCacheListRevision = listRevision
        filteredCacheRouteRevision = routeRevision
    else
        filteredCacheSignature = nil
    end
    return filteredResults
end

function ns.SearchFilter:GetResultsRevision()
    return filteredResultRevision
end

function ns.SearchFilter:RefreshResultHealth(results)
    if results ~= filteredResults or ns._petCacheDirty then return false end
    local healthMode = self:GetPetState().healthMode
    if healthMode == "ALIVE" or healthMode == "DEAD" then return false end
    -- 名称排序只比较名称和宠物 ID；其他模式可能按阵亡状态调整顺序。
    local refreshed = UpdateResultHealth(results, activePetSortMode ~= "NAME", CompareFilteredPets)
    if not refreshed then filteredCacheJournalRevision = -1 end
    return refreshed
end

ns._engineParts.ScheduleResultPoolTrim = ScheduleResultPoolTrim
ns._engineParts.UpdateResultHealth = UpdateResultHealth
ns._engineParts.BREED_NAMES = BREED_NAMES
ns._engineParts.CalculatePetBreed = CalculatePetBreed
