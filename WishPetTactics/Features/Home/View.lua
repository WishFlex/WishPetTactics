local ADDON_NAME, ns = ...

-- nil preserves the drawer's saved keyword. Other views pass their own text.
function ns:GetHomePetList(mode, query)
    if mode == "QUEUE" then
        local rows = self.Leveling:GetQueue(query)
        return rows, self.Leveling:GetQueueRevision()
    end
    local rows = self.SearchFilter:GetFilteredPets(query)
    return rows, self.SearchFilter:GetResultsRevision()
end

function ns:QueueCountLabel(visible, total)
    return visible == total and tostring(total) or (visible .. "/" .. total)
end
local Theme = ns.Theme

local function IsPetSpellTargeting()
    return SpellIsTargeting and SpellIsTargeting()
end

local function HandlePetSpellClick(button, petID)
    if not IsPetSpellTargeting() then return false end
    if button == "LeftButton" and petID then
        C_PetJournal.SpellTargetBattlePet(petID)
    end
    return true
end

local function SafeShowPetDetail(anchor, petData, isPinned)
    if not petData or not ns.ShowPetDetailTooltip then return end
    if ns.isReorderingQueueList then return end
    if isPinned and ns.PetCardModal then
        ns.PetCardModal.isPinned = false
    end
    ns:ShowPetDetailTooltip(anchor, petData, isPinned == true)
end

local function SafeHidePetDetail(force)
    if ns.HidePetDetailTooltip then
        ns:HidePetDetailTooltip(force == true)
    end
end

function ns:ApplyHealthBarColor(bar, hpPct, isDead)
    if isDead or hpPct <= 0 then
        bar:SetStatusBarColor(0.82, 0.12, 0.16, 0.92)
    elseif hpPct < 35 then
        bar:SetStatusBarColor(0.92, 0.22, 0.22, 0.95)
    elseif hpPct < 75 then
        bar:SetStatusBarColor(0.95, 0.62, 0.08, 0.95)
    else
        bar:SetStatusBarColor(0.06, 0.78, 0.50, 0.95)
    end
end

function ns:MarkHomeSlotChanged(slot)
    self.staging.changedSlots = self.staging.changedSlots or {}
    self.staging.changedSlots[slot] = true
end

function ns:SetHomeSlotThreshold(team, slot, value)
    if self:GetSlotThreshold(team, slot) == value then return end
    self:SetSlotThreshold(team, slot, value)
    -- Thresholds are immediate settings, independent of unsaved loadout edits.
    -- Keep an existing rollback snapshot in sync so logout or Undo cannot
    -- silently discard this setting while restoring the rest of the team.
    local staging = self.staging
    if team and staging and staging.teamBackup and staging.backupTeamIdx == self.db.selectedTeamIdx
        and self.db.teams[self.db.selectedTeamIdx] == team then
        staging.teamBackup.slotThresholds = CopyTable(team.slotThresholds or {})
        if staging.backupSlotDefaults then
            staging.backupSlotDefaults.thresholds = CopyTable(self.db.defaultSlotThresholds or {})
        end
    end
end

function ns:SaveStagingToCurrentTeam()
    local team = ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
    if not team then return false end
    local inBattle = InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle())

    team.pets = team.pets or { nil, nil, nil }
    team.speciesLoadout = team.speciesLoadout or { 0, 0, 0 }
    team.abilities = team.abilities or { {0,0,0}, {0,0,0}, {0,0,0} }

    local lvSlot = team.levelingSlot or (ns.db and ns.db.settings.levelingSlot) or 2
    local changed = ns.staging.changedSlots or {}
    local queueActive = team.hasLevelingSlot and ns.Leveling:GetManualQueueCount() > 0
    for s = 1, 3 do
        if ns:IsLevelingSlot(team, s) then
            if not (team.levelingFallbacks and team.levelingFallbacks[s]) then
                local fallback = ns:GetSavedSlotFallback(team, s)
                if fallback then
                    team.levelingFallbacks = team.levelingFallbacks or {}
                    team.levelingFallbacks[s] = fallback
                else ns.Leveling:CaptureSlotFallback(team, s, true) end
            end
            if not queueActive and changed[s] and team.levelingFallbacks[s].petID then
                ns.Leveling:CaptureSlotFallback(team, s)
            end
            team.pets[s] = "LEVELING"
            team.speciesLoadout[s] = 0
        elseif changed[s] or not team.explicitSlots and not ns.staging.changedSlots then
            local pID, a1, a2, a3 = C_PetJournal.GetPetLoadOutInfo(s)
            if pID then
                local spID = C_PetJournal.GetPetInfoByPetID(pID) or 0
                team.pets[s] = pID
                team.speciesLoadout[s] = spID
                team.abilities[s] = ns.AutoRouting:ValidateAbilitiesForSpecies(spID, { a1 or 0, a2 or 0, a3 or 0 })
                ns.AutoRouting:RememberSlotSpeciesSkills(s, spID, team.abilities[s])
            else
                team.pets[s] = nil
                team.speciesLoadout[s] = 0
                team.abilities[s] = { 0, 0, 0 }
            end
        end
    end

    if ns.staging.manualAbilities then team.manualAbilities = true end
    ns.staging.isDirty = false
    ns.staging.teamBackup = nil
    ns.staging.backupTeamIdx = nil
    ns.staging.manualAbilities = nil
    ns.staging.changedSlots = nil
    ns.staging.backupSlotDefaults = nil
    ns.staging.backupLoadout = nil
    if team.hasLevelingSlot and not inBattle then ns.Leveling:AssignTopPetToLevelingSlot() end
    if ns.TeamMatrixModal then ns.TeamMatrixModal._treeDirty = true end
    if ns.RefreshAllUI then ns:RefreshAllUI() end
    if ns.ShowUIFeedback then ns:ShowUIFeedback(ns:UXText("saved")) end
    return true
end

function ns:RestoreHomeTeamBackup()
    local team = ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]
    if not team then return end
    if ns.staging and ns.staging.teamBackup and ns.staging.backupTeamIdx == ns.db.selectedTeamIdx then
        local b = ns.staging.teamBackup
        team.pets            = CopyTable(b.pets or { nil, nil, nil })
        team.speciesLoadout  = CopyTable(b.speciesLoadout or { 0, 0, 0 })
        team.abilities       = CopyTable(b.abilities or { {0,0,0}, {0,0,0}, {0,0,0} })
        team.randomSlots     = CopyTable(b.randomSlots or {})
        team.hasLevelingSlot = b.hasLevelingSlot and true or false
        team.levelingSlot    = b.levelingSlot or 2
        team.levelingSlots = b.levelingSlots and CopyTable(b.levelingSlots)
        team.levelingFallbacks = b.levelingFallbacks and CopyTable(b.levelingFallbacks)
        team.slotThresholds  = CopyTable(b.slotThresholds or { [1] = 0, [2] = 0, [3] = 0 })
        team.levelingFallback = b.levelingFallback and CopyTable(b.levelingFallback)
        ns.staging.revertLoadout = ns.staging.backupLoadout
        if ns.staging.backupSlotDefaults then
            ns.db.settings.levelingSlot = ns.staging.backupSlotDefaults.levelingSlot
            ns.db.defaultSlotThresholds = ns.staging.backupSlotDefaults.thresholds
        end
    end
    ns.staging.backupSlotDefaults = nil
    ns.staging.backupLoadout = nil
    ns.staging.manualAbilities = nil
    ns.staging.changedSlots = nil

    ns.staging.isDirty = false
    ns.staging.teamBackup = nil
    ns.staging.backupTeamIdx = nil
    if ns.TeamMatrixModal then ns.TeamMatrixModal._treeDirty = true end
    return team
end

function ns:RevertCurrentTeamToDefault()
    local team = self:RestoreHomeTeamBackup()
    if not team then return false end
    if not InCombatLockdown() and not (C_PetBattles and C_PetBattles.IsInBattle()) then
        ns.AutoRouting:ApplyTeamData(team)
    elseif ns.RefreshAllUI then
        ns:RefreshAllUI()
    end
    return true
end

-- 仅在首次脏改当前队伍槽位前执行单次快照，平时浏览与点击刷新零深拷贝
function ns:EnsureTeamBackup()
    local idx = ns.db and ns.db.selectedTeamIdx
    local team = idx and ns.db and ns.db.teams and ns.db.teams[idx]
    if team and (not ns.staging.isDirty or ns.staging.backupTeamIdx ~= idx or not ns.staging.teamBackup) then
        ns.staging.teamBackup = CopyTable(team)
        ns.staging.backupTeamIdx = idx
        local loadout = {}
        for slot = 1, 3 do
            local petID, a1, a2, a3 = C_PetJournal.GetPetLoadOutInfo(slot)
            loadout[slot] = {petID = petID, abilities = {a1 or 0, a2 or 0, a3 or 0}}
        end
        ns.staging.backupLoadout = loadout
        ns.staging.backupSlotDefaults = {
            levelingSlot = ns.db.settings.levelingSlot,
            thresholds = CopyTable(ns.db.defaultSlotThresholds or {}),
        }
    end
end

-- ==================== 1. 宠物与练级列表抽屉（支持自由拖拽排序 + 筛选持久化回填） ====================
function ns:UpdatePetDrawerAnchor()
    local pm = ns.PetPickerModal
    local f = ns.MainFrame
    if not pm or not f then return end

    pm:ClearAllPoints()
    if ns.TeamBuilderModal and ns.TeamBuilderModal:IsVisible() then
        pm:SetParent(ns.TeamBuilderModal)
        pm:SetPoint("TOPLEFT", ns.TeamBuilderModal, "TOPRIGHT", 6, 0)
        pm:SetHeight(620)
        pm:SetFrameStrata("FULLSCREEN_DIALOG")
        pm:SetFrameLevel((ns.TeamBuilderModal:GetFrameLevel() or 145) + 10)
    else
        pm:SetParent(f)
        pm:SetPoint("TOPLEFT", f, "TOPRIGHT", 6, 0)
        pm:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", 6, 0)
        pm:SetFrameStrata("FULLSCREEN_DIALOG")
        pm:SetFrameLevel(130)
    end
end

local QUEUE_GHOST_BG = { 0.157, 0.157, 0.157, 0.96 }

local function EnsureQueueDragGhost()
    if ns.QueueDragGhost then return ns.QueueDragGhost end

    local ghost = CreateFrame("Frame", "WishPetTacticsQueueDragGhost", UIParent, "BackdropTemplate")
    ghost:SetSize(256, 44)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetFrameLevel(700)
    ghost:EnableMouse(false)
    Theme:ApplyBackdrop(ghost, QUEUE_GHOST_BG, Theme.Colors.borderBlue, false)
    ghost:Hide()

    ghost.icon = Theme:CreateCroppedIcon(ghost, 32)
    ghost.icon:SetPoint("LEFT", 7, 0)
    ghost.icon:EnableMouse(false)

    ghost.titleTxt = ghost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ghost.titleTxt:SetPoint("TOPLEFT", ghost.icon, "TOPRIGHT", 8, -2)
    ghost.titleTxt:SetPoint("RIGHT", -8, 0)
    ghost.titleTxt:SetJustifyH("LEFT")
    ghost.titleTxt:SetWordWrap(false)
    Theme:HookLocalizedFontString(ghost.titleTxt)

    ghost.hintTxt = ghost:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ghost.hintTxt:SetPoint("BOTTOMLEFT", ghost.icon, "BOTTOMRIGHT", 8, 2)
    ghost.hintTxt:SetPoint("RIGHT", -8, 0)
    ghost.hintTxt:SetJustifyH("LEFT")
    ghost.hintTxt:SetWordWrap(false)
    Theme:HookLocalizedFontString(ghost.hintTxt)

    ns.QueueDragGhost = ghost
    return ghost
end

-- The compact list and minimal picker have local searches. The drawer uses
-- the saved keyword. Clearing a search must not reset the other two inputs.
local function ClearListSearch(panel)
    local box = panel.searchBox or panel.search
    if box.searchClearButton then
        box.searchClearButton:Click()
    else
        box:SetText("")
        box:SetFocus()
    end
end

function ns:BindListFilterButton(button, panel, localSearch)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button._tooltipMaxWidth = 360
    local defaultText = button._actionTooltip
    local function TooltipText()
        return ns:GetFilterButtonTooltipText(panel.mode == "QUEUE", localSearch and localSearch:GetText(), defaultText)
    end
    if button.actionIcon then
        button._actionTooltip = TooltipText
    else
        button:SetScript("OnEnter", function(self)
            self.icon:SetVertexColor(0.22, 0.88, 1, 1)
            ns:ShowCustomTooltip(self, "ANCHOR_TOP", TooltipText())
        end)
        button:SetScript("OnLeave", function(self)
            if (self._activeFilterCount or 0) == 0 then self.icon:SetVertexColor(1, 1, 1, 1) end
            ns:HideCustomTooltip(self)
        end)
        button:HookScript("OnHide", function(self) ns:HideCustomTooltip(self) end)
    end
    button:SetScript("OnClick", function(self, mouseButton)
        ns:HideCustomTooltip(self)
        local isQueue = panel.mode == "QUEUE"
        if mouseButton == "RightButton" then
            if localSearch and ns.SearchFilter:CountActive(isQueue, "") == 0 then
                if localSearch:GetText() ~= "" then ClearListSearch(panel) end
            else
                ns:ResetFiltersAndRefresh(isQueue, localSearch and localSearch:GetText())
            end
        elseif isQueue then
            ns:ToggleQueueFilterMenu(self)
        else
            ns:TogglePetFilterMenu(self)
        end
    end)
end

local function EmptyListMessage(panel, query, queueCount, ownedOnly)
    if panel.mode == "TEAMS" then
        if query ~= "" then return ns:T("没有符合条件的队伍。"), "SEARCH" end
        if panel == ns.MainFrame.compactLeft then return ns:T("还没有队伍，点击左下方「新建队伍」开始。") end
        return ns:T("没有符合条件的队伍。")
    end
    local isQueue = panel.mode == "QUEUE"
    if isQueue then
        if queueCount == 0 then return ns:T("练级队列为空，可一键导入未满级宠物。"), "IMPORT" end
    else
        local state = ns.SearchFilter:GetPetState()
        if not state.showCollected and not state.showUncollected then
            return ns:T("请至少选择一种收集状态。"), "RESET"
        end
        if ownedOnly and not state.showCollected then
            return ns:T("此处只能选择已收集的宠物。"), "RESET"
        end
        if ns._petCacheDirty and (not ns._petCache or ns._petCache.entryCount == 0) then
            return ns:T("正在读取宠物图鉴…")
        end
    end
    if query ~= "" then
        if isQueue then return ns:TF("队列共 %d 只，当前搜索无匹配结果。", queueCount), "SEARCH" end
        return ns:T("当前搜索没有匹配的宠物。"), "SEARCH"
    end
    local count = ns.SearchFilter:CountActive(isQueue, "")
    if count > 0 then
        if isQueue then return ns:TF("队列共 %d 只，当前筛选结果为 0。", queueCount), "RESET" end
        return ns:TF("没有符合当前 %d 项筛选条件的宠物。", count), "RESET"
    end
    if isQueue then return ns:T("队列中暂无符合当前筛选条件的宠物。") end
    return ns:T("没有符合条件的宠物。")
end

function ns:UpdateListEmptyState(panel, empty, query, queueCount, ownedOnly)
    local label = panel.emptyText or panel.empty
    label:SetShown(empty)
    local message, action
    if empty then
        message, action = EmptyListMessage(panel, strtrim(query or ""), queueCount, ownedOnly)
        label:SetText(message)
    end
    if panel.queueImportBtn then panel.queueImportBtn:SetShown(action == "IMPORT") end
    local recover = action == "SEARCH" or action == "RESET"
    if recover and not panel.recoverButton then
        local button = Theme:CreateFlatButton(panel.listBox or panel.list or panel, 200, 26, "", "PRIMARY")
        button:SetPoint("TOP", label, "BOTTOM", 0, -10)
        button:RegisterForClicks("LeftButtonUp")
        button:SetScript("OnClick", function(self)
            if self.action == "SEARCH" then
                ClearListSearch(panel)
            elseif self.action == "RESET" then
                ns:ResetFiltersAndRefresh(panel.mode == "QUEUE", "")
            end
        end)
        panel.recoverButton = button
    end
    if panel.recoverButton then
        panel.recoverButton.action = action
        panel.recoverButton:SetShown(recover)
        if recover then
            panel.recoverButton.text:SetText(action == "SEARCH" and ns:T("清除搜索") or ns:T("重置全部筛选"))
        end
    end
end

function ns:TogglePetPickerDrawer(targetSlot, defaultTab, fromHeaderBtn)
    local f = ns.MainFrame
    if not f then return end

    if targetSlot then
        ns.db.activeTargetSlot = targetSlot
    end

    local isBuilderOpen = (ns.TeamBuilderModal and ns.TeamBuilderModal:IsShown())
    if ns.PetPickerModal and ns.PetPickerModal:IsShown() and not isBuilderOpen then
        if fromHeaderBtn or ns.PetPickerModal.lastSlot == targetSlot then
            SafeHidePetDetail(true)
            ns.PetPickerModal:Hide()
            ns.PetPickerModal.lastSlot = nil
            if f.UpdatePetHubBtnState then f:UpdatePetHubBtnState() end
            return
        end
    end

    if not ns.PetPickerModal then
        local pm = CreateFrame("Frame", "WishPetTacticsPetPickerModal", f, "BackdropTemplate")
        pm:Hide() -- First Show must fire after the panel has finished construction.
        pm:SetSize(380, 620)
        pm:SetPoint("TOPLEFT", f, "TOPRIGHT", 6, 0)
        pm:SetFrameStrata("FULLSCREEN_DIALOG")
        pm:SetFrameLevel(130)
        pm:SetMovable(true)
        pm:SetClampedToScreen(true)
        pm:EnableMouse(true)
        pm:RegisterForDrag("LeftButton")
        pm:SetScript("OnDragStart", pm.StartMoving)
        pm:SetScript("OnDragStop", pm.StopMovingOrSizing)
        Theme:ApplyBackdrop(pm, Theme.Colors.bgPopup, Theme.Colors.border, true)
        pm.offset = 0
        pm.mode = (ns.db and ns.db.settings and ns.db.settings.lastPetDrawerTab) or "PETS"
        pm.selectedPetID = nil

        local title = pm:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", 14, -14)
        Theme:HookLocalizedFontString(title)
        pm.title = title

        local closeBtn = Theme:CreateCloseIconButton(pm, function()
            SafeHidePetDetail(true)
            pm:Hide()
            pm.lastSlot = nil
        end)
        closeBtn:SetPoint("TOPRIGHT", -14, -14)

        local tabPets = Theme:CreateActionButton(pm, 108, 24, "宠物列表", "summon")
        tabPets:SetPoint("TOPLEFT", 14, -40)
        local tabQueue = Theme:CreateActionButton(pm, 108, 24, "练级队列", "queue")
        tabQueue:SetPoint("LEFT", tabPets, "RIGHT", 6, 0)
        local filterBtn = Theme:CreateActionButton(pm, 32, 24, "筛选", "filter", "筛选宠物或练级队列", nil, true)
        ns:BindListFilterButton(filterBtn, pm)
        filterBtn:SetPoint("RIGHT", -14, 0)
        filterBtn:SetPoint("TOP", tabPets, "TOP", 0, 0)
        pm.filterBtn = filterBtn
        pm.petsTabButton, pm.queueTabButton = tabPets, tabQueue

        local searchBox = Theme:CreateFlatEditBox(pm, 352, 24, "搜索宠名 / 技能 / 拼音 / 备注...")
        searchBox:SetPoint("TOPLEFT", 14, -70)
        pm.searchBox = searchBox

        local listBox = CreateFrame("Frame", nil, pm, "BackdropTemplate")
        listBox:SetPoint("TOPLEFT", 14, -100)
        listBox:SetPoint("BOTTOMRIGHT", -14, 46)
        listBox:SetClipsChildren(true)
        listBox:EnableMouseWheel(true)
        Theme:ApplyBackdrop(listBox, Theme.Colors.bgInput, Theme.Colors.border, false)
        pm.listBox = listBox

        local emptyText = listBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        emptyText:SetPoint("CENTER", listBox, "CENTER", 0, 14)
        emptyText:SetWidth(310)
        emptyText:SetJustifyH("CENTER")
        emptyText:SetText(ns:T("练级队列为空，可一键导入未满级宠物。"))
        Theme:HookLocalizedFontString(emptyText)
        emptyText:Hide()
        pm.emptyText = emptyText

        local queueImportBtn = Theme:CreateActionButton(listBox, 156, 26, "导入未满级宠物", "import", "一键导入所有未满级宠物到练级队列", "PRIMARY")
        queueImportBtn:SetPoint("TOP", emptyText, "BOTTOM", 0, -10)
        queueImportBtn:SetScript("OnClick", function()
            if ns.Leveling and ns.Leveling.ImportUnleveledPets then
                ns.Leveling:ImportUnleveledPets()
            end
        end)
        queueImportBtn:Hide()
        pm.queueImportBtn = queueImportBtn

        local scrollTrack, scrollThumb = Theme:CreateCustomScrollBar(listBox, {
            minThumbH = 28, fallbackTrackH = 460,
            onRatioChange = function(ratio)
                local maxOff = math.max(0, (pm.totalDataCount or 0) - MAX_ROWS)
                if maxOff <= 0 then return end
                local newOff = math.floor(ratio * maxOff + 0.5)
                if newOff ~= pm.offset then
                    pm.offset = newOff
                    pm:RenderRows()
                end
            end,
        })
        pm.scrollTrack = scrollTrack
        pm.scrollThumb = scrollThumb

        -- 练级队列拖拽高亮插入指示线
        local dropIndicator = CreateFrame("Frame", nil, listBox)
        dropIndicator:SetHeight(14)
        dropIndicator:SetPoint("LEFT", listBox, "LEFT", 6, 0)
        dropIndicator:SetPoint("RIGHT", listBox, "RIGHT", -16, 0)
        dropIndicator:SetFrameLevel(listBox:GetFrameLevel() + 25)
        dropIndicator:EnableMouse(false)
        dropIndicator:Hide()

        local glowTex = dropIndicator:CreateTexture(nil, "BACKGROUND")
        glowTex:SetHeight(9)
        glowTex:SetPoint("LEFT", 0, 0)
        glowTex:SetPoint("RIGHT", 0, 0)
        glowTex:SetTexture("Interface\\Buttons\\WHITE8X8")
        glowTex:SetVertexColor(0.00, 0.78, 1.00, 0.28)

        local coreLine = dropIndicator:CreateTexture(nil, "ARTWORK")
        coreLine:SetHeight(3)
        coreLine:SetPoint("LEFT", 0, 0)
        coreLine:SetPoint("RIGHT", 0, 0)
        coreLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        coreLine:SetVertexColor(0.00, 0.96, 1.00, 1.00)
        Theme:SnapTextureToPixel(coreLine)

        local leftArr = Theme:CreateArrowTexture(dropIndicator, 12, "RIGHT")
        leftArr:SetPoint("LEFT", -3, 0)
        leftArr:SetVertexColor(1.00, 0.82, 0.00, 1.00)

        local rightArr = Theme:CreateArrowTexture(dropIndicator, 12, "LEFT")
        rightArr:SetPoint("RIGHT", 3, 0)
        rightArr:SetVertexColor(1.00, 0.82, 0.00, 1.00)

        local rankPill = CreateFrame("Frame", nil, dropIndicator, "BackdropTemplate")
        rankPill:SetSize(108, 18)
        rankPill:SetPoint("CENTER", 0, 0)
        rankPill:SetFrameLevel(dropIndicator:GetFrameLevel() + 2)
        Theme:ApplyBackdrop(rankPill, { 0.163, 0.163, 0.163, 0.98 }, Theme.Colors.borderBlue, false)
        rankPill.text = rankPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rankPill.text:SetPoint("CENTER", 0, 0)
        Theme:HookLocalizedFontString(rankPill.text)
        dropIndicator.rankPill = rankPill

        pm.dropIndicator = dropIndicator

        local MAX_ROWS = 7
        local ROW_HEIGHT = 64
        local ROW_STEP = 66

        local function FinishQueueDrag()
            if not pm.draggingSourcePetID then return end
            local srcID = pm.draggingSourcePetID
            local dstID = pm.dragTargetPetID
            local insAfter = pm.dragInsertAfter
            local overList = listBox:IsVisible() and listBox:IsMouseOver()

            pm.draggingSourcePetID = nil
            pm._dragSourceIndex, pm._dragDataList, pm._dragDataRevision = nil, nil, nil
            pm._dragIndicatorRow, pm._dragIndicatorAfter = nil, nil
            pm._dragPreviewRank, pm._dragPreviewIsCurrent, pm._dragHintMode = nil, nil, nil
            pm.dragTargetPetID = nil
            pm.dragHoverRowIdx = nil
            pm.dragInsertAfter = false
            dropIndicator:Hide()

            if ns.QueueDragGhost then
                ns.QueueDragGhost:SetScript("OnUpdate", nil)
                ns.QueueDragGhost:Hide()
            end

            if overList then
                ns.isReorderingQueueList = false
                ns.draggingQueuePetID = nil
                ns.draggingPetID = nil
                ClearCursor()

                if srcID and dstID and srcID ~= dstID then
                    ns.Leveling:ReorderQueueByDrag(srcID, dstID, insAfter)
                    pm:Refresh()
                    ns:RefreshLoadoutCabin()
                else
                    pm:RenderRows()
                end
            else
                pm:RenderRows()
                C_Timer.After(0, function()
                    ns.isReorderingQueueList = false
                    ns.draggingQueuePetID = nil
                    ns.draggingPetID = nil
                    ns.queueDropHandledBySlot = false
                end)
            end
        end
        pm.FinishQueueDrag = FinishQueueDrag

        local autoScrollElapsed = 0
        local function UpdateQueueDragState(_, elapsed)
            if not pm.draggingSourcePetID or not IsMouseButtonDown("LeftButton") then
                FinishQueueDrag()
                return
            end

            local ghost = ns.QueueDragGhost
            local rawX, rawY = GetCursorPosition()
            if ghost then
                local gScale = ghost:GetEffectiveScale() or 1
                ghost:ClearAllPoints()
                ghost:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (rawX / gScale) + 14, (rawY / gScale) - 10)
            end

            if listBox:IsVisible() and listBox:IsMouseOver() then
                local lScale = listBox:GetEffectiveScale() or 1
                local cy = rawY / lScale
                local boxTop = listBox:GetTop()
                local boxBottom = listBox:GetBottom()
                local totalItems = pm.totalDataCount or 0
                local maxOff = math.max(0, totalItems - MAX_ROWS)

                autoScrollElapsed = autoScrollElapsed + (elapsed or 0.016)
                if boxTop and (boxTop - cy) < 26 and pm.offset > 0 then
                    if autoScrollElapsed >= 0.13 then
                        autoScrollElapsed = 0
                        pm.offset = math.max(0, pm.offset - 1)
                        pm:RenderRows()
                    end
                elseif boxBottom and (cy - boxBottom) < 26 and pm.offset < maxOff then
                    if autoScrollElapsed >= 0.13 then
                        autoScrollElapsed = 0
                        pm.offset = math.min(maxOff, pm.offset + 1)
                        pm:RenderRows()
                    end
                else
                    autoScrollElapsed = 0.13
                end

                local matchedRowIdx = nil
                local insertAfter = false
                local lastValidRowIdx = nil

                for i = 1, MAX_ROWS do
                    local row = pm.rows[i]
                    if row:IsShown() and row.itemData then
                        lastValidRowIdx = i
                        local rTop = row:GetTop()
                        local rBot = row:GetBottom()
                        if rTop and rBot then
                            if i == 1 and cy > rTop then
                                matchedRowIdx = 1
                                insertAfter = false
                                break
                            elseif cy >= (rBot - 1) and cy <= (rTop + 1) then
                                matchedRowIdx = i
                                insertAfter = (cy < ((rTop + rBot) * 0.5))
                                break
                            end
                        end
                    end
                end

                if not matchedRowIdx and lastValidRowIdx then
                    matchedRowIdx = lastValidRowIdx
                    insertAfter = true
                end

                if matchedRowIdx then
                    local targetRow = pm.rows[matchedRowIdx]
                    local targetItem = targetRow and targetRow.itemData
                    pm.dragTargetPetID = targetItem and targetItem.petID or nil
                    pm.dragInsertAfter = insertAfter

                    if pm.dragHoverRowIdx ~= matchedRowIdx then
                        pm.dragHoverRowIdx = matchedRowIdx
                        pm:RenderRows()
                    end

                    local dstGlobalIdx = pm.offset + matchedRowIdx
                    local srcGlobalIdx = pm._dragSourceIndex
                    local dataList = pm.cachedDataList or {}
                    if pm._dragDataList ~= dataList or pm._dragDataRevision ~= pm._dataRevision
                        or (srcGlobalIdx and (not dataList[srcGlobalIdx] or dataList[srcGlobalIdx].petID ~= pm.draggingSourcePetID)) then
                        srcGlobalIdx = nil
                        for idx = 1, #dataList do
                            if dataList[idx] and dataList[idx].petID == pm.draggingSourcePetID then
                                srcGlobalIdx = idx
                                break
                            end
                        end
                        pm._dragSourceIndex, pm._dragDataList, pm._dragDataRevision = srcGlobalIdx, dataList, pm._dataRevision
                    end

                    local previewRank = dstGlobalIdx + (insertAfter and 1 or 0)
                    if srcGlobalIdx and srcGlobalIdx < previewRank then
                        previewRank = previewRank - 1
                    end
                    previewRank = math.max(1, math.min(math.max(1, #dataList), previewRank))

                    if pm._dragIndicatorRow ~= targetRow or pm._dragIndicatorAfter ~= insertAfter then
                        pm._dragIndicatorRow, pm._dragIndicatorAfter = targetRow, insertAfter
                        dropIndicator:ClearAllPoints()
                        dropIndicator:SetPoint("LEFT", listBox, "LEFT", 6, 0)
                        dropIndicator:SetPoint("RIGHT", listBox, "RIGHT", -16, 0)
                        if insertAfter then
                            dropIndicator:SetPoint("CENTER", targetRow, "BOTTOM", 0, -1)
                        else
                            dropIndicator:SetPoint("CENTER", targetRow, "TOP", 0, 1)
                        end
                    end

                    local isCurrent = pm.dragTargetPetID == pm.draggingSourcePetID or (srcGlobalIdx and previewRank == srcGlobalIdx) or false
                    if pm._dragPreviewRank ~= previewRank or pm._dragPreviewIsCurrent ~= isCurrent or pm._dragHintMode ~= "LIST" then
                        pm._dragPreviewRank, pm._dragPreviewIsCurrent, pm._dragHintMode = previewRank, isCurrent, "LIST"
                        if isCurrent then
                            dropIndicator.rankPill.text:SetText(ns:TF("|cff9ca3af当前第 %d 位|r", previewRank))
                            if ghost then
                                ghost.hintTxt:SetText(ns:TF("|cff9ca3af继续上下拖动可调整队列顺位 (#%d)|r", previewRank))
                            end
                        else
                            dropIndicator.rankPill.text:SetText(ns:TF("|cff00f2fe▶ 移至第 %d 位 ◀|r", previewRank))
                            if ghost then
                                ghost.hintTxt:SetText(ns:TF("|cff00f2fe松开鼠标：调整至练级队列第 %d 位|r", previewRank))
                            end
                        end
                    end
                    dropIndicator:Show()
                else
                    dropIndicator:Hide()
                end
            else
                if pm.dragHoverRowIdx ~= nil then
                    pm.dragHoverRowIdx = nil
                    pm:RenderRows()
                end
                pm.dragTargetPetID = nil
                dropIndicator:Hide()

                if ghost then
                    local overSlot = false
                    if ns.TeamBuilderModal and ns.TeamBuilderModal:IsShown() and ns.TeamBuilderModal.slots then
                        for s = 1, 3 do
                            if ns.TeamBuilderModal.slots[s] and ns.TeamBuilderModal.slots[s]:IsMouseOver() then
                                overSlot = true
                                break
                            end
                        end
                    end
                    if not overSlot and f.loadoutCards then
                        for s = 1, 3 do
                            if f.loadoutCards[s] and f.loadoutCards[s]:IsVisible() and f.loadoutCards[s]:IsMouseOver() then
                                overSlot = true
                                break
                            end
                        end
                    end
                    local hintMode = overSlot and "SLOT" or "OUTSIDE"
                    if pm._dragHintMode ~= hintMode then
                        pm._dragHintMode = hintMode
                        if overSlot then
                            ghost.hintTxt:SetText(ns:T("|cff10b981松开鼠标：挂载至该槽位并开启代练|r"))
                        else
                            ghost.hintTxt:SetText(ns:T("|cff9ca3af上下拖动调整顺位 · 拖入左侧槽位上阵|r"))
                        end
                    end
                end
            end
        end

        listBox:SetScript("OnMouseWheel", function(_, delta)
            local maxOff = math.max(0, (pm.totalDataCount or 0) - MAX_ROWS)
            local nextOff = math.max(0, math.min(maxOff, pm.offset - delta * 2))
            if nextOff ~= pm.offset then
                pm.offset = nextOff
                pm:RenderRows()
            end
        end)

        pm.rows = {}
        local gripBg = { 0.103, 0.103, 0.103, 0.85 }
        for i = 1, MAX_ROWS do
            local r = Theme:CreateMenuRow(listBox, 326, ROW_HEIGHT, "")
            r:SetPoint("TOPLEFT", 6, -6 - (i - 1) * ROW_STEP)
            r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            r:RegisterForDrag("LeftButton")
            r.rowSlotIdx = i

            local gripBox = CreateFrame("Frame", nil, r, "BackdropTemplate")
            gripBox:SetSize(24, 52)
            gripBox:SetPoint("LEFT", 4, 0)
            gripBox:EnableMouse(false)
            Theme:ApplyBackdrop(gripBox, gripBg, Theme.Colors.border, false)

            gripBox.gripSym = gripBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            gripBox.gripSym:SetPoint("TOP", 0, -5)
            gripBox.gripSym:SetText("|cff38bdf8≡|r")

            gripBox.rankTxt = gripBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            gripBox.rankTxt:SetPoint("BOTTOM", 0, 5)
            local gFont = gripBox.rankTxt:GetFont()
            if gFont then gripBox.rankTxt:SetFont(gFont, 10, "OUTLINE") end
            gripBox:Hide()
            r.gripBox = gripBox

            r.icon = Theme:CreateCroppedIcon(r, 46)
            r.icon:SetPoint("LEFT", 8, 0)
            r.icon:EnableMouse(false)

            r.text:ClearAllPoints()
            r.text:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 10, -6)
            r.text:SetPoint("RIGHT", -60, 0)
            r.text:SetJustifyH("LEFT")
            r.text:SetWordWrap(false)

            r.subText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            r.subText:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 10, 6)
            r.subText:SetPoint("RIGHT", -60, 0)
            r.subText:SetJustifyH("LEFT")
            r.subText:SetWordWrap(false)
            Theme:HookLocalizedFontString(r.subText)

            r.typeIcon = Theme:CreatePetListTypeTexture(r, 48)
            r.typeIcon:SetPoint("RIGHT", -6, 0)

            r:SetScript("OnEnter", function(rowBtn)
                local item = rowBtn.itemData
                if not item then return end
                if pm.draggingSourcePetID then return end
                rowBtn._isHovered = true
                if rowBtn._UpdateUnderline then rowBtn:_UpdateUnderline() end
                if rowBtn.underline then
                    rowBtn.underline:SetVertexColor(0.22, 0.88, 1.0, 0.95)
                    rowBtn.underline:Show()
                end
                SafeShowPetDetail(rowBtn, item, false)
            end)
            r:SetScript("OnLeave", function(rowBtn)
                if pm.draggingSourcePetID then return end
                rowBtn._isHovered = false
                if rowBtn.isSelected then
                    if rowBtn._UpdateUnderline then rowBtn:_UpdateUnderline() end
                    if rowBtn.underline then
                        rowBtn.underline:SetVertexColor(0.00, 0.92, 1.00, 1.0)
                        rowBtn.underline:Show()
                    end
                elseif rowBtn.underline then
                    rowBtn.underline:Hide()
                end
                SafeHidePetDetail(false)
            end)
            r:SetScript("OnClick", function(rowBtn, button)
                local item = rowBtn.itemData
                if not item then return end
                if IsPetSpellTargeting() then
                    rowBtn.lastSpellTargetClick = GetTime()
                    HandlePetSpellClick(button, item.isCollected and item.petID)
                    return
                end
                if button == "RightButton" then
                    ns:ShowPetContextMenu(rowBtn, item)
                else
                    pm.selectedPetID = item.petID
                    pm:RenderRows()
                end
            end)
            r:SetScript("OnDoubleClick", function(rowBtn)
                if IsPetSpellTargeting() or (rowBtn.lastSpellTargetClick and GetTime() - rowBtn.lastSpellTargetClick < 0.5) then return end
                local item = rowBtn.itemData
                if not item or not item.petID then return end
                pm.selectedPetID = item.petID
                if ns.TeamBuilderModal and ns.TeamBuilderModal:IsShown() and ns.TeamBuilderModal.AssignPetToSlot then
                    local targetSlotIdx = (ns.TeamBuilderModal.builderState and ns.TeamBuilderModal.builderState.activeSlot) or pm.lastSlot or 1
                    if pm.mode == "QUEUE" then
                        ns.draggingQueuePetID = item.petID
                    else
                        ns.draggingQueuePetID = nil
                    end
                    ns.TeamBuilderModal:AssignPetToSlot(targetSlotIdx, item.petID)
                    if ns.TeamBuilderModal.builderState then
                        for nextS = 1, 3 do
                            local st = ns.TeamBuilderModal.builderState.slots[nextS]
                            if st and not st.isLeveling and (not st.speciesID or st.speciesID == 0) then
                                ns.TeamBuilderModal.builderState.activeSlot = nextS
                                pm.lastSlot = nextS
                                ns.TeamBuilderModal:RefreshBuilder()
                                break
                            end
                        end
                    end
                elseif pm.mode == "PETS" and not ns.db.activeTargetSlot then
                    if item.isCollected and not InCombatLockdown() and not (C_PetBattles and C_PetBattles.IsInBattle()) then
                        C_PetJournal.SummonPetByGUID(item.petID)
                    end
                else
                    local slotIdx = ns.db.activeTargetSlot or pm.lastSlot or 1
                    if pm.mode == "QUEUE" then
                        ns.draggingQueuePetID = item.petID
                    else
                        ns.draggingQueuePetID = nil
                    end
                    ns:DropPetIntoSlot(slotIdx, item.petID)
                    ns:RefreshLoadoutCabin()
                end
            end)
            r:SetScript("OnDragStart", function(rowBtn)
                if IsPetSpellTargeting() then return end
                local item = rowBtn.itemData
                SafeHidePetDetail(true)
                if not item or not item.petID then return end
                pm.selectedPetID = item.petID

                if pm.mode == "QUEUE" then
                    pm.draggingSourcePetID = item.petID
                    pm._dragSourceIndex = pm.offset + rowBtn.rowSlotIdx
                    pm._dragDataList, pm._dragDataRevision = pm.cachedDataList, pm._dataRevision
                    pm._dragIndicatorRow, pm._dragIndicatorAfter = nil, nil
                    pm._dragPreviewRank, pm._dragPreviewIsCurrent, pm._dragHintMode = nil, nil, nil
                    pm.dragTargetPetID = item.petID
                    pm.dragHoverRowIdx = rowBtn.rowSlotIdx
                    pm.dragInsertAfter = false
                    ns.isReorderingQueueList = true
                    ns.queueDropHandledBySlot = false
                    ns.draggingQueuePetID = item.petID
                    ns.draggingPetID = item.petID
                    autoScrollElapsed = 0.13

                    local ghost = EnsureQueueDragGhost()
                    ghost.icon.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                    local qCol = Theme.QualityColors[item.rarity] or Theme.QualityColors[4]
                    ghost.icon:SetBackdropBorderColor(qCol[1], qCol[2], qCol[3], 1)
                    ghost.titleTxt:SetText(ns:TF("|cff00f2fe[拖动排序]|r |cffffd100Lv.%d|r |cffffffff%s|r", item.level or 1, item.name or ""))
                    ghost.hintTxt:SetText(ns:T("|cff00f2fe上下拖动调整顺位 · 拖至左侧槽位上阵|r"))
                    ghost:SetScript("OnUpdate", UpdateQueueDragState)
                    ghost:Show()
                    UpdateQueueDragState(ghost, 0)
                    pm:RenderRows()
                else
                    ns.isReorderingQueueList = false
                    ns.draggingPetID = item.petID
                    ns.draggingQueuePetID = nil
                    C_PetJournal.PickupPet(item.petID)
                end
            end)
            r:SetScript("OnDragStop", function()
                if pm.draggingSourcePetID then
                    FinishQueueDrag()
                end
            end)

            pm.rows[i] = r
        end

        pm:HookScript("OnShow", function()
            if f.UpdatePetHubBtnState then f:UpdatePetHubBtnState() end
        end)
        pm:HookScript("OnHide", function()
            if pm.draggingSourcePetID then
                FinishQueueDrag()
            end
            if f.UpdatePetHubBtnState then f:UpdatePetHubBtnState() end
        end)

        local function SyncDrawerScrollThumb(totalItems)
            local maxOff = math.max(0, totalItems - MAX_ROWS)
            scrollTrack:SyncThumb(maxOff > 0 and (pm.offset / maxOff) or 0, totalItems > 0 and (MAX_ROWS / totalItems) or 1, maxOff > 0)
        end

        local btnW = 83
        local btnGap = 6
        local summonBtn = Theme:CreateActionButton(pm, btnW, 26, "召唤", "summon")
        summonBtn:SetPoint("BOTTOMLEFT", 14, 12)
        summonBtn:SetScript("OnClick", function()
            local pid = pm.selectedPetID
            if not pid then
                local slot = ns.db.activeTargetSlot or 1
                pid = C_PetJournal.GetPetLoadOutInfo(slot)
            end
            if pid and C_PetJournal.GetSummonedPetGUID() ~= pid then
                C_PetJournal.SummonPetByGUID(pid)
            end
        end)
        pm.summonBtn = summonBtn

        local dismissBtn = Theme:CreateActionButton(pm, btnW, 26, "解散", "dismiss")
        dismissBtn:SetPoint("LEFT", summonBtn, "RIGHT", btnGap, 0)
        dismissBtn:SetScript("OnClick", function()
            local curSummoned = C_PetJournal.GetSummonedPetGUID()
            if curSummoned then
                C_PetJournal.SummonPetByGUID(curSummoned)
            end
        end)
        pm.dismissBtn = dismissBtn

        function pm:RefreshDirtyHeader()
            local isDirty = (ns.staging and ns.staging.isDirty) and true or false
            if self.mode == "QUEUE" then
                self.title:SetText(isDirty and "|cff38bdf8练级自动队列|r |cffffb800(上下拖动调序 · 未保存)|r" or "|cff38bdf8练级自动队列|r |cff9ca3af(直接按住上下拖动调序)|r")
            else
                self.title:SetText(isDirty and "|cff38bdf8宠物与练级队列|r |cffffb800(双击/拖动 · 未保存)|r" or "|cff38bdf8宠物与练级队列|r |cff9ca3af(双击或拖动上阵)|r")
            end
        end

        function pm:SyncFilterControls()
            local isQueue = self.mode == "QUEUE"
            local state = isQueue and ns.SearchFilter:GetQueueState() or ns.SearchFilter:GetPetState()
            local wantKw = state.keyword or ""
            if not self.searchBox:HasFocus() and (self.searchBox:GetText() or "") ~= wantKw then
                self._suppressSearch = true
                self.searchBox:SetText(wantKw)
                self._suppressSearch = false
            end

            local activeCount = ns.SearchFilter:CountActive(isQueue)
            self.filterBtn:SetSelected(activeCount > 0)
            self.filterBtn:SetActionMarked(false)
            ns:UpdateFilterButtonState(self.filterBtn, activeCount)
        end

        function pm:RenderRows()
            local dataList = self.cachedDataList or {}
            self.totalDataCount = #dataList
            local maxOff = math.max(0, #dataList - MAX_ROWS)
            if self.offset > maxOff then self.offset = maxOff end

            SyncDrawerScrollThumb(#dataList)
            local isQueueMode = (self.mode == "QUEUE")

            for i = 1, MAX_ROWS do
                local r = self.rows[i]
                local globalIdx = self.offset + i
                local item = dataList[globalIdx]
                r.itemData = item
                if item then
                    r:Show()

                    if isQueueMode then
                        if r._lastIconX ~= 32 then
                            r._lastIconX = 32
                            r.icon:ClearAllPoints()
                            r.icon:SetPoint("LEFT", 32, 0)
                        end
                        r.gripBox:Show()
                        local rankColor = (globalIdx == 1) and "|cff10b981" or "|cffffd100"
                        r.gripBox.rankTxt:SetText(rankColor .. globalIdx .. "|r")
                        if globalIdx == 1 then
                            r.gripBox:SetBackdropBorderColor(unpack(Theme.Colors.borderGreen))
                        else
                            r.gripBox:SetBackdropBorderColor(unpack(Theme.Colors.border))
                        end
                    else
                        if r._lastIconX ~= 8 then
                            r._lastIconX = 8
                            r.icon:ClearAllPoints()
                            r.icon:SetPoint("LEFT", 8, 0)
                        end
                        r.gripBox:Hide()
                    end

                    if r._lastTex ~= item.icon then
                        r._lastTex = item.icon
                        r.icon.icon:SetTexture(item.icon)
                    end
                    r.icon.icon:SetDesaturated(item.isDead or not item.isCollected)
                    local qCol = Theme.QualityColors[item.rarity] or Theme.QualityColors[4]
                    r.icon:SetBackdropBorderColor(qCol[1], qCol[2], qCol[3], 1)

                    local isDragSrc = (isQueueMode and self.draggingSourcePetID ~= nil and item.petID == self.draggingSourcePetID)
                    local isDragHov = (isQueueMode and self.draggingSourcePetID ~= nil and self.dragHoverRowIdx == i and not isDragSrc)

                    local dragTag = isDragSrc and "|cffffb800[拖动中]|r " or ""
                    local favStr = ""
                    local lvStr = item.isCollected and string.format("|cffffd100%d|r ", item.level or 1) or ""
                    local deadStr = item.isDead and " |cffff4040[阵亡]|r" or (not item.isCollected and " |cffff4040[未收集]|r" or "")
                    r.text:SetText(string.format("%s%s%s|cfff3f4f6%s|r%s", dragTag, favStr, lvStr, item.name or ns:T("未知宠物"), deadStr))

                    if r.subText then
                        if item.isCollected then
                            local breedTag = item.breed and string.format("|cff38bdf8[%s]|r ", item.breed) or ""
                            local hpTag = item.isDead and "|cffff4040生命: 0%|r" or ns:TF("|cff10b981生命:%d%%|r", item.hpPct or 100)
                            local statTag = ns:TF("|cff9ca3af攻:%d 速:%d|r  ", item.power or 0, item.speed or 0)
                            r.subText:SetText(breedTag .. statTag .. hpTag)
                        else
                            r.subText:SetText(ns:T("|cff6b7280未收集该宠物|r"))
                        end
                    end

                    if isDragSrc then
                        r:SetAlpha(0.45)
                        r:SetSelected(false)
                    else
                        r:SetAlpha(1.0)
                        if isDragHov then
                            r:SetSelected(true)
                        else
                            r:SetSelected(self.selectedPetID ~= nil and self.selectedPetID == item.petID)
                        end
                    end

                    Theme:SetPetListTypeTexture(r.typeIcon, item.petType or 1)
                else
                    r:SetAlpha(1.0)
                    r:Hide()
                end
            end

            local queueCount = isQueueMode and #dataList == 0 and ns.Leveling:GetManualQueueCount() or 0
            local state = isQueueMode and ns.SearchFilter:GetQueueState() or ns.SearchFilter:GetPetState()
            ns:UpdateListEmptyState(self, #dataList == 0, state.keyword, queueCount)
        end

        local drawerSearchTimer = nil

        function pm:Refresh(healthOnly)
            local showQueueTab = ns:ShouldShowLevelingQueue()
            tabQueue:SetShown(showQueueTab)
            if not showQueueTab and self.mode == "QUEUE" then
                self.mode = "PETS"
                if ns.db and ns.db.settings then ns.db.settings.lastPetDrawerTab = "PETS" end
            end
            self:RefreshDirtyHeader()
            self:SyncFilterControls()
            tabPets:SetSelected(self.mode == "PETS")
            tabQueue:SetSelected(self.mode == "QUEUE")

            local provider = (self.mode == "QUEUE") and ns.Leveling or ns.SearchFilter
            local canRefreshHealth = healthOnly and not drawerSearchTimer
                and self.petJournalRevision == ns._petJournalRevision
            if not (canRefreshHealth and provider:RefreshResultHealth(self.cachedDataList)) then
                self.cachedDataList = ns:GetHomePetList(self.mode)
                self.petJournalRevision = ns._petJournalRevision
            end
            self._dataRevision = (self._dataRevision or 0) + 1
            self:RenderRows()
        end

        local function CancelDrawerSearchTimer()
            if drawerSearchTimer then
                drawerSearchTimer:Cancel()
                drawerSearchTimer = nil
            end
        end

        tabPets:SetScript("OnClick", function()
            CancelDrawerSearchTimer()
            if pm.draggingSourcePetID then FinishQueueDrag() end
            SafeHidePetDetail(true)
            pm.mode = "PETS"
            if ns.db and ns.db.settings then ns.db.settings.lastPetDrawerTab = "PETS" end
            pm.offset = 0
            pm:Refresh()
        end)
        tabQueue:SetScript("OnClick", function()
            CancelDrawerSearchTimer()
            if pm.draggingSourcePetID then FinishQueueDrag() end
            SafeHidePetDetail(true)
            pm.mode = "QUEUE"
            if ns.db and ns.db.settings then ns.db.settings.lastPetDrawerTab = "QUEUE" end
            pm.offset = 0
            pm:Refresh()
        end)
        local function ApplyDrawerSearch(kw, immediate)
            local state = pm.mode == "QUEUE" and ns.SearchFilter:GetQueueState() or ns.SearchFilter:GetPetState()
            state.keyword = kw
            pm.offset = 0
            CancelDrawerSearchTimer()
            pm:SyncFilterControls()
            if immediate then
                if pm:IsShown() then pm:Refresh() end
            else
                drawerSearchTimer = C_Timer.NewTimer(0.15, function()
                    drawerSearchTimer = nil
                    if pm:IsShown() then pm:Refresh() end
                end)
            end
        end
        searchBox:SetScript("OnTextChanged", function(self, userInput)
            if pm._suppressSearch or self._clearingSearch then return end
            if userInput then ApplyDrawerSearch(self:GetText() or "", false) end
        end)
        Theme:EnableSearchClearButton(searchBox, function() ApplyDrawerSearch("", true) end)

        ns.PetPickerModal = pm
        ns:BindHeaderHubPanel(pm)
    end

    local pm = ns.PetPickerModal
    pm.lastSlot = targetSlot
    if defaultTab then
        pm.mode = defaultTab
        if ns.db and ns.db.settings then
            ns.db.settings.lastPetDrawerTab = defaultTab
        end
    elseif ns.db and ns.db.settings and ns.db.settings.lastPetDrawerTab then
        pm.mode = ns.db.settings.lastPetDrawerTab
    end
    self:UpdatePetDrawerAnchor()
    pm:Refresh()
    pm:Show()
    if f.UpdatePetHubBtnState then f:UpdatePetHubBtnState() end
end

function ns:RefreshHomeView()
    self:RefreshLoadoutCabin()
end

-- Search only on a non-empty query, using saved pets even for missing species.
function ns:MatchHomeTeam(query, team, target, group)
    if not target then
        local route = self:FindExistingRouteForNPC(team.npcID, team.npcName) or self:FindRouteContainingTeam(team.name)
        target = route and strtrim(route.npcName or "") or ""
        if target == "" then target = team.npcName or "" end
        if target == "" then
            target = (tonumber(team.npcID) or 0) > 0 and ("NPC #" .. team.npcID) or self:T("通用 / 未绑定目标")
        end
    end
    local names = {}
    for slot = 1, 3 do
        local id = team.pets and team.pets[slot]
        local species = tonumber(team.speciesLoadout and team.speciesLoadout[slot])
        if id and id ~= "LEVELING" then
            local actual, nickname = C_PetJournal.GetPetInfoByPetID(id)
            if nickname then names[#names+1] = nickname end
            if not species or species <= 0 then species = actual end
        end
        if species and species > 0 then names[#names+1] = C_PetJournal.GetPetInfoBySpeciesID(species) end
    end
    return self.FuzzySearch:MatchFields(query, team.name, target, group or team.group or "未分组队伍", table.concat(names, " "))
end
