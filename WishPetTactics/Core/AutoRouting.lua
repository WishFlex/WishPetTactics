local ADDON_NAME, ns = ...
local IsPetReservedByTargetTeams = ns._engineParts.IsPetReservedByTargetTeams
local IsInRestrictedCombatInstance = ns._engineParts.IsInRestrictedCombatInstance
local GetEquipRevision = ns._engineParts.GetEquipRevision

-- O(1) 队伍名称索引与未绑定队伍基底名索引，配合脏标记彻底消除切目标全表扫描
local syncRouteByID        = {}
local syncRouteByNameLower = {}
local syncValidTeams       = {}
local syncTeamIdxByName    = {}
local unboundTeamsByBase   = {}
local unboundListPool      = {} -- bounded free-list, never keyed by historical names
local MAX_UNBOUND_FREE_LISTS = 32

function ns.AutoRouting:FindTeamByName(teamName)
    if not teamName or teamName == "" or not ns.db or not ns.db.teams then return nil, nil end
    local cachedIdx = syncTeamIdxByName[teamName]
    if cachedIdx then
        local t = ns.db.teams[cachedIdx]
        if t and t.name == teamName then
            return t, cachedIdx
        end
    end
    for idx, team in ipairs(ns.db.teams) do
        if team.name == teamName then
            syncTeamIdxByName[teamName] = idx
            return team, idx
        end
    end
    return nil, nil
end

function ns.AutoRouting:FindRouteForTarget(npcID, npcName)
    npcID = (not ns:IsSecretValue(npcID)) and tonumber(npcID) or nil
    npcName = (not ns:IsSecretValue(npcName) and type(npcName) == "string") and strtrim(npcName) or nil
    if (not npcID or npcID <= 0) and (not npcName or npcName == "") then
        return nil, nil
    end

    self:SyncTargetGroups()
    local route, key = ns:FindExistingRouteForNPC(npcID, npcName)

    if not route and npcName and npcName ~= "" then
        local targetBase = strlower(ns:ExtractBaseTargetName(npcName))
        local unboundMatches = (targetBase ~= "") and unboundTeamsByBase[targetBase] or nil
        if unboundMatches and #unboundMatches > 0 then
            local matchedCopy = {}
            for i = 1, #unboundMatches do
                matchedCopy[i] = unboundMatches[i]
            end
            local resolvedID = npcID or 0
            key = (resolvedID > 0) and tostring(resolvedID) or npcName
            route = {
                npcID = resolvedID,
                npcName = npcName,
                teamName = matchedCopy[1],
                teams = matchedCopy,
                gossipIndex = 1,
                reviveLoadTeam1 = true,
            }
            ns.db.routeMappings = ns.db.routeMappings or {}
            ns.db.routeMappings[key] = route
            ns:MarkRoutesDirty()
            ns:RegisterRouteInIndex(key, route)
        end
    end

    if route then
        local updatedMeta = false
        if npcID and npcID > 0 and (not route.npcID or route.npcID == 0) then
            route.npcID = npcID
            updatedMeta = true
        end
        if npcName and npcName ~= "" and (not route.npcName or route.npcName == "" or route.npcName == tostring(route.npcID)) then
            route.npcName = npcName
            updatedMeta = true
        end
        if updatedMeta then
            ns:RegisterRouteInIndex(key, route)
        end
        ns.db.lastActiveRouteKey = key
    end
    return route, key
end

local lastScenarioSig

local function IndexSingleRoute(rKey, route)
    local rID = tonumber(route.npcID) or tonumber(rKey) or 0
    if rID > 0 and not syncRouteByID[rID] then
        syncRouteByID[rID] = route
    end
    local kLower = strlower(tostring(rKey))
    if kLower ~= "" and not syncRouteByNameLower[kLower] then
        syncRouteByNameLower[kLower] = route
    end
    if route.npcName and route.npcName ~= "" then
        local nLower = strlower(strtrim(route.npcName))
        local bLower = strlower(ns:ExtractBaseTargetName(route.npcName))
        if nLower ~= "" and not syncRouteByNameLower[nLower] then
            syncRouteByNameLower[nLower] = route
        end
        if bLower ~= "" and not syncRouteByNameLower[bLower] then
            syncRouteByNameLower[bLower] = route
        end
    end
end

function ns.AutoRouting:SyncTargetGroups()
    if not ns.db then return end
    ns.db.routeMappings = ns.db.routeMappings or {}

    local teamCount = ns.db.teams and #ns.db.teams or 0
    if not ns._routesDirty and ns._lastSyncedTeamCount == teamCount then
        return
    end

    lastScenarioSig = nil
    wipe(syncRouteByID)
    wipe(syncRouteByNameLower)
    wipe(syncValidTeams)
    wipe(syncTeamIdxByName)
    for k, list in pairs(unboundTeamsByBase) do
        wipe(list)
        if #unboundListPool < MAX_UNBOUND_FREE_LISTS then
            unboundListPool[#unboundListPool + 1] = list
        end
        unboundTeamsByBase[k] = nil
    end

    for rKey, route in pairs(ns.db.routeMappings) do
        IndexSingleRoute(rKey, route)
    end

    local routeMembers = {}
    for idx, t in ipairs(ns.db.teams or {}) do
        if t.name then
            syncValidTeams[t.name]    = t
            syncTeamIdxByName[t.name] = idx

            local tID = tonumber(t.npcID) or 0
            local tNpcName = strtrim(t.npcName or "")
            if tID > 0 or tNpcName ~= "" then
                local existRoute = (tID > 0 and syncRouteByID[tID]) or nil
                if not existRoute and tNpcName ~= "" then
                    local lowerN = strlower(tNpcName)
                    local lowerB = strlower(ns:ExtractBaseTargetName(tNpcName))
                    existRoute = syncRouteByNameLower[lowerN] or (lowerB ~= "" and syncRouteByNameLower[lowerB])
                end
                if not existRoute then
                    local rKey = (tID > 0) and tostring(tID) or tNpcName
                    local newRoute = {
                        npcID = tID,
                        npcName = (tNpcName ~= "") and tNpcName or ns:ExtractBaseTargetName(t.name),
                        teamName = t.name,
                        teams = { t.name },
                        gossipIndex = t.gossipIndex or 1,
                        reviveLoadTeam1 = true,
                    }
                    ns.db.routeMappings[rKey] = newRoute
                    IndexSingleRoute(rKey, newRoute)
                else
                    existRoute.teams = existRoute.teams or (existRoute.teamName and existRoute.teamName ~= "" and { existRoute.teamName } or {})
                    local members = routeMembers[existRoute]
                    if not members then
                        members = {}
                        for i = 1, #existRoute.teams do members[existRoute.teams[i]] = true end
                        routeMembers[existRoute] = members
                    end
                    if not members[t.name] then
                        members[t.name] = true
                        existRoute.teams[#existRoute.teams + 1] = t.name
                        existRoute.teamName = existRoute.teams[1] or t.name
                    end
                end
            else
                local baseLower = strlower(ns:ExtractBaseTargetName(t.name))
                if baseLower ~= "" then
                    local list = unboundTeamsByBase[baseLower]
                    if not list then
                        local freeIndex = #unboundListPool
                        list = unboundListPool[freeIndex] or {}
                        unboundListPool[freeIndex] = nil
                        unboundTeamsByBase[baseLower] = list
                    end
                    list[#list + 1] = t.name
                end
            end
        end
    end

    local checkedMembers = {}
    for _, route in pairs(ns.db.routeMappings) do
        wipe(checkedMembers)
        if route.reviveLoadTeam1 == nil then
            route.reviveLoadTeam1 = true
        end
        if not route.teams then
            route.teams = (route.teamName and route.teamName ~= "") and { route.teamName } or {}
        end

        local needsClean = false
        for i = 1, #route.teams do
            local tn = route.teams[i]
            local tObj = syncValidTeams[tn]
            if not tObj then
                needsClean = true
                break
            end
            if checkedMembers[tn] then
                needsClean = true
                break
            end
            checkedMembers[tn] = true
            if not tObj.rematchSourceKey or not syncRouteByID[tonumber(tObj.npcID) or 0] or tObj.npcID == route.npcID then
                tObj.npcID = route.npcID or tObj.npcID or 0
                tObj.npcName = route.npcName or ""
            end
        end

        if needsClean then
            local cleaned = {}
            local seen = {}
            for _, tn in ipairs(route.teams) do
                local tObj = syncValidTeams[tn]
                if tObj and not seen[tn] then
                    seen[tn] = true
                    cleaned[#cleaned + 1] = tn
                    if not tObj.rematchSourceKey or not syncRouteByID[tonumber(tObj.npcID) or 0] or tObj.npcID == route.npcID then
                        tObj.npcID = route.npcID or tObj.npcID or 0
                        tObj.npcName = route.npcName or ""
                    end
                end
            end
            route.teams = cleaned
        end
        route.teamName = route.teams[1] or ""
    end

    ns._routeRevision = (ns._routeRevision or 0) + 1
    ns._routesDirty         = false
    ns._lastSyncedTeamCount = teamCount
    ns._routeIndexDirty     = true
    ns:EnsureRouteLookupIndex()
end

local readyUsedPetsScratch = {}

local function SlotAbilitiesMatch(speciesID, desired, a1, a2, a3)
    if not desired then return true end
    local validated = ns.AutoRouting:ValidateAbilitiesForSpecies(speciesID, desired)
    return (not validated[1] or validated[1] == 0 or validated[1] == a1)
        and (not validated[2] or validated[2] == 0 or validated[2] == a2)
        and (not validated[3] or validated[3] == 0 or validated[3] == a3)
end

function ns.AutoRouting:IsCurrentLoadoutHealthyAndReady(team)
    if not team then return false end
    wipe(readyUsedPetsScratch)
    local lvSlot = team.levelingSlot or ns.db.settings.levelingSlot or 2
    local levelingActive = team.hasLevelingSlot and ns.Leveling:GetManualQueueCount() > 0
    for slot = 1, 3 do
        local petID, a1, a2, a3 = C_PetJournal.GetPetLoadOutInfo(slot)
        if not petID or readyUsedPetsScratch[petID] then return false end
        local hp, maxHp = C_PetJournal.GetPetStats(petID)
        local slotTh = ns:GetLoadoutThreshold(team, slot)
        if not ns:IsPetHealthyForLoadout(hp, maxHp, slotTh) then
            return false
        end
        if ns:IsLevelingSlot(team, slot) then
            if levelingActive then
                if not ns.Leveling:IsPetInQueue(petID) then return false end
            else
                local fallbackID = ns.Leveling:GetSlotFallback(team, slot, readyUsedPetsScratch)
                if fallbackID then
                    local fHp, fMaxHp = C_PetJournal.GetPetStats(fallbackID)
                    if ns:IsPetHealthyForLoadout(fHp, fMaxHp, slotTh) and fallbackID ~= petID then
                        return false
                    end
                elseif IsPetReservedByTargetTeams(team, petID) then
                    return false
                end
            end
        elseif team.randomSlots and team.randomSlots[slot] ~= nil then
            if self:GetResolvedRandomPet(team, slot) ~= petID then return false end
        else
            local expectedSpID = team.speciesLoadout and tonumber(team.speciesLoadout[slot]) or 0
            if expectedSpID > 0 then
                local curSpID = C_PetJournal.GetPetInfoByPetID(petID) or 0
                if curSpID ~= expectedSpID then
                    local matched = false
                    local list = team.slotBackups and team.slotBackups[slot]
                    if list then
                        for _, entry in ipairs(list) do
                            if entry.speciesID == curSpID and SlotAbilitiesMatch(curSpID, entry.abilities, a1, a2, a3) then
                                matched = true; break
                            end
                        end
                    end
                    if not matched then return false end
                elseif not SlotAbilitiesMatch(curSpID, team.abilities and team.abilities[slot], a1, a2, a3) then
                    return false
                end
            end
        end
        readyUsedPetsScratch[petID] = true
    end
    return true
end

-- 阶段目标只从当前未完成条件和已有目标绑定读取，扫描过程不写入路由。
local lastScenarioStep
local lastScenarioMatches = {}
local lastScenarioRouteRevision
local EMPTY_MATCHES = {}

local function IsInScenario()
    return C_Scenario and C_Scenario.IsInScenario and C_Scenario.IsInScenario()
end

local function ResetScenarioSelection()
    lastScenarioStep, lastScenarioSig = nil, nil
    wipe(lastScenarioMatches)
    lastScenarioRouteRevision = nil
    if ns.db then ns.db.lastManualDungeonRouteKey = nil end
end

local function ReadScenarioStep()
    if C_ScenarioInfo and C_ScenarioInfo.GetScenarioStepInfo then
        local ok, info = pcall(C_ScenarioInfo.GetScenarioStepInfo)
        if ok and type(info) == "table" and not ns:IsSecretValue(info.numCriteria) then
            local step = not ns:IsSecretValue(info.stepID) and info.stepID or nil
            if step == nil and not ns:IsSecretValue(info.title) then step = info.title end
            return tonumber(info.numCriteria) or 0, step
        end
    end
    if C_Scenario.GetStepInfo then
        local ok, title, _, count = pcall(C_Scenario.GetStepInfo)
        if ok and not ns:IsSecretValue(count) then
            return tonumber(count) or 0, not ns:IsSecretValue(title) and title or nil
        end
    end
    return 0
end

local function ReadScenarioCriterion(index)
    if C_ScenarioInfo and C_ScenarioInfo.GetCriteriaInfo then
        local ok, info = pcall(C_ScenarioInfo.GetCriteriaInfo, index)
        if ok and type(info) == "table" then return info.description, info.completed end
    end
    if C_Scenario.GetCriteriaInfo then
        local ok, desc, _, completed = pcall(C_Scenario.GetCriteriaInfo, index)
        if ok then return desc, completed end
    end
end

local function NormalizeScenarioNPCName(text)
    text = strlower(strtrim(text or ""))
    text = text:gsub("·", ""):gsub("•", ""):gsub("・", "")
    return (text:gsub("[%s%.]", ""))
end

local function ScenarioTextContainsName(text, name)
    text, name = NormalizeScenarioNPCName(text), NormalizeScenarioNPCName(name)
    if name == "" then return false end
    local startAt = 1
    while true do
        local first, last = string.find(text, name, startAt, true)
        if not first then return false end
        local joinsStart = name:match("^[%w_]") and text:sub(first - 1, first - 1):match("[%w_]")
        local joinsEnd = name:match("[%w_]$") and text:sub(last + 1, last + 1):match("[%w_]")
        if not joinsStart and not joinsEnd then return true end
        startAt = last + 1
    end
end

function ns.AutoRouting:GetScenarioStageMatches()
    if not IsInScenario() or not ns.db then
        ResetScenarioSelection()
        return EMPTY_MATCHES
    end

    local count, step = ReadScenarioStep()
    if step and step ~= lastScenarioStep then
        lastScenarioStep, lastScenarioSig = step, nil
        ns.db.lastManualDungeonRouteKey = nil
    end
    local activeDescs = {}
    for i = 1, count do
        local desc, done = ReadScenarioCriterion(i)
        if not ns:IsSecretValue(done) and not done and not ns:IsSecretValue(desc) and type(desc) == "string" then
            local label = strtrim(desc)
            if label ~= "" then activeDescs[#activeDescs + 1] = strlower(label) end
        end
    end
    if #activeDescs == 0 then
        lastScenarioSig = nil
        return EMPTY_MATCHES
    end

    self:SyncTargetGroups()
    local sig = table.concat(activeDescs, "\1")
    local revision = ns._routeRevision or 0
    if sig == lastScenarioSig and revision == lastScenarioRouteRevision then return lastScenarioMatches end

    local matches = {}
    for key, route in pairs(ns.db.routeMappings or {}) do
        local label = type(route.npcName) == "string" and strtrim(route.npcName) or ""
        if #label >= 3 and not label:match("^%d+$") and route.teams and #route.teams > 0 then
            local name = strlower(label)
            for i, desc in ipairs(activeDescs) do
                if ScenarioTextContainsName(desc, name)
                    or (route.scenarioCriterion and NormalizeScenarioNPCName(desc) == NormalizeScenarioNPCName(route.scenarioCriterion)) then
                    matches[#matches + 1] = {key = key, route = route, label = label, criterionIndex = i}
                    break
                end
            end
        end
    end
    table.sort(matches, function(a, b)
        if a.criterionIndex ~= b.criterionIndex then return a.criterionIndex < b.criterionIndex end
        if a.label ~= b.label then return a.label < b.label end
        return tostring(a.key) < tostring(b.key)
    end)
    lastScenarioSig, lastScenarioMatches = sig, matches
    lastScenarioRouteRevision = revision
    return matches
end

local function FindCurrentScenarioMatch(matches, key)
    for _, match in ipairs(matches) do
        if match.key == key then return match end
    end
end

local function ResolveScenarioMatch(matches)
    if #matches == 1 then return matches[1] end
    return FindCurrentScenarioMatch(matches, ns.db.lastManualDungeonRouteKey)
end

function ns:UpdateDungeonStageBanner(stageMatches)
    if (C_PetBattles and C_PetBattles.IsInBattle()) or not stageMatches or #stageMatches <= 1 then
        if ns.DungeonStageBar then ns.DungeonStageBar:Hide() end
        return
    end

    local Theme = ns.Theme
    if not ns.DungeonStageBar then
        local bar = CreateFrame("Frame", "WishPetTacticsDungeonStageBar", UIParent, "BackdropTemplate")
        bar:SetSize(420, 36)
        bar:SetPoint("TOP", UIParent, "TOP", 0, -96)
        bar:SetFrameStrata("HIGH")
        bar:SetMovable(true)
        bar:SetClampedToScreen(true)
        bar:EnableMouse(true)
        bar:RegisterForDrag("LeftButton")
        bar:SetScript("OnDragStart", bar.StartMoving)
        bar:SetScript("OnDragStop", bar.StopMovingOrSizing)
        Theme:ApplyBackdrop(bar, Theme.Colors.bgPopup, Theme.Colors.borderBlue, true)

        bar.lbl = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        bar.lbl:SetPoint("LEFT", 10, 0)
        Theme:HookLocalizedFontString(bar.lbl)
        bar.lbl:SetText(ns:T("|cff38bdf8地下城阶段:|r"))

        bar.closeBtn = Theme:CreateCloseIconButton(bar, function() bar:Hide() end)
        bar.closeBtn:SetPoint("RIGHT", -10, 0)

        bar.btns = {}
        ns.DungeonStageBar = bar
    end

    local bar = ns.DungeonStageBar
    local curTeam = ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
    local count = math.min(5, #stageMatches)
    local xOff = 82

    for i = 1, math.max(count, #bar.btns) do
        local btn = bar.btns[i]
        local item = (i <= count) and stageMatches[i] or nil
        if item then
            if not btn then
                btn = Theme:CreateFlatButton(bar, 102, 24, "")
                btn:SetScript("OnClick", function(selfBtn)
                    if not selfBtn.stageItem or InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle())
                        or (ns.staging and ns.staging.isDirty) then return end
                    local matches = ns.AutoRouting:GetScenarioStageMatches()
                    local it = FindCurrentScenarioMatch(matches, selfBtn.stageItem.key)
                    if it then
                        ns.db.lastActiveRouteKey = it.key
                        ns.db.lastManualDungeonRouteKey = it.key
                        ns.AutoRouting:LoadTeamWithFallbackChain(it.route.teams[1], it.route)
                    end
                    ns:UpdateDungeonStageBanner(matches)
                end)
                bar.btns[i] = btn
            end
            btn.stageItem = item
            local isCur = false
            if curTeam and item.route and item.route.teams then
                for _, tn in ipairs(item.route.teams) do
                    if tn == curTeam.name then isCur = true break end
                end
            end
            if btn._lastXOff ~= xOff then
                btn._lastXOff = xOff
                btn:ClearAllPoints()
                btn:SetPoint("LEFT", bar, "LEFT", xOff, 0)
            end
            xOff = xOff + 108

            btn:SetSelected(isCur)
            btn.text:SetText((isCur and "|cff10b981● " or "") .. (item.label or item.key))
            btn:Show()
        elseif btn then
            btn.stageItem = nil
            btn:Hide()
        end
    end

    bar:SetWidth(xOff + 30)
    bar:Show()
end

local autoLoadedTargetTeam, teamBeforeTarget
local function IsTeamInRoute(team, route)
    if not team or not route or not route.teams then return false end
    for _, name in ipairs(route.teams) do
        if name == team.name then return true end
    end
    return false
end

local function LoadTargetTeam(routing, route, resetPriority)
    local current = ns.db.teams[ns.db.selectedTeamIdx]
    if current ~= autoLoadedTargetTeam then
        if IsTeamInRoute(current, route) then
            teamBeforeTarget = nil
        else
            teamBeforeTarget = current
        end
    end
    if not routing:LoadTeamWithFallbackChain(route.teams[1], route, nil, resetPriority) then return false end
    autoLoadedTargetTeam = ns.db.teams[ns.db.selectedTeamIdx]
    return true
end

function ns.AutoRouting:EnsurePreparedRouteAndTeam(targetChanged, fromBattleEnd)
    if not ns.db or not ns.db.settings.autoLoadTarget or InCombatLockdown()
        or (C_PetBattles and C_PetBattles.IsInBattle()) then return end
    if IsInRestrictedCombatInstance() then return end
    if (ns.staging and ns.staging.isDirty) or (ns.MainFrame and ns.MainFrame.compactDraft) then return end
    if not targetChanged and ns._equippingUntil and GetTime() < ns._equippingUntil then
        if not self.prepareAfterEquipPending then
            self.prepareAfterEquipPending = true
            C_Timer.After(ns._equippingUntil - GetTime() + 0.05, function()
                self.prepareAfterEquipPending = nil
                self:EnsurePreparedRouteAndTeam(false, fromBattleEnd)
            end)
        end
        return
    end

    self:SyncTargetGroups()
    local currentTeam = ns.db.teams[ns.db.selectedTeamIdx]

    local npcID, npcName = self:GetUnitNPCID("target")
    local route, rKey = self:FindRouteForTarget(npcID, npcName)
    local hasTargetTeam = route and route.teams and #route.teams > 0
    if not hasTargetTeam and fromBattleEnd and currentTeam then
        local lastKey = ns.db.lastActiveRouteKey
        local lastRoute = lastKey and ns.db.routeMappings and ns.db.routeMappings[lastKey]
        if lastRoute and IsTeamInRoute(currentTeam, lastRoute) then
            route, rKey, hasTargetTeam = lastRoute, lastKey, true
        end
    end
    if IsInScenario() then
        ns:UpdateDungeonStageBanner(not hasTargetTeam and self:GetScenarioStageMatches() or nil)
    else
        ResetScenarioSelection()
        ns:UpdateDungeonStageBanner(nil)
    end

    if not hasTargetTeam then
        local restore = not fromBattleEnd and not ns.temporaryTeamActive and currentTeam == autoLoadedTargetTeam and teamBeforeTarget
        autoLoadedTargetTeam, teamBeforeTarget = nil, nil
        if restore and ns.db.teams[ns.db.selectedTeamIdx] ~= restore then
            for index, team in ipairs(ns.db.teams) do
                if team == restore then
                    ns.db.selectedTeamIdx = index
                    self:ApplyTeamData(team)
                    return
                end
            end
        end
        if ns.temporaryTeamActive then return end
    elseif ns.temporaryTeamActive and not targetChanged then
        return
    end

    if route and route.teams and #route.teams > 0 then
        ns.db.lastActiveRouteKey = rKey
        ns.temporaryTeamActive = false
        local targetTeam = nil
        if route.reviveLoadTeam1 ~= false and ns._reviveResetPending then
            targetTeam = self:FindTeamByName(route.teams[1])
        end
        local resetPriority = targetTeam and ns._reviveResetPending
        if targetTeam and targetTeam == currentTeam and not resetPriority and self:IsCurrentLoadoutHealthyAndReady(currentTeam) then
            return
        end
        local loaded = LoadTargetTeam(self, route, resetPriority)
        if loaded and resetPriority then ns._reviveHoldRouteKey = rKey end
        ns._reviveResetPending = nil
        return
    end

    if currentTeam then
        local resetPriority = ns._reviveResetPending
        ns._reviveResetPending = nil
        if not resetPriority and self:IsCurrentLoadoutHealthyAndReady(currentTeam) then
            return
        end
        local evaluation = {}
        if resetPriority or self:CanTeamFight(currentTeam, true, evaluation) then
            self:ApplyTeamData(currentTeam, true, evaluation, nil, resetPriority)
        else
            self:ApplyTeamData(currentTeam, nil, evaluation)
        end
    end
end

local fallbackCandScratch = {}
local fallbackVisitedScratch = {}

local function BattleTeamSequence(team, route)
    local function FindIndexInRoute(r)
        if r and r.teams then
            for index, name in ipairs(r.teams) do
                if name == team.name then return index end
            end
        end
        return nil
    end

    local routeIndex = FindIndexInRoute(route)
    if not routeIndex and ns.db and ns.db.lastActiveRouteKey and ns.db.routeMappings then
        routeIndex = FindIndexInRoute(ns.db.routeMappings[ns.db.lastActiveRouteKey])
    end
    if not routeIndex and team and team.name and ns.FindRouteContainingTeam then
        routeIndex = FindIndexInRoute(ns:FindRouteContainingTeam(team.name))
    end
    if routeIndex then
        return "|cffffd100" .. routeIndex .. "|r"
    end
    local index = 0
    local group = team.group or "未分组队伍"
    for _, candidate in ipairs(ns.db.teams) do
        if (candidate.group or "未分组队伍") == group then
            index = index + 1
            if candidate == team then return "|cffffd100" .. index .. "|r" end
        end
    end
    return "|cffffd100" .. tostring(ns.db.selectedTeamIdx or 1) .. "|r"
end

function ns.AutoRouting:LoadTeamWithFallbackChain(startTeamName, routeObj, deferRefresh, resetPriority)
    -- Do not change the selected team when the client cannot change its pets.
    if InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return false end
    local evaluation = {}
    wipe(fallbackCandScratch)
    wipe(fallbackVisitedScratch)

    local function AddCandidate(tName)
        if tName and tName ~= "" and not fallbackVisitedScratch[tName] then
            fallbackVisitedScratch[tName] = true
            fallbackCandScratch[#fallbackCandScratch + 1] = tName
        end
    end

    if routeObj and routeObj.teams and #routeObj.teams > 0 then
        for _, tn in ipairs(routeObj.teams) do
            AddCandidate(tn)
        end
    else
        AddCandidate(startTeamName)
    end

    if #fallbackCandScratch == 0 then return false end

    local curTeam = ns.db.teams[ns.db.selectedTeamIdx]
    local function ApplyTeamAndNotify(team, teamIndex, requireHealthy)
        local canApplyNow = not InCombatLockdown()
            and not (C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle())
        ns.db.selectedTeamIdx = teamIndex
        self:ApplyTeamData(team, requireHealthy, evaluation, deferRefresh, resetPriority and team == self:FindTeamByName(fallbackCandScratch[1]))
        if canApplyNow and team ~= curTeam and ns.ShowUIFeedback and not ns._battleEndReportPending and ns.db.settings.battleEndTeamReport ~= false then
            local revision = GetEquipRevision()
            local sequence = BattleTeamSequence(team, routeObj)
            -- Last slot starts at 0.12s and retries skills up to 0.40s later.
            C_Timer.After(0.6, function()
                if revision ~= GetEquipRevision() or ns.db.teams[ns.db.selectedTeamIdx] ~= team
                    or ns._battleEndReportPending or ns.db.settings.battleEndTeamReport == false
                    or InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return end
                local text = self:IsCurrentLoadoutHealthyAndReady(team)
                    and ns:TF("已切换到 %s 号队伍", sequence)
                    or "|cffff4040" .. ns:TF("%s 号队伍 · %s", sequence, ns:T("尚未就绪")) .. "|r"
                ns:ShowUIFeedback(text)
                if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
                    DEFAULT_CHAT_FRAME:AddMessage("|cff10b981[Wish Pet Tactics]|r " .. text)
                end
            end)
        end
    end
    local checkReviveTeam1 = (routeObj ~= nil) and (routeObj.reviveLoadTeam1 ~= false)
    if checkReviveTeam1 and resetPriority then
        local team1, tIdx1 = self:FindTeamByName(fallbackCandScratch[1])
        if team1 then
            if not resetPriority and curTeam == team1 and self:IsCurrentLoadoutHealthyAndReady(team1) then
                return true
            end
            -- A ready revive takes priority over health-based fallback. When
            -- returning from another team, restore the saved original pets.
            resetPriority = resetPriority or curTeam ~= team1
            ApplyTeamAndNotify(team1, tIdx1, IsInScenario())
            return true
        end
    end

    if not resetPriority and curTeam and fallbackVisitedScratch[curTeam.name] then
        if self:CanTeamFight(curTeam, true, evaluation) then
            if self:IsCurrentLoadoutHealthyAndReady(curTeam) then
                return true
            end
            ApplyTeamAndNotify(curTeam, ns.db.selectedTeamIdx, true)
            return true
        end
    end

    for i = 1, #fallbackCandScratch do
        local team, tIdx = self:FindTeamByName(fallbackCandScratch[i])
        if team then
            if self:CanTeamFight(team, true, evaluation) then
                if curTeam == team and self:IsCurrentLoadoutHealthyAndReady(team) then
                    return true
                end
                ApplyTeamAndNotify(team, tIdx, true)
                return true
            end
        end
    end

    if not resetPriority and curTeam and fallbackVisitedScratch[curTeam.name] then
        if self:CanTeamFight(curTeam, false, evaluation) then
            ApplyTeamAndNotify(curTeam, ns.db.selectedTeamIdx, nil)
            return true
        end
    end

    for i = 1, #fallbackCandScratch do
        local team, tIdx = self:FindTeamByName(fallbackCandScratch[i])
        if team and self:CanTeamFight(team, false, evaluation) then
            ApplyTeamAndNotify(team, tIdx, nil)
            return true
        end
    end

    return false
end

function ns.AutoRouting:LoadTeamByName(teamName)
    return self:LoadTeamWithFallbackChain(teamName, nil)
end

function ns.AutoRouting:GetUnitNPCID(unit)
    if not unit then return nil, nil end
    local okExists, exists = pcall(UnitExists, unit)
    if not okExists or ns:IsSecretValue(exists) or not exists then
        if unit == "npc" and GossipFrame and GossipFrame:IsShown() then
            local titleFS = (GossipFrame.TitleContainer and GossipFrame.TitleContainer.TitleText) or GossipFrameTitleText
            local tText = titleFS and titleFS:GetText()
            if tText and not ns:IsSecretValue(tText) and type(tText) == "string" and strtrim(tText) ~= "" then
                return nil, strtrim(tText)
            end
        end
        return nil, nil
    end

    local okPlayer, isPlayer = pcall(UnitIsPlayer, unit)
    if okPlayer and not ns:IsSecretValue(isPlayer) and isPlayer then
        return nil, nil
    end

    local safeName = nil
    local rawName = UnitName(unit)
    if rawName ~= nil and not ns:IsSecretValue(rawName) and type(rawName) == "string" and rawName ~= "" then
        safeName = rawName
    end

    local safeNpcID = nil
    local guid = UnitGUID(unit)
    if guid and not ns:IsSecretValue(guid) and type(guid) == "string" then
        local ok, unitType, _, _, _, _, npcIDStr = pcall(strsplit, "-", guid)
        if ok and not ns:IsSecretValue(unitType) then
            if unitType == "Player" or unitType == "Pet" then
                return nil, nil
            elseif not ns:IsSecretValue(npcIDStr) and (unitType == "Creature" or unitType == "Vehicle" or unitType == "BattlePet") then
                safeNpcID = tonumber(npcIDStr)
            end
        end
    end

    if (not safeNpcID or not safeName) and C_TooltipInfo and C_TooltipInfo.GetUnit then
        local okTip, tipData = pcall(C_TooltipInfo.GetUnit, unit)
        if okTip and type(tipData) == "table" and not ns:IsSecretValue(tipData) then
            if not safeNpcID and tipData.guid and not ns:IsSecretValue(tipData.guid) and type(tipData.guid) == "string" then
                local okG, uType, _, _, _, _, idStr = pcall(strsplit, "-", tipData.guid)
                if okG and not ns:IsSecretValue(uType) and not ns:IsSecretValue(idStr) and (uType == "Creature" or uType == "Vehicle" or uType == "BattlePet") then
                    safeNpcID = tonumber(idStr)
                end
            end
            if not safeName and type(tipData.lines) == "table" and tipData.lines[1] then
                local lTxt = tipData.lines[1].leftText
                if lTxt and not ns:IsSecretValue(lTxt) and type(lTxt) == "string" and strtrim(lTxt) ~= "" then
                    safeName = strtrim(lTxt)
                end
            end
        end
    end

    if not safeName and UnitBattlePetSpeciesID then
        local okSp, spID = pcall(UnitBattlePetSpeciesID, unit)
        if okSp and spID and not ns:IsSecretValue(spID) and type(spID) == "number" and spID > 0 then
            local spName = C_PetJournal.GetPetInfoBySpeciesID(spID)
            if spName and not ns:IsSecretValue(spName) and spName ~= "" then
                safeName = spName
            end
        end
    end

    if not safeName and unit == "npc" and GossipFrame and GossipFrame:IsShown() then
        local titleFS = (GossipFrame.TitleContainer and GossipFrame.TitleContainer.TitleText) or GossipFrameTitleText
        local tText = titleFS and titleFS:GetText()
        if tText and not ns:IsSecretValue(tText) and type(tText) == "string" and strtrim(tText) ~= "" then
            safeName = strtrim(tText)
        end
    end

    return safeNpcID, safeName
end

-- Dialog IDs verified from the user's live BRD diagnostic captures.
local KNOWN_PET_BATTLE_GOSSIP = {
    [51404] = { npcID = 160207, aliases = { "瑟林·天歌", "瑟琳·天歌" } },
    [51403] = { npcID = 160209 },
    [51406] = { npcID = 160208 },
    [51407] = { npcID = 160210 },
    [51467] = { aliases = { "皮克茜·威兹" } },
    [51405] = { aliases = { "阿尔兰·心影" } },
}
local function FindKnownGossipRoute(known, npcName)
    local route, key = ns:FindExistingRouteForNPC(known.npcID, npcName)
    if not route and known.aliases then
        for _, alias in ipairs(known.aliases or {}) do
            route, key = ns:FindExistingRouteForNPC(known.npcID, alias)
            if route then break end
        end
    end
    if not route and known.aliases then
        local matchedKey
        for candidateKey, candidate in pairs(ns.db and ns.db.routeMappings or {}) do
            for _, alias in ipairs(known.aliases or {}) do
                if NormalizeScenarioNPCName(candidate.npcName) == NormalizeScenarioNPCName(alias) then
                    if matchedKey and matchedKey ~= candidateKey then return nil, nil end
                    route, key, matchedKey = candidate, candidateKey, candidateKey
                    break
                end
            end
        end
    end
    return route, key
end

-- Only explicit, user-confirmed links authorize gossip without unit identity.
local function GetExplicitGossipRoute(options, npcID, npcName)
    local links = ns.db and ns.db.gossipExplicitRouteMap
    local learned = ns.db and ns.db.gossipLearnedRouteMap
    for _, opt in ipairs(options or {}) do
        local id = opt.gossipOptionID
        if not ns:IsSecretValue(id) and (links or learned) then
            local explicitKey = links and links[id]
            local key = explicitKey or (learned and learned[id])
            local route = key and ns.db.routeMappings and ns.db.routeMappings[key]
            local routeID = route and tonumber(route.npcID) or 0
            local nameConflict = not explicitKey and npcName and route and route.npcName
                and not (npcID and npcID > 0 and routeID == npcID)
                and NormalizeScenarioNPCName(npcName) ~= NormalizeScenarioNPCName(route.npcName)
            if route and route.teams and #route.teams > 0 and not nameConflict
                and (not npcID or npcID <= 0 or routeID <= 0 or npcID == routeID) then
                return route, key, id
            end
        end
    end
end

SlashCmdList["WISHBINDDIALOG"] = function()
    local rm = ns.RoutingModal
    local key = rm and rm:IsShown() and rm.selectedKey
    local route = key and ns.db and ns.db.routeMappings and ns.db.routeMappings[key]
    if not route or not route.teams or #route.teams == 0 then
        ns:PrintError("请在目标窗口选中已绑定队伍的目标，再输入 /wpbinddialog。"); return
    end
    if not GossipFrame or not GossipFrame:IsShown() then
        ns:PrintError("请先打开要绑定的 NPC 对话窗口。"); return
    end
    local options = C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.GetOptions()
    local chosen
    for _, opt in ipairs(options or {}) do
        if not ns:IsSecretValue(opt.gossipOptionID) and opt.gossipOptionID
            and not ns:IsSecretValue(opt.name) and type(opt.name) == "string" then
            local name = strlower(opt.name)
            local isBattleOpt = KNOWN_PET_BATTLE_GOSSIP[opt.gossipOptionID] ~= nil
                or string.find(name, "对战", 1, true) ~= nil
                or string.find(name, "對戰", 1, true) ~= nil
                or string.find(name, "battle", 1, true) ~= nil
            if isBattleOpt then
                if chosen then ns:PrintError("存在多个开战选项，未建立关联。"); return end
                chosen = opt.gossipOptionID
            end
        end
    end
    if not chosen then ns:PrintError("未找到可读取的“开启宠物对战。”选项，未建立关联。"); return end
    local npcID = ns.AutoRouting:GetUnitNPCID("npc")
    local routeID = tonumber(route.npcID) or 0
    if npcID and npcID > 0 and routeID > 0 and npcID ~= routeID then
        ns:PrintError("对话 NPC ID 与所选目标不一致，未建立关联。"); return
    end
    ns.db.gossipExplicitRouteMap = ns.db.gossipExplicitRouteMap or {}
    ns.db.gossipExplicitRouteMap[chosen] = key
    -- Save an exact stage link only when there is one unambiguous active criterion.
    local active = {}
    if IsInScenario() then
        local count = ReadScenarioStep()
        for i = 1, count do
            local desc, done = ReadScenarioCriterion(i)
            if not ns:IsSecretValue(done) and not done and not ns:IsSecretValue(desc)
                and type(desc) == "string" and strtrim(desc) ~= "" then active[#active + 1] = strtrim(desc) end
        end
    end
    if #active == 1 then route.scenarioCriterion = active[1] end
    if ns.MarkRoutesDirty then ns:MarkRoutesDirty() end
    print(ns:TF("|cff10b981[Wish 对话绑定]|r 已将选项 %s 关联到目标：%s；队伍：%s。请关闭并重新打开 NPC 对话。", tostring(chosen), tostring(route.npcName or key), tostring(route.teams[1])))
end
SLASH_WISHBINDDIALOG1 = "/wpbinddialog"

-- Return a unique public pet-battle option; never learn travel/quest options
-- merely because a target has a pet team.
function ns.AutoRouting:GetLearnableGossipOption(options)
    local chosen
    for _, opt in ipairs(options or {}) do
        local id, text = opt.gossipOptionID, opt.name
        if not ns:IsSecretValue(id) and type(id) == "number" then
            local battle = KNOWN_PET_BATTLE_GOSSIP[id] ~= nil
            if not battle and not ns:IsSecretValue(text) and type(text) == "string" then
                local lower = strlower(text)
                battle = string.find(lower, "对战", 1, true) or string.find(lower, "對戰", 1, true)
                    or string.find(lower, "battle", 1, true)
            end
            if battle then
                if chosen then return nil end
                chosen = id
            end
        end
    end
    return chosen
end

function ns.AutoRouting:RememberGossipRoute(key, optionID, confirmed)
    if not ns.db or not GossipFrame or not GossipFrame:IsShown() then return false end
    local route = ns.db.routeMappings and ns.db.routeMappings[key]
    if not route then return false end
    local options = C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.GetOptions()
    if self:GetLearnableGossipOption(options) ~= optionID then return false end
    local npcID, npcName = self:GetDialogNPCID(options)
    local routeID = tonumber(route.npcID) or 0
    if npcID and npcID > 0 and routeID > 0 and npcID ~= routeID then return false end
    if not confirmed then
        local matched, matchedKey = ns:FindExistingRouteForNPC(npcID, npcName)
        if matched ~= route or matchedKey ~= key then return false end
    end
    local field = confirmed and "gossipExplicitRouteMap" or "gossipLearnedRouteMap"
    ns.db[field] = ns.db[field] or {}
    local old = ns.db[field][optionID]
    if not confirmed then
        if ns.db.gossipAmbiguousOptions and ns.db.gossipAmbiguousOptions[optionID] then return false end
        if old and old ~= key then
            ns.db[field][optionID] = nil
            ns.db.gossipAmbiguousOptions = ns.db.gossipAmbiguousOptions or {}
            ns.db.gossipAmbiguousOptions[optionID] = true
            return false
        end
    end
    ns.db[field][optionID] = key
    if confirmed and route.teams and #route.teams > 0 then
        local active, count = nil, 0
        if IsInScenario() then
            local n = ReadScenarioStep()
            for i = 1, n do
                local desc, done = ReadScenarioCriterion(i)
                if not ns:IsSecretValue(done) and not done and not ns:IsSecretValue(desc)
                    and type(desc) == "string" and strtrim(desc) ~= "" then
                    active, count = strtrim(desc), count + 1
                end
            end
        end
        if count == 1 and route.scenarioCriterion ~= active then
            route.scenarioCriterion = active
            if ns.MarkRoutesDirty then ns:MarkRoutesDirty() end
        end
    end
    return true
end

function ns.AutoRouting:TryLearnCurrentGossip(key)
    if not GossipFrame or not GossipFrame:IsShown() then return false end
    local options = C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.GetOptions()
    local option = self:GetLearnableGossipOption(options)
    return option and self:RememberGossipRoute(key, option, false) or false
end

-- Resolve the current dialog from public identity data. The known BRD
-- option provides a fallback when unit identity itself is secret.
function ns.AutoRouting:GetDialogNPCID(options)
    local npcID, npcName = self:GetUnitNPCID("npc")
    if npcID and npcName then return npcID, npcName end
    if not GossipFrame or not GossipFrame:IsShown() then return npcID, npcName end

    -- A public target identity can supplement the dialog only when the game
    -- publicly confirms both unit tokens refer to the same NPC.
    if UnitIsUnit then
        local ok, sameUnit = pcall(UnitIsUnit, "target", "npc")
        if ok and not ns:IsSecretValue(sameUnit) and sameUnit then
            local targetID, targetName = self:GetUnitNPCID("target")
            if not npcID or not targetID or npcID == targetID then
                npcID, npcName = npcID or targetID, npcName or targetName
            end
        end
    end
    if npcID and npcName then return npcID, npcName end

    options = options or (C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.GetOptions())
    local linked = GetExplicitGossipRoute(options, npcID, npcName)
    if linked then
        local linkedID = tonumber(linked.npcID) or 0
        return npcID or (linkedID > 0 and linkedID or nil), npcName or linked.npcName
    end
    for _, opt in ipairs(options or {}) do
        local optionID = opt.gossipOptionID
        local known = not ns:IsSecretValue(optionID) and KNOWN_PET_BATTLE_GOSSIP[optionID]
        if known and (not known.npcID or not npcID or npcID == known.npcID) then
            npcID = npcID or known.npcID
            if not npcName then
                local route = FindKnownGossipRoute(known, nil)
                local label = route and route.npcName
                if type(label) == "string" and not ns:IsSecretValue(label) and strtrim(label) ~= "" then
                    npcName = strtrim(label)
                elseif ns.locale == "zhCN" and known.aliases then
                    npcName = known.aliases[1]
                end
            end
            break
        end
    end
    return npcID, npcName
end

-- Manual buttons share the dialog resolver, without treating an unrelated
-- dialog as the currently selected target.
function ns.AutoRouting:GetManualTargetNPCID()
    local npcID, npcName = self:GetUnitNPCID("target")
    if npcID and npcName then return npcID, npcName end
    if not GossipFrame or not GossipFrame:IsShown() or not UnitIsUnit then
        return npcID, npcName
    end
    local ok, sameUnit = pcall(UnitIsUnit, "target", "npc")
    if not ok or ns:IsSecretValue(sameUnit) or not sameUnit then
        return npcID, npcName
    end
    local dialogID, dialogName = self:GetDialogNPCID()
    if npcID and dialogID and npcID ~= dialogID then return npcID, npcName end
    return npcID or dialogID, npcName or dialogName
end

local function ClearAutoTarget()
    autoLoadedTargetTeam, teamBeforeTarget = nil, nil
end

ns._engineParts.IsInScenario = IsInScenario
ns._engineParts.ResetScenarioSelection = ResetScenarioSelection
ns._engineParts.ResolveScenarioMatch = ResolveScenarioMatch
ns._engineParts.IsTeamInRoute = IsTeamInRoute
ns._engineParts.LoadTargetTeam = LoadTargetTeam
ns._engineParts.BattleTeamSequence = BattleTeamSequence
ns._engineParts.KNOWN_PET_BATTLE_GOSSIP = KNOWN_PET_BATTLE_GOSSIP
ns._engineParts.FindKnownGossipRoute = FindKnownGossipRoute
ns._engineParts.GetExplicitGossipRoute = GetExplicitGossipRoute
ns._engineParts.ClearAutoTarget = ClearAutoTarget
