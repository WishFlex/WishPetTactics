local ADDON_NAME, ns = ...

-- ==================== 0. 极轻量图鉴缓存（整数位打包 + Breed 缓存 + 表池复用） ====================
ns._petCache = nil
ns._petCacheDirty = true
ns._petJournalRevision = 0
ns._petListResultRevision = 0

function ns:InvalidatePetListResults()
    self._petListResultRevision = (self._petListResultRevision or 0) + 1
end
ns._speciesMetaCache = {}
local speciesListPool = {}
local journalEntryPool = {}

ns._teamTreeRevision = 0
function ns:BumpTeamTreeRevision()
    self._teamTreeRevision = (self._teamTreeRevision or 0) + 1
    if ns.TeamMatrixModal then
        ns.TeamMatrixModal._treeDirty = true
    end
end

function ns:InvalidatePetAndTeamCache()
    self._petCacheDirty = true
    self._petJournalRevision = self._petJournalRevision + 1
    self:BumpTeamTreeRevision()
end

function ns:GetPetJournalCache()
    local cache = self._petCache
    if not self._petCacheDirty and cache then
        return cache
    end

    if not cache then
        cache = {
            bySpecies      = {}, -- speciesID -> { petID1, petID2, ... }（池化复用数组）
            maxLvBySpecies = {}, -- speciesID -> 已收集同物种最高等级
            collected      = {}, -- speciesID -> boolean
            packedPet      = {}, -- petID -> (speciesID * 64 + level) 零表分配整数打包
            customNames    = {}, -- petID -> customName（仅改名宠物存入）
            breeds         = {}, -- petID -> breed 字符串缓存（避免每次筛选重复计算）
            entries        = {}, -- 池化复用的可对战宠物列表（供 SearchFilter 直接遍历，避免二次 C API 扫描）
            entryCount     = 0,
        }
        self._petCache = cache
    else
        for spID, list in pairs(cache.bySpecies) do
            wipe(list)
            speciesListPool[spID] = list
            cache.bySpecies[spID] = nil
        end
        wipe(cache.maxLvBySpecies)
        wipe(cache.collected)
        wipe(cache.packedPet)
        wipe(cache.customNames)
        wipe(cache.breeds)
    end

    local entries = cache.entries
    local entryCount = 0

    -- The indexed journal reflects Blizzard's search and filters. Read a full
    -- snapshot, then restore the player's settings before using our own filters.
    local journal = C_PetJournal
    local restore = {}
    local function EnableFilter(get, set, id)
        if get and set and id ~= nil and get(id) == false then
            restore[#restore + 1] = function() set(id, false) end
            set(id, true)
        end
    end
    local previousSuppression = self._suppressJournalFilterEvent
    self._suppressJournalFilterEvent = true
    local ok, scanError = pcall(function()
        if journal.GetSearchFilter and journal.SetSearchFilter and journal.ClearSearchFilter then
            local search = journal.GetSearchFilter()
            if search and search ~= "" then
                restore[#restore + 1] = function() journal.SetSearchFilter(search) end
                journal.ClearSearchFilter()
            end
        end
        EnableFilter(journal.IsFilterChecked, journal.SetFilterChecked, LE_PET_JOURNAL_FILTER_COLLECTED)
        EnableFilter(journal.IsFilterChecked, journal.SetFilterChecked, LE_PET_JOURNAL_FILTER_NOT_COLLECTED)
        EnableFilter(journal.IsFilterChecked, journal.SetFilterChecked, LE_PET_JOURNAL_FILTER_TYPE_BATTLE_PETS)
        for i = 1, (journal.GetNumPetTypes and journal.GetNumPetTypes() or 10) do
            EnableFilter(journal.IsPetTypeChecked, journal.SetPetTypeFilter, i)
        end
        for i = 1, (journal.GetNumPetSources and journal.GetNumPetSources() or 0) do
            EnableFilter(journal.IsPetSourceChecked, journal.SetPetSourceChecked, i)
        end

        local numPets = C_PetJournal.GetNumPets() or 0
        for i = 1, numPets do
            local petID, speciesID, isCollected, customName, level, isFavorite, _, speciesName, icon, petType, _, sourceText, _, _, canBattle, isTradable = C_PetJournal.GetPetInfoByIndex(i)
            if speciesID and canBattle then
                entryCount = entryCount + 1
                local entry = journalEntryPool[entryCount]
                if not entry then
                    entry = {}
                    journalEntryPool[entryCount] = entry
                end
                entry.petID       = petID
                entry.speciesID   = speciesID
                entry.isCollected = isCollected and true or false
                entry.customName  = customName
                entry.level       = level or 1
                entry.isFavorite  = isFavorite and true or false
                entry.speciesName = speciesName
                entry.icon        = icon
                entry.petType     = petType or 1
                entry.sourceText  = sourceText or ""
                entry.isTradable  = isTradable and true or false
                entry._statsLoaded = false
                entries[entryCount] = entry

                if isCollected and petID then
                    local lv = math.min(63, math.max(1, level or 1))
                    cache.collected[speciesID] = true
                    if lv > (cache.maxLvBySpecies[speciesID] or 0) then
                        cache.maxLvBySpecies[speciesID] = lv
                    end

                    local list = cache.bySpecies[speciesID]
                    if not list then
                        list = speciesListPool[speciesID]
                        if not list then
                            list = {}
                            speciesListPool[speciesID] = list
                        end
                        cache.bySpecies[speciesID] = list
                    end
                    list[#list + 1] = petID

                    cache.packedPet[petID] = speciesID * 64 + lv
                    if customName and customName ~= "" then
                        cache.customNames[petID] = customName
                    end
                end
            end
        end

    end)
    for i = #restore, 1, -1 do
        local restored, restoreError = pcall(restore[i])
        if not restored and ok then
            ok, scanError = false, restoreError
        end
    end
    self._suppressJournalFilterEvent = previousSuppression
    if not ok then error(scanError, 0) end

    -- 兜底补齐：利用不受暴雪筛选器影响的 GetOwnedPetIDs() 补录所有遗漏的已拥有宠物
    if C_PetJournal and C_PetJournal.GetOwnedPetIDs then
        local ownedIDs = C_PetJournal.GetOwnedPetIDs()
        if ownedIDs then
            for i = 1, #ownedIDs do
                local petID = ownedIDs[i]
                if petID and not cache.packedPet[petID] then
                    local speciesID, customName, level, _, _, _, isFavorite, speciesName, icon, petType, _, sourceText, _, _, canBattle, isTradable = C_PetJournal.GetPetInfoByPetID(petID)
                    if speciesID and canBattle then
                        entryCount = entryCount + 1
                        local entry = journalEntryPool[entryCount]
                        if not entry then
                            entry = {}
                            journalEntryPool[entryCount] = entry
                        end
                        entry.petID        = petID
                        entry.speciesID    = speciesID
                        entry.isCollected  = true
                        entry.customName   = customName
                        entry.level        = level or 1
                        entry.isFavorite   = isFavorite and true or false
                        entry.speciesName  = speciesName
                        entry.icon         = icon
                        entry.petType      = petType or 1
                        entry.sourceText   = sourceText or ""
                        entry.isTradable   = isTradable and true or false
                        entry._statsLoaded = false
                        entries[entryCount] = entry

                        local lv = math.min(63, math.max(1, level or 1))
                        cache.collected[speciesID] = true
                        if lv > (cache.maxLvBySpecies[speciesID] or 0) then
                            cache.maxLvBySpecies[speciesID] = lv
                        end
                        local list = cache.bySpecies[speciesID]
                        if not list then
                            list = speciesListPool[speciesID]
                            if not list then
                                list = {}
                                speciesListPool[speciesID] = list
                            end
                            cache.bySpecies[speciesID] = list
                        end
                        list[#list + 1] = petID
                        cache.packedPet[petID] = speciesID * 64 + lv
                        if customName and customName ~= "" then
                            cache.customNames[petID] = customName
                        end
                    end
                end
            end
        end
    end

    for k = entryCount + 1, #entries do
        entries[k] = nil
    end
    cache.entryCount = entryCount

    if entryCount > 0 then
        self._petCacheDirty = false

        -- 每次登录图鉴就绪后执行一次原地瘦身：清理已满 25 级/已放生的队列项与失效对话映射
        if not self._svPrunedOnce and ns.db then
            self._svPrunedOnce = true
            local order = ns.db.manualQueueOrder
            if type(order) == "table" and #order > 0 then
                local seen = {}
                local writeIdx = 0
                for readIdx = 1, #order do
                    local pid = order[readIdx]
                    if type(pid) == "string" and not seen[pid] then
                        local spID, _, pLv = C_PetJournal.GetPetInfoByPetID(pid)
                        if spID and (pLv or 1) < 25 then
                            seen[pid] = true
                            writeIdx = writeIdx + 1
                            order[writeIdx] = pid
                        end
                    end
                end
                for k = writeIdx + 1, #order do
                    order[k] = nil
                end
            end
            if type(ns.db.gossipRouteMap) == "table" and type(ns.db.routeMappings) == "table" then
                for optID, rKey in pairs(ns.db.gossipRouteMap) do
                    if not ns.db.routeMappings[rKey] then
                        ns.db.gossipRouteMap[optID] = nil
                    end
                end
            end
        end
    end
    return cache
end

function ns:GetSpeciesMeta(speciesID)
    speciesID = tonumber(speciesID) or 0
    if speciesID <= 0 then return nil end
    local meta = self._speciesMetaCache[speciesID]
    if meta then return meta end

    local spName, spIcon, petType = C_PetJournal.GetPetInfoBySpeciesID(speciesID)
    if spName then
        meta = {
            name    = spName,
            icon    = spIcon or "Interface\\Icons\\INV_Misc_QuestionMark",
            petType = petType or 1,
        }
        self._speciesMetaCache[speciesID] = meta
        return meta
    end
    return {
        name    = self:T("未知宠物") .. " #" .. speciesID,
        icon    = "Interface\\Icons\\INV_Misc_QuestionMark",
        petType = 1,
    }
end

function ns:IsSpeciesCollected(speciesID)
    speciesID = tonumber(speciesID) or 0
    if speciesID <= 0 then return true end
    local cache = self:GetPetJournalCache()
    local cachedOwned = cache.collected[speciesID]
    if cachedOwned ~= nil then
        return cachedOwned
    end
    local numCollected = C_PetJournal.GetNumCollectedInfo(speciesID)
    local owned = (numCollected and numCollected > 0) and true or false
    cache.collected[speciesID] = owned
    return owned
end

local EMPTY_READONLY_TABLE = {}
local CLEAN_AUDIT_RESULT = {
    hasMissing    = false,
    missingList   = EMPTY_READONLY_TABLE,
    hasUnderLv    = false,
    underLvList   = EMPTY_READONLY_TABLE,
    underLvBySlot = EMPTY_READONLY_TABLE,
}

-- 单次遍历 3 个槽位：正常队伍零表分配短路返回 CLEAN_AUDIT_RESULT，且按图鉴版本号缓存结果
function ns:AuditTeamPets(team)
    if not team then
        return CLEAN_AUDIT_RESULT
    end

    local cache = self:GetPetJournalCache()
    local lvSlot = team.levelingSlot or (ns.db and ns.db.settings and ns.db.settings.levelingSlot) or 2
    local effLv = 0
    for slot = 1, 3 do if self:IsLevelingSlot(team, slot) then effLv = effLv + 2 ^ slot end end
    local p1 = team.pets and team.pets[1] or ""
    local p2 = team.pets and team.pets[2] or ""
    local p3 = team.pets and team.pets[3] or ""
    local s1 = team.speciesLoadout and team.speciesLoadout[1] or 0
    local s2 = team.speciesLoadout and team.speciesLoadout[2] or 0
    local s3 = team.speciesLoadout and team.speciesLoadout[3] or 0
    if team._auditResult
        and team._auditRev == self._petJournalRevision
        and team._auditLv == effLv
        and team._auditP1 == p1 and team._auditP2 == p2 and team._auditP3 == p3
        and team._auditS1 == s1 and team._auditS2 == s2 and team._auditS3 == s3 then
        return team._auditResult
    end
    local missingList, underLvList, underLvBySlot = nil, nil, nil

    for s = 1, 3 do
        local isLv = ns:IsLevelingSlot(team, s)
        local isRandom = team.randomSlots and team.randomSlots[s] ~= nil

        if not isLv and not isRandom then
            local rawPetID = nil
            if team.pets and type(team.pets[s]) == "string" and team.pets[s] ~= "LEVELING" and not string.find(team.pets[s], "^RANDOM:") then
                rawPetID = team.pets[s]
            end
            local spID = (team.speciesLoadout and tonumber(team.speciesLoadout[s])) or 0

            local petSpID, petLv = nil, nil
            local packed = rawPetID and cache.packedPet[rawPetID] or nil
            if packed then
                petLv = packed % 64
                petSpID = (packed - petLv) / 64
            elseif rawPetID then
                local realSpID, customName, pLv = C_PetJournal.GetPetInfoByPetID(rawPetID)
                if realSpID then
                    petSpID = realSpID
                    petLv = math.min(63, math.max(1, pLv or 1))
                    cache.packedPet[rawPetID] = petSpID * 64 + petLv
                    if customName and customName ~= "" then
                        cache.customNames[rawPetID] = customName
                    end
                end
            end

            if spID == 0 and petSpID then
                spID = petSpID
            end

            if spID > 0 then
                if not self:IsSpeciesCollected(spID) then
                    local meta = self:GetSpeciesMeta(spID)
                    local _, _, _, _, sourceText, description, isWild, _, isTradeable, _, _, displayID = C_PetJournal.GetPetInfoBySpeciesID(spID)
                    if not missingList then missingList = {} end
                    missingList[#missingList + 1] = {
                        slot        = s,
                        speciesID   = spID,
                        name        = meta.name,
                        icon        = meta.icon,
                        petType     = meta.petType,
                        displayID   = displayID or 0,
                        sourceText  = sourceText or "",
                        description = description or "",
                        isWild      = isWild and true or false,
                        isTradeable = isTradeable and true or false,
                    }
                else
                    local checkLv = nil
                    if petLv and (spID == 0 or petSpID == spID) then
                        checkLv = petLv
                    elseif cache.maxLvBySpecies[spID] ~= nil then
                        checkLv = cache.maxLvBySpecies[spID]
                    end

                    if checkLv and checkLv < 25 then
                        local checkName = (rawPetID and cache.customNames[rawPetID]) or nil
                        if not checkName then
                            local meta = self:GetSpeciesMeta(spID)
                            checkName = meta and meta.name
                        end
                        if not underLvList then
                            underLvList = {}
                            underLvBySlot = {}
                        end
                        underLvList[#underLvList + 1] = {
                            slot      = s,
                            speciesID = spID,
                            level     = checkLv,
                            name      = checkName or (self:T("未知宠物") .. " #" .. spID),
                        }
                        underLvBySlot[s] = checkLv
                    end
                end
            end
        end
    end

    local result
    if not missingList and not underLvList then
        result = CLEAN_AUDIT_RESULT
    else
        result = {
            hasMissing    = (missingList ~= nil),
            missingList   = missingList or EMPTY_READONLY_TABLE,
            hasUnderLv    = (underLvList ~= nil),
            underLvList   = underLvList or EMPTY_READONLY_TABLE,
            underLvBySlot = underLvBySlot or EMPTY_READONLY_TABLE,
        }
    end
    team._auditRev = self._petJournalRevision
    team._auditLv  = effLv
    team._auditP1, team._auditP2, team._auditP3 = p1, p2, p3
    team._auditS1, team._auditS2, team._auditS3 = s1, s2, s3
    team._auditResult = result
    return result
end

function ns:CheckTeamMissingPets(team)
    local audit = self:AuditTeamPets(team)
    return audit.hasMissing, audit.missingList
end

function ns:CheckTeamUnderleveledPets(team)
    local audit = self:AuditTeamPets(team)
    return audit.hasUnderLv, audit.underLvList, audit.underLvBySlot
end

function ns:CollectMissingPetsForTeams(teamsList)
    local report = {}
    local uniqueSpecies = {}
    local uniqueCount = 0

    for _, team in ipairs(teamsList or {}) do
        local hasMissing, mList = self:CheckTeamMissingPets(team)
        if hasMissing then
            table.insert(report, {
                teamName = team.name or self:T("未命名队伍"),
                group    = team.group or "未分组队伍",
                teamRef  = team,
                missing  = mList,
            })
            for _, m in ipairs(mList) do
                if not uniqueSpecies[m.speciesID] then
                    uniqueSpecies[m.speciesID] = m
                    uniqueCount = uniqueCount + 1
                end
            end
        end
    end

    return report, uniqueCount
end
