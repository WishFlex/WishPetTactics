local ADDON_NAME, ns = ...
local ScheduleResultPoolTrim = ns._engineParts.ScheduleResultPoolTrim
local UpdateResultHealth = ns._engineParts.UpdateResultHealth

-- ==================== 2. 练级队列专属引擎（池化复用 + 零分配补位快路径） ====================
-- V4：练级队列是用户主动添加的列表，绝不自动纳入所有未满级宠物。
-- 清理已经满级、放生或重复的项目；空队列仍保留界面入口。
local lastQueueOrder = nil
local lastQueueJournalRevision = -1
local lastQueueSnapshot = {}
local lastQueueCount = 0
local inQueueSet = {}
local queueResultRevision = 0

function ns.Leveling:GetQueueRevision()
    return queueResultRevision
end

function ns.Leveling:PruneManualQueue()
    local order = ns.db and ns.db.manualQueueOrder
    if type(order) ~= "table" then return 0 end
    if #order == 0 then
        lastQueueOrder, lastQueueCount = order, 0
        wipe(lastQueueSnapshot)
        wipe(inQueueSet)
        lastQueueJournalRevision = ns._petJournalRevision or 0
        return 0
    end
    local journalRevision = ns._petJournalRevision or 0
    local unchanged = order == lastQueueOrder and journalRevision == lastQueueJournalRevision
        and #order == #lastQueueSnapshot
    if unchanged then
        for i = 1, #order do
            if order[i] ~= lastQueueSnapshot[i] then unchanged = false; break end
        end
    end
    if unchanged then return lastQueueCount end

    -- GetNumPets reflects native journal filters, not the saved queue. Validate
    -- queue IDs even when the visible journal is empty; preserve unresolved IDs
    -- during loading rather than returning a false zero or deleting saved data.
    local numPets = C_PetJournal.GetNumPets()
    local journalReady = numPets and numPets > 0
    local pending = false
    local seen, write = {}, 0
    for read = 1, #order do
        local petID = order[read]
        if type(petID) == "string" and not seen[petID] then
            local speciesID, _, level, _, _, _, _, _, _, _, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByPetID(petID)
            local unresolved = not journalReady and (not speciesID or not level)
            if (speciesID and level and level < 25 and canBattle ~= false) or unresolved then
                if unresolved then pending = true end
                seen[petID] = true
                write = write + 1
                order[write] = petID
            end
        end
    end
    for i = write + 1, #order do order[i] = nil end
    wipe(lastQueueSnapshot)
    wipe(inQueueSet)
    for i = 1, write do
        local pid = order[i]
        lastQueueSnapshot[i] = pid
        inQueueSet[pid] = true
    end
    lastQueueOrder = order
    -- Retry incomplete pet data on the next access, even without a journal event.
    lastQueueJournalRevision = pending and -1 or journalRevision
    lastQueueCount = write
    queueResultRevision = queueResultRevision + 1
    return write
end

function ns.Leveling:GetManualQueueCount()
    return self:PruneManualQueue()
end

function ns.Leveling:ClearManualQueue()
    if not ns.db or not ns.db.manualQueueOrder then return false end
    if #ns.db.manualQueueOrder == 0 then return false end
    wipe(ns.db.manualQueueOrder)
    wipe(inQueueSet)
    queueResultRevision = queueResultRevision + 1
    return true
end

function ns.Leveling:IsPetInQueue(petID)
    if not petID or not ns.db or not ns.db.manualQueueOrder then return false end
    if lastQueueOrder ~= ns.db.manualQueueOrder then
        self:PruneManualQueue()
    end
    return inQueueSet[petID] == true
end

function ns.Leveling:TogglePetInQueue(petID)
    if not petID or not ns.db or not ns.db.manualQueueOrder then return false end
    self:PruneManualQueue()
    for idx, id in ipairs(ns.db.manualQueueOrder) do
        if id == petID then
            table.remove(ns.db.manualQueueOrder, idx)
            inQueueSet[petID] = nil
            queueResultRevision = queueResultRevision + 1
            return false
        end
    end
    local speciesID, _, level, _, _, _, _, _, _, _, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByPetID(petID)
    if not speciesID or not level or level >= 25 or canBattle == false then return false end
    table.insert(ns.db.manualQueueOrder, 1, petID)
    inQueueSet[petID] = true
    queueResultRevision = queueResultRevision + 1
    return true
end

function ns.Leveling:MovePetToQueueFront(petID)
    if not ns.db or not petID then return false end
    self:PruneManualQueue()
    local speciesID, _, level, _, _, _, _, _, _, _, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByPetID(petID)
    if not speciesID or not level or level >= 25 or canBattle == false then return false end
    local order = ns.db.manualQueueOrder or {}
    ns.db.manualQueueOrder = order
    for i = #order, 1, -1 do
        if order[i] == petID then table.remove(order, i) end
    end
    table.insert(order, 1, petID)
    ns.db.settings.levelingRule = "MANUAL"
    local team = ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
    if team and team.hasLevelingSlot and not (ns.staging and ns.staging.isDirty)
        and not InCombatLockdown() and not (C_PetBattles and C_PetBattles.IsInBattle()) then
        self:AssignTopPetToLevelingSlot()
    end
    return true
end

-- Bulk shortcuts skip species already owned at max level. Manual additions
-- remain available when the player explicitly wants to level another copy.
function ns.Leveling:IsEligibleForBatchQueue(petID, cache)
    local species, _, level, _, _, _, _, _, _, _, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByPetID(petID)
    return species and level and level < 25 and canBattle ~= false
        and ((cache.maxLvBySpecies and cache.maxLvBySpecies[species]) or 0) < 25
end

function ns.Leveling:BatchEnqueueByMode(mode)
    local cache = ns:GetPetJournalCache()
    local entries = cache and cache.entries
    local entryCount = cache and cache.entryCount or 0
    local existing = {}
    for _, id in ipairs(ns.db.manualQueueOrder) do existing[id] = true end
    local addedCount = 0

    for i = 1, entryCount do
        local e = entries[i]
        local petID = e.petID
        local level = e.level
        if e.isCollected and petID and level and level < 25 and not existing[petID]
            and self:IsEligibleForBatchQueue(petID, cache) then
            local health, _, _, _, rarity = C_PetJournal.GetPetStats(petID)
            if health and health > 0 then
                rarity = rarity or 1
                local match = false
                if mode == "UNLEVELED_ALL" then
                    match = true
                elseif mode == "RARE_ALL" and rarity == 4 then
                    match = true
                elseif mode == "LV_20_24" and level >= 20 and level <= 24 then
                    match = true
                elseif mode == "LV_1_10" and level >= 1 and level <= 10 and rarity >= 3 then
                    match = true
                elseif mode == "FAV_ALL" and e.isFavorite then
                    match = true
                end
                if match then
                    table.insert(ns.db.manualQueueOrder, petID)
                    existing[petID] = true
                    inQueueSet[petID] = true
                    addedCount = addedCount + 1
                end
            end
        end
    end
    if addedCount > 0 then
        queueResultRevision = queueResultRevision + 1
    end
    return addedCount
end

function ns:IsAlwaysShowLevelingQueue()
    return not (self.db and self.db.settings and self.db.settings.alwaysShowLevelingQueue == false)
end

function ns:HasUnleveledPetInLevelingSlot()
    if not self.db then return false end
    local draft = self.MainFrame and self.MainFrame.compactDraft
    local team = draft or (self.db.teams and self.db.teams[self.db.selectedTeamIdx])
    local config = team or (self.db.settings and self.db.settings.standaloneLevelingConfig)
    if not config then return false end
    for slot = 1, 3 do
        if self:IsLevelingSlot(config, slot) then
            local petID = C_PetJournal and C_PetJournal.GetPetLoadOutInfo and C_PetJournal.GetPetLoadOutInfo(slot)
            if petID then
                local _, _, level = C_PetJournal.GetPetInfoByPetID(petID)
                if level and level < 25 then
                    return true
                end
            end
        end
    end
    return false
end

function ns:ShouldShowLevelingQueue()
    if self:IsAlwaysShowLevelingQueue() then return true end
    local queueCount = self.Leveling and self.Leveling.GetManualQueueCount and self.Leveling:GetManualQueueCount() or 0
    if queueCount > 0 then return true end
    return self:HasUnleveledPetInLevelingSlot()
end

function ns.Leveling:ImportUnleveledPets()
    if ns.InvalidatePetAndTeamCache then ns:InvalidatePetAndTeamCache() end
    self:PruneManualQueue()
    local added = self:BatchEnqueueByMode("UNLEVELED_ALL")
    if added > 0 then
        self:PruneManualQueue()
        self:RefreshSelectedSlot()
        if ns.RefreshAllUI then ns:RefreshAllUI() end
        if ns.ShowUIFeedback then
            ns:ShowUIFeedback(string.format(ns:ForumText("已导入 %d 只未满级宠物", "已匯入 %d 隻未滿級寵物", "Imported %d under-level pets"), added))
        end
    else
        if ns.ShowUIFeedback then
            ns:ShowUIFeedback("|cffffb800" .. ns:ForumText("没有未满级宠物", "沒有未滿級寵物", "No under-level pets found") .. "|r")
        end
    end
    return added
end

-- Health must be checked live before battle; iterate only explicit queue IDs.
local function FindLivingQueuePet()
    if ns.Leveling:PruneManualQueue() == 0 then return false end
    local qState = ns.SearchFilter:GetQueueState()
    local minLv, maxLv = ns.SearchFilter:QueueLevelBounds(qState)
    local kw = strlower(strtrim(qState.keyword or ""))
    for _, petID in ipairs(ns.db.manualQueueOrder or {}) do
        local speciesID, customName, level, _, _, _, isFavorite, speciesName, _, petType, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByPetID(petID)
        if speciesID and canBattle ~= false and level and level < 25 then
            local pass = level >= minLv and level <= maxLv
            if pass and qState.petType ~= -1 and (petType or 1) ~= qState.petType then pass = false end
            if pass and qState.onlyFav and not isFavorite then pass = false end
            if pass then
                local health, maxHealth, power, speed, rarity = C_PetJournal.GetPetStats(petID)
                if health and health > 0 and (qState.rarity == -1 or (rarity or 1) >= qState.rarity) then
                    if kw == "" then return true end
                    local name = (customName and customName ~= "" and customName) or speciesName or ""
                    if ns.SearchFilter:MatchPetKeyword(speciesID, name, speciesName, kw) then return true end
                end
            end
        end
    end
    return false
end

function ns.Leveling:HasLivingQueuePet(evaluation)
    if evaluation and evaluation.hasLivingQueuePet ~= nil then
        return evaluation.hasLivingQueuePet
    end
    local found = FindLivingQueuePet()
    if evaluation then evaluation.hasLivingQueuePet = found end
    return found
end

local queueRowPool      = {}
local queueResults      = {}
local priorityRankPool  = {}
local activeQueueRule   = "MANUAL"
local activeQueueSearchActive = false
local activeQueueSkipDead = true
local queueCacheOrder, queueCacheJournal, queueCacheList, queueCacheSignature
local queueCacheSnapshot = {}

local function QueueCacheMatches(order, state, keywordOverride)
    local signature = ns.SearchFilter:Signature(true, state, keywordOverride)
    if order ~= queueCacheOrder or (ns._petJournalRevision or 0) ~= queueCacheJournal
        or (ns._petListResultRevision or 0) ~= queueCacheList or #order ~= #queueCacheSnapshot
        or signature ~= queueCacheSignature then return false, signature end
    for i = 1, #order do if order[i] ~= queueCacheSnapshot[i] then return false, signature end end
    return true, signature
end

local function IsBetterQueueOrder(aRank, aLv, aRarity, aName, aPetID, bRank, bLv, bRarity, bName, bPetID, rule)
    local hasRarity = (rule == "RARITY_DESC" or rule == "RARITY_LEVEL_ASC" or rule == "RARITY_LEVEL_DESC")
    local lvAsc     = (rule == "LEVEL_ASC" or rule == "RARITY_LEVEL_ASC")
    local lvDesc    = (rule == "LEVEL_DESC" or rule == "RARITY_LEVEL_DESC")

    if hasRarity and aRarity ~= bRarity then
        return aRarity > bRarity
    end
    if lvAsc and aLv ~= bLv then
        return aLv < bLv
    elseif lvDesc and aLv ~= bLv then
        return aLv > bLv
    elseif hasRarity and aLv ~= bLv then
        return aLv > bLv
    end
    -- Manual rank is the primary key in manual mode and a stable tie-breaker otherwise.
    if aRank ~= bRank then return aRank < bRank end
    if aRarity ~= bRarity then return aRarity > bRarity end
    if aName ~= bName then return aName < bName end
    return (aPetID or "") < (bPetID or "")
end

local function CompareQueueEntries(a, b)
    if activeQueueSearchActive then
        local sa, sb = a._matchScore or 0, b._matchScore or 0
        if sa ~= sb then return sa > sb end
    end
    if activeQueueSkipDead and a.isDead ~= b.isDead then
        return not a.isDead
    end
    return IsBetterQueueOrder(
        a.manualRank, a.level, a.rarity, a.name, a.petID,
        b.manualRank, b.level, b.rarity, b.name, b.petID,
        activeQueueRule
    )
end

function ns.Leveling:GetQueue(keywordOverride)
    self:PruneManualQueue()
    local order = ns.db and ns.db.manualQueueOrder
    if not order or #order == 0 then
        wipe(queueResults)
        queueCacheOrder = nil
        return queueResults
    end
    -- PruneManualQueue detects even in-place reordering. Journal and list revisions
    -- invalidate pet data, while the signature tracks every queue filter.
    local qState = ns.SearchFilter:GetQueueState()
    local hit, signature = QueueCacheMatches(order, qState, keywordOverride)
    if hit then return queueResults end
    wipe(queueResults)
    wipe(priorityRankPool)
    local minLv, maxLv = ns.SearchFilter:QueueLevelBounds(qState)
    local kw = strlower(strtrim(keywordOverride ~= nil and keywordOverride or qState.keyword or ""))
    local petMarkers = ns.db and ns.db.petMarkers or nil
    local petNotes   = ns.db and ns.db.petNotes or nil
    local unknownStr = ns:T("未知宠物")
    for idx, id in ipairs(order) do
        priorityRankPool[id] = idx
    end

    local poolIdx = 0

    for _, petID in ipairs(order) do
        local speciesID, customName, level, _, _, displayID, isFavorite, speciesName, icon, petType, _, sourceText, _, _, canBattle, isTradable = C_PetJournal.GetPetInfoByPetID(petID)
        if speciesID and canBattle ~= false and level and level < 25 then
            local pType = petType or 1
            local isFav = isFavorite and true or false
            local pass = level >= minLv and level <= maxLv
            if pass and qState.petType ~= -1 and pType ~= qState.petType then pass = false end
            if pass and qState.onlyFav and not isFav then pass = false end

            local spName = speciesName or unknownStr
            local dispName = (customName and customName ~= "" and customName) or spName
            local noteText = petNotes and petNotes[speciesID] or nil
            local matchScore = 0
            if pass then
                pass, matchScore = ns.SearchFilter:MatchPetKeyword(speciesID, dispName, spName, kw, noteText, sourceText)
            end

            if pass then
                local health, maxHealth, power, speed, rarity = C_PetJournal.GetPetStats(petID)
                health = health or 0
                maxHealth = (maxHealth and maxHealth > 0) and maxHealth or 100
                power = power or 0
                speed = speed or 0
                rarity = rarity or 1

                if qState.rarity ~= -1 and rarity < qState.rarity then
                    pass = false
                end

                local breed
                if pass then
                    breed = ns.SearchFilter:GetPetBreed(petID, speciesID, maxHealth, power, speed, level, rarity)
                end

                if pass then
                    local isDead = (health <= 0)
                    poolIdx = poolIdx + 1
                    local row = queueRowPool[poolIdx]
                    if not row then
                        row = {}
                        queueRowPool[poolIdx] = row
                    end
                    row.petID       = petID
                    row.speciesID   = speciesID
                    row.displayID   = displayID
                    row.isCollected = true
                    row.name        = dispName
                    row.nameLower   = strlower(dispName)
                    row.customName  = customName
                    row.speciesName = spName
                    row.level       = level
                    row.xp          = 0
                    row.maxXp       = 100
                    row.isFavorite  = isFav
                    row.icon        = icon or "Interface\\Icons\\INV_Misc_QuestionMark"
                    row.petType     = pType
                    row.sourceText  = sourceText or ""
                    row.isTradable  = isTradable and true or false
                    row.health      = health
                    row.maxHealth   = maxHealth
                    row.hpPct       = isDead and 0 or math.floor((health / maxHealth) * 100)
                    row.isDead      = isDead
                    row.isInjured   = (health < maxHealth)
                    row.power       = power
                    row.speed       = speed
                    row.rarity      = rarity
                    row.breed       = breed
                    row.marker      = petMarkers and petMarkers[petID] or nil
                    row.note        = noteText
                    row._matchScore = matchScore
                    row.manualRank  = priorityRankPool[petID] or 99999

                    queueResults[poolIdx] = row
                end
            end
        end
    end

    activeQueueRule     = ns.db.settings.levelingRule or "MANUAL"
    activeQueueSkipDead = (qState.skipDead ~= false)
    activeQueueSearchActive = (kw ~= "")
    table.sort(queueResults, CompareQueueEntries)
    queueResultRevision = queueResultRevision + 1
    ScheduleResultPoolTrim(queueRowPool, queueResults)
    -- Never retain results from an uninitialized journal.
    if lastQueueOrder == order and lastQueueJournalRevision == (ns._petJournalRevision or 0) then
        queueCacheOrder, queueCacheJournal = order, ns._petJournalRevision or 0
        queueCacheList = ns._petListResultRevision or 0
        queueCacheSignature = signature
        wipe(queueCacheSnapshot)
        for i = 1, #order do queueCacheSnapshot[i] = order[i] end
    end
    return queueResults
end

function ns.Leveling:RefreshResultHealth(results)
    if results ~= queueResults or ns._petCacheDirty then return false end
    local ok = UpdateResultHealth(results, activeQueueSkipDead, CompareQueueEntries)
    if not ok then queueCacheOrder = nil end
    return ok
end

function ns.Leveling:ReorderQueueByDrag(sourcePetID, targetPetID, insertAfter, keywordOverride)
    if not sourcePetID or not targetPetID or sourcePetID == targetPetID then return false end
    local queue = self:GetQueue(keywordOverride)
    local newOrder = {}
    local inVisible = {}
    local srcIdx, dstIdx = nil, nil

    for idx, item in ipairs(queue) do
        local pid = item.petID
        newOrder[idx] = pid
        inVisible[pid] = true
        if pid == sourcePetID then srcIdx = idx end
        if pid == targetPetID then dstIdx = idx end
    end

    if not dstIdx then return false end
    if srcIdx then
        table.remove(newOrder, srcIdx)
    end

    local placeAfter = insertAfter
    if placeAfter == nil then placeAfter = srcIdx ~= nil and srcIdx < dstIdx end
    local insertPos = #newOrder + 1
    for idx, id in ipairs(newOrder) do
        if id == targetPetID then
            insertPos = placeAfter and (idx + 1) or idx
            break
        end
    end
    table.insert(newOrder, insertPos, sourcePetID)
    inVisible[sourcePetID] = true

    if ns.db and type(ns.db.manualQueueOrder) == "table" then
        for _, oldID in ipairs(ns.db.manualQueueOrder) do
            if oldID and not inVisible[oldID] then
                newOrder[#newOrder + 1] = oldID
                inVisible[oldID] = true
            end
        end
    end

    ns.db.manualQueueOrder = newOrder
    ns.db.settings.levelingRule = "MANUAL"

    local team = ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
    if team and team.hasLevelingSlot and not (ns.staging and ns.staging.isDirty) then
        self:AssignTopPetToLevelingSlot()
    end
    return true
end

function ns.Leveling:MovePetInQueue(petID, direction)
    local queue = self:GetQueue()
    local newOrder = {}
    local inVisible = {}
    local targetIdx = nil

    for idx, item in ipairs(queue) do
        newOrder[idx] = item.petID
        inVisible[item.petID] = true
        if item.petID == petID then targetIdx = idx end
    end

    if targetIdx then
        local swapIdx = targetIdx + direction
        if swapIdx >= 1 and swapIdx <= #newOrder then
            newOrder[targetIdx], newOrder[swapIdx] = newOrder[swapIdx], newOrder[targetIdx]
        end
    else
        table.insert(newOrder, 1, petID)
        inVisible[petID] = true
    end

    if ns.db and type(ns.db.manualQueueOrder) == "table" then
        for _, oldID in ipairs(ns.db.manualQueueOrder) do
            if oldID and not inVisible[oldID] then
                newOrder[#newOrder + 1] = oldID
                inVisible[oldID] = true
            end
        end
    end

    ns.db.manualQueueOrder = newOrder
    ns.db.settings.levelingRule = "MANUAL"
end

function ns.Leveling:RefreshSelectedSlot()
    local team = ns.db and ns.db.teams[ns.db.selectedTeamIdx]
    if team and team.hasLevelingSlot and (not ns.staging.isDirty or self:GetManualQueueCount() == 0) then
        self:AssignTopPetToLevelingSlot()
    end
end

function ns.Leveling:CaptureSlotFallback(team, slot, fromSaved)
    local petID, a1, a2, a3
    if fromSaved then
        petID = team.pets and team.pets[slot]
        local abilities = team.abilities and team.abilities[slot]
        if abilities then a1, a2, a3 = unpack(abilities) end
    else
        petID, a1, a2, a3 = C_PetJournal.GetPetLoadOutInfo(slot)
    end
    local speciesID = petID and petID ~= "LEVELING" and C_PetJournal.GetPetInfoByPetID(petID)
    team.levelingFallbacks = team.levelingFallbacks or {}
    team.levelingFallbacks[slot] = {
        petID = speciesID and petID or nil,
        speciesID = speciesID or 0,
        abilities = {a1 or 0, a2 or 0, a3 or 0},
    }
end

function ns.Leveling:GetSlotFallback(team, slot, usedPets, fallback)
    fallback = fallback or ns:GetSavedSlotFallback(team, slot)
    if not fallback then
        -- Legacy teams may still have an ordinary pet recorded in the slot.
        local saved = team.pets and team.pets[slot]
        if saved and saved ~= "LEVELING" then
            fallback = { petID = saved, speciesID = team.speciesLoadout and team.speciesLoadout[slot],
                abilities = team.abilities and team.abilities[slot] }
        else
            return nil
        end
    end
    local petID = fallback.petID
    if petID and C_PetJournal.GetPetInfoByPetID(petID) and not (usedPets and usedPets[petID]) then
        return petID, fallback.abilities
    end
    if (fallback.speciesID or 0) > 0 then
        return ns.AutoRouting:FindAnyCollectedPetForSpecies(fallback.speciesID, usedPets), fallback.abilities
    end
end

local function CollectTargetTeamPets(team, reservedPets, reservedSpecies)
    if not team then return reservedPets, reservedSpecies end
    local route = ns:FindRouteContainingTeam(team.name)
    if not route and ((tonumber(team.npcID) or 0) > 0 or (team.npcName and team.npcName ~= "")) then
        route = ns:FindExistingRouteForNPC(team.npcID, team.npcName)
    end
    local function AddTeamPets(t)
        if not t then return end
        for s = 1, 3 do
            if not ns:IsLevelingSlot(t, s) and not (t.randomSlots and t.randomSlots[s] ~= nil) then
                local pid = t.pets and t.pets[s]
                if pid and type(pid) == "string" and pid ~= "LEVELING" and not string.find(pid, "^RANDOM:") then
                    if reservedPets then reservedPets[pid] = true end
                    if reservedSpecies then
                        local sp = C_PetJournal.GetPetInfoByPetID(pid)
                        if sp and sp > 0 then reservedSpecies[sp] = true end
                    end
                end
                local spID = t.speciesLoadout and tonumber(t.speciesLoadout[s]) or 0
                if spID > 0 and reservedSpecies then
                    reservedSpecies[spID] = true
                end
            end
            local backups = t.slotBackups and t.slotBackups[s]
            if backups then
                for _, entry in ipairs(backups) do
                    if entry.petID and reservedPets then reservedPets[entry.petID] = true end
                    if entry.speciesID and entry.speciesID > 0 and reservedSpecies then
                        reservedSpecies[entry.speciesID] = true
                    end
                end
            end
        end
    end
    if route and route.teams and #route.teams > 0 then
        for _, tName in ipairs(route.teams) do
            local member = ns.AutoRouting and ns.AutoRouting.FindTeamByName and ns.AutoRouting:FindTeamByName(tName)
            if member then AddTeamPets(member) end
        end
    else
        AddTeamPets(team)
    end
    return reservedPets, reservedSpecies
end

local function GetTargetReservedLookup(team, evaluation)
    if not team then return nil, nil end
    if evaluation then
        evaluation._targetReservedByTeam = evaluation._targetReservedByTeam or {}
        local cached = evaluation._targetReservedByTeam[team]
        if cached then
            return cached.pets, cached.species
        end
        local pets, species = {}, {}
        CollectTargetTeamPets(team, pets, species)
        evaluation._targetReservedByTeam[team] = { pets = pets, species = species }
        return pets, species
    end
    local pets, species = {}, {}
    CollectTargetTeamPets(team, pets, species)
    return pets, species
end

local function IsPetReservedByTargetTeams(team, petID, evaluation)
    if not team or not petID then return false end
    local reservedPets, reservedSpecies = GetTargetReservedLookup(team, evaluation)
    if reservedPets and reservedPets[petID] then return true end
    if reservedSpecies then
        local spID = C_PetJournal.GetPetInfoByPetID(petID)
        if spID and reservedSpecies[spID] then return true end
    end
    return false
end

function ns.Leveling:FindRandomAvailablePet(usedPets, requireHealthy, slotTh, evaluation, team)
    local unleveledPick, unleveledCount = nil, 0
    local anyPick, anyCount = nil, 0
    local fallbackUnleveledPick, fallbackUnleveledCount = nil, 0
    local fallbackAnyPick, fallbackAnyCount = nil, 0
    local reservedPets, reservedSpecies = GetTargetReservedLookup(team, evaluation)
    local statCache = evaluation and evaluation._lvStatCache
    if evaluation and not statCache then
        statCache = {}
        evaluation._lvStatCache = statCache
    end

    local function ConsiderPet(petID, lv, spID)
        local hp, maxHp
        if statCache then
            local cached = statCache[petID]
            if cached == false then return end
            if cached then
                hp, maxHp = cached[1], cached[2]
            else
                hp, maxHp = C_PetJournal.GetPetStats(petID)
                if hp and hp > 0 then
                    statCache[petID] = { hp, maxHp }
                else
                    statCache[petID] = false
                    return
                end
            end
        else
            hp, maxHp = C_PetJournal.GetPetStats(petID)
        end
        local ok = requireHealthy and ns:IsPetHealthyForLoadout(hp, maxHp, slotTh)
            or (not requireHealthy and hp and hp > 0)
        if not ok then return end
        local isReserved = (reservedPets and reservedPets[petID])
            or (reservedSpecies and spID and reservedSpecies[spID])
        if isReserved then
            if lv and lv < 25 then
                fallbackUnleveledCount = fallbackUnleveledCount + 1
                if math.random(fallbackUnleveledCount) == 1 then
                    fallbackUnleveledPick = petID
                end
            else
                fallbackAnyCount = fallbackAnyCount + 1
                if math.random(fallbackAnyCount) == 1 then
                    fallbackAnyPick = petID
                end
            end
            return
        end
        if lv and lv < 25 then
            unleveledCount = unleveledCount + 1
            if math.random(unleveledCount) == 1 then
                unleveledPick = petID
            end
        else
            anyCount = anyCount + 1
            if math.random(anyCount) == 1 then
                anyPick = petID
            end
        end
    end

    local cache = ns.GetPetJournalCache and ns:GetPetJournalCache()
    if cache and cache.allCollected and #cache.allCollected > 0 then
        for i = 1, #cache.allCollected do
            local petID = cache.allCollected[i]
            if petID and not (usedPets and usedPets[petID]) then
                local canBattle = not (cache.nonBattle and cache.nonBattle[petID])
                if canBattle then
                    local packed = cache.packedPet and cache.packedPet[petID]
                    local lv = packed and (packed % 64) or 25
                    local spID = packed and ((packed - lv) / 64) or nil
                    ConsiderPet(petID, lv, spID)
                end
            end
        end
    else
        local numPets = (C_PetJournal and C_PetJournal.GetNumPets and C_PetJournal.GetNumPets()) or 0
        for i = 1, numPets do
            local petID, spID, isCollected, _, lv, _, _, _, _, _, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByIndex(i)
            if isCollected and petID and canBattle ~= false and not (usedPets and usedPets[petID]) then
                ConsiderPet(petID, lv, spID)
            end
        end
    end
    return unleveledPick or anyPick or fallbackUnleveledPick or fallbackAnyPick
end

function ns.Leveling:EnsurePetInQueueIfUnleveled(petID)
    if not petID or not ns.db then return false end
    local spID, _, lv = C_PetJournal.GetPetInfoByPetID(petID)
    if not spID or not lv or lv >= 25 then return false end
    ns.db.manualQueueOrder = ns.db.manualQueueOrder or {}
    if not inQueueSet[petID] then
        for i = #ns.db.manualQueueOrder, 1, -1 do
            if ns.db.manualQueueOrder[i] == petID then
                table.remove(ns.db.manualQueueOrder, i)
            end
        end
        table.insert(ns.db.manualQueueOrder, 1, petID)
        inQueueSet[petID] = true
        queueResultRevision = queueResultRevision + 1
    end
    return true
end

function ns.Leveling:RestoreSlotFallback(team, slot, fallback)
    if not team or InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return end
    local used = {}
    for other = 1, 3 do
        if other ~= slot then
            local petID = C_PetJournal.GetPetLoadOutInfo(other)
            if petID then used[petID] = true end
        end
    end
    local slotTh = ns:GetLoadoutThreshold(team, slot)
    local petID, abilities = self:GetSlotFallback(team, slot, used, fallback)
    if petID then
        local hp, maxHp = C_PetJournal.GetPetStats(petID)
        if not hp or hp <= 0 then
            petID, abilities = nil, nil
        end
    end
    local live, a1, a2, a3 = C_PetJournal.GetPetLoadOutInfo(slot)
    if petID then
        if live ~= petID or (abilities and ((abilities[1] or 0) > 0 and a1 ~= abilities[1]
            or (abilities[2] or 0) > 0 and a2 ~= abilities[2]
            or (abilities[3] or 0) > 0 and a3 ~= abilities[3])) then
            ns.AutoRouting:EquipPetAndSyncSkills(slot, petID, abilities)
        end
        return petID
    end
    -- 队列为空且无可用默认宠物时：若当前槽位已有健康且不属于本目标其他队伍的宠物则保留，否则随机填入一只存活可对战宠物
    if live and not used[live] and not IsPetReservedByTargetTeams(team, live) then
        local hp, maxHp = C_PetJournal.GetPetStats(live)
        if ns:IsPetHealthyForLoadout(hp, maxHp, slotTh) then
            self:EnsurePetInQueueIfUnleveled(live)
            return live
        end
    end
    local randomPetID = self:FindRandomAvailablePet(used, true, slotTh, nil, team)
        or self:FindRandomAvailablePet(used, false, slotTh, nil, team)
    if randomPetID then
        self:EnsurePetInQueueIfUnleveled(randomPetID)
        if live ~= randomPetID then
            ns.AutoRouting:EquipPetAndSyncSkills(slot, randomPetID)
        end
        return randomPetID
    end
    return nil
end

-- 当槽位被设为经验槽或点击空经验槽时，自动从图鉴中随机挑选一只存活的未满级可对战宠物加入练级队列并填入槽位
function ns.Leveling:FillRandomUnleveledPetForSlot(customSlot, showFeedback)
    if InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return nil, false end
    local team = ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
    local slot = customSlot or (team and team.levelingSlot) or (ns.db and ns.db.settings and ns.db.settings.levelingSlot) or 2
    self:PruneManualQueue()

    local usedPets = {}
    for s = 1, 3 do
        if s ~= slot then
            local liveID = C_PetJournal and C_PetJournal.GetPetLoadOutInfo and C_PetJournal.GetPetLoadOutInfo(s)
            if liveID then usedPets[liveID] = true end
            local savedID = team and team.pets and team.pets[s]
            if savedID and savedID ~= "LEVELING" then usedPets[savedID] = true end
            local draft = ns.MainFrame and ns.MainFrame.compactDraft
            local draftEntry = draft and draft.slots and draft.slots[s]
            if draftEntry and draftEntry.petID then usedPets[draftEntry.petID] = true end
        end
    end

    local assignedPetID = nil
    local addedRandom = false

    for _, item in ipairs(self:GetQueue()) do
        local pid = item.petID
        if pid and not item.isDead and not usedPets[pid] then
            local hp = C_PetJournal.GetPetStats(pid)
            if hp and hp > 0 then
                assignedPetID = pid
                break
            end
        end
    end

    if not assignedPetID then
        local chosen = self:FindRandomAvailablePet(usedPets, true, nil, nil, team)
            or self:FindRandomAvailablePet(usedPets, false, nil, nil, team)
        if chosen then
            local _, _, chosenLv = C_PetJournal.GetPetInfoByPetID(chosen)
            if chosenLv and chosenLv < 25 then
                ns.db.manualQueueOrder = ns.db.manualQueueOrder or {}
                for i = #ns.db.manualQueueOrder, 1, -1 do
                    if ns.db.manualQueueOrder[i] == chosen then
                        table.remove(ns.db.manualQueueOrder, i)
                    end
                end
                table.insert(ns.db.manualQueueOrder, 1, chosen)
                inQueueSet[chosen] = true
                queueResultRevision = queueResultRevision + 1
            end
            assignedPetID = chosen
            addedRandom = true
        end
    end

    if assignedPetID then
        local draft = ns.MainFrame and ns.MainFrame.compactDraft
        if draft and ns:IsLevelingSlot(draft, slot) then
            local spID = C_PetJournal.GetPetInfoByPetID(assignedPetID)
            local ids = spID and ns:GetSortedPetAbilities(spID)
            if ids then
                draft.slots[slot] = { petID = assignedPetID, abilities = { ids[1] or 0, ids[2] or 0, ids[3] or 0 } }
            end
        else
            local currentPetID = C_PetJournal and C_PetJournal.GetPetLoadOutInfo and C_PetJournal.GetPetLoadOutInfo(slot)
            if currentPetID ~= assignedPetID and ns.AutoRouting and ns.AutoRouting.EquipPetAndSyncSkills then
                ns.AutoRouting:EquipPetAndSyncSkills(slot, assignedPetID)
                C_Timer.After(0.2, function()
                    if ns.RefreshAllUI then ns:RefreshAllUI() end
                end)
            end
        end
        if showFeedback ~= false and ns.ShowUIFeedback then
            ns:ShowUIFeedback(ns:T("已填入随机宠物开启练级队列"))
        end
    end

    return assignedPetID, addedRandom
end

-- 仅遍历手动练级队列选出最高优先级存活宠物，避免扫描整本图鉴。
function ns.Leveling:FindQueuePet(usedPets)
    for _, item in ipairs(self:GetQueue()) do
        local id = item.petID
        if id and not (usedPets and usedPets[id]) then
            local hp = C_PetJournal.GetPetStats(id)
            if hp and hp > 0 then return id end
        end
    end
end

function ns.Leveling:AssignTopPetToLevelingSlot(customSlot)
    if InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return nil end
    local team = ns.db.teams[ns.db.selectedTeamIdx]
    if not customSlot then
        local used, first = {}, nil
        for slot = 1, 3 do
            if not ns:IsLevelingSlot(team, slot) then
                local id = C_PetJournal.GetPetLoadOutInfo(slot)
                if id then used[id] = true end
            end
        end
        for slot = 1, 3 do
            if ns:IsLevelingSlot(team, slot) then
                local id = self:PruneManualQueue() > 0 and self:FindQueuePet(used) or nil
                if id then
                    used[id] = true
                    if C_PetJournal.GetPetLoadOutInfo(slot) ~= id then
                        ns.AutoRouting:EquipPetAndSyncSkills(slot, id)
                    end
                    first = first or id
                elseif self:PruneManualQueue() == 0 then
                    local fallback = self:RestoreSlotFallback(team, slot)
                    if fallback then used[fallback] = true; first = first or fallback end
                end
            end
        end
        return first
    end
    local slot, used = customSlot, {}
    for other = 1, 3 do
        if other ~= slot then
            local live = C_PetJournal.GetPetLoadOutInfo(other)
            if live then used[live] = true end
            local saved = team and team.pets and team.pets[other]
            if saved and saved ~= "LEVELING" then used[saved] = true end
        end
    end
    if self:PruneManualQueue() == 0 then
        if ns:IsLevelingSlot(team, slot) then return self:RestoreSlotFallback(team, slot) end
        return nil
    end
    local id = self:FindQueuePet(used)
    if id and C_PetJournal.GetPetLoadOutInfo(slot) ~= id then ns.AutoRouting:EquipPetAndSyncSkills(slot, id) end
    return id
end

ns._engineParts.GetTargetReservedLookup = GetTargetReservedLookup
ns._engineParts.IsPetReservedByTargetTeams = IsPetReservedByTargetTeams
