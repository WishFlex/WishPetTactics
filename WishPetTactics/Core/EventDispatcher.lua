local ADDON_NAME, ns = ...
local IsInRestrictedCombatInstance = ns._engineParts.IsInRestrictedCombatInstance
local REVIVE_PETS_SPELL_ID = ns._engineParts.REVIVE_PETS_SPELL_ID
local IsInScenario = ns._engineParts.IsInScenario
local ResetScenarioSelection = ns._engineParts.ResetScenarioSelection
local ResolveScenarioMatch = ns._engineParts.ResolveScenarioMatch
local IsTeamInRoute = ns._engineParts.IsTeamInRoute
local LoadTargetTeam = ns._engineParts.LoadTargetTeam
local BattleTeamSequence = ns._engineParts.BattleTeamSequence
local KNOWN_PET_BATTLE_GOSSIP = ns._engineParts.KNOWN_PET_BATTLE_GOSSIP
local FindKnownGossipRoute = ns._engineParts.FindKnownGossipRoute
local GetExplicitGossipRoute = ns._engineParts.GetExplicitGossipRoute
local ClearAutoTarget = ns._engineParts.ClearAutoTarget

ns._engineParts = nil

-- ==================== 6. 战斗角色经验快照统计器 ====================
local function SnapshotBattleStartStats()
    local st = ns.BattleStats
    st.battleStartTime = GetTime()
    local uXP = UnitXP("player")
    local uMax = UnitXPMax("player")
    local uLv = UnitLevel("player")
    st.lastPlayerXP = (not ns:IsSecretValue(uXP) and tonumber(uXP)) or 0
    st.lastPlayerMaxXP = math.max(1, (not ns:IsSecretValue(uMax) and tonumber(uMax)) or 1)
    st.lastPlayerLevel = (not ns:IsSecretValue(uLv) and tonumber(uLv)) or 1
end

local function RecordBattleEndStats()
    local st = ns.BattleStats
    if st.battleStartTime and st.battleStartTime > 0 then
        st.lastBattleDuration = math.max(8, GetTime() - st.battleStartTime)
        st.battlesCount = (st.battlesCount or 0) + 1
    end

    local uXP = UnitXP("player")
    local uMax = UnitXPMax("player")
    local uLv = UnitLevel("player")
    local curXP = (not ns:IsSecretValue(uXP) and tonumber(uXP)) or 0
    local curMaxXP = math.max(1, (not ns:IsSecretValue(uMax) and tonumber(uMax)) or 1)
    local curLv = (not ns:IsSecretValue(uLv) and tonumber(uLv)) or 1

    local gainedPlayerXP = 0
    if curLv > (st.lastPlayerLevel or curLv) then
        gainedPlayerXP = math.max(0, (st.lastPlayerMaxXP - st.lastPlayerXP) + curXP)
    elseif curXP > (st.lastPlayerXP or 0) then
        gainedPlayerXP = curXP - st.lastPlayerXP
    end
    if gainedPlayerXP > 0 then
        st.lastBattlePlayerXP = gainedPlayerXP
        st.totalPlayerXP = (st.totalPlayerXP or 0) + gainedPlayerXP
    end
    st.lastPlayerXP = curXP
    st.lastPlayerMaxXP = curMaxXP
    st.lastPlayerLevel = curLv
end

local function CaptureBattleEndLoadout()
    local petIDs = {}
    for slot = 1, 3 do
        petIDs[slot] = C_PetJournal.GetPetLoadOutInfo(slot)
    end
    return petIDs
end

local function GetReplacementSlots(previousPetIDs)
    local changedSlots = {}
    for slot = 1, 3 do
        local previousPetID = previousPetIDs and previousPetIDs[slot]
        local currentPetID = C_PetJournal.GetPetLoadOutInfo(slot)
        if currentPetID and previousPetID ~= currentPetID then
            changedSlots[#changedSlots + 1] = tostring(slot)
        end
    end
    return table.concat(changedSlots, (ns.locale == "zhCN" or ns.locale == "zhTW") and "、" or ", ")
end

local function GetBattleReportRoute(currentTeam)
    local routing = ns.AutoRouting
    local npcID, npcName = routing:GetUnitNPCID("target")
    local route = ns:FindExistingRouteForNPC(npcID, npcName)
    if route and (not currentTeam or IsTeamInRoute(currentTeam, route)) then
        return route
    end
    local lastKey = ns.db and ns.db.lastActiveRouteKey
    local lastRoute = lastKey and ns.db.routeMappings and ns.db.routeMappings[lastKey]
    if lastRoute and (not currentTeam or IsTeamInRoute(currentTeam, lastRoute)) then
        return lastRoute
    end
    if currentTeam and currentTeam.name and ns.FindRouteContainingTeam then
        local ownerRoute = ns:FindRouteContainingTeam(currentTeam.name)
        if ownerRoute then return ownerRoute end
    end
    return route
end

local function HasHealthyBattleCandidate(currentTeam, route)
    local routing = ns.AutoRouting
    local evaluation = {}
    if routing:CanTeamFight(currentTeam, true, evaluation) then return true end
    if route and route.teams and #route.teams > 0 then
        for _, name in ipairs(route.teams) do
            local team = routing:FindTeamByName(name)
            if team and team ~= currentTeam and routing:CanTeamFight(team, true, evaluation) then return true end
        end
    end
    return false
end

local function ShowBattleEndTeamReport(previousTeam, previousPetIDs)
    if not ns.db or not ns.db.settings or not ns.db.teams then return end
    if ns.db.settings.battleEndTeamReport == false then return end
    local reportText
    local currentTeam = ns.db.teams[ns.db.selectedTeamIdx]
    if not currentTeam then
        reportText = ns:T("战斗结束：没有可用队伍")
    else
        local routing = ns.AutoRouting
        local currentHealthy = routing:IsCurrentLoadoutHealthyAndReady(currentTeam)
        local currentStatus = currentHealthy and ns:T("健康") or ns:T("尚未就绪")
        local changedSlots = (currentTeam == previousTeam) and GetReplacementSlots(previousPetIDs) or ""
        local route = GetBattleReportRoute(currentTeam)
        local sequence = BattleTeamSequence(currentTeam, route)

        if not currentHealthy and not HasHealthyBattleCandidate(currentTeam, route) then
            reportText = "|cffff4040" .. ns:T("当前队伍不健康，且没有可用替换队伍") .. "|r"
            if ns.db.settings.reviveReadyNotice ~= false and ns:IsRevivePetCooldownReady() then
                reportText = reportText .. " · |cffff4040" .. ns:T("复活战斗宠物已就绪") .. "|r"
            end
        elseif ns.db.settings.battleEndTeamReport == false then
            return
        elseif currentTeam ~= previousTeam then
            reportText = ns:TF("已切换到 %s 号队伍", sequence)
            if not currentHealthy then
                reportText = "|cffff4040" .. ns:TF("%s 号队伍 · %s", sequence, currentStatus) .. "|r"
            end
        elseif changedSlots ~= "" then
            reportText = ns:TF("%s 号队伍已换宠（%s 号槽）· %s", sequence, changedSlots, currentStatus)
        else
            reportText = ns:TF("%s 号队伍 · %s", sequence, currentStatus)
        end
    end

    if ns.db.settings.battleEndTeamReport == false and not currentTeam then return end
    if ns.ShowUIFeedback then ns:ShowUIFeedback(reportText) end
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cff10b981[Wish Pet Tactics]|r " .. reportText)
    end
end
-- ==================== 7. 统一事件总线监听（主城点玩家短路 + 常规副本休眠 + 自装宠事件防风暴） ====================
local lastAutoCheckTime = 0
local lastKnownCollectedCount = -1
local lastKnownTotalCount = -1
local lastJournalInvalidateTime = 0
local pendingAutoCheckDue = {}
local battleEndReportSerial = 0

local function ThrottledEnsurePrepared(delay)
    if IsInRestrictedCombatInstance() then return end
    local alreadyPending = pendingAutoCheckDue[delay] ~= nil
    pendingAutoCheckDue[delay] = GetTime() + delay
    if alreadyPending then return end
    local function Run()
        local due = pendingAutoCheckDue[delay]
        if not due then return end
        local now = GetTime()
        if now < due then C_Timer.After(due - now, Run); return end
        pendingAutoCheckDue[delay] = nil
        if now - lastAutoCheckTime < 0.25 then
            pendingAutoCheckDue[delay] = lastAutoCheckTime + 0.25
            C_Timer.After(math.max(0.01, pendingAutoCheckDue[delay] - now), Run)
            return
        end
        lastAutoCheckTime = now
        if ns.db and ns.db.settings.autoLoadTarget and not IsInRestrictedCombatInstance() then
            ns.AutoRouting:EnsurePreparedRouteAndTeam()
        end
    end
    C_Timer.After(delay, Run)
end

local journalRefreshPending = false
local journalRefreshNeedsFull = false

local function RefreshAfterJournalUpdate()
    local needsFull = journalRefreshNeedsFull
    journalRefreshPending = false
    journalRefreshNeedsFull = false
    local mainVisible = ns.MainFrame and ns.MainFrame:IsVisible()
    local routingVisible = ns.RoutingModal and ns.RoutingModal:IsVisible()
    if not mainVisible and not routingVisible then return end

    if needsFull and ns.InvalidatePetAndTeamCache then
        lastJournalInvalidateTime = GetTime()
        ns:InvalidatePetAndTeamCache()
    end

    if not mainVisible then
        ns.RoutingModal:Refresh()
    elseif not needsFull and ns.RefreshMiddleCards then
        ns:RefreshMiddleCards()
        if ns.UpdateHeaderToolButtons then ns:UpdateHeaderToolButtons() end
        if routingVisible then ns.RoutingModal:Refresh() end
    elseif ns.RefreshAllUI then
        ns:RefreshAllUI()
    end
end

local engineFrame = CreateFrame("Frame")
engineFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
engineFrame:RegisterEvent("PLAYER_LOGOUT")
engineFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
engineFrame:RegisterEvent("GOSSIP_SHOW")
engineFrame:RegisterEvent("GOSSIP_CLOSED")
engineFrame:RegisterEvent("SCENARIO_UPDATE")
engineFrame:RegisterEvent("SCENARIO_CRITERIA_UPDATE")
engineFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
engineFrame:RegisterEvent("PET_BATTLE_OPENING_START")
engineFrame:RegisterEvent("PET_BATTLE_PET_ROUND_PLAYBACK_COMPLETE")
engineFrame:RegisterEvent("PET_BATTLE_PET_CHANGED")
engineFrame:RegisterEvent("PET_BATTLE_ACTION_SELECTED")
engineFrame:RegisterEvent("PET_BATTLE_CLOSE")
engineFrame:RegisterEvent("PET_JOURNAL_LIST_UPDATE")
if engineFrame.RegisterUnitEvent then
    engineFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
else
    engineFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end
engineFrame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
engineFrame:RegisterEvent("PLAYER_XP_UPDATE")

local wasReviveReady = true
local lastCooldownPollTime = 0
local inRoundPlayback = false
local reviveTimer
local function ScheduleReviveReadyCheck()
    if reviveTimer then reviveTimer:Cancel(); reviveTimer = nil end
    local remaining = ns:GetRevivePetCooldownRemain()
    if remaining <= 0 then return end
    reviveTimer = C_Timer.NewTimer(remaining + 0.2, function()
        reviveTimer = nil
        local left = ns:GetRevivePetCooldownRemain()
        if left > 0 then ScheduleReviveReadyCheck(); return end
        if not wasReviveReady then
            wasReviveReady = true
            if ns.ShowUIFeedback and ns.db and ns.db.settings.reviveReadyNotice ~= false then ns:ShowUIFeedback("|cffff4040" .. ns:T("复活战斗宠物已就绪") .. "|r") end
            ThrottledEnsurePrepared(0.3)
        end
    end)
end

-- Use stable battle-level identifiers so reload recovery succeeds regardless of mid-turn HP/slot state.
local function BattleReloadSignature()
    local ally, enemy = Enum.BattlePetOwner.Ally, Enum.BattlePetOwner.Enemy
    return table.concat({
        UnitGUID("player") or "",
        C_PetBattles.GetNumPets(ally) or 0,
        C_PetBattles.GetNumPets(enemy) or 0,
        C_PetBattles.GetPetSpeciesID(ally, 1) or 0,
        C_PetBattles.GetPetSpeciesID(enemy, 1) or 0,
        C_PetBattles.GetPetSpeciesID(enemy, 2) or 0,
        C_PetBattles.GetPetSpeciesID(enemy, 3) or 0,
    }, ":")
end
local gossipGeneration = 0
function ns.AutoRouting:GetGossipSession() return gossipGeneration end
local gossipDebugEnabled = false
local function GossipTrace(label, ...)
    if not gossipDebugEnabled then return end
    local fields = {}
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if ns:IsSecretValue(value) then
            fields[i] = "<secret>"
        elseif value == nil then
            fields[i] = "<nil>"
        elseif type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
            fields[i] = tostring(value)
        else
            fields[i] = "<" .. type(value) .. ">"
        end
    end
    print(ns:T("|cff38bdf8[Wish 对话诊断]|r ") .. label .. " " .. table.concat(fields, " / "))
end
local function GossipSnapshot(options)
    if not gossipDebugEnabled then return end
    local function Read(label, fn, ...)
        if not fn then GossipTrace(label, "接口不存在"); return end
        local ok, a, b = pcall(fn, ...)
        GossipTrace(label, ok, a, b)
    end
    Read("npc 名称", UnitName, "npc")
    Read("npc GUID", UnitGUID, "npc")
    Read("target 名称", UnitName, "target")
    Read("target GUID", UnitGUID, "target")
    Read("目标与对话对象是否相同", UnitIsUnit, "target", "npc")
    Read("副本类型", IsInInstance)
    if ns:IsSecretValue(options) or type(options) ~= "table" then
        GossipTrace("选项列表不可读", options); return
    end
    GossipTrace("选项数量", #options)
    for i, opt in ipairs(options) do
        if not ns:IsSecretValue(opt) and type(opt) == "table" then
            GossipTrace("选项 序号/ID/文字", i, opt.gossipOptionID, opt.name)
        end
    end
end
local function SelectGossipWithTrace(optionID)
    if not C_GossipInfo or not C_GossipInfo.GetOptions or not C_GossipInfo.SelectOption
        or ns:IsSecretValue(optionID) then
        GossipTrace("退出：当前对话选项 API/ID 不可用", optionID)
        return false
    end
    local currentOptions = C_GossipInfo.GetOptions()
    local isCurrentOption = false
    for _, opt in ipairs(currentOptions or {}) do
        if not ns:IsSecretValue(opt.gossipOptionID) and opt.gossipOptionID == optionID then
            isCurrentOption = true
            break
        end
    end
    if not isCurrentOption then
        GossipTrace("退出：选项ID已不属于当前对话，拒绝点击", optionID)
        return false
    end
    if not gossipDebugEnabled then return C_GossipInfo.SelectOption(optionID) end
    GossipTrace("调用 SelectOption", optionID)
    local ok, result = pcall(C_GossipInfo.SelectOption, optionID)
    GossipTrace(ok and "SelectOption 已返回（不代表已开战）" or "SelectOption 报错", result)
end
SlashCmdList["WISHGOSSIPDEBUG"] = function(msg)
    gossipDebugEnabled = strlower(strtrim(msg or "")) ~= "off"
    if gossipDebugEnabled then
        print(ns:T("|cff38bdf8[Wish 对话诊断]|r 已开启。请重新打开 NPC 对话。输入 /wp gossip off 关闭。"))
    else
        print(ns:T("|cff38bdf8[Wish 对话诊断]|r 已关闭。"))
    end
end
SLASH_WISHGOSSIPDEBUG1 = "/wpgossip"
SlashCmdList["WISHROUNDDEBUG"] = function()
    local se = ns.ScriptEngine
    local function Text(v)
        if ns:IsSecretValue(v) then return "<secret>" end
        return tostring(v)
    end
    local ally, enemy = Enum.BattlePetOwner.Ally, Enum.BattlePetOwner.Enemy
    print(ns:TF("|cff38bdf8[Wish 回合诊断]|r 总回合=%s 我方上场轮=%s 敌方上场轮=%s 我方槽位=%s 播放中=%s 已完成回合=%s 最近回合事件=%s 已忽略事件=%s",
        Text(se.currentRound), Text(se.sideRound[ally]), Text(se.sideRound[enemy]),
        Text(se.lastActiveSlot[ally]), Text(inRoundPlayback), Text(se.lastCompletedRound or 0),
        Text(se.lastRoundEvent), Text(se.ignoredRoundEvents or 0)))
end
SLASH_WISHROUNDDEBUG1 = "/wpround"
local battleOwners = { 1, 2 }

engineFrame:SetScript("OnEvent", function(self, event, arg1, arg2, arg3)
    if event == "PLAYER_LOGOUT" then
        local se = ns.ScriptEngine
        if ns.db then
            ns.db.battleReload = nil
            if C_PetBattles and C_PetBattles.IsInBattle()
                and C_PetBattles.IsPlayerNPC(Enum.BattlePetOwner.Enemy) then
                local completed = tonumber(se.lastCompletedRound) or 0
                local savedSideRound = {
                    [Enum.BattlePetOwner.Ally] = se.sideRound[Enum.BattlePetOwner.Ally] or 1,
                    [Enum.BattlePetOwner.Enemy] = se.sideRound[Enum.BattlePetOwner.Enemy] or 1,
                }
                if inRoundPlayback then
                    completed = completed + 1
                    for _, sideOwner in ipairs(battleOwners) do
                        if not se.swappedInRound[sideOwner] then
                            savedSideRound[sideOwner] = (savedSideRound[sideOwner] or 1) + 1
                        end
                    end
                end
                ns.db.battleReload = {
                    savedAt = time and time() or GetTime(),
                    signature = BattleReloadSignature(),
                    completedRound = completed,
                    sideRound = savedSideRound,
                    swappedInRound = {
                        [Enum.BattlePetOwner.Ally] = se.swappedInRound[Enum.BattlePetOwner.Ally] and true or false,
                        [Enum.BattlePetOwner.Enemy] = se.swappedInRound[Enum.BattlePetOwner.Enemy] and true or false,
                    },
                    lastActiveSlot = se.lastActiveSlot,
                    playedSlots = se.playedSlots,
                    battleStartTime = ns.BattleStats.battleStartTime,
                }
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        local snapshot = ns.db and ns.db.battleReload
        if ns.db then ns.db.battleReload = nil end
        if C_PetBattles and C_PetBattles.IsInBattle() then
            local se = ns.ScriptEngine
            local ally = Enum.BattlePetOwner.Ally
            local enemy = Enum.BattlePetOwner.Enemy
            battleOwners[1] = ally
            battleOwners[2] = enemy
            local curTime = time and time() or GetTime()
            local age = snapshot and snapshot.savedAt and (curTime - snapshot.savedAt)
            local snapshotMatched = (age and age >= 0 and age <= 180 and snapshot.signature == BattleReloadSignature()) and true or false

            se.battleStateKnown = true
            se.resumedBattle = true
            inRoundPlayback = false
            se._lastExecTime = 0
            if snapshotMatched then
                se.lastCompletedRound = tonumber(snapshot.completedRound) or 0
                se.currentRound = se.lastCompletedRound + 1
                se.sideRound = snapshot.sideRound or {}
                se.lastActiveSlot = snapshot.lastActiveSlot or {}
                se.playedSlots = snapshot.playedSlots or {}
                se.sideRound[ally] = se.sideRound[ally] or 1
                se.sideRound[enemy] = se.sideRound[enemy] or 1
                se.lastActiveSlot[ally] = C_PetBattles.GetActivePet(ally) or se.lastActiveSlot[ally] or 1
                se.lastActiveSlot[enemy] = C_PetBattles.GetActivePet(enemy) or se.lastActiveSlot[enemy] or 1
                se.playedSlots[ally] = se.playedSlots[ally] or {}
                se.playedSlots[enemy] = se.playedSlots[enemy] or {}
                se.playedSlots[ally][se.lastActiveSlot[ally]] = true
                se.playedSlots[enemy][se.lastActiveSlot[enemy]] = true
                ns.BattleStats.battleStartTime = snapshot.battleStartTime or GetTime()
            else
                local aSlot = C_PetBattles.GetActivePet(ally) or 1
                local eSlot = C_PetBattles.GetActivePet(enemy) or 1
                se.lastCompletedRound = 0
                se.currentRound = 1
                se.sideRound[ally] = 1
                se.sideRound[enemy] = 1
                se.lastActiveSlot[ally] = aSlot
                se.lastActiveSlot[enemy] = eSlot
                wipe(se.playedSlots[ally])
                wipe(se.playedSlots[enemy])
                se.playedSlots[ally][aSlot] = true
                se.playedSlots[enemy][eSlot] = true
                ns.BattleStats.battleStartTime = GetTime()
            end
            se.swappedInRound[ally] = false
            se.swappedInRound[enemy] = false
            se:AddLog(string.format(ns:T("就绪 - 按 |cff3b82f6[%s]|r 执行"), ns.FormatHotKeyDisplay and ns:FormatHotKeyDisplay() or "SPACE"))
            if ns.ShowBattleHUD then ns:ShowBattleHUD(true) end
            if ns.SetupBattleEnemyBreedHUD then ns:SetupBattleEnemyBreedHUD() end
            C_Timer.After(0.25, function()
                if C_PetBattles and C_PetBattles.IsInBattle() then
                    if ns.ShowBattleHUD then ns:ShowBattleHUD(true) end
                    if ns.SetupBattleEnemyBreedHUD then ns:SetupBattleEnemyBreedHUD() end
                    if ns.UpdateBattleEnemyBreedDisplay then ns:UpdateBattleEnemyBreedDisplay() end
                    if ns.ApplyBattleHotKeyBinding then ns:ApplyBattleHotKeyBinding() end
                    if ns.UpdateBattleHUD then ns:UpdateBattleHUD() end
                end
            end)
        end
        if ns.InvalidatePetAndTeamCache then
            ns:InvalidatePetAndTeamCache()
        end
        local numTotal, numCol = C_PetJournal.GetNumPets()
        lastKnownCollectedCount = numCol or -1
        lastKnownTotalCount = numTotal or -1
        ResetScenarioSelection()
        local uXP = UnitXP("player")
        local uMax = UnitXPMax("player")
        local uLv = UnitLevel("player")
        ns.BattleStats.lastPlayerXP = (not ns:IsSecretValue(uXP) and tonumber(uXP)) or 0
        ns.BattleStats.lastPlayerMaxXP = math.max(1, (not ns:IsSecretValue(uMax) and tonumber(uMax)) or 1)
        ns.BattleStats.lastPlayerLevel = (not ns:IsSecretValue(uLv) and tonumber(uLv)) or 1
        wasReviveReady = ns:GetRevivePetCooldownRemain() <= 0
        ScheduleReviveReadyCheck()
        if not IsInRestrictedCombatInstance() then
            ThrottledEnsurePrepared(1.2)
        elseif ns.DungeonStageBar then
            ns.DungeonStageBar:Hide()
        end

    elseif event == "SCENARIO_UPDATE" or event == "SCENARIO_CRITERIA_UPDATE" or event == "ZONE_CHANGED_NEW_AREA" then
        if event == "ZONE_CHANGED_NEW_AREA" then
            ResetScenarioSelection()
            ns:UpdateDungeonStageBanner(nil)
        end
        if IsInRestrictedCombatInstance() then
            if ns.DungeonStageBar then ns.DungeonStageBar:Hide() end
            return
        end
        if not InCombatLockdown() then
            ThrottledEnsurePrepared(0.35)
        end

    elseif event == "PLAYER_TARGET_CHANGED" then
        if not ns.db or not ns.db.settings.autoLoadTarget then return end
        if InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return end
        if IsInRestrictedCombatInstance() then return end

        ns.AutoRouting:EnsurePreparedRouteAndTeam(true)

    elseif event == "GOSSIP_CLOSED" then
        gossipGeneration = gossipGeneration + 1
        GossipTrace("GOSSIP_CLOSED")
        if ns.GossipLearningModal then ns.GossipLearningModal:Hide() end

    elseif event == "GOSSIP_SHOW" then
        gossipGeneration = gossipGeneration + 1
        if ns.GossipLearningModal then ns.GossipLearningModal:Hide() end
        GossipTrace("GOSSIP_SHOW")
        if not ns.db then GossipTrace("退出：存档未初始化"); return end
        if InCombatLockdown() then GossipTrace("退出：角色战斗锁定"); return end
        if IsInRestrictedCombatInstance() then GossipTrace("退出：常规副本休眠判断"); return end
        if (ns.staging and ns.staging.isDirty) or (ns.MainFrame and ns.MainFrame.compactDraft) then
            GossipTrace("退出：队伍编辑尚未保存")
            return
        end
        GossipTrace("设置 自动对话/自动加载", ns.db.settings.autoGossip, ns.db.settings.autoLoadTarget)

        local options = C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.GetOptions()
        GossipSnapshot(options)
        local npcID, npcName
        if gossipDebugEnabled then
            local ok, a, c = pcall(ns.AutoRouting.GetDialogNPCID, ns.AutoRouting, options)
            if not ok then GossipTrace("退出：身份解析报错", a); return end
            npcID, npcName = a, c
        else
            npcID, npcName = ns.AutoRouting:GetDialogNPCID(options)
        end
        GossipTrace("解析后 NPC ID/名称", npcID, npcName)
        local inScenario = IsInScenario()
        local route, rKey, stageMatches
        local verifiedOptionID

        -- Public, verified option IDs can identify a speaker whose unit
        -- name/GUID is secret. An existing binding is still required.
        for _, opt in ipairs(options or {}) do
            local optionID = opt.gossipOptionID
            local known = not ns:IsSecretValue(optionID) and KNOWN_PET_BATTLE_GOSSIP[optionID]
            if known and (not known.npcID or not npcID or npcID == known.npcID) then
                route, rKey = FindKnownGossipRoute(known, npcName)
                if route then verifiedOptionID = optionID end
                break
            end
        end

        local explicitRoute, explicitKey, explicitOption = GetExplicitGossipRoute(options, npcID, npcName)
        if explicitRoute then
            route, rKey, verifiedOptionID = explicitRoute, explicitKey, explicitOption
        end

        if inScenario then
            stageMatches = ns.AutoRouting:GetScenarioStageMatches()
            if not verifiedOptionID then
                route, rKey = ns:FindExistingRouteForNPC(npcID, npcName)
                -- A route matched to the actual dialog NPC is authoritative.
                -- Scenario text is only a team fallback, not a veto on this match.
            end
        elseif not verifiedOptionID then
            route, rKey = ns.AutoRouting:FindRouteForTarget(npcID, npcName)
        end
        local matchedTalkTarget = route ~= nil
        GossipTrace("直接绑定 键/是否匹配/场景", rKey, matchedTalkTarget, inScenario)

        local chosenOptionID = verifiedOptionID
        if not chosenOptionID and options and #options > 0 then
            local kwList = ns.GossipBattleKeywords or { "对战", "挑战", "宠物", "battle", "challenge", "fight" }
            for _, opt in ipairs(options) do
                if opt.name and not ns:IsSecretValue(opt.name) and opt.gossipOptionID and not ns:IsSecretValue(opt.gossipOptionID) then
                    local lowerOpt = strlower(opt.name)
                    for _, kw in ipairs(kwList) do
                        if string.find(lowerOpt, strlower(kw), 1, true) then
                            chosenOptionID = opt.gossipOptionID
                            break
                        end
                    end
                end
                if chosenOptionID then break end
            end
        end

        ns.db.gossipRouteMap = ns.db.gossipRouteMap or {}

        if not route and inScenario then
            local match = ResolveScenarioMatch(stageMatches)
            if match then route, rKey = match.route, match.key end
        elseif not route and chosenOptionID and ns.db.gossipRouteMap[chosenOptionID] then
            rKey = ns.db.gossipRouteMap[chosenOptionID]
            route = ns.db.routeMappings and ns.db.routeMappings[rKey]
        end

        if not matchedTalkTarget and (ns.db.settings.autoGossip or ns.db.settings.autoLoadTarget)
            and ns.AutoRouting.GetLearnableGossipOption and ns.ShowGossipLearningModal then
            local learnOption = ns.AutoRouting:GetLearnableGossipOption(options)
            if learnOption then
                if ns:ShowGossipLearningModal(learnOption, gossipGeneration) then return end
            end
        end

        if not route or not route.teams or #route.teams == 0 then
            GossipTrace("退出：没有绑定队伍", rKey, chosenOptionID)
            return
        end
        GossipTrace("最终绑定 键/第一队伍", rKey, route.teams[1])

        -- The routing panel's configured option index is authoritative. The
        -- known-option/keyword scan above is only for identifying a route; it
        -- must not silently override a user's choice with the first match.
        local configuredIndex = math.max(1, math.floor(tonumber(route.gossipIndex) or 1))
        local configuredOption = options and options[configuredIndex]
        if configuredOption and configuredOption.gossipOptionID
            and not ns:IsSecretValue(configuredOption.gossipOptionID) then
            chosenOptionID = configuredOption.gossipOptionID
            GossipTrace("使用目标设置的对话序号/选项ID/文字", configuredIndex, chosenOptionID, configuredOption.name)
        else
            chosenOptionID = nil
            GossipTrace("目标设置的对话序号无效，不自动点击", configuredIndex, options and #options or 0)
        end

        GossipTrace("待选择的选项ID", chosenOptionID)
        if chosenOptionID and rKey and matchedTalkTarget then
            ns.AutoRouting:RememberGossipRoute(rKey, chosenOptionID, false)
            ns.db.gossipRouteMap[chosenOptionID] = rKey
        end

        ns.db.lastActiveRouteKey = rKey
        local prevTeam = ns.db.teams[ns.db.selectedTeamIdx]
        local wasReadyBefore = prevTeam and ns.AutoRouting:IsCurrentLoadoutHealthyAndReady(prevTeam) and (prevTeam.name == route.teams[1])

        if ns.db.settings.autoLoadTarget and not ns.temporaryTeamActive then
            local targetID, targetName = ns.AutoRouting:GetUnitNPCID("target")
            if matchedTalkTarget or ns:FindExistingRouteForNPC(targetID, targetName) == route then
                LoadTargetTeam(ns.AutoRouting, route)
            end
        end

        if ns.db.settings.autoGossip and chosenOptionID and (matchedTalkTarget or not inScenario) then
            local newTeam = ns.db.teams[ns.db.selectedTeamIdx]
            local needEquipDelay = ns.db.settings.autoLoadTarget and not (wasReadyBefore and newTeam == prevTeam)
            if needEquipDelay then
                GossipTrace("等待换队 0.45 秒")
                local generation = gossipGeneration
                C_Timer.After(0.45, function()
                    if generation == gossipGeneration and ns.db.settings.autoGossip and not InCombatLockdown()
                        and not (C_PetBattles and C_PetBattles.IsInBattle())
                        and not (ns.staging and ns.staging.isDirty)
                        and not (ns.MainFrame and ns.MainFrame.compactDraft) then
                        SelectGossipWithTrace(chosenOptionID)
                    else
                        GossipTrace("退出：延迟期间对话变化、正在编辑队伍、开关关闭或已进入战斗")
                    end
                end)
            else
                SelectGossipWithTrace(chosenOptionID)
            end
        else
            GossipTrace("退出：自动选择条件不成立 开关/选项ID/直接匹配/场景", ns.db.settings.autoGossip, chosenOptionID, matchedTalkTarget, inScenario)
        end

    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not ns:IsSecretValue(arg1) and arg1 == "player" then
            local s2 = not ns:IsSecretValue(arg2) and arg2 or nil
            local s3 = not ns:IsSecretValue(arg3) and arg3 or nil
            if s3 == REVIVE_PETS_SPELL_ID or s2 == REVIVE_PETS_SPELL_ID then
                ns._reviveHoldRouteKey = nil
                ns._reviveResetPending = true
                ThrottledEnsurePrepared(0.45)
                C_Timer.After(0.35, function()
                    if ns.RefreshAllUI then ns:RefreshAllUI(true) end
                end)
            end
        end

    elseif event == "SPELL_UPDATE_COOLDOWN" then
        local inPetBattle = C_PetBattles and C_PetBattles.IsInBattle()
        if (InCombatLockdown() or IsInRestrictedCombatInstance()) and not inPetBattle then return end

        local now = GetTime()
        if now - lastCooldownPollTime < 0.25 then return end
        lastCooldownPollTime = now

        if not inPetBattle then
            local nowReady = ns:GetRevivePetCooldownRemain() <= 0
            if not nowReady then ScheduleReviveReadyCheck() end
            if nowReady and not wasReviveReady then
                wasReviveReady = true
                if ns.ShowUIFeedback and ns.db.settings.reviveReadyNotice ~= false then ns:ShowUIFeedback("|cffff4040" .. ns:T("复活战斗宠物已就绪") .. "|r") end
                ThrottledEnsurePrepared(0.3)
            else
                wasReviveReady = nowReady
            end
        elseif ns.UpdateBattleHUD and ns.BattleHUD and ns.BattleHUD:IsShown() and ns.db and ns.db.settings and ns.db.settings.hudMonitorExpanded then
            ns:UpdateBattleHUD(true)
        end

    elseif event == "PLAYER_XP_UPDATE" then
        if ns.UpdateBattleHUD and ns.BattleHUD and ns.BattleHUD:IsShown() then
            ns:UpdateBattleHUD()
        end

    elseif event == "PET_BATTLE_OPENING_START" then
        ns._reviveHoldRouteKey = nil
        ClearAutoTarget()
        if ns.ScriptEngine.resumedBattle then return end
        if ns.DungeonStageBar then ns.DungeonStageBar:Hide() end
        SnapshotBattleStartStats()
        local se = ns.ScriptEngine
        se.battleStateKnown = true
        wipe(se.logs)
        se.currentRound = 1
        se.lastCompletedRound = 0
        se.ignoredRoundEvents = 0
        se.lastRoundEvent = nil
        se.lastLogKey = ""
        se._lastExecTime = 0
        inRoundPlayback = false

        local ally = Enum.BattlePetOwner.Ally
        local enemy = Enum.BattlePetOwner.Enemy
        battleOwners[1] = ally
        battleOwners[2] = enemy
        local aSlot = C_PetBattles.GetActivePet(ally) or 1
        local eSlot = C_PetBattles.GetActivePet(enemy) or 1
        se.sideRound[ally] = 1
        se.sideRound[enemy] = 1
        se.lastActiveSlot[ally] = aSlot
        se.lastActiveSlot[enemy] = eSlot
        se.swappedInRound[ally] = false
        se.swappedInRound[enemy] = false
        wipe(se.playedSlots[ally])
        wipe(se.playedSlots[enemy])
        se.playedSlots[ally][aSlot] = true
        se.playedSlots[enemy][eSlot] = true

        se:AddLog(string.format(ns:T("就绪 - 按 |cff3b82f6[%s]|r 执行"), ns.FormatHotKeyDisplay and ns:FormatHotKeyDisplay() or "SPACE"))
        if ns.ShowBattleHUD then ns:ShowBattleHUD(true) end
        ns:SetupBattleEnemyBreedHUD()
        C_Timer.After(0.2, function()
            ns:UpdateBattleEnemyBreedDisplay()
            if ns.UpdateBattleHUD then ns:UpdateBattleHUD() end
        end)

    elseif event == "PET_BATTLE_ACTION_SELECTED" then
        inRoundPlayback = true
        ns.ScriptEngine._lastExecTime = 0
        ns:UpdateBattleEnemyBreedDisplay()
        if ns.UpdateBattleHUD then ns:UpdateBattleHUD() end

    elseif event == "PET_BATTLE_PET_CHANGED" then
        local se = ns.ScriptEngine
        se._lastExecTime = 0
        battleOwners[1] = Enum.BattlePetOwner.Ally
        battleOwners[2] = Enum.BattlePetOwner.Enemy
        for i = 1, 2 do
            local owner = battleOwners[i]
            local curSlot = C_PetBattles.GetActivePet(owner)
            if curSlot then
                se.playedSlots[owner][curSlot] = true
                if curSlot ~= se.lastActiveSlot[owner] then
                    se.lastActiveSlot[owner] = curSlot
                    se.sideRound[owner] = 1
                    if inRoundPlayback then
                        se.swappedInRound[owner] = true
                    end
                end
            end
        end
        ns:UpdateBattleEnemyBreedDisplay()
        if ns.UpdateBattleHUD then ns:UpdateBattleHUD() end

    elseif event == "PET_BATTLE_PET_ROUND_PLAYBACK_COMPLETE" then
        local se = ns.ScriptEngine
        -- Opening playback (round 0) is not a completed combat turn.
        -- Process each positive round once; invalid or duplicate events must
        -- not advance either the global counter or the active pet's counter.
        local finishedRound = not ns:IsSecretValue(arg1) and tonumber(arg1) or nil
        se.lastRoundEvent = finishedRound
        if not finishedRound or finishedRound < 1 or finishedRound % 1 ~= 0
            or finishedRound <= (se.lastCompletedRound or 0) then
            se.ignoredRoundEvents = (se.ignoredRoundEvents or 0) + 1
            return
        end
        se.lastCompletedRound = finishedRound
        se.currentRound = finishedRound + 1
        se._lastExecTime = 0
        inRoundPlayback = false

        battleOwners[1] = Enum.BattlePetOwner.Ally
        battleOwners[2] = Enum.BattlePetOwner.Enemy
        for i = 1, 2 do
            local owner = battleOwners[i]
            local curSlot = C_PetBattles.GetActivePet(owner)
            if curSlot then
                se.playedSlots[owner][curSlot] = true
            end
            if se.swappedInRound[owner] then
                se.sideRound[owner] = 1
                se.swappedInRound[owner] = false
            else
                se.sideRound[owner] = (se.sideRound[owner] or 1) + 1
            end
        end

        ns:UpdateBattleEnemyBreedDisplay()
        if ns.UpdateBattleHUD then ns:UpdateBattleHUD() end

    elseif event == "PET_BATTLE_CLOSE" then
        inRoundPlayback = false
        ns.ScriptEngine.battleStateKnown = false
        ns.ScriptEngine.resumedBattle = false
        if ns.ShowBattleHUD then ns:ShowBattleHUD(false) end
        battleEndReportSerial = battleEndReportSerial + 1
        local reportSerial = battleEndReportSerial
        local previousTeam = ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
        local previousPetIDs = CaptureBattleEndLoadout()
        ns._battleEndReportPending = true
        C_Timer.After(0.6, function()
            if reportSerial ~= battleEndReportSerial then return end
            if ns.InvalidatePetAndTeamCache then
                ns:InvalidatePetAndTeamCache()
            end
            RecordBattleEndStats()
            ns.AutoRouting:EnsurePreparedRouteAndTeam(false, true)
            if not (ns._equippingUntil and GetTime() < ns._equippingUntil) then
                ns.Leveling:RefreshSelectedSlot()
            end
            if ns.RefreshAllUI then ns:RefreshAllUI() end
            local equipRemain = ns._equippingUntil and (ns._equippingUntil - GetTime()) or 0
            local reportDelay = math.max(0.6, equipRemain + 0.15)
            C_Timer.After(reportDelay, function()
                if reportSerial ~= battleEndReportSerial then return end
                ns._battleEndReportPending = nil
                ShowBattleEndTeamReport(previousTeam, previousPetIDs)
                if ns.RefreshAllUI then ns:RefreshAllUI() end
            end)
        end)

    elseif event == "PET_JOURNAL_LIST_UPDATE" then
        if ns._suppressJournalFilterEvent then return end
        local numTotal, numCol = C_PetJournal.GetNumPets()
        local colUnchanged = (numCol ~= nil and numCol == lastKnownCollectedCount)
            and (numTotal ~= nil and numTotal == lastKnownTotalCount)
        lastKnownCollectedCount = numCol or lastKnownCollectedCount
        lastKnownTotalCount = numTotal or lastKnownTotalCount

        local isSelfEquipping = (ns._equippingUntil ~= nil and GetTime() < ns._equippingUntil and colUnchanged)
        local uiVisible = (ns.MainFrame and ns.MainFrame:IsVisible()) or (ns.RoutingModal and ns.RoutingModal:IsVisible())
        if not isSelfEquipping then
            local now = GetTime()
            if not colUnchanged or (now - lastJournalInvalidateTime > 0.25) then
                lastJournalInvalidateTime = now
                if ns.InvalidatePetAndTeamCache then
                    ns:InvalidatePetAndTeamCache()
                end
            end
            if not InCombatLockdown() and not IsInRestrictedCombatInstance() and not (C_PetBattles and C_PetBattles.IsInBattle()) then
                local team = ns.db and ns.db.teams[ns.db.selectedTeamIdx]
                if team and team.hasLevelingSlot and ns.Leveling:GetManualQueueCount() == 0 then
                    ns.Leveling:AssignTopPetToLevelingSlot()
                end
                ThrottledEnsurePrepared(0.4)
            end
        end

        if uiVisible then
            journalRefreshNeedsFull = journalRefreshNeedsFull or not isSelfEquipping
            if not journalRefreshPending then
                journalRefreshPending = true
                C_Timer.After(0.15, RefreshAfterJournalUpdate)
            end
        end
    end
end)

function ns.AutoRouting:ProcessCurrentGossip()
    if GossipFrame and GossipFrame:IsShown() then
        engineFrame:GetScript("OnEvent")(engineFrame, "GOSSIP_SHOW")
    end
end
