local ADDON_NAME, ns = ...
local syncedScriptByTeam = ns._engineParts.syncedScriptByTeam
local GetTargetReservedLookup = ns._engineParts.GetTargetReservedLookup
local IsPetReservedByTargetTeams = ns._engineParts.IsPetReservedByTargetTeams

-- ==================== 3. 目标换队与无目标全天候自动顺延准备引擎 ====================

function ns.AutoRouting:ValidateAbilitiesForSpecies(speciesID, desiredAbilities)
    if not speciesID or speciesID <= 0 then return { 0, 0, 0 } end
    local sortedIDs = ns:GetSortedPetAbilities(speciesID)
    if not sortedIDs or #sortedIDs < 3 then
        return desiredAbilities or { 0, 0, 0 }
    end

    local validated = { 0, 0, 0 }
    for abIdx = 1, 3 do
        local tier1ID = sortedIDs[abIdx] or 0
        local tier2ID = sortedIDs[abIdx + 3] or tier1ID
        local req = desiredAbilities and desiredAbilities[abIdx] or 0

        if req == 1 then
            validated[abIdx] = tier1ID
        elseif req == 2 then
            validated[abIdx] = tier2ID
        elseif req == tier1ID or req == tier2ID then
            validated[abIdx] = req
        else
            validated[abIdx] = tier1ID
        end
    end
    return validated
end

function ns.AutoRouting:RememberSlotSpeciesSkills(slotIndex, speciesID, abilitiesTable)
    if not slotIndex or not speciesID or speciesID <= 0 or not abilitiesTable then return end
    ns.db.slotSpeciesMemory = ns.db.slotSpeciesMemory or { [1] = {}, [2] = {}, [3] = {} }
    ns.db.slotSpeciesMemory[slotIndex] = ns.db.slotSpeciesMemory[slotIndex] or {}
    ns.db.slotSpeciesMemory[slotIndex][speciesID] = self:ValidateAbilitiesForSpecies(speciesID, abilitiesTable)
end

function ns.AutoRouting:FindBestHealthyDuplicate(speciesID, usedPetIDs, thresholdVal, allowInjuredFallback)
    if not speciesID or speciesID <= 0 then return nil end
    thresholdVal = tonumber(thresholdVal) or 0
    usedPetIDs = usedPetIDs or {}

    local cache = ns.GetPetJournalCache and ns:GetPetJournalCache()
    local candidates = cache and cache.bySpecies[speciesID]
    if not candidates or #candidates == 0 then return nil end

    local bestCandidate = nil
    local bestScore = -1

    for i = 1, #candidates do
        local petID = candidates[i]
        if not usedPetIDs[petID] then
            local packed = cache.packedPet[petID]
            local level = packed and (packed % 64) or 1
            local health, maxHealth, _, _, rarity = C_PetJournal.GetPetStats(petID)
            health = health or 0
            maxHealth = (maxHealth and maxHealth > 0) and maxHealth or 100

            local pass = allowInjuredFallback and (health > 0) or ns:IsPetHealthyForLoadout(health, maxHealth, thresholdVal)
            if pass then
                local isFullHP = (health >= maxHealth) and 1 or 0
                local hpPct = (health / maxHealth) * 100
                local score = level * 100000 + isFullHP * 10000 + hpPct * 10 + (rarity or 1)
                if score > bestScore then
                    bestScore = score
                    bestCandidate = petID
                end
            end
        end
    end

    return bestCandidate
end

function ns.AutoRouting:FindAnyCollectedPetForSpecies(speciesID, usedPetIDs)
    if not speciesID or speciesID <= 0 then return nil end
    usedPetIDs = usedPetIDs or {}

    local cache = ns.GetPetJournalCache and ns:GetPetJournalCache()
    local candidates = cache and cache.bySpecies[speciesID]
    if not candidates or #candidates == 0 then return nil end

    local bestCandidate, bestLv = nil, -1
    for i = 1, #candidates do
        local petID = candidates[i]
        if not usedPetIDs[petID] then
            local packed = cache.packedPet[petID]
            local level = packed and (packed % 64) or 1
            if level > bestLv then
                bestLv = level
                bestCandidate = petID
            end
        end
    end
    return bestCandidate
end

local slotEquipTokens = { [1] = 0, [2] = 0, [3] = 0 }
local middleCardsRefreshPending = false
local function ScheduleMiddleCardsRefresh()
    if middleCardsRefreshPending then return end
    middleCardsRefreshPending = true
    C_Timer.After(0.05, function()
        middleCardsRefreshPending = false
        if ns.MainFrame and ns.MainFrame:IsShown() and ns.RefreshMiddleCards then
            ns:RefreshMiddleCards()
        end
    end)
end

function ns.AutoRouting:EquipPetAndSyncSkills(slotIndex, petID, explicitAbilities)
    if not slotIndex or not petID then return end
    if InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return end

    local speciesID = C_PetJournal.GetPetInfoByPetID(petID)
    if not speciesID or speciesID <= 0 then return end

    slotEquipTokens[slotIndex] = (slotEquipTokens[slotIndex] or 0) + 1
    local myToken = slotEquipTokens[slotIndex]

    local rawAbilities = nil
    if explicitAbilities and (explicitAbilities[1] or 0) > 0 then
        rawAbilities = explicitAbilities
    else
        local curTeam = ns.db.teams[ns.db.selectedTeamIdx]
        if not ns.staging.isDirty and curTeam and curTeam.speciesLoadout and curTeam.speciesLoadout[slotIndex] == speciesID and curTeam.abilities and curTeam.abilities[slotIndex] and (curTeam.abilities[slotIndex][1] or 0) > 0 then
            rawAbilities = curTeam.abilities[slotIndex]
        elseif ns.db.slotSpeciesMemory and ns.db.slotSpeciesMemory[slotIndex] and ns.db.slotSpeciesMemory[slotIndex][speciesID] then
            rawAbilities = ns.db.slotSpeciesMemory[slotIndex][speciesID]
        end
    end

    local validAbilities = rawAbilities and self:ValidateAbilitiesForSpecies(speciesID, rawAbilities) or nil

    if C_PetJournal.GetPetLoadOutInfo(slotIndex) ~= petID then
        ns._equippingUntil = GetTime() + 0.55
        C_PetJournal.SetPetLoadOutInfo(slotIndex, petID)
    end

    local function ApplyVerifiedAbilities()
        if slotEquipTokens[slotIndex] ~= myToken then return false end
        if InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return false end
        local changed = false
        local currentSlottedID, ca1, ca2, ca3 = C_PetJournal.GetPetLoadOutInfo(slotIndex)
        if currentSlottedID ~= petID then
            ns._equippingUntil = GetTime() + 0.55
            C_PetJournal.SetPetLoadOutInfo(slotIndex, petID)
            changed = true
        end

        if currentSlottedID ~= petID then
            currentSlottedID, ca1, ca2, ca3 = C_PetJournal.GetPetLoadOutInfo(slotIndex)
            if currentSlottedID ~= petID then return changed end
        end
        if validAbilities then
            local t1, t2, t3 = validAbilities[1], validAbilities[2], validAbilities[3]
            if t1 and t1 > 0 and (ca1 or 0) ~= t1 then ns._equippingUntil = GetTime() + 0.55; C_PetJournal.SetAbility(slotIndex, 1, t1); changed = true end
            if t2 and t2 > 0 and (ca2 or 0) ~= t2 then ns._equippingUntil = GetTime() + 0.55; C_PetJournal.SetAbility(slotIndex, 2, t2); changed = true end
            if t3 and t3 > 0 and (ca3 or 0) ~= t3 then ns._equippingUntil = GetTime() + 0.55; C_PetJournal.SetAbility(slotIndex, 3, t3); changed = true end
            ns.AutoRouting:RememberSlotSpeciesSkills(slotIndex, speciesID, validAbilities)
        elseif ca1 and ca1 > 0 then
            ns.AutoRouting:RememberSlotSpeciesSkills(slotIndex, speciesID, { ca1, ca2 or 0, ca3 or 0 })
        end
        return changed
    end

    ApplyVerifiedAbilities()
    C_Timer.After(0.15, function()
        if slotEquipTokens[slotIndex] == myToken then
            ApplyVerifiedAbilities()
            ScheduleMiddleCardsRefresh()
        end
    end)
    C_Timer.After(0.40, function()
        if slotEquipTokens[slotIndex] == myToken then
            ApplyVerifiedAbilities()
            ScheduleMiddleCardsRefresh()
        end
    end)
end

function ns.AutoRouting:CancelPendingSlotEquip(slot)
    slotEquipTokens[slot] = slotEquipTokens[slot] + 1
end

function ns.AutoRouting:ClearLoadoutSlot(slot)
    local current, _, _, _, locked = C_PetJournal.GetPetLoadOutInfo(slot)
    if not current or locked then return end
    self:CancelPendingSlotEquip(slot)
    ns._equippingUntil = GetTime() + 0.55
    -- Try the empty GUID first and verify before trying nil.
    pcall(C_PetJournal.SetPetLoadOutInfo, slot, "BattlePet-0-000000000000")
    if C_PetJournal.GetPetLoadOutInfo(slot) == current then
        pcall(C_PetJournal.SetPetLoadOutInfo, slot, nil)
    end
end

function ns.AutoRouting:SetManualLoadoutAbility(slot, col, abilityID)
    ns:EnsureTeamBackup()
    ns._equippingUntil = GetTime() + 0.55
    C_PetJournal.SetAbility(slot, col, abilityID)
    if select(col + 1, C_PetJournal.GetPetLoadOutInfo(slot)) ~= abilityID then return false end
    slotEquipTokens[slot] = slotEquipTokens[slot] + 1
    return true
end

function ns.AutoRouting:SwapLoadoutPets(source, target, petID)
    if source == target or InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return false end
    local sourceID, s1, s2, s3, sourceLocked = C_PetJournal.GetPetLoadOutInfo(source)
    local targetID, t1, t2, t3, targetLocked = C_PetJournal.GetPetLoadOutInfo(target)
    if sourceLocked or targetLocked or sourceID ~= petID or targetID == sourceID then return false end

    -- The journal exchanges the two slots when the pet is already slotted.
    ns._equippingUntil = GetTime() + 0.55
    C_PetJournal.SetPetLoadOutInfo(target, sourceID)
    if C_PetJournal.GetPetLoadOutInfo(target) ~= sourceID then return false end

    ns:EnsureTeamBackup()
    ns.staging.isDirty = true
    ns:MarkHomeSlotChanged(source)
    ns:MarkHomeSlotChanged(target)
    local team = ns.db.teams[ns.db.selectedTeamIdx]
    if team then
        local sourceLeveling, targetLeveling = ns:IsLevelingSlot(team, source), ns:IsLevelingSlot(team, target)
        ns:SetLevelingSlot(team, source, false); ns:SetLevelingSlot(team, target, false)
        ns:SetLevelingSlot(team, source, targetLeveling); ns:SetLevelingSlot(team, target, sourceLeveling)
        if team.levelingFallbacks then
            team.levelingFallbacks[source], team.levelingFallbacks[target] = team.levelingFallbacks[target], team.levelingFallbacks[source]
        end
        if team.slotThresholds then
            team.slotThresholds[source], team.slotThresholds[target] = team.slotThresholds[target], team.slotThresholds[source]
        end
        if team.randomSlots then
            team.randomSlots[source], team.randomSlots[target] = team.randomSlots[target], team.randomSlots[source]
        end
    end

    -- Invalidate any pending equip for the source, including when it is now empty.
    slotEquipTokens[source] = slotEquipTokens[source] + 1
    self:EquipPetAndSyncSkills(target, sourceID, { s1, s2, s3 })
    if targetID and C_PetJournal.GetPetLoadOutInfo(source) == targetID then
        self:EquipPetAndSyncSkills(source, targetID, { t1, t2, t3 })
    end
    return true
end

-- Resolve specific families before unrestricted slots so ZR0 cannot take
-- the only pet available for a typed slot.
local function ResolveRandomSlots(team, levelingSlot, usedPets, requireHealthy, selected, evaluation)
    local slots = {}
    selected = selected or {}
    for slot = 1, 3 do
        local family = team.randomSlots and team.randomSlots[slot]
        if family ~= nil and not selected[slot] and not (ns:IsLevelingSlot(team, slot)) then
            slots[#slots + 1] = { index = slot, family = tonumber(family) or 0 }
        end
    end
    if #slots == 0 then return selected end

    table.sort(slots, function(a, b)
        if (a.family == 0) ~= (b.family == 0) then return a.family ~= 0 end
        return a.index < b.index
    end)

    -- One flat snapshot per synchronous evaluation avoids a table per owned pet.
    -- Keep owned-ID order, nil fields and the original reservoir sampling calls.
    -- Each record occupies five slots: ID, family, level, health, maxHealth.
    local candidates = evaluation and evaluation.randomCandidates
    if not candidates then
        candidates = { count = 0 }
        for _, petID in ipairs(C_PetJournal.GetOwnedPetIDs() or {}) do
            local speciesID, _, level, _, _, _, _, _, _, family, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByPetID(petID)
            if speciesID and canBattle then
                local hp, maxHP = C_PetJournal.GetPetStats(petID)
                if hp and hp > 0 then
                    local offset = candidates.count * 5
                    candidates[offset + 1] = petID
                    candidates[offset + 2] = family
                    candidates[offset + 3] = level or 1
                    candidates[offset + 4] = hp
                    candidates[offset + 5] = maxHP
                    candidates.count = candidates.count + 1
                end
            end
        end
        if evaluation then evaluation.randomCandidates = candidates end
    end

    local reservedPets, reservedSpecies = GetTargetReservedLookup(team, evaluation)
    for _, slot in ipairs(slots) do
        local threshold = ns:GetLoadoutThreshold(team, slot.index)
        local bestScore, best, ties = -1, nil, 0
        local fbScore, fbBest, fbTies = -1, nil, 0
        for offset = 1, candidates.count * 5, 5 do
            local petID = candidates[offset]
            if not usedPets[petID] and (slot.family == 0 or candidates[offset + 1] == slot.family) then
                local healthy = ns:IsPetHealthyForLoadout(candidates[offset + 3], candidates[offset + 4], threshold)
                if healthy or not requireHealthy then
                    local score = candidates[offset + 2] * 2 + (healthy and 1 or 0)
                    local spID = reservedSpecies and C_PetJournal.GetPetInfoByPetID(petID) or nil
                    local isReserved = (reservedPets and reservedPets[petID])
                        or (reservedSpecies and spID and reservedSpecies[spID])
                    if isReserved then
                        if score > fbScore then
                            fbScore, fbBest, fbTies = score, petID, 1
                        elseif score == fbScore then
                            fbTies = fbTies + 1
                            if math.random(fbTies) == 1 then fbBest = petID end
                        end
                    else
                        if score > bestScore then
                            bestScore, best, ties = score, petID, 1
                        elseif score == bestScore then
                            ties = ties + 1
                            if math.random(ties) == 1 then best = petID end
                        end
                    end
                end
            end
        end
        best = best or fbBest
        if best then
            selected[slot.index] = best
            usedPets[best] = true
        end
    end
    return selected
end

local scratchUsedPets = {}

function ns.AutoRouting:FindSlotBackup(team, slot, usedPets, threshold, requireHealthy)
    local list = team.slotBackups and team.slotBackups[slot]
    if not list then return nil end
    for _, entry in ipairs(list) do
        local ids, levels = ns:GetSortedPetAbilities(entry.speciesID)
        local function usable(petID)
            if not petID or usedPets[petID] then return false end
            local species, _, level = C_PetJournal.GetPetInfoByPetID(petID)
            if species ~= entry.speciesID then return false end
            local hp, maxHp = C_PetJournal.GetPetStats(petID)
            if not ((requireHealthy and ns:IsPetHealthyForLoadout(hp, maxHp, threshold)) or (not requireHealthy and hp and hp > 0)) then return false end
            for col = 1, 3 do
                local wanted = entry.abilities and entry.abilities[col]
                if wanted and wanted > 0 then
                    local first, second = ids and ids[col], ids and ids[col + 3]
                    local index = wanted == first and col or wanted == second and col + 3 or nil
                    if not index or (levels and levels[index] and (level or 0) < levels[index]) then return false end
                end
            end
            return true
        end
        if usable(entry.petID) then return entry.petID, entry.abilities end
        local cache = ns.GetPetJournalCache and ns:GetPetJournalCache()
        local candidates = cache and cache.bySpecies[entry.speciesID]
        if candidates then
            for i = 1, #candidates do
                if usable(candidates[i]) then return candidates[i], entry.abilities end
            end
        end
    end
end

function ns.AutoRouting:CanTeamFight(team, requireHealthy, evaluation)
    if not team then return false end
    wipe(scratchUsedPets)
    local lvSlot = team.levelingSlot or ns.db.settings.levelingSlot or 2
    local levelingActive = team.hasLevelingSlot and ns.Leveling:GetManualQueueCount() > 0
    local levelingPlan = {}

    for _, slot in ipairs(ns:GetSlotEvaluationOrder(team)) do
        local slotTh = ns:GetLoadoutThreshold(team, slot)

        if ns:IsLevelingSlot(team, slot) then
            if levelingActive then
                local id = ns.Leveling:FindQueuePet(scratchUsedPets)
                if not id then return false, ns:T("经验槽：没有足够的不同存活练级宠物") end
                scratchUsedPets[id] = true
                levelingPlan[slot] = {petID=id}
            else
                local petID, abilities = ns.Leveling:GetSlotFallback(team, slot, scratchUsedPets)
                if petID then
                    local hp, maxHp = C_PetJournal.GetPetStats(petID)
                    local healthy = requireHealthy and ns:IsPetHealthyForLoadout(hp, maxHp, slotTh)
                        or (not requireHealthy and hp and hp > 0)
                    if not healthy then petID, abilities = nil, nil end
                end
                if not petID then
                    local live = C_PetJournal.GetPetLoadOutInfo(slot)
                    local activeTeam = ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
                    local liveFromLevelingSlot = (activeTeam == team) or (activeTeam and ns:IsLevelingSlot(activeTeam, slot))
                    if live and liveFromLevelingSlot and not scratchUsedPets[live]
                        and not IsPetReservedByTargetTeams(team, live, evaluation) then
                        local hp, maxHp = C_PetJournal.GetPetStats(live)
                        if ns:IsPetHealthyForLoadout(hp, maxHp, slotTh) then petID = live end
                    end
                end
                if not petID then
                    petID = ns.Leveling:FindRandomAvailablePet(scratchUsedPets, requireHealthy, slotTh, evaluation, team)
                end
                if not petID then
                    return false, ns:ForumText("经验槽：没有可用的存活宠物", "經驗槽：沒有可用的存活寵物", "Leveling slot: no available living pet")
                end
                scratchUsedPets[petID] = true
                levelingPlan[slot] = {petID=petID, abilities=abilities}
            end
        elseif not (team.randomSlots and team.randomSlots[slot] ~= nil) then
            local savedPetID = team.pets and team.pets[slot]
            local spID = (team.speciesLoadout and team.speciesLoadout[slot]) or 0
            if savedPetID and savedPetID ~= "LEVELING" and spID == 0 then
                spID = C_PetJournal.GetPetInfoByPetID(savedPetID) or 0
            end

            if spID > 0 then
                local slotReady = false
                if savedPetID and savedPetID ~= "LEVELING" and not scratchUsedPets[savedPetID] then
                    local hp, maxHp = C_PetJournal.GetPetStats(savedPetID)
                    if requireHealthy then
                        if ns:IsPetHealthyForLoadout(hp, maxHp, slotTh) then
                            slotReady = true
                            scratchUsedPets[savedPetID] = true
                        end
                    else
                        if hp and hp > 0 then
                            slotReady = true
                            scratchUsedPets[savedPetID] = true
                        end
                    end
                end
                if not slotReady and ns.db.settings.autoSwapHealthyDup ~= false then
                    local dupID = self:FindBestHealthyDuplicate(spID, scratchUsedPets, slotTh, not requireHealthy)
                    if dupID then
                        slotReady = true
                        scratchUsedPets[dupID] = true
                    end
                end
                if not slotReady then
                    local backupID = self:FindSlotBackup(team, slot, scratchUsedPets, slotTh, requireHealthy)
                    if backupID then
                        slotReady = true
                        scratchUsedPets[backupID] = true
                    end
                end
                if not slotReady then
                    return false, string.format(ns:ForumText("%d 号槽：没有符合血量要求的宠物（含备用）", "%d 號欄位：沒有符合血量要求的寵物（含備用）", "Slot %d: no pet meets health requirements, including backups"), slot)
                end
            else
                return false, string.format(ns:ForumText("%d 号槽：未设置宠物", "%d 號欄位：未設定寵物", "Slot %d: no configured pet"), slot)
            end
        end
    end

    if team.randomSlots and next(team.randomSlots) then
        local randomPets = ResolveRandomSlots(team, lvSlot, scratchUsedPets, requireHealthy, nil, evaluation)
        for slot = 1, 3 do
            if team.randomSlots[slot] ~= nil and not (ns:IsLevelingSlot(team, slot)) and not randomPets[slot] then
                return false, ns:ForumText("随机槽：没有符合类型和血量要求的宠物", "隨機欄位：沒有符合類型與血量要求的寵物", "Random slot: no eligible pet of the required type and health")
            end
        end
    end
    if evaluation then
        evaluation.levelingPlans = evaluation.levelingPlans or {}
        evaluation.levelingPlans[team] = levelingPlan
    end
    return true
end

local applyUsedPetsScratch = {}
local teamEquipRevision = 0
local randomPetsByTeam = setmetatable({}, { __mode = "k" })
local randomSlotWarningTeam, randomSlotWarningSlots

function ns.AutoRouting:GetResolvedRandomPet(team, slot)
    local resolved = randomPetsByTeam[team]
    return resolved and resolved[slot]
end

function ns.AutoRouting:ApplyTeamData(team, requireHealthyRandom, evaluation, deferRefresh, restoreOriginal)
    if not team or InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return end

    ns.staging.isDirty = false
    ns.staging.teamBackup = nil
    ns.staging.backupTeamIdx = nil
    ns.staging.manualAbilities = nil
    ns.staging.changedSlots = nil
    ns.staging.backupSlotDefaults = nil
    ns.staging.backupLoadout = nil

    teamEquipRevision = teamEquipRevision + 1
    local revision = teamEquipRevision
    for slot = 1, 3 do
        slotEquipTokens[slot] = slotEquipTokens[slot] + 1
    end
    local plannedPets, plannedAbilities = {}, {}
    wipe(applyUsedPetsScratch)
    local lvSlot = team.levelingSlot or ns.db.settings.levelingSlot or 2
    local restoredLoadout = ns.staging.revertLoadout
    ns.staging.revertLoadout = nil

    if not team.manualAbilities and team.script and team.script ~= "" and team.speciesLoadout and team.abilities and syncedScriptByTeam[team] ~= team.script then
        syncedScriptByTeam[team] = team.script
        local scriptAbSet = nil
        for idStr in string.gmatch(team.script, ":(%d+)%)") do
            local numID = tonumber(idStr)
            if numID then
                if not scriptAbSet then scriptAbSet = {} end
                scriptAbSet[numID] = true
            end
        end
        if scriptAbSet then
            for s = 1, 3 do
                local spID = team.speciesLoadout[s]
                if spID and spID > 0 then
                    local sortedIDs = ns:GetSortedPetAbilities(spID)
                    if sortedIDs and #sortedIDs >= 6 then
                        team.abilities[s] = self:ValidateAbilitiesForSpecies(spID, team.abilities[s])
                        for abIdx = 1, 3 do
                            local t1 = sortedIDs[abIdx]
                            local t2 = sortedIDs[abIdx + 3]
                            if scriptAbSet[t2] and not scriptAbSet[t1] then
                                team.abilities[s][abIdx] = t2
                            elseif scriptAbSet[t1] and not scriptAbSet[t2] then
                                team.abilities[s][abIdx] = t1
                            end
                        end
                    end
                end
            end
        end
    end

    for slot = 1, 3 do
        local slotTh = ns:GetLoadoutThreshold(team, slot)
        if ns:IsLevelingSlot(team, slot) then
            -- Reserve ordinary and random pets before planning leveling slots.
        elseif not (team.randomSlots and team.randomSlots[slot] ~= nil) then
            local savedPetID = team.pets and team.pets[slot]
            local targetSpeciesID = (team.speciesLoadout and team.speciesLoadout[slot]) or 0
            if savedPetID and savedPetID ~= "LEVELING" and targetSpeciesID == 0 then
                targetSpeciesID = C_PetJournal.GetPetInfoByPetID(savedPetID) or 0
            end

            local finalPetID = nil

            if restoreOriginal and savedPetID and savedPetID ~= "LEVELING" and not applyUsedPetsScratch[savedPetID]
                and C_PetJournal.GetPetInfoByPetID(savedPetID) == targetSpeciesID then
                finalPetID = savedPetID
            end

            if not finalPetID and savedPetID and savedPetID ~= "LEVELING" and not applyUsedPetsScratch[savedPetID] then
                local hp, maxHp = C_PetJournal.GetPetStats(savedPetID)
                if hp and hp > 0 then
                    if ns.db.settings.autoSwapHealthyDup == false or ns:IsPetHealthyForLoadout(hp, maxHp, slotTh) then
                        finalPetID = savedPetID
                    end
                end
            end

            if not finalPetID and targetSpeciesID > 0 then
                finalPetID = self:FindBestHealthyDuplicate(targetSpeciesID, applyUsedPetsScratch, slotTh, false)

                if not finalPetID then
                    finalPetID, plannedAbilities[slot] = self:FindSlotBackup(team, slot, applyUsedPetsScratch, slotTh, true)
                end

                if not finalPetID then
                    if savedPetID and savedPetID ~= "LEVELING" and not applyUsedPetsScratch[savedPetID] then
                        local hp = C_PetJournal.GetPetStats(savedPetID)
                        if hp and hp > 0 then
                            finalPetID = savedPetID
                        end
                    end
                end
                if not finalPetID then
                    finalPetID = self:FindBestHealthyDuplicate(targetSpeciesID, applyUsedPetsScratch, slotTh, true)
                end
                if not finalPetID then
                    finalPetID, plannedAbilities[slot] = self:FindSlotBackup(team, slot, applyUsedPetsScratch, slotTh, false)
                end
                if not finalPetID then
                    finalPetID = self:FindAnyCollectedPetForSpecies(targetSpeciesID, applyUsedPetsScratch)
                end
            end

            if not finalPetID and savedPetID and savedPetID ~= "LEVELING" and C_PetJournal.GetPetInfoByPetID(savedPetID) then
                finalPetID = savedPetID
            end

            if finalPetID then
                applyUsedPetsScratch[finalPetID] = true
                plannedPets[slot] = finalPetID
            end
        end
    end

    evaluation = evaluation or {}
    local randomPets = ResolveRandomSlots(team, lvSlot, applyUsedPetsScratch, requireHealthyRandom, nil, evaluation)
    if requireHealthyRandom then
        -- A queue pet may have taken a candidate between the readiness check and loading.
        for slot = 1, 3 do
            if team.randomSlots and team.randomSlots[slot] ~= nil and not randomPets[slot]
                and not (ns:IsLevelingSlot(team, slot)) then
                randomPets = ResolveRandomSlots(team, lvSlot, applyUsedPetsScratch, false, randomPets, evaluation)
                break
            end
        end
    end
    randomPetsByTeam[team] = randomPets
    local levelingPlan = evaluation.levelingPlans and evaluation.levelingPlans[team]
    local queueActive = ns.Leveling:GetManualQueueCount() > 0
    for slot = 1, 3 do
        if ns:IsLevelingSlot(team, slot) then
            local id, abilities
            local planned = levelingPlan and levelingPlan[slot]
            if planned and not applyUsedPetsScratch[planned.petID] then
                id, abilities = planned.petID, planned.abilities
            elseif queueActive then
                id = ns.Leveling:FindQueuePet(applyUsedPetsScratch)
            else
                local slotTh = ns:GetLoadoutThreshold(team, slot)
                id, abilities = ns.Leveling:GetSlotFallback(team, slot, applyUsedPetsScratch)
                if id then
                    local fHp, fMaxHp = C_PetJournal.GetPetStats(id)
                    local fallbackOk = (requireHealthyRandom and ns:IsPetHealthyForLoadout(fHp, fMaxHp, slotTh))
                        or (not requireHealthyRandom and fHp and fHp > 0)
                    if not fallbackOk then
                        id, abilities = nil, nil
                    end
                end
                if not id then
                    id = ns.Leveling:FindRandomAvailablePet(applyUsedPetsScratch, true, slotTh, evaluation, team)
                        or ns.Leveling:FindRandomAvailablePet(applyUsedPetsScratch, false, slotTh, evaluation, team)
                end
            end
            plannedPets[slot], plannedAbilities[slot] = id, abilities
            if id then applyUsedPetsScratch[id] = true end
        end
    end
    local canSeedQueue = not queueActive
    for slot = 1, 3 do
        if ns:IsLevelingSlot(team, slot) then
            local id = plannedPets[slot]
            local level
            if id then
                local _, _, petLevel = C_PetJournal.GetPetInfoByPetID(id)
                level = petLevel
            end
            if not level or level >= 25 then canSeedQueue = false end
        end
    end
    if canSeedQueue then
        for slot = 1, 3 do
            if ns:IsLevelingSlot(team, slot) and plannedPets[slot] then
                ns.Leveling:EnsurePetInQueueIfUnleveled(plannedPets[slot])
            end
        end
    end
    local missingRandomSlots = {}
    for slot = 1, 3 do
        local randomSlot = team.randomSlots and team.randomSlots[slot] ~= nil and not (ns:IsLevelingSlot(team, slot))
        local petID = randomSlot and randomPets[slot] or plannedPets[slot]
        local restored = restoredLoadout and restoredLoadout[slot]
        local leveling = ns:IsLevelingSlot(team, slot)
        if restored and not leveling then petID = restored.petID end
        if petID then
            local abilities = restored and restored.abilities or plannedAbilities[slot] or not randomSlot and team.abilities and team.abilities[slot] or nil
            if slot == 1 then
                self:EquipPetAndSyncSkills(slot, petID, abilities)
            else
                local expectedToken = slotEquipTokens[slot]
                C_Timer.After((slot - 1) * 0.06, function()
                    if revision == teamEquipRevision and slotEquipTokens[slot] == expectedToken then
                        self:EquipPetAndSyncSkills(slot, petID, abilities)
                        ScheduleMiddleCardsRefresh()
                    end
                end)
            end
        elseif leveling and ns.Leveling:GetManualQueueCount() > 0 then
            self:ClearLoadoutSlot(slot)
        elseif randomSlot then
            missingRandomSlots[#missingRandomSlots + 1] = slot
        elseif (team.explicitSlots or restored) and not leveling then
            self:ClearLoadoutSlot(slot)
        end
    end
    local missingSlots = table.concat(missingRandomSlots, ", ")
    if missingSlots ~= "" and (randomSlotWarningTeam ~= team or randomSlotWarningSlots ~= missingSlots) then
        ns:PrintError(ns:TF("随机槽位 %s 没有符合类型的可用存活宠物。", missingSlots))
    end
    randomSlotWarningTeam = missingSlots ~= "" and team or nil
    randomSlotWarningSlots = missingSlots

    if not deferRefresh and ns.RefreshAllUI then ns:RefreshAllUI() end
end

local function GetEquipRevision() return teamEquipRevision end

ns._engineParts.GetEquipRevision = GetEquipRevision
