local ADDON_NAME, ns = ...
local Theme = ns.Theme

local MODAL_LOCALE_TEXT = (ns.locale == "zhTW") and {
    missingSub       = "|cff9ca3af點擊左側寵物檢視完整途徑與技能，按住 Shift 懸停可看詳情卡片|r",
    missingRowFmt    = "|cffff4040[缺失] %s|r  |cff9ca3af(需求隊伍: |cffffffff%s|r - %d號位)|r",
    missingTitleFmt  = "|cffffb800缺失寵物提醒 — 共 %d 支隊伍缺失 %d 種未收集寵物|r",
    missingClean     = "|cff10b981所有隊伍寵物均已集齊，無任何缺失寵物！|r",
    importTitle      = "匯入 隊伍字串、分組/目標隊伍與對戰腳本",
    tabTeam          = "模式1：匯入隊伍或全量備份",
    tabScript        = "模式2：僅匯入純對戰腳本",
    exportTeamTitle  = "匯出隊伍字串 / 全量備份",
    exportScriptTitle= "匯出純對戰腳本",
    exportChoiceTitle= "選擇匯出類型",
    exportChoiceSub  = "請選擇要匯出隊伍還是對戰腳本（僅啟用對應匯出視窗）：",
    exportAllDoneFmt = "|cff10b981已匯出全部 %d 支隊伍(含分組與腳本)，按 Ctrl+C 複製備份|r",
    exportOneDone    = "|cff10b981已產生當前隊伍字串(含腳本)，按 Ctrl+C 複製|r",
    exportScriptDone = "|cff10b981已產生當前隊伍純對戰腳本，按 Ctrl+C 複製|r",
    etcSuffix        = " 等",
    conflictFmt      = "|cff38bdf8發現 %d 支同目標且同寵物隊伍（%s），是否覆蓋？|r",
    conflictHint     = "|cff38bdf8請選擇「精準覆蓋已有隊伍」或「跳過重複」以完成匯入|r",
    modeTeamHint     = "支援貼上匯入隊伍字串，或匯出當前隊 / 全量備份(含分組與腳本)",
    modeTeamCtxFmt   = "貼上隊伍字串匯入（未帶目標ID的隊伍將自動綁定至當前目標：|cff38bdf8%s|r）",
    modeScriptHint   = "直接貼上對戰腳本匯入至當前隊，或點擊下方匯出當前隊純腳本",
    editTeamTitle    = "重新命名隊伍 & 修改所屬分類",
    editTeamNamePh   = "輸入新的隊伍名稱...",
    editTeamGrpLbl   = "所屬分類 (可輸入新分類名)：",
    editTeamGrpPh    = "如：暗影之境 / 寵物地城",
    renamePetTitle   = "自訂重新命名寵物",
    renamePetPh      = "輸入自訂名字（留空恢復預設物種名）...",
    notePetTitle     = "設定寵物備註 — ",
    notePetPh        = "輸入該寵物的戰術備註或獲取說明...",
    addTargetTitle   = "手動新增目標（輸入 NPC ID 或 NPC 名稱）",
    addTargetSub     = "格式範例：|cff38bdf8172542|r 或 |cff10b981奧多格|r 或 |cff38bdf8172542 奧多格|r",
    addTargetPh      = "輸入目標的 NPC ID 或名稱...",
} or (ns.locale ~= "zhCN") and {
    missingSub       = "|cff9ca3afClick a pet for full source & abilities (hold Shift & hover for pet card)|r",
    missingRowFmt    = "|cffff4040[Missing] %s|r  |cff9ca3af(Team: |cffffffff%s|r - Slot %d)|r",
    missingTitleFmt  = "|cffffb800Missing Pets — %d team(s) missing %d uncollected species|r",
    missingClean     = "|cff10b981All team pets are collected!|r",
    importTitle      = "Import Team Strings, Group/Target Backups & Battle Scripts",
    tabTeam          = "Mode 1: Import Teams / Backup",
    tabScript        = "Mode 2: Import Script Only",
    exportTeamTitle  = "Export Team Strings / Full Backup",
    exportScriptTitle= "Export Battle Script",
    exportChoiceTitle= "Choose Export Type",
    exportChoiceSub  = "Choose whether to export Team(s) or Script (opens a single window):",
    exportAllDoneFmt = "|cff10b981Exported all %d teams (with groups & scripts). Press Ctrl+C to copy.|r",
    exportOneDone    = "|cff10b981Generated current team string (with script). Press Ctrl+C to copy.|r",
    exportScriptDone = "|cff10b981Generated battle script of current team. Press Ctrl+C to copy.|r",
    etcSuffix        = ", etc.",
    conflictFmt      = "|cff38bdf8Found %d existing team(s) with same target & pets (%s). Overwrite?|r",
    conflictHint     = "|cff38bdf8Choose 'Overwrite Existing' or 'Skip Duplicates' to finish importing.|r",
    modeTeamHint     = "Paste team strings to import, or export current team / full backup",
    modeTeamCtxFmt   = "Paste team strings to import (unbound teams will bind to target: |cff38bdf8%s|r)",
    modeScriptHint   = "Paste pet battle script code directly, or export current team's script",
    editTeamTitle    = "Rename Team & Change Group",
    editTeamNamePh   = "Enter new team name...",
    editTeamGrpLbl   = "Group (or enter a new group name):",
    editTeamGrpPh    = "e.g. Shadowlands / Pet Dungeons",
    renamePetTitle   = "Rename Pet",
    renamePetPh      = "Enter custom name (leave blank to reset)...",
    notePetTitle     = "Set Pet Note — ",
    notePetPh        = "Enter tactical notes or source info for this pet...",
    addTargetTitle   = "Add Target Manually (NPC ID or Name)",
    addTargetSub     = "Example: |cff38bdf8172542|r or |cff10b981Audrey Burnhep|r or |cff38bdf8172542 Strap|r",
    addTargetPh      = "Enter target NPC ID or Name...",
} or {
    missingSub       = "|cff9ca3af点击左侧宠物查看完整途径与技能，按住 Shift 悬停可看详情卡片|r",
    missingRowFmt    = "|cffff4040[缺失] %s|r  |cff9ca3af(需求队伍: |cffffffff%s|r - %d号位)|r",
    missingTitleFmt  = "|cffffb800缺失宠物提醒 — 共 %d 支队伍缺失 %d 种未收集宠物|r",
    missingClean     = "|cff10b981所有队伍宠物均已集齐，无任何缺失宠物！|r",
    importTitle      = "导入 队伍字符串、分组/目标队伍与对战脚本",
    tabTeam          = "模式1：导入队伍或全量备份",
    tabScript        = "模式2：仅导入纯对战脚本",
    exportTeamTitle  = "导出队伍字符串 / 全量备份",
    exportScriptTitle= "导出纯对战脚本",
    exportChoiceTitle= "选择导出类型",
    exportChoiceSub  = "请选择要导出队伍还是对战脚本（仅启用对应导出窗口）：",
    exportAllDoneFmt = "|cff10b981已导出全部 %d 支队伍(含分组与脚本)，按 Ctrl+C 复制备份|r",
    exportOneDone    = "|cff10b981已生成当前队伍字符串(含脚本)，按 Ctrl+C 复制|r",
    exportScriptDone = "|cff10b981已提取当前队伍纯对战脚本，按 Ctrl+C 复制|r",
    etcSuffix        = " 等",
    conflictFmt      = "|cff38bdf8发现 %d 支同目标且同宠物队伍（%s），是否覆盖？|r",
    conflictHint     = "|cff38bdf8请选择「精准覆盖已有队伍」或「跳过重复」以完成导入|r",
    modeTeamHint     = "支持粘贴导入队伍字符串，或导出当前队 / 全量备份(含分组与脚本)",
    modeTeamCtxFmt   = "粘贴队伍字符串导入（未带目标ID的队伍将自动绑定至当前目标：|cff38bdf8%s|r）",
    modeScriptHint   = "直接粘贴对战脚本导入至当前队，或点击下方导出当前队纯脚本",
    editTeamTitle    = "重命名队伍 & 修改所属分类",
    editTeamNamePh   = "输入新的队伍名称...",
    editTeamGrpLbl   = "所属分类 (可输入新分类名)：",
    editTeamGrpPh    = "如：暗影界 / 地下城",
    renamePetTitle   = "自定义重命名宠物",
    renamePetPh      = "输入自定义名字（留空恢复默认物种名）...",
    notePetTitle     = "设定宠物备注 — ",
    notePetPh        = "输入该宠物的战术备注或获取说明...",
    addTargetTitle   = "手动添加目标（输入 NPC ID 或 NPC 名称）",
    addTargetSub     = "格式示例：|cff38bdf8172542|r 或 |cff10b981奥多格|r 或 |cff38bdf8172542 奥多格|r",
    addTargetPh      = "输入目标的 NPC ID 或名称...",
}

local BuildScrollableTextEditor

-- ==================== 0. 缺失宠物汇总提醒窗口（宽屏双栏 + 零闭包虚拟滚动） ====================
local function StripBlizzardMarkup(rawText)
    if type(rawText) ~= "string" or rawText == "" then return "" end
    local s = rawText:gsub("|T.-|t", "")
    s = s:gsub("|A.-|a", "")
    s = s:gsub("|c%x%x%x%x%x%x%x%x", "")
    s = s:gsub("|r", "")
    s = s:gsub("|n", "\n")
    s = s:gsub("\r\n", "\n")
    return s
end

local function FormatSingleLineSource(rawText, fallbackText)
    local plain = StripBlizzardMarkup(rawText)
    plain = plain:gsub("\n+", " · ")
    plain = plain:gsub("%s+", " ")
    plain = strtrim and strtrim(plain) or plain:match("^%s*(.-)%s*$") or ""
    if plain == "" then return fallbackText or "" end
    return plain
end

local function FormatRichMultilineSource(rawText, fallbackText)
    if type(rawText) ~= "string" or rawText == "" then
        return fallbackText or ""
    end
    local s = rawText:gsub("|T.-|t", "")
    s = s:gsub("|A.-|a", "")
    s = s:gsub("|n", "\n")
    s = s:gsub("\r\n", "\n")
    s = s:gsub("\n%s*\n+", "\n")
    s = strtrim and strtrim(s) or s:match("^%s*(.-)%s*$") or ""
    if s == "" then return fallbackText or "" end
    return s
end

local function GetMissingPetTypeLabel(petType)
    local info = Theme.PetTypes and Theme.PetTypes[petType or 1]
    return (info and info.name) or ""
end

local function FindSavedTeamIndex(teamRef, teamName, groupName)
    local teams = ns.db and ns.db.teams
    if type(teams) ~= "table" then return nil end
    if teamRef then
        for i = 1, #teams do
            if teams[i] == teamRef then return i end
        end
    end
    for i = 1, #teams do
        local t = teams[i]
        if t and t.name == teamName and (not groupName or (t.group or "未分组队伍") == groupName) then
            return i
        end
    end
    for i = 1, #teams do
        local t = teams[i]
        if t and t.name == teamName then
            return i
        end
    end
    return nil
end

local function HideMissingAbilityTooltip()
    if ns.CustomAbilityTooltip and ns.CustomAbilityTooltip:IsShown() then
        ns.CustomAbilityTooltip:Hide()
    end
end

local function CreateMissingStatBadge(parent, bgColor, borderColor, textColor)
    local badge = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    badge:SetHeight(22)
    Theme:ApplyBackdrop(badge, bgColor, borderColor, false)
    local txt = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    txt:SetPoint("CENTER", 0, 0)
    txt:SetWordWrap(false)
    txt:SetTextColor(textColor[1], textColor[2], textColor[3], 1)
    Theme:HookLocalizedFontString(txt)
    badge.text = txt
    function badge:SetBadgeText(label)
        self.text:SetText(label or "")
        local w = (self.text.GetUnboundedStringWidth and self.text:GetUnboundedStringWidth()) or self.text:GetStringWidth() or 60
        self:SetWidth(math.max(64, math.floor(w + 18)))
    end
    return badge
end

local function BuildMissingCopyText(speciesList, namesOnly)
    local lines = {}
    local tradableTag = ns:T("可交易")
    local wildTag = ns:T("野外捕捉")
    local nonTradableTag = ns:T("不可交易")
    local unknownSrc = ns:T("未知来源")
    for idx, item in ipairs(speciesList or {}) do
        if namesOnly then
            lines[#lines + 1] = item.name or ""
        else
            local tag = item.isTradeable and tradableTag or (item.isWild and wildTag or nonTradableTag)
            local src = (item.plainSrc and item.plainSrc ~= "") and item.plainSrc or unknownSrc
            lines[#lines + 1] = string.format("%d. %s [%s] (%s) - %s",
                idx,
                item.name or "",
                tag,
                ns:TF("影响 %d 队", item.teamCount or 0),
                src
            )
        end
    end
    return table.concat(lines, "\n")
end

function ns:ShowMissingPetsCopyModal(speciesList)
    if not speciesList or #speciesList == 0 then
        if ns.ShowUIFeedback then
            ns:ShowUIFeedback(ns:T("当前没有可复制的缺失宠物"))
        end
        return
    end

    if not ns.MissingPetsCopyModal then
        local m = Theme:CreateModalFrame("WishPetTacticsMissingPetsCopyModal", UIParent, 560, 410, {
            frameLevel = 165, borderColor = Theme.Colors.borderAmber, followAlpha = true,
            useDialogDrag = true, addToSpecialFrames = true,
            titleFont = "GameFontNormalLarge", titleOffset = { 18, -14 }, closeOffset = { -16, -14 },
            titleText = ns:T("复制缺失宠物清单"),
        })

        local modeFullBtn = Theme:CreateFlatButton(m, 152, 24, ns:T("完整清单（含途径）"), "PRIMARY")
        modeFullBtn:SetPoint("TOPLEFT", 16, -44)
        m.modeFullBtn = modeFullBtn

        local modeNameBtn = Theme:CreateFlatButton(m, 128, 24, ns:T("仅宠物名称"))
        modeNameBtn:SetPoint("LEFT", modeFullBtn, "RIGHT", 8, 0)
        m.modeNameBtn = modeNameBtn

        local editHolder = BuildScrollableTextEditor(m, "WishPetTacticsMissingCopyScrollFrame", -76, 52)
        m.editHolder = editHolder

        local statusTxt = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        statusTxt:SetPoint("BOTTOMLEFT", 18, 18)
        statusTxt:SetPoint("RIGHT", -124, 0)
        statusTxt:SetJustifyH("LEFT")
        statusTxt:SetWordWrap(false)
        statusTxt:SetTextColor(0.20, 0.84, 0.60, 1)
        Theme:HookLocalizedFontString(statusTxt)
        m.statusTxt = statusTxt

        local closeBtn = Theme:CreateFlatButton(m, 96, 28, ns:T("我知道了"), "PRIMARY")
        closeBtn:SetPoint("BOTTOMRIGHT", -16, 12)
        closeBtn:SetScript("OnClick", function() m:Hide() end)

        function m:ApplyCopyMode(namesOnly)
            self.namesOnly = namesOnly and true or false
            if self.modeFullBtn and self.modeFullBtn.SetSelected then
                self.modeFullBtn:SetSelected(not self.namesOnly)
            end
            if self.modeNameBtn and self.modeNameBtn.SetSelected then
                self.modeNameBtn:SetSelected(self.namesOnly)
            end
            local list = self.speciesList or {}
            local content = BuildMissingCopyText(list, self.namesOnly)
            self._suppressCursorJump = true
            self.editBox:SetText(content)
            if self.scrollFrame and self.scrollFrame.SetVerticalScroll then
                self.scrollFrame:SetVerticalScroll(0)
            end
            if self.SyncScrollThumb then self.SyncScrollThumb() end
            if self.editBox.HighlightText then self.editBox:HighlightText() end
            if self.editBox.SetFocus then self.editBox:SetFocus() end
            self.statusTxt:SetText(ns:TF("按 Ctrl+C 复制清单（共 %d 种缺失宠物）", #list))
            C_Timer.After(0.03, function()
                self._suppressCursorJump = false
                if self:IsShown() and self.ResetScrollTopDeferred then
                    self.ResetScrollTopDeferred()
                end
            end)
        end

        modeFullBtn:SetScript("OnClick", function() m:ApplyCopyMode(false) end)
        modeNameBtn:SetScript("OnClick", function() m:ApplyCopyMode(true) end)

        ns.MissingPetsCopyModal = m
    end

    local m = ns.MissingPetsCopyModal
    local activeParent = ns:GetRoutingDialogParent()
    if m:GetParent() ~= activeParent then
        m:SetParent(activeParent)
    end
    m:SetFrameStrata("FULLSCREEN_DIALOG")
    m:SetFrameLevel(165)
    if self.MatchMainUIScale then self:MatchMainUIScale(m) end
    m.speciesList = speciesList
    m:Show()
    ns:BringModalToFront(m)
    m:ApplyCopyMode(false)
end

function ns:ShowMissingPetsModal(missingReport, uniqueMissingCount)
    if not missingReport then return end

    if not ns.MissingPetsModal then
        local MODAL_W, MODAL_H = 840, 576
        local MAX_ROWS = 9
        local MAX_DETAIL_TEAMS = 3
        local MAX_BREED_BTNS = 8

        local m = Theme:CreateModalFrame("WishPetTacticsMissingPetsModal", ns.MainFrame or UIParent, MODAL_W, MODAL_H, {
            frameLevel = 140, borderColor = Theme.Colors.borderAmber, followAlpha = true,
            useDialogDrag = true, addToSpecialFrames = true,
            titleFont = "GameFontNormalLarge", titleOffset = { 26, -15 }, closeOffset = { -16, -15 },
            onClose = function()
                ns:HidePetDetailTooltip(true)
                HideMissingAbilityTooltip()
                ns.MissingPetsModal:Hide()
            end,
        })
        m.offset = 0
        m.detailTeamOffset = 0
        m.viewMode = "SPECIES"
        m.onlyTradable = false
        m.sortMode = "IMPACT"
        m.searchText = ""
        m.selectedSpeciesID = nil
        m.selectedRowKey = nil
        m.selectedBreedID = nil
        m.curVirtHP, m.curVirtPower, m.curVirtSpeed = 1400, 280, 280

        m:HookScript("OnHide", function()
            ns:HidePetDetailTooltip(true)
            HideMissingAbilityTooltip()
        end)

        -- Header accent bar & stat badges
        local headerBar = m:CreateTexture(nil, "ARTWORK")
        headerBar:SetTexture("Interface\\Buttons\\WHITE8X8")
        headerBar:SetVertexColor(0.96, 0.62, 0.05, 1)
        headerBar:SetSize(3, 18)
        headerBar:SetPoint("TOPLEFT", 16, -15)

        m.title:SetTextColor(1.0, 0.74, 0.05, 1)
        m.title:SetText(ns:T("缺失宠物清单"))

        local statSpecies = CreateMissingStatBadge(m, { 0.14, 0.09, 0.02, 0.95 }, Theme.Colors.borderAmber, { 0.98, 0.78, 0.20 })
        statSpecies:SetPoint("LEFT", m.title, "RIGHT", 14, 0)
        m.statSpecies = statSpecies

        local statTeams = CreateMissingStatBadge(m, { 0.16, 0.05, 0.05, 0.95 }, Theme.Colors.borderRed, { 0.98, 0.50, 0.50 })
        statTeams:SetPoint("LEFT", statSpecies, "RIGHT", 8, 0)
        m.statTeams = statTeams

        local statTradable = CreateMissingStatBadge(m, { 0.04, 0.14, 0.10, 0.95 }, Theme.Colors.borderGreen, { 0.22, 0.85, 0.60 })
        statTradable:SetPoint("LEFT", statTeams, "RIGHT", 8, 0)
        m.statTradable = statTradable

        local px = Theme:GetPixelScale(m)
        local topDiv = m:CreateTexture(nil, "ARTWORK")
        topDiv:SetTexture("Interface\\Buttons\\WHITE8X8")
        topDiv:SetVertexColor(unpack(Theme.Colors.divider))
        topDiv:SetHeight(px)
        Theme:SnapTextureToPixel(topDiv)
        topDiv:SetPoint("TOPLEFT", 1, -46)
        topDiv:SetPoint("TOPRIGHT", -1, -46)

        -- ==================== TOOLBAR (y: -47..-88) ====================
        local viewSpeciesBtn = CreateFrame("Button", nil, m, "BackdropTemplate")
        viewSpeciesBtn:SetSize(130, 26)
        viewSpeciesBtn:SetPoint("TOPLEFT", 16, -54)
        Theme:ApplyBackdrop(viewSpeciesBtn, { 0.04, 0.17, 0.24, 0.96 }, Theme.Colors.borderBlue, false)
        viewSpeciesBtn.text = viewSpeciesBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        viewSpeciesBtn.text:SetPoint("CENTER", 0, 1)
        viewSpeciesBtn.text:SetWordWrap(false)
        Theme:HookLocalizedFontString(viewSpeciesBtn.text)
        viewSpeciesBtn.activeLine = viewSpeciesBtn:CreateTexture(nil, "OVERLAY")
        viewSpeciesBtn.activeLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        viewSpeciesBtn.activeLine:SetVertexColor(0.00, 0.78, 1.00, 1)
        viewSpeciesBtn.activeLine:SetHeight(2)
        viewSpeciesBtn.activeLine:SetPoint("BOTTOMLEFT", 1, 1)
        viewSpeciesBtn.activeLine:SetPoint("BOTTOMRIGHT", -1, 1)
        m.viewSpeciesBtn = viewSpeciesBtn

        local viewTeamsBtn = CreateFrame("Button", nil, m, "BackdropTemplate")
        viewTeamsBtn:SetSize(122, 26)
        viewTeamsBtn:SetPoint("LEFT", viewSpeciesBtn, "RIGHT", 1, 0)
        Theme:ApplyBackdrop(viewTeamsBtn, Theme.Colors.bgInput, Theme.Colors.border, false)
        viewTeamsBtn.text = viewTeamsBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        viewTeamsBtn.text:SetPoint("CENTER", 0, 1)
        viewTeamsBtn.text:SetWordWrap(false)
        Theme:HookLocalizedFontString(viewTeamsBtn.text)
        viewTeamsBtn.activeLine = viewTeamsBtn:CreateTexture(nil, "OVERLAY")
        viewTeamsBtn.activeLine:SetTexture("Interface\\Buttons\\WHITE8X8")
        viewTeamsBtn.activeLine:SetVertexColor(0.00, 0.78, 1.00, 1)
        viewTeamsBtn.activeLine:SetHeight(2)
        viewTeamsBtn.activeLine:SetPoint("BOTTOMLEFT", 1, 1)
        viewTeamsBtn.activeLine:SetPoint("BOTTOMRIGHT", -1, 1)
        viewTeamsBtn.activeLine:Hide()
        m.viewTeamsBtn = viewTeamsBtn

        local sortBtn = CreateFrame("Button", nil, m, "BackdropTemplate")
        sortBtn:SetSize(138, 26)
        sortBtn:SetPoint("TOPRIGHT", -16, -54)
        Theme:ApplyBackdrop(sortBtn, Theme.Colors.btnNormal, Theme.Colors.border, false)
        sortBtn.text = sortBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sortBtn.text:SetPoint("LEFT", 10, 0)
        sortBtn.text:SetPoint("RIGHT", -20, 0)
        sortBtn.text:SetJustifyH("LEFT")
        sortBtn.text:SetWordWrap(false)
        Theme:HookLocalizedFontString(sortBtn.text)
        sortBtn.arrow = Theme:CreateArrowTexture(sortBtn, 9, "DOWN")
        sortBtn.arrow:SetPoint("RIGHT", -8, 0)
        Theme:AttachTooltip(sortBtn, ns:T("点击切换排序方式"))
        m.sortBtn = sortBtn

        local tradableBtn = CreateFrame("Button", nil, m, "BackdropTemplate")
        tradableBtn:SetSize(118, 26)
        tradableBtn:SetPoint("RIGHT", sortBtn, "LEFT", -8, 0)
        Theme:ApplyBackdrop(tradableBtn, Theme.Colors.btnNormal, Theme.Colors.border, false)
        tradableBtn.box = CreateFrame("Frame", nil, tradableBtn, "BackdropTemplate")
        tradableBtn.box:SetSize(12, 12)
        tradableBtn.box:SetPoint("LEFT", 8, 0)
        tradableBtn.box:EnableMouse(false)
        Theme:ApplyBackdrop(tradableBtn.box, Theme.Colors.bgInput, Theme.Colors.border, false)
        tradableBtn.check = tradableBtn.box:CreateTexture(nil, "ARTWORK")
        tradableBtn.check:SetTexture("Interface\\Buttons\\WHITE8X8")
        tradableBtn.check:SetVertexColor(0.10, 0.85, 0.58, 1)
        tradableBtn.check:SetPoint("TOPLEFT", 2, -2)
        tradableBtn.check:SetPoint("BOTTOMRIGHT", -2, 2)
        tradableBtn.check:Hide()
        tradableBtn.text = tradableBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        tradableBtn.text:SetPoint("LEFT", tradableBtn.box, "RIGHT", 6, 0)
        tradableBtn.text:SetPoint("RIGHT", -6, 0)
        tradableBtn.text:SetJustifyH("LEFT")
        tradableBtn.text:SetWordWrap(false)
        Theme:HookLocalizedFontString(tradableBtn.text)
        tradableBtn.text:SetText(ns:T("仅看可交易"))
        Theme:AttachTooltip(tradableBtn, ns:T("仅显示可装笼交易（可在拍卖行购买）的缺失宠物"))
        m.tradableBtn = tradableBtn

        local searchBox = Theme:CreateFlatEditBox(m, 210, 26, ns:T("搜索宠物名 / 队伍名 / 获取途径..."))
        searchBox:ClearAllPoints()
        searchBox:SetPoint("LEFT", viewTeamsBtn, "RIGHT", 10, 0)
        searchBox:SetPoint("RIGHT", tradableBtn, "LEFT", -10, 0)
        searchBox:SetTextInsets(8, 24, 0, 0)
        m.searchBox = searchBox

        local clearSearchBtn = CreateFrame("Button", nil, searchBox)
        clearSearchBtn:SetSize(18, 18)
        clearSearchBtn:SetPoint("RIGHT", -3, 0)
        clearSearchBtn:SetFrameLevel(searchBox:GetFrameLevel() + 2)
        clearSearchBtn.text = clearSearchBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        clearSearchBtn.text:SetPoint("CENTER", 0, 0)
        clearSearchBtn.text:SetText("×")
        clearSearchBtn.text:SetTextColor(0.65, 0.70, 0.78, 1)
        clearSearchBtn:Hide()
        clearSearchBtn:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1, 1) end)
        clearSearchBtn:SetScript("OnLeave", function(self) self.text:SetTextColor(0.65, 0.70, 0.78, 1) end)
        clearSearchBtn:SetScript("OnClick", function()
            searchBox:SetText("")
            searchBox:SetFocus()
        end)
        m.clearSearchBtn = clearSearchBtn

        local toolDiv = m:CreateTexture(nil, "ARTWORK")
        toolDiv:SetTexture("Interface\\Buttons\\WHITE8X8")
        toolDiv:SetVertexColor(unpack(Theme.Colors.divider))
        toolDiv:SetHeight(px)
        Theme:SnapTextureToPixel(toolDiv)
        toolDiv:SetPoint("TOPLEFT", 1, -88)
        toolDiv:SetPoint("TOPRIGHT", -1, -88)

        -- ==================== LEFT PANE: VIRTUAL SCROLL LIST ====================
        local listBox = CreateFrame("Frame", nil, m, "BackdropTemplate")
        listBox:SetPoint("TOPLEFT", 16, -96)
        listBox:SetPoint("BOTTOMLEFT", 16, 50)
        listBox:SetWidth(416)
        listBox:EnableMouseWheel(true)
        Theme:ApplyBackdrop(listBox, Theme.Colors.bgInput, Theme.Colors.border, false)
        m.listBox = listBox

        local scrollTrack = Theme:CreateCustomScrollBar(listBox, {
            levelOffset = 5, fallbackTrackH = 418,
            thumbBg = Theme.Colors.btnWarning, thumbBorder = Theme.Colors.borderAmber,
            onRatioChange = function(ratio)
                local displayEntries = m.displayEntries
                local maxOff = math.max(0, (displayEntries and #displayEntries or 0) - MAX_ROWS)
                if maxOff <= 0 then return end
                local newOff = math.floor(ratio * maxOff + 0.5)
                if newOff ~= m.offset then
                    m.offset = newOff
                    m:RefreshListRows()
                end
            end,
        })
        m.scrollTrack = scrollTrack

        listBox:SetScript("OnMouseWheel", function(_, delta)
            local displayEntries = m.displayEntries
            local maxOff = math.max(0, (displayEntries and #displayEntries or 0) - MAX_ROWS)
            local nextOff = math.max(0, math.min(maxOff, m.offset - delta * 2))
            if nextOff ~= m.offset then
                m.offset = nextOff
                m:RefreshListRows()
            end
        end)

        local emptyTxt = listBox:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        emptyTxt:SetPoint("CENTER", -4, 0)
        emptyTxt:SetWidth(360)
        emptyTxt:SetJustifyH("CENTER")
        emptyTxt:SetWordWrap(true)
        Theme:HookLocalizedFontString(emptyTxt)
        emptyTxt:Hide()
        m.emptyTxt = emptyTxt

        m.rows = {}
        for i = 1, MAX_ROWS do
            local r = Theme:CreateMenuRow(listBox, 392, 43, "")
            r:SetPoint("TOPLEFT", 6, -10 - (i - 1) * 46)

            r.selBg = r:CreateTexture(nil, "BACKGROUND")
            r.selBg:SetTexture("Interface\\Buttons\\WHITE8X8")
            r.selBg:SetAllPoints(r)
            r.selBg:SetVertexColor(0.06, 0.14, 0.19, 0.92)
            r.selBg:Hide()

            r.selBar = r:CreateTexture(nil, "ARTWORK")
            r.selBar:SetTexture("Interface\\Buttons\\WHITE8X8")
            r.selBar:SetVertexColor(0.00, 0.78, 1.00, 1)
            r.selBar:SetWidth(3)
            r.selBar:SetPoint("TOPLEFT", 0, 0)
            r.selBar:SetPoint("BOTTOMLEFT", 0, 0)
            r.selBar:Hide()

            r.rowSep = r:CreateTexture(nil, "BORDER")
            r.rowSep:SetTexture("Interface\\Buttons\\WHITE8X8")
            r.rowSep:SetVertexColor(0.16, 0.16, 0.16, 0.7)
            r.rowSep:SetHeight(px)
            Theme:SnapTextureToPixel(r.rowSep)
            r.rowSep:SetPoint("BOTTOMLEFT", 4, 0)
            r.rowSep:SetPoint("BOTTOMRIGHT", -4, 0)

            r.icon = Theme:CreateCroppedIcon(r, 30)
            r.icon:SetPoint("LEFT", 10, 0)
            r.icon:EnableMouse(false)

            r.typeIcon = Theme:CreateWatermarkPetTypeTex(r, 32, 32)
            r.typeIcon:SetPoint("RIGHT", -6, 0)

            r.countBadge = CreateFrame("Frame", nil, r, "BackdropTemplate")
            r.countBadge:SetSize(64, 20)
            r.countBadge:SetPoint("RIGHT", -8, 0)
            r.countBadge:EnableMouse(false)
            Theme:ApplyBackdrop(r.countBadge, { 0.14, 0.08, 0.08, 0.92 }, Theme.Colors.borderRed, false)
            r.countBadge.text = r.countBadge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            r.countBadge.text:SetPoint("CENTER", 0, 0)
            r.countBadge.text:SetWordWrap(false)
            Theme:HookLocalizedFontString(r.countBadge.text)

            r.text:ClearAllPoints()
            r.text:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 10, -1)
            r.text:SetPoint("RIGHT", r.countBadge, "LEFT", -8, 0)

            -- Keep 1px hover underline anchored directly below the top title line so it never collides with subTxt.
            r._UpdateUnderline = function(selfRow)
                if not selfRow.underline or not selfRow.text then return end
                local raw = selfRow.text:GetText()
                if not raw or raw == "" then
                    selfRow.underline:Hide()
                    return
                end
                local curPx = Theme:GetPixelScale(selfRow)
                selfRow.underline:SetHeight(curPx)
                Theme:SnapTextureToPixel(selfRow.underline)
                local maxW = math.max(12, (selfRow:GetWidth() or 396) - 126)
                local tw = (selfRow.text.GetUnboundedStringWidth and selfRow.text:GetUnboundedStringWidth())
                    or selfRow.text:GetStringWidth() or 24
                selfRow.underline:ClearAllPoints()
                selfRow.underline:SetPoint("TOPLEFT", selfRow.text, "BOTTOMLEFT", 0, -1)
                selfRow.underline:SetWidth(math.max(12, math.min(maxW, tw)))
            end

            r.subTxt = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            r.subTxt:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 10, 1)
            r.subTxt:SetPoint("RIGHT", r.countBadge, "LEFT", -8, 0)
            r.subTxt:SetJustifyH("LEFT")
            r.subTxt:SetWordWrap(false)
            Theme:HookLocalizedFontString(r.subTxt)

            r:SetScript("OnEnter", function(self)
                if not self.rowData then return end
                self._isHovered = true
                if not self._isSelected then
                    self.selBg:SetVertexColor(0.11, 0.11, 0.11, 0.85)
                    self.selBg:Show()
                end
                if self._UpdateUnderline then self:_UpdateUnderline() end
                if self.underline then
                    self.underline:SetVertexColor(0.22, 0.88, 1.0, 0.95)
                    self.underline:Show()
                end
                if self.mockPetData then
                    ns:ShowPetDetailTooltip(self, self.mockPetData, false)
                end
            end)
            r:SetScript("OnLeave", function(self)
                self._isHovered = false
                if self._isSelected then
                    self.selBg:SetVertexColor(0.06, 0.14, 0.19, 0.94)
                    self.selBg:Show()
                else
                    self.selBg:Hide()
                end
                if self.underline then self.underline:Hide() end
                ns:HidePetDetailTooltip(false)
            end)
            r:SetScript("OnClick", function(self)
                if not self.rowData then return end
                m:SelectEntry(self.rowData)
            end)

            m.rows[i] = r
        end

        -- ==================== RIGHT PANE: BUILT-IN 3D JOURNAL INSPECTOR ====================
        local detailPane = CreateFrame("Frame", nil, m, "BackdropTemplate")
        detailPane:SetPoint("TOPLEFT", listBox, "TOPRIGHT", 12, 0)
        detailPane:SetPoint("BOTTOMRIGHT", -16, 50)
        Theme:ApplyBackdrop(detailPane, Theme.Colors.bgPanel, Theme.Colors.border, false)
        m.detailPane = detailPane

        local detailEmptyTxt = detailPane:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        detailEmptyTxt:SetPoint("CENTER", 0, 0)
        detailEmptyTxt:SetWidth(310)
        detailEmptyTxt:SetJustifyH("CENTER")
        detailEmptyTxt:SetWordWrap(true)
        Theme:HookLocalizedFontString(detailEmptyTxt)
        detailEmptyTxt:SetText(ns:T("请先选择一只缺失宠物"))
        detailEmptyTxt:Hide()
        m.detailEmptyTxt = detailEmptyTxt

        local detailBody = CreateFrame("Frame", nil, detailPane)
        detailBody:SetAllPoints(detailPane)
        m.detailBody = detailBody

        -- Pet Header Card (h: 50)
        local petHead = CreateFrame("Frame", nil, detailBody, "BackdropTemplate")
        petHead:SetPoint("TOPLEFT", 1, -1)
        petHead:SetPoint("TOPRIGHT", -1, -1)
        petHead:SetHeight(50)
        Theme:ApplyBackdrop(petHead, Theme.Colors.bgCard, { 0, 0, 0, 0 }, false)

        local headDiv = petHead:CreateTexture(nil, "ARTWORK")
        headDiv:SetTexture("Interface\\Buttons\\WHITE8X8")
        headDiv:SetVertexColor(unpack(Theme.Colors.divider))
        headDiv:SetHeight(px)
        Theme:SnapTextureToPixel(headDiv)
        headDiv:SetPoint("BOTTOMLEFT", 0, 0)
        headDiv:SetPoint("BOTTOMRIGHT", 0, 0)

        local detailIcon = Theme:CreateCroppedIcon(petHead, 34)
        detailIcon:SetPoint("LEFT", 10, 0)
        detailIcon:EnableMouse(false)
        m.detailIcon = detailIcon

        local detailTypeWatermark = Theme:CreateWatermarkPetTypeTex(petHead, 42, 42)
        detailTypeWatermark:SetPoint("RIGHT", -6, 0)
        m.detailTypeWatermark = detailTypeWatermark

        local detailStatus = petHead:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        detailStatus:SetPoint("TOPRIGHT", -10, -8)
        detailStatus:SetJustifyH("RIGHT")
        detailStatus:SetWordWrap(false)
        Theme:HookLocalizedFontString(detailStatus)
        m.detailStatus = detailStatus

        local detailName = petHead:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        detailName:SetPoint("TOPLEFT", detailIcon, "TOPRIGHT", 9, 0)
        detailName:SetPoint("RIGHT", detailStatus, "LEFT", -8, 0)
        detailName:SetJustifyH("LEFT")
        detailName:SetWordWrap(false)
        detailName:SetTextColor(1, 1, 1, 1)
        m.detailName = detailName

        local detailMeta = petHead:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        detailMeta:SetPoint("BOTTOMLEFT", detailIcon, "BOTTOMRIGHT", 9, 0)
        detailMeta:SetPoint("RIGHT", -10, 0)
        detailMeta:SetJustifyH("LEFT")
        detailMeta:SetWordWrap(false)
        detailMeta:SetTextColor(0.65, 0.70, 0.78, 1)
        Theme:HookLocalizedFontString(detailMeta)
        m.detailMeta = detailMeta

        -- Section 0: 3D Model Stage + Virtual Level-25 Rare Stats (y: -57..-189, h: 132)
        local modelBox = CreateFrame("Frame", nil, detailBody, "BackdropTemplate")
        modelBox:SetSize(168, 132)
        modelBox:SetPoint("TOPLEFT", 12, -57)
        modelBox:EnableMouse(true)
        Theme:ApplyBackdrop(modelBox, Theme.Colors.bgInput, Theme.Colors.border, false)
        m.modelBox = modelBox

        local modelBgWatermark = Theme:CreateWatermarkPetTypeTex(modelBox, 68, 68)
        modelBgWatermark:SetPoint("CENTER", 0, 0)
        m.modelBgWatermark = modelBgWatermark

        local modelFallbackIcon = Theme:CreateCroppedIcon(modelBox, 56)
        modelFallbackIcon:SetPoint("CENTER", 0, 4)
        modelFallbackIcon:EnableMouse(false)
        modelFallbackIcon:Hide()
        m.modelFallbackIcon = modelFallbackIcon

        local detailModel = CreateFrame("PlayerModel", nil, modelBox)
        detailModel:SetPoint("TOPLEFT", 2, -2)
        detailModel:SetPoint("BOTTOMRIGHT", -2, 2)
        if detailModel.SetRotation then detailModel:SetRotation(0.35) end
        m.detailModel = detailModel

        local dragHint = modelBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        dragHint:SetPoint("BOTTOMRIGHT", -6, 4)
        dragHint:SetJustifyH("RIGHT")
        Theme:HookLocalizedFontString(dragHint)
        dragHint:SetText(ns:T("拖动旋转"))
        m.modelDragHint = dragHint

        local function StopDetailModelRotation(selfBox)
            selfBox:SetScript("OnUpdate", nil)
        end
        local function RotateDetailModel(selfBox)
            if not IsMouseButtonDown or not IsMouseButtonDown("LeftButton") then
                StopDetailModelRotation(selfBox)
                return
            end
            if detailModel.SetFacing then
                local cx = GetCursorPosition()
                detailModel:SetFacing((selfBox.startRot or 0.35) + (cx - (selfBox.startX or cx)) * 0.015)
            end
        end
        modelBox:SetScript("OnMouseDown", function(selfBox, button)
            if button == "LeftButton" and detailModel:IsShown() and detailModel.SetFacing then
                selfBox.startX = GetCursorPosition()
                selfBox.startRot = (detailModel.GetFacing and detailModel:GetFacing()) or 0.35
                selfBox:SetScript("OnUpdate", RotateDetailModel)
            end
        end)
        modelBox:SetScript("OnMouseUp", StopDetailModelRotation)
        modelBox:SetScript("OnHide", StopDetailModelRotation)

        local statBox = CreateFrame("Frame", nil, detailBody, "BackdropTemplate")
        statBox:SetPoint("TOPLEFT", modelBox, "TOPRIGHT", 8, 0)
        statBox:SetPoint("TOPRIGHT", -12, -57)
        statBox:SetHeight(132)
        Theme:ApplyBackdrop(statBox, Theme.Colors.bgCard, Theme.Colors.border, false)
        m.statBox = statBox

        local virtTitle = statBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        virtTitle:SetPoint("TOPLEFT", 8, -6)
        virtTitle:SetPoint("RIGHT", -8, 0)
        virtTitle:SetJustifyH("LEFT")
        virtTitle:SetWordWrap(false)
        virtTitle:SetTextColor(0.22, 0.74, 0.97, 1)
        Theme:HookLocalizedFontString(virtTitle)
        virtTitle:SetText(ns:T("25级精良 · 虚拟属性"))
        m.virtTitle = virtTitle

        local virtStatsTxt = statBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        virtStatsTxt:SetPoint("TOPLEFT", 8, -22)
        virtStatsTxt:SetPoint("RIGHT", -8, 0)
        virtStatsTxt:SetJustifyH("LEFT")
        virtStatsTxt:SetJustifyV("TOP")
        if virtStatsTxt.SetSpacing then virtStatsTxt:SetSpacing(3) end
        Theme:HookLocalizedFontString(virtStatsTxt)
        m.virtStatsTxt = virtStatsTxt

        local statDiv = statBox:CreateTexture(nil, "ARTWORK")
        statDiv:SetTexture("Interface\\Buttons\\WHITE8X8")
        statDiv:SetVertexColor(unpack(Theme.Colors.divider))
        statDiv:SetHeight(px)
        Theme:SnapTextureToPixel(statDiv)
        statDiv:SetPoint("TOPLEFT", 6, -70)
        statDiv:SetPoint("TOPRIGHT", -6, -70)

        local breedLbl = statBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        breedLbl:SetPoint("TOPLEFT", 8, -74)
        breedLbl:SetPoint("RIGHT", -8, 0)
        breedLbl:SetJustifyH("LEFT")
        breedLbl:SetWordWrap(false)
        Theme:HookLocalizedFontString(breedLbl)
        breedLbl:SetText(ns:T("可选属性（点击切换预览）"))
        m.breedLbl = breedLbl

        m.breedBtns = {}
        local BR_W, BR_H, BR_GAP = 39, 17, 3
        for bIdx = 1, MAX_BREED_BTNS do
            local rIdx = math.floor((bIdx - 1) / 4)
            local cIdx = (bIdx - 1) % 4
            local bBtn = CreateFrame("Button", nil, statBox, "BackdropTemplate")
            bBtn:SetSize(BR_W, BR_H)
            bBtn:SetPoint("TOPLEFT", 8 + cIdx * (BR_W + BR_GAP), -89 - rIdx * (BR_H + 3))
            Theme:ApplyBackdrop(bBtn, Theme.Colors.bgInput, Theme.Colors.border, false)
            bBtn.text = bBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            bBtn.text:SetPoint("CENTER", 0, 0)
            bBtn.text:SetWordWrap(false)
            bBtn:SetScript("OnClick", function(selfBtn)
                if not selfBtn.breedID then return end
                m.selectedBreedID = selfBtn.breedID
                m:RefreshDetailVirtualStats()
            end)
            bBtn:SetScript("OnEnter", function(selfBtn)
                if not selfBtn._isActive then
                    selfBtn:SetBackdropBorderColor(unpack(Theme.Colors.borderBlue))
                end
            end)
            bBtn:SetScript("OnLeave", function(selfBtn)
                if not selfBtn._isActive then
                    selfBtn:SetBackdropBorderColor(unpack(Theme.Colors.border))
                end
            end)
            bBtn:Hide()
            m.breedBtns[bIdx] = bBtn
        end

        -- Section B: 6-Ability Grid (2x3, y: -195..-258)
        local abLbl = detailBody:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        abLbl:SetPoint("TOPLEFT", 12, -195)
        abLbl:SetPoint("RIGHT", -12, 0)
        abLbl:SetJustifyH("LEFT")
        abLbl:SetWordWrap(false)
        abLbl:SetTextColor(0.22, 0.74, 0.97, 1)
        Theme:HookLocalizedFontString(abLbl)
        abLbl:SetText(ns:T("物种技能（悬停查看虚拟25级伤害）"))

        local abEmptyTxt = detailBody:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        abEmptyTxt:SetPoint("TOPLEFT", 12, -214)
        Theme:HookLocalizedFontString(abEmptyTxt)
        abEmptyTxt:SetText(ns:T("暂无技能数据"))
        abEmptyTxt:Hide()
        m.abEmptyTxt = abEmptyTxt

        m.abilityBtns = {}
        local AB_W, AB_H, AB_GAP = 115, 22, 5
        for idx = 1, 6 do
            local rowIdx = math.floor((idx - 1) / 3)
            local colIdx = (idx - 1) % 3
            local abBtn = CreateFrame("Button", nil, detailBody, "BackdropTemplate")
            abBtn:SetSize(AB_W, AB_H)
            abBtn:SetPoint("TOPLEFT", 12 + colIdx * (AB_W + AB_GAP), -211 - rowIdx * (AB_H + 3))
            Theme:ApplyBackdrop(abBtn, Theme.Colors.bgCard, Theme.Colors.border, false)

            abBtn.icon = Theme:CreateCroppedIcon(abBtn, 15)
            abBtn.icon:SetPoint("LEFT", 4, 0)
            abBtn.icon:EnableMouse(false)

            abBtn.nameTxt = abBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            abBtn.nameTxt:SetPoint("LEFT", abBtn.icon, "RIGHT", 5, 0)
            abBtn.nameTxt:SetPoint("RIGHT", -4, 0)
            abBtn.nameTxt:SetJustifyH("LEFT")
            abBtn.nameTxt:SetWordWrap(false)

            abBtn:SetScript("OnEnter", function(selfBtn)
                if not selfBtn.abID then return end
                selfBtn:SetBackdropBorderColor(unpack(Theme.Colors.borderBlue))
                if ns.ShowAbilityTooltip then
                    ns:ShowAbilityTooltip(selfBtn, selfBtn.abID, m.curVirtHP or 1400, m.curVirtPower or 280, m.curVirtSpeed or 280)
                end
            end)
            abBtn:SetScript("OnLeave", function(selfBtn)
                selfBtn:SetBackdropBorderColor(unpack(Theme.Colors.border))
                HideMissingAbilityTooltip()
            end)
            abBtn:Hide()
            m.abilityBtns[idx] = abBtn
        end

        -- Section A: Full Acquisition Source & Lore Tooltip (y: -263..-331)
        local srcLbl = detailBody:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        srcLbl:SetPoint("TOPLEFT", 12, -263)
        srcLbl:SetPoint("RIGHT", -12, 0)
        srcLbl:SetJustifyH("LEFT")
        srcLbl:SetWordWrap(false)
        srcLbl:SetTextColor(0.98, 0.75, 0.15, 1)
        Theme:HookLocalizedFontString(srcLbl)
        srcLbl:SetText(ns:T("获取途径（悬停看完整来源与背景）"))

        local srcBox = CreateFrame("Frame", nil, detailBody, "BackdropTemplate")
        srcBox:SetPoint("TOPLEFT", 12, -279)
        srcBox:SetPoint("TOPRIGHT", -12, -279)
        srcBox:SetHeight(52)
        if srcBox.SetClipsChildren then srcBox:SetClipsChildren(true) end
        Theme:ApplyBackdrop(srcBox, Theme.Colors.bgInput, Theme.Colors.border, false)
        m.srcBox = srcBox

        local srcTxt = srcBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        srcTxt:SetPoint("TOPLEFT", 8, -5)
        srcTxt:SetPoint("TOPRIGHT", -8, -5)
        srcTxt:SetJustifyH("LEFT")
        srcTxt:SetJustifyV("TOP")
        srcTxt:SetWordWrap(true)
        if srcTxt.SetSpacing then srcTxt:SetSpacing(2) end
        Theme:HookLocalizedFontString(srcTxt)
        m.detailSrcTxt = srcTxt

        srcBox:EnableMouse(true)
        srcBox:SetScript("OnEnter", function(selfBox)
            local sp = m.selectedSpeciesID and m.speciesByID and m.speciesByID[m.selectedSpeciesID]
            local fullText = m.detailSrcTxt and m.detailSrcTxt:GetText() or ""
            local desc = sp and sp.description or ""
            if (fullText ~= "" or desc ~= "") and ns.ShowCustomTooltip then
                if desc ~= "" then
                    ns:ShowCustomTooltip(selfBox, fullText, "|cff9ca3af" .. desc .. "|r", "ANCHOR_TOP")
                else
                    ns:ShowCustomTooltip(selfBox, fullText, "ANCHOR_TOP")
                end
            end
        end)
        srcBox:SetScript("OnLeave", function(selfBox)
            if ns.HideCustomTooltip then ns:HideCustomTooltip(selfBox) end
        end)

        -- Section C: Affected Teams List (clickable to jump, y: -336..bottom 8)
        local teamsLbl = detailBody:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        teamsLbl:SetPoint("TOPLEFT", 12, -336)
        teamsLbl:SetPoint("TOPRIGHT", -12, -336)
        teamsLbl:SetJustifyH("LEFT")
        teamsLbl:SetWordWrap(false)
        teamsLbl:SetTextColor(0.98, 0.45, 0.45, 1)
        Theme:HookLocalizedFontString(teamsLbl)
        teamsLbl:SetText(ns:T("需求此宠物的队伍"))
        m.detailTeamsLbl = teamsLbl

        local teamsBox = CreateFrame("Frame", nil, detailBody, "BackdropTemplate")
        teamsBox:SetPoint("TOPLEFT", 12, -352)
        teamsBox:SetPoint("BOTTOMRIGHT", -12, 8)
        teamsBox:EnableMouseWheel(true)
        Theme:ApplyBackdrop(teamsBox, Theme.Colors.bgInput, Theme.Colors.border, false)
        m.detailTeamsBox = teamsBox

        local detailTeamScroll = Theme:CreateCustomScrollBar(teamsBox, {
            width = 6, thumbWidth = 4, rightOffset = -3, topOffset = -4, bottomOffset = 4,
            levelOffset = 4, fallbackTrackH = 62, minThumbH = 16,
            thumbBg = Theme.Colors.btnNormal, thumbBorder = Theme.Colors.border,
            onRatioChange = function(ratio)
                local list = m.currentDetailTeams
                local maxOff = math.max(0, (list and #list or 0) - MAX_DETAIL_TEAMS)
                if maxOff <= 0 then return end
                local newOff = math.floor(ratio * maxOff + 0.5)
                if newOff ~= m.detailTeamOffset then
                    m.detailTeamOffset = newOff
                    m:RefreshDetailTeams()
                end
            end,
        })
        m.detailTeamScroll = detailTeamScroll

        teamsBox:SetScript("OnMouseWheel", function(_, delta)
            local list = m.currentDetailTeams
            local maxOff = math.max(0, (list and #list or 0) - MAX_DETAIL_TEAMS)
            local nextOff = math.max(0, math.min(maxOff, m.detailTeamOffset - delta))
            if nextOff ~= m.detailTeamOffset then
                m.detailTeamOffset = nextOff
                m:RefreshDetailTeams()
            end
        end)

        m.detailTeamRows = {}
        for i = 1, MAX_DETAIL_TEAMS do
            local tr = CreateFrame("Button", nil, teamsBox, "BackdropTemplate")
            tr:SetHeight(20)
            tr:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 21)
            tr:SetPoint("TOPRIGHT", -12, -4 - (i - 1) * 21)
            Theme:ApplyBackdrop(tr, { 0.08, 0.08, 0.08, 0.75 }, { 0, 0, 0, 0 }, false)

            tr.slotBadge = CreateFrame("Frame", nil, tr, "BackdropTemplate")
            tr.slotBadge:SetSize(48, 15)
            tr.slotBadge:SetPoint("RIGHT", -3, 0)
            tr.slotBadge:EnableMouse(false)
            Theme:ApplyBackdrop(tr.slotBadge, { 0.17, 0.06, 0.07, 0.95 }, Theme.Colors.borderRed, false)
            tr.slotBadge.text = tr.slotBadge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            tr.slotBadge.text:SetPoint("CENTER", 0, 0)
            tr.slotBadge.text:SetTextColor(0.99, 0.65, 0.65, 1)
            tr.slotBadge.text:SetWordWrap(false)
            Theme:HookLocalizedFontString(tr.slotBadge.text)

            tr.label = tr:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            tr.label:SetPoint("LEFT", 6, 0)
            tr.label:SetPoint("RIGHT", tr.slotBadge, "LEFT", -6, 0)
            tr.label:SetJustifyH("LEFT")
            tr.label:SetWordWrap(false)
            Theme:HookLocalizedFontString(tr.label)

            tr:SetScript("OnEnter", function(selfRow)
                selfRow:SetBackdropColor(0.11, 0.18, 0.24, 0.95)
                selfRow:SetBackdropBorderColor(unpack(Theme.Colors.borderBlue))
            end)
            tr:SetScript("OnLeave", function(selfRow)
                selfRow:SetBackdropColor(0.08, 0.08, 0.08, 0.75)
                selfRow:SetBackdropBorderColor(0, 0, 0, 0)
            end)
            tr:SetScript("OnClick", function(selfRow)
                local td = selfRow.teamData
                if not td then return end
                m:LocateTeam(td)
            end)
            tr:Hide()
            m.detailTeamRows[i] = tr
        end

        -- ==================== FOOTER BAR (bottom 50px) ====================
        local footDiv = m:CreateTexture(nil, "ARTWORK")
        footDiv:SetTexture("Interface\\Buttons\\WHITE8X8")
        footDiv:SetVertexColor(unpack(Theme.Colors.divider))
        footDiv:SetHeight(px)
        Theme:SnapTextureToPixel(footDiv)
        footDiv:SetPoint("BOTTOMLEFT", 1, 49)
        footDiv:SetPoint("BOTTOMRIGHT", -1, 49)

        local okBtn = Theme:CreateActionButton(m, 104, 28, "我知道了", "validate", nil, "PRIMARY")
        okBtn:SetPoint("BOTTOMRIGHT", -16, 11)
        okBtn:SetScript("OnClick", function()
            ns:HidePetDetailTooltip(true)
            HideMissingAbilityTooltip()
            m:Hide()
        end)
        m.okBtn = okBtn

        local journalBtn = Theme:CreateFlatButton(m, 122, 28, ns:T("在图鉴中查看"), "PRIMARY")
        journalBtn:SetPoint("RIGHT", okBtn, "LEFT", -8, 0)
        journalBtn:SetScript("OnClick", function()
            m:OpenSelectedInJournal()
        end)
        m.journalBtn = journalBtn

        local copyBtn = Theme:CreateFlatButton(m, 126, 28, ns:T("复制缺失清单"))
        copyBtn:SetPoint("RIGHT", journalBtn, "LEFT", -8, 0)
        copyBtn:SetScript("OnClick", function()
            local list = m:GetFilteredSpeciesList()
            ns:ShowMissingPetsCopyModal(list)
        end)
        m.copyBtn = copyBtn

        local subTxt = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subTxt:SetPoint("BOTTOMLEFT", 16, 17)
        subTxt:SetPoint("RIGHT", copyBtn, "LEFT", -12, 0)
        subTxt:SetJustifyH("LEFT")
        subTxt:SetWordWrap(true)
        Theme:HookLocalizedFontString(subTxt)
        subTxt:SetText(MODAL_LOCALE_TEXT.missingSub)
        m.subTxt = subTxt

        -- ==================== STATE & RENDERING METHODS ====================
        function m:GetSortLabel()
            if self.viewMode == "SPECIES" then
                if self.sortMode == "NAME" then return ns:T("排序: 宠物名称") end
                if self.sortMode == "TRADABLE" then return ns:T("排序: 可交易优先") end
                return ns:T("排序: 影响最多")
            else
                if self.sortMode == "NAME" then return ns:T("排序: 宠物名称") end
                if self.sortMode == "TRADABLE" then return ns:T("排序: 可交易优先") end
                return ns:T("排序: 队伍顺序")
            end
        end

        function m:UpdateToolbarVisuals()
            local spCount = #(self.speciesEntries or {})
            local flatCount = #(self.flatEntries or {})
            self.viewSpeciesBtn.text:SetText(ns:TF("按宠物汇总 (%d)", spCount))
            self.viewTeamsBtn.text:SetText(ns:TF("按队伍明细 (%d)", flatCount))

            if self.viewMode == "SPECIES" then
                self.viewSpeciesBtn:SetBackdropColor(0.04, 0.17, 0.24, 0.96)
                self.viewSpeciesBtn:SetBackdropBorderColor(unpack(Theme.Colors.borderBlue))
                self.viewSpeciesBtn.text:SetTextColor(0.92, 0.98, 1.0, 1)
                self.viewSpeciesBtn.activeLine:Show()

                self.viewTeamsBtn:SetBackdropColor(unpack(Theme.Colors.bgInput))
                self.viewTeamsBtn:SetBackdropBorderColor(unpack(Theme.Colors.border))
                self.viewTeamsBtn.text:SetTextColor(0.62, 0.66, 0.72, 1)
                self.viewTeamsBtn.activeLine:Hide()
            else
                self.viewSpeciesBtn:SetBackdropColor(unpack(Theme.Colors.bgInput))
                self.viewSpeciesBtn:SetBackdropBorderColor(unpack(Theme.Colors.border))
                self.viewSpeciesBtn.text:SetTextColor(0.62, 0.66, 0.72, 1)
                self.viewSpeciesBtn.activeLine:Hide()

                self.viewTeamsBtn:SetBackdropColor(0.04, 0.17, 0.24, 0.96)
                self.viewTeamsBtn:SetBackdropBorderColor(unpack(Theme.Colors.borderBlue))
                self.viewTeamsBtn.text:SetTextColor(0.92, 0.98, 1.0, 1)
                self.viewTeamsBtn.activeLine:Show()
            end

            if self.onlyTradable then
                self.tradableBtn:SetBackdropColor(0.05, 0.18, 0.13, 0.96)
                self.tradableBtn:SetBackdropBorderColor(unpack(Theme.Colors.borderGreen))
                self.tradableBtn.box:SetBackdropBorderColor(unpack(Theme.Colors.borderGreen))
                self.tradableBtn.check:Show()
                self.tradableBtn.text:SetTextColor(0.28, 0.92, 0.66, 1)
            else
                self.tradableBtn:SetBackdropColor(unpack(Theme.Colors.btnNormal))
                self.tradableBtn:SetBackdropBorderColor(unpack(Theme.Colors.border))
                self.tradableBtn.box:SetBackdropBorderColor(unpack(Theme.Colors.border))
                self.tradableBtn.check:Hide()
                self.tradableBtn.text:SetTextColor(0.84, 0.86, 0.90, 1)
            end

            self.sortBtn.text:SetText(self:GetSortLabel())
        end

        function m:GetFilteredSpeciesList()
            local q = string.lower(strtrim and strtrim(self.searchText or "") or (self.searchText or ""))
            local out = {}
            for _, sp in ipairs(self.speciesEntries or {}) do
                local pass = true
                if self.onlyTradable and not sp.isTradeable then
                    pass = false
                end
                if pass and q ~= "" then
                    if not (sp.searchBlob and sp.searchBlob:find(q, 1, true)) then
                        pass = false
                    end
                end
                if pass then
                    out[#out + 1] = sp
                end
            end
            return out
        end

        function m:RebuildDisplayEntries()
            local q = string.lower(strtrim and strtrim(self.searchText or "") or (self.searchText or ""))
            local out = {}
            if self.viewMode == "SPECIES" then
                for _, sp in ipairs(self.speciesEntries or {}) do
                    local pass = true
                    if self.onlyTradable and not sp.isTradeable then pass = false end
                    if pass and q ~= "" and not (sp.searchBlob and sp.searchBlob:find(q, 1, true)) then
                        pass = false
                    end
                    if pass then out[#out + 1] = sp end
                end
                table.sort(out, function(a, b)
                    if self.sortMode == "NAME" then
                        if a.name ~= b.name then return a.name < b.name end
                        return a.speciesID < b.speciesID
                    elseif self.sortMode == "TRADABLE" then
                        if a.isTradeable ~= b.isTradeable then return a.isTradeable end
                        if a.teamCount ~= b.teamCount then return a.teamCount > b.teamCount end
                        return a.name < b.name
                    else
                        if a.teamCount ~= b.teamCount then return a.teamCount > b.teamCount end
                        if a.isTradeable ~= b.isTradeable then return a.isTradeable end
                        if a.name ~= b.name then return a.name < b.name end
                        return a.speciesID < b.speciesID
                    end
                end)
            else
                for _, row in ipairs(self.flatEntries or {}) do
                    local pass = true
                    if self.onlyTradable and not row.isTradeable then pass = false end
                    if pass and q ~= "" and not (row.searchBlob and row.searchBlob:find(q, 1, true)) then
                        pass = false
                    end
                    if pass then out[#out + 1] = row end
                end
                table.sort(out, function(a, b)
                    if self.sortMode == "NAME" then
                        if a.name ~= b.name then return a.name < b.name end
                        return a.orderIdx < b.orderIdx
                    elseif self.sortMode == "TRADABLE" then
                        if a.isTradeable ~= b.isTradeable then return a.isTradeable end
                        return a.orderIdx < b.orderIdx
                    else
                        return a.orderIdx < b.orderIdx
                    end
                end)
            end

            self.displayEntries = out
            self.offset = 0

            -- Keep current selection if still visible; otherwise auto-select the first entry.
            local matched = nil
            for _, item in ipairs(out) do
                if self.selectedRowKey and item.rowKey == self.selectedRowKey then
                    matched = item
                    break
                end
            end
            if not matched and self.selectedSpeciesID then
                for _, item in ipairs(out) do
                    if item.speciesID == self.selectedSpeciesID then
                        matched = item
                        break
                    end
                end
            end
            if not matched then matched = out[1] end

            if matched then
                self.selectedSpeciesID = matched.speciesID
                self.selectedRowKey = matched.rowKey
            else
                self.selectedSpeciesID = nil
                self.selectedRowKey = nil
            end
            self.detailTeamOffset = 0
            self:UpdateToolbarVisuals()
            self:RefreshListRows()
            self:RefreshDetailPane()
        end

        function m:SelectEntry(item)
            if not item then return end
            if self.selectedSpeciesID ~= item.speciesID then
                self.selectedBreedID = nil
            end
            self.selectedSpeciesID = item.speciesID
            self.selectedRowKey = item.rowKey
            self.detailTeamOffset = 0
            self:RefreshListRows()
            self:RefreshDetailPane()
        end

        function m:RefreshListRows()
            local displayEntries = self.displayEntries or {}
            local total = #displayEntries
            local maxOff = math.max(0, total - MAX_ROWS)
            if self.offset > maxOff then self.offset = maxOff end

            self.scrollTrack:SyncThumb(maxOff > 0 and (self.offset / maxOff) or 0, total > 0 and (MAX_ROWS / total) or 1, maxOff > 0)

            if total == 0 then
                if #(self.flatEntries or {}) == 0 then
                    self.emptyTxt:SetText(ns:T("所有队伍宠物均已集齐，无任何缺失宠物！"))
                else
                    self.emptyTxt:SetText(ns:T("没有符合筛选条件的缺失宠物"))
                end
                self.emptyTxt:Show()
            else
                self.emptyTxt:Hide()
            end

            local tradableInline = "|cff34d399[" .. ns:T("可交易") .. "]|r"
            local wildInline = "|cff9ca3af[" .. ns:T("野外捕捉") .. "]|r"

            for i = 1, MAX_ROWS do
                local r = self.rows[i]
                local item = displayEntries[self.offset + i]
                if item then
                    r:Show()
                    r.rowData = item
                    r.mockPetData = item.mockPetData
                    r.icon.icon:SetTexture(item.icon)
                    r.icon.icon:SetDesaturated(true)
                    r.icon:SetBackdropBorderColor(unpack(Theme.Colors.borderRed))
                    Theme:SetPetTypeDecalTexture(r.typeIcon, item.petType or 1)

                    local isSelected = (item.rowKey == self.selectedRowKey) or (self.viewMode == "SPECIES" and item.speciesID == self.selectedSpeciesID)
                    r._isSelected = isSelected
                    if isSelected then
                        r.selBg:SetVertexColor(0.06, 0.14, 0.19, 0.94)
                        r.selBg:Show()
                        r.selBar:Show()
                    else
                        r.selBar:Hide()
                        if r._isHovered then
                            r.selBg:SetVertexColor(0.11, 0.11, 0.11, 0.85)
                            r.selBg:Show()
                        else
                            r.selBg:Hide()
                        end
                    end

                    local tagStr = item.isTradeable and (" " .. tradableInline) or (item.isWild and (" " .. wildInline) or "")
                    if self.viewMode == "SPECIES" then
                        r.text:SetText("|cffffffff" .. item.name .. "|r" .. tagStr)
                        local typeName = GetMissingPetTypeLabel(item.petType)
                        local subPrefix = (typeName ~= "") and (typeName .. " · ") or ""
                        r.subTxt:SetText(subPrefix .. (item.plainSrc or ""))
                        local cnt = item.teamCount or 1
                        r.countBadge.text:SetText(ns:TF("×%d 队", cnt))
                        if cnt >= 5 then
                            r.countBadge:SetBackdropColor(0.22, 0.07, 0.08, 0.95)
                            r.countBadge:SetBackdropBorderColor(unpack(Theme.Colors.borderRed))
                            r.countBadge.text:SetTextColor(0.99, 0.65, 0.65, 1)
                        elseif cnt >= 3 then
                            r.countBadge:SetBackdropColor(0.18, 0.10, 0.04, 0.95)
                            r.countBadge:SetBackdropBorderColor(unpack(Theme.Colors.borderAmber))
                            r.countBadge.text:SetTextColor(0.99, 0.78, 0.45, 1)
                        else
                            r.countBadge:SetBackdropColor(0.11, 0.11, 0.11, 0.92)
                            r.countBadge:SetBackdropBorderColor(unpack(Theme.Colors.border))
                            r.countBadge.text:SetTextColor(0.84, 0.84, 0.86, 1)
                        end
                    else
                        r.text:SetText("|cffffffff" .. item.name .. "|r" .. tagStr)
                        local grpLabel = ns:T(item.group or "未分组队伍")
                        r.subTxt:SetText("|cff9ca3af" .. grpLabel .. " · |r|cffe5e7eb" .. (item.teamName or "") .. "|r")
                        r.countBadge.text:SetText(ns:TF("%d号位", item.slot or 1))
                        r.countBadge:SetBackdropColor(0.16, 0.06, 0.07, 0.94)
                        r.countBadge:SetBackdropBorderColor(unpack(Theme.Colors.borderRed))
                        r.countBadge.text:SetTextColor(0.99, 0.65, 0.65, 1)
                    end
                else
                    r.rowData = nil
                    r.mockPetData = nil
                    r._isSelected = false
                    r:Hide()
                end
            end
        end

        function m:RefreshDetailTeams()
            local list = self.currentDetailTeams or {}
            local total = #list
            local maxOff = math.max(0, total - MAX_DETAIL_TEAMS)
            if self.detailTeamOffset > maxOff then self.detailTeamOffset = maxOff end

            self.detailTeamScroll:SyncThumb(maxOff > 0 and (self.detailTeamOffset / maxOff) or 0,
                total > 0 and (MAX_DETAIL_TEAMS / total) or 1, maxOff > 0)

            for i = 1, MAX_DETAIL_TEAMS do
                local tr = self.detailTeamRows[i]
                local td = list[self.detailTeamOffset + i]
                if td then
                    tr.teamData = td
                    local grpLabel = ns:T(td.group or "未分组队伍")
                    tr.label:SetText("|cff9ca3af" .. grpLabel .. " · |r|cffffffff" .. (td.teamName or "") .. "|r")
                    tr.slotBadge.text:SetText(ns:TF("%d号位", td.slot or 1))
                    tr:Show()
                else
                    tr.teamData = nil
                    tr:Hide()
                end
            end
        end

        function m:RefreshDetailVirtualStats()
            local sp = self.selectedSpeciesID and self.speciesByID and self.speciesByID[self.selectedSpeciesID]
            if not sp then return end
            local hp, power, speed, breedName, chosenID, breeds, hasExact = 1400, 280, 280, "B/B", 3, {}, false
            if ns.GetSpeciesVirtualStats and sp.speciesID and sp.speciesID > 0 then
                hp, power, speed, breedName, chosenID, breeds, hasExact = ns:GetSpeciesVirtualStats(sp.speciesID, self.selectedBreedID, 25, 4)
            end
            self.selectedBreedID = chosenID
            self.curVirtHP, self.curVirtPower, self.curVirtSpeed = hp, power, speed

            if hasExact then
                self.virtStatsTxt:SetText(ns:TF(
                    "生命：|cff38bdf8%d|r\n攻击：|cfff3f4f6%d|r\n速度：|cfff3f4f6%d|r",
                    hp, power, speed
                ))
            else
                self.virtStatsTxt:SetText(ns:T("暂无精确满级属性数据\n参考：1400 / 280 / 280"))
            end

            for idx = 1, MAX_BREED_BTNS do
                local btn = self.breedBtns[idx]
                local bInfo = breeds and breeds[idx]
                if bInfo then
                    btn.breedID = bInfo.id
                    btn.text:SetText(bInfo.name)
                    local active = (bInfo.id == chosenID)
                    btn._isActive = active
                    if active then
                        btn:SetBackdropColor(0.05, 0.22, 0.32, 0.98)
                        btn:SetBackdropBorderColor(unpack(Theme.Colors.borderBlue))
                        btn.text:SetTextColor(0.95, 0.99, 1.0, 1)
                    else
                        btn:SetBackdropColor(unpack(Theme.Colors.bgInput))
                        btn:SetBackdropBorderColor(unpack(Theme.Colors.border))
                        btn.text:SetTextColor(0.68, 0.72, 0.78, 1)
                    end
                    btn:Show()
                else
                    btn.breedID = nil
                    btn._isActive = false
                    btn:Hide()
                end
            end
        end

        function m:RefreshDetailPane()
            local sp = self.selectedSpeciesID and self.speciesByID and self.speciesByID[self.selectedSpeciesID]
            if not sp then
                self.detailBody:Hide()
                self.detailEmptyTxt:Show()
                return
            end
            self.detailEmptyTxt:Hide()
            self.detailBody:Show()

            self.detailIcon.icon:SetTexture(sp.icon)
            self.detailIcon.icon:SetDesaturated(true)
            self.detailIcon:SetBackdropBorderColor(unpack(Theme.Colors.borderRed))
            Theme:SetPetTypeDecalTexture(self.detailTypeWatermark, sp.petType or 1)
            Theme:SetPetTypeDecalTexture(self.modelBgWatermark, sp.petType or 1)

            self.detailName:SetText(sp.name or "")
            local typeName = GetMissingPetTypeLabel(sp.petType)
            local idLine = ns:T("物种编号：") .. tostring(sp.speciesID or 0)
            local count, limit
            if sp.speciesID and sp.speciesID > 0 and C_PetJournal and C_PetJournal.GetNumCollectedInfo then
                count, limit = C_PetJournal.GetNumCollectedInfo(sp.speciesID)
            end
            local colPart = (count and limit) and string.format("  ·  %d/%d", count, limit) or ""
            self.detailMeta:SetText((typeName ~= "" and (typeName .. "  ·  ") or "") .. idLine .. colPart)

            local stateTag
            if sp.isTradeable then
                stateTag = "|cff34d399[" .. ns:T("可交易") .. "]|r"
            elseif sp.isWild then
                stateTag = "|cff38bdf8[" .. ns:T("野外捕捉") .. "]|r"
            else
                stateTag = "|cff9ca3af[" .. ns:T("不可交易") .. "]|r"
            end
            self.detailStatus:SetText(stateTag)

            -- Built-in 3D model stage (async load to avoid CASC stall)
            local dispID = sp.displayID
            if (not dispID or dispID == 0) and sp.speciesID and sp.speciesID > 0 and C_PetJournal and C_PetJournal.GetPetInfoBySpeciesID then
                local ok, _, _, _, _, _, _, _, _, _, _, _, apiDisp = pcall(C_PetJournal.GetPetInfoBySpeciesID, sp.speciesID)
                if ok and apiDisp and apiDisp > 0 then
                    dispID = apiDisp
                    sp.displayID = apiDisp
                end
            end
            if dispID and dispID > 0 and self.detailModel and self.detailModel.SetDisplayInfo then
                self.modelFallbackIcon:Hide()
                self.detailModel:Show()
                self.modelDragHint:Show()
                self._pendingDetailDisplayID = dispID
                if self.detailModel._lastDisplayID ~= dispID then
                    self._detailModelToken = (self._detailModelToken or 0) + 1
                    local loadToken = self._detailModelToken
                    if C_Timer and C_Timer.After then
                        C_Timer.After(0.05, function()
                            if loadToken ~= self._detailModelToken then return end
                            local wantID = self._pendingDetailDisplayID
                            if self:IsShown() and wantID and self.detailModel:IsShown() and self.detailModel._lastDisplayID ~= wantID then
                                self.detailModel._lastDisplayID = wantID
                                self.detailModel:SetDisplayInfo(wantID)
                                if self.detailModel.SetFacing then self.detailModel:SetFacing(0.35) end
                            end
                        end)
                    else
                        self.detailModel._lastDisplayID = dispID
                        self.detailModel:SetDisplayInfo(dispID)
                    end
                end
            else
                self._pendingDetailDisplayID = nil
                if self.detailModel then
                    self.detailModel._lastDisplayID = nil
                    self.detailModel:Hide()
                end
                self.modelDragHint:Hide()
                self.modelFallbackIcon.icon:SetTexture(sp.icon or 134400)
                if self.modelFallbackIcon.icon.SetDesaturated then self.modelFallbackIcon.icon:SetDesaturated(true) end
                self.modelFallbackIcon:Show()
            end

            -- Refresh virtual Lv25 stats & selectable breed pills
            self:RefreshDetailVirtualStats()

            -- Full multi-line acquisition text
            local extraHint = ""
            if sp.isTradeable then
                extraHint = "\n|cff34d399" .. ns:T("提示：该宠物可装笼交易，也可直接在拍卖行购买。") .. "|r"
            elseif sp.isWild then
                extraHint = "\n|cff9ca3af" .. ns:T("提示：该宠物为野外对战捕捉获得，不可交易。") .. "|r"
            end
            self.detailSrcTxt:SetText((sp.richSrc or ns:T("未知来源")) .. extraHint)

            -- 6-ability preview grid
            local ids = nil
            if ns.GetSortedPetAbilities and sp.speciesID and sp.speciesID > 0 and C_PetJournal and C_PetJournal.GetPetAbilityList then
                local ok, idTbl = pcall(ns.GetSortedPetAbilities, ns, sp.speciesID)
                if ok and type(idTbl) == "table" and #idTbl > 0 then
                    ids = idTbl
                end
            end
            local shownAbilities = 0
            for idx = 1, 6 do
                local btn = self.abilityBtns[idx]
                local abID = ids and ids[idx]
                if abID and C_PetJournal and C_PetJournal.GetPetAbilityInfo then
                    local abName, abIcon = C_PetJournal.GetPetAbilityInfo(abID)
                    if abName then
                        btn.abID = abID
                        btn.icon.icon:SetTexture(abIcon or 134400)
                        btn.nameTxt:SetText(abName)
                        btn:Show()
                        shownAbilities = shownAbilities + 1
                    else
                        btn.abID = nil
                        btn:Hide()
                    end
                else
                    btn.abID = nil
                    btn:Hide()
                end
            end
            self.abEmptyTxt:SetShown(shownAbilities == 0)

            -- Affected teams list
            self.currentDetailTeams = sp.teams or {}
            self.detailTeamsLbl:SetText(ns:TF("需求此宠物的队伍 (%d) · 点击定位", #self.currentDetailTeams))
            self:RefreshDetailTeams()
        end

        function m:LocateTeam(td)
            if not td then return end
            if C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle() then
                if ns.PrintError then ns:PrintError(ns:T("战斗中无法切换队伍")) end
                return
            end
            local idx = FindSavedTeamIndex(td.teamRef, td.teamName, td.group)
            if not idx then
                if ns.PrintError then
                    ns:PrintError(ns:TF("未在当前队伍列表中找到该队伍：%s", td.teamName or ""))
                end
                return
            end
            ns:HidePetDetailTooltip(true)
            HideMissingAbilityTooltip()
            self:Hide()
            if ns.ShowMainFrame and (not ns.MainFrame or not ns.MainFrame:IsShown()) then
                ns:ShowMainFrame()
            end
            if ns.RequestCompactTeamSwitch then
                ns:RequestCompactTeamSwitch(idx, function()
                    if ns.RefreshAllUI then ns:RefreshAllUI() end
                end)
            else
                ns.db.selectedTeamIdx = idx
                local t = ns.db.teams[idx]
                if t and ns.AutoRouting and ns.AutoRouting.ApplyTeamData then
                    ns.AutoRouting:ApplyTeamData(t)
                end
                if ns.RefreshAllUI then ns:RefreshAllUI() end
                if ns.ShowUIFeedback then
                    ns:ShowUIFeedback(ns:TF("已定位到队伍：%s", td.teamName or ""))
                end
            end
        end

        function m:OpenSelectedInJournal()
            local sp = self.selectedSpeciesID and self.speciesByID and self.speciesByID[self.selectedSpeciesID]
            if not sp then
                if ns.ShowUIFeedback then ns:ShowUIFeedback(ns:T("请先选择一只缺失宠物")) end
                return
            end
            if (InCombatLockdown and InCombatLockdown()) or (C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle()) then
                if ns.PrintError then ns:PrintError(ns:T("战斗中无法查看宠物图鉴")) end
                return
            end

            local targetName = sp.name or ""
            ns:HidePetDetailTooltip(true)
            HideMissingAbilityTooltip()
            self:Hide()

            local main = ns.CreateMainFrame and ns:CreateMainFrame() or ns.MainFrame
            if ns.ShowMainFrame then ns:ShowMainFrame("HOME") end

            if ns.SearchFilter then
                if ns.SearchFilter.ResetPetFilters then
                    ns.SearchFilter:ResetPetFilters()
                end
                local st = ns.SearchFilter.GetPetState and ns.SearchFilter:GetPetState()
                if st then
                    st.showCollected = true
                    st.showUncollected = true
                    st.keyword = targetName
                end
            end

            if main and main.mainUIStyle == "MINIMAL" then
                if main.minimalPicker and main.minimalPicker:IsShown() and ns.CloseMinimalPicker then
                    ns:CloseMinimalPicker()
                end
                if ns.OpenMinimalPicker then
                    ns:OpenMinimalPicker("ALL_PETS")
                end
                local picker = main.minimalPicker
                if picker then
                    picker.page = 0
                    if picker.search then
                        picker.search:SetText(targetName)
                        picker.search:ClearFocus()
                    end
                    if ns.RefreshMinimalPicker then ns:RefreshMinimalPicker() end
                end
            elseif main and main.compactLeft and ns.SetCompactLeftMode then
                ns:SetCompactLeftMode("PETS")
                local left = main.compactLeft
                left.relatedSpecies = nil
                left.offset = 0
                if left.searchBox then
                    left.searchBox:SetText(targetName)
                    left.searchBox:ClearFocus()
                end
                if ns.RefreshCompactLeftPanel then ns:RefreshCompactLeftPanel() end
            elseif ns.TogglePetPickerModal then
                ns:TogglePetPickerModal(nil, "PETS")
            end

            if ns.ShowUIFeedback then
                ns:ShowUIFeedback(ns:TF("已在宠物列表中定位：%s", targetName))
            end

            -- Pin the 3D virtual pet card next to our addon UI so uncollected pets show full 3D model + virtual stats immediately.
            local cardAnchor = (main and main.mainUIStyle == "MINIMAL" and main.minimalPicker)
                or (main and main.compactLeft)
                or main
            if cardAnchor and sp.mockPetData and ns.RenderPetCard then
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.06, function()
                        if cardAnchor:IsShown() then
                            ns:RenderPetCard(cardAnchor, sp.mockPetData, true, true)
                        end
                    end)
                else
                    ns:RenderPetCard(cardAnchor, sp.mockPetData, true, true)
                end
            end
        end

        function m:Refresh()
            self:RefreshListRows()
            self:RefreshDetailPane()
        end

        -- Toolbar event bindings & hover polish
        viewSpeciesBtn:SetScript("OnEnter", function(selfBtn)
            if m.viewMode ~= "SPECIES" then
                selfBtn:SetBackdropColor(unpack(Theme.Colors.btnHover))
                selfBtn.text:SetTextColor(0.92, 0.96, 1.0, 1)
            end
        end)
        viewSpeciesBtn:SetScript("OnLeave", function()
            m:UpdateToolbarVisuals()
        end)
        viewTeamsBtn:SetScript("OnEnter", function(selfBtn)
            if m.viewMode ~= "TEAMS" then
                selfBtn:SetBackdropColor(unpack(Theme.Colors.btnHover))
                selfBtn.text:SetTextColor(0.92, 0.96, 1.0, 1)
            end
        end)
        viewTeamsBtn:SetScript("OnLeave", function()
            m:UpdateToolbarVisuals()
        end)
        tradableBtn:HookScript("OnEnter", function(selfBtn)
            if not m.onlyTradable then
                selfBtn:SetBackdropColor(unpack(Theme.Colors.btnHover))
                selfBtn:SetBackdropBorderColor(unpack(Theme.Colors.borderGreen))
            end
        end)
        tradableBtn:HookScript("OnLeave", function()
            m:UpdateToolbarVisuals()
        end)
        sortBtn:HookScript("OnEnter", function(selfBtn)
            selfBtn:SetBackdropColor(unpack(Theme.Colors.btnHover))
            selfBtn:SetBackdropBorderColor(unpack(Theme.Colors.borderBlue))
        end)
        sortBtn:HookScript("OnLeave", function(selfBtn)
            selfBtn:SetBackdropColor(unpack(Theme.Colors.btnNormal))
            selfBtn:SetBackdropBorderColor(unpack(Theme.Colors.border))
        end)

        viewSpeciesBtn:SetScript("OnClick", function()
            if m.viewMode ~= "SPECIES" then
                m.viewMode = "SPECIES"
                if m.sortMode == "TEAM" then m.sortMode = "IMPACT" end
                m:RebuildDisplayEntries()
            end
        end)
        viewTeamsBtn:SetScript("OnClick", function()
            if m.viewMode ~= "TEAMS" then
                m.viewMode = "TEAMS"
                if m.sortMode == "IMPACT" then m.sortMode = "TEAM" end
                m:RebuildDisplayEntries()
            end
        end)
        tradableBtn:SetScript("OnClick", function()
            m.onlyTradable = not m.onlyTradable
            m:RebuildDisplayEntries()
        end)
        sortBtn:SetScript("OnClick", function()
            if m.viewMode == "SPECIES" then
                if m.sortMode == "IMPACT" then
                    m.sortMode = "NAME"
                elseif m.sortMode == "NAME" then
                    m.sortMode = "TRADABLE"
                else
                    m.sortMode = "IMPACT"
                end
            else
                if m.sortMode == "TEAM" then
                    m.sortMode = "NAME"
                elseif m.sortMode == "NAME" then
                    m.sortMode = "TRADABLE"
                else
                    m.sortMode = "TEAM"
                end
            end
            m:RebuildDisplayEntries()
        end)
        searchBox:HookScript("OnTextChanged", function(selfBox)
            local txt = selfBox:GetText() or ""
            m.clearSearchBtn:SetShown(txt ~= "")
            if txt ~= m.searchText then
                m.searchText = txt
                m:RebuildDisplayEntries()
            end
        end)

        ns.MissingPetsModal = m
    end

    local m = ns.MissingPetsModal
    local activeParent = ns:GetRoutingDialogParent()
    if m:GetParent() ~= activeParent then
        m:SetParent(activeParent)
    end
    m:SetFrameStrata("FULLSCREEN_DIALOG")
    m:SetFrameLevel(140)
    if self.MatchMainUIScale then self:MatchMainUIScale(m) end

    local flat = {}
    local speciesByID = {}
    local speciesList = {}
    local uncollectedLabel = ns:T("未收集")
    local speciesIdPrefix = ns:T("物种编号：")
    local orderIdx = 0

    for _, tEntry in ipairs(missingReport) do
        local tName = tEntry.teamName or ns:T("未命名队伍")
        local tGroup = tEntry.group or "未分组队伍"
        local tRef = tEntry.teamRef
        for _, mPet in ipairs(tEntry.missing or {}) do
            orderIdx = orderIdx + 1
            local spID = mPet.speciesID or 0
            local rawSrc = mPet.sourceText
            local rawDesc = mPet.description
            local dispID = mPet.displayID or 0
            local isWild = mPet.isWild
            local isTradeable = mPet.isTradeable
            if (isTradeable == nil or isWild == nil or not rawSrc or rawSrc == "" or not rawDesc or rawDesc == "" or dispID == 0)
                and spID > 0 and C_PetJournal and C_PetJournal.GetPetInfoBySpeciesID then
                local ok, _, _, _, _, apiSrc, apiDesc, apiWild, _, apiTradeable, _, _, apiDisp = pcall(C_PetJournal.GetPetInfoBySpeciesID, spID)
                if ok then
                    if (not rawSrc or rawSrc == "") and apiSrc then rawSrc = apiSrc end
                    if (not rawDesc or rawDesc == "") and apiDesc then rawDesc = apiDesc end
                    if dispID == 0 and apiDisp then dispID = apiDisp end
                    if isWild == nil then isWild = apiWild and true or false end
                    if isTradeable == nil then isTradeable = apiTradeable and true or false end
                end
            end
            isWild = isWild and true or false
            isTradeable = isTradeable and true or false

            local fallbackSrc = speciesIdPrefix .. tostring(spID)
            local plainSrc = FormatSingleLineSource(rawSrc, fallbackSrc)
            local richSrc = FormatRichMultilineSource(rawSrc, fallbackSrc)
            local cleanDesc = StripBlizzardMarkup(rawDesc or "")
            local petName = mPet.name or (ns:T("未知宠物") .. " #" .. tostring(spID))
            local typeName = GetMissingPetTypeLabel(mPet.petType)
            local vHP, vPower, vSpeed, vBreed = 1400, 280, 280, uncollectedLabel
            if spID > 0 and ns.GetSpeciesVirtualStats then
                vHP, vPower, vSpeed, vBreed = ns:GetSpeciesVirtualStats(spID, nil, 25, 4)
            end

            local mockData = {
                speciesID   = spID,
                isCollected = false,
                name        = petName,
                level       = 25,
                rarity      = 4,
                petType     = mPet.petType or 1,
                icon        = mPet.icon,
                displayID   = dispID,
                breed       = vBreed,
                health      = vHP,
                maxHealth   = vHP,
                power       = vPower,
                speed       = vSpeed,
                sourceText  = richSrc,
                description = cleanDesc,
                note        = plainSrc,
            }

            local grpLocalized = ns:T(tGroup)
            flat[#flat + 1] = {
                rowKey      = "FLAT:" .. tostring(orderIdx),
                orderIdx    = orderIdx,
                teamName    = tName,
                group       = tGroup,
                teamRef     = tRef,
                slot        = mPet.slot or 1,
                speciesID   = spID,
                name        = petName,
                icon        = mPet.icon,
                displayID   = dispID,
                petType     = mPet.petType or 1,
                isWild      = isWild,
                isTradeable = isTradeable,
                plainSrc    = plainSrc,
                richSrc     = richSrc,
                description = cleanDesc,
                cleanSrc    = plainSrc,
                searchBlob  = string.lower(table.concat({ petName, tostring(spID), typeName, plainSrc, tName, tGroup, grpLocalized }, " ")),
                mockPetData = mockData,
            }

            local spEntry = speciesByID[spID]
            if not spEntry then
                spEntry = {
                    rowKey      = "SP:" .. tostring(spID),
                    speciesID   = spID,
                    name        = petName,
                    icon        = mPet.icon,
                    displayID   = dispID,
                    petType     = mPet.petType or 1,
                    isWild      = isWild,
                    isTradeable = isTradeable,
                    plainSrc    = plainSrc,
                    richSrc     = richSrc,
                    description = cleanDesc,
                    cleanSrc    = plainSrc,
                    teams       = {},
                    _teamSeen   = {},
                    teamCount   = 0,
                    _blobParts  = { petName, tostring(spID), typeName, plainSrc },
                    mockPetData = mockData,
                }
                speciesByID[spID] = spEntry
                speciesList[#speciesList + 1] = spEntry
            end

            local teamDedupKey = tostring(tRef or "") .. "|" .. tGroup .. "|" .. tName
            if not spEntry._teamSeen[teamDedupKey] then
                spEntry._teamSeen[teamDedupKey] = true
                spEntry.teamCount = spEntry.teamCount + 1
            end
            spEntry.teams[#spEntry.teams + 1] = {
                teamName = tName,
                group    = tGroup,
                teamRef  = tRef,
                slot     = mPet.slot or 1,
            }
            spEntry._blobParts[#spEntry._blobParts + 1] = tName
            spEntry._blobParts[#spEntry._blobParts + 1] = tGroup
            spEntry._blobParts[#spEntry._blobParts + 1] = grpLocalized
        end
    end

    local tradableSpeciesCount = 0
    for _, sp in ipairs(speciesList) do
        sp.searchBlob = string.lower(table.concat(sp._blobParts, " "))
        sp._blobParts = nil
        sp._teamSeen = nil
        if sp.isTradeable then
            tradableSpeciesCount = tradableSpeciesCount + 1
        end
    end

    m.flatEntries = flat
    m.speciesEntries = speciesList
    m.speciesByID = speciesByID
    m.viewMode = "SPECIES"
    m.onlyTradable = false
    m.sortMode = "IMPACT"
    m.searchText = ""
    if m.searchBox and m.searchBox.SetText then
        m.searchBox:SetText("")
    end
    if m.clearSearchBtn then
        m.clearSearchBtn:Hide()
    end
    m.selectedSpeciesID = nil
    m.selectedRowKey = nil
    m.selectedBreedID = nil
    m.offset = 0
    m.detailTeamOffset = 0

    local totalUnique = uniqueMissingCount or #speciesList
    if #flat > 0 then
        m.title:SetText(ns:T("缺失宠物清单"))
        m.statSpecies:SetBadgeText(ns:TF("缺失 %d 种", totalUnique))
        m.statTeams:SetBadgeText(ns:TF("影响 %d 队", #missingReport))
        m.statTradable:SetBadgeText(ns:TF("%d 可交易", tradableSpeciesCount))
        m.statSpecies:Show()
        m.statTeams:Show()
        m.statTradable:SetShown(tradableSpeciesCount > 0)
    else
        m.title:SetText(MODAL_LOCALE_TEXT.missingClean)
        m.statSpecies:Hide()
        m.statTeams:Hide()
        m.statTradable:Hide()
    end

    m:Show()
    ns:BringModalToFront(m)
    m:RebuildDisplayEntries()
end

-- ==================== 1. 导入/导出中心弹窗（支持目标上下文导入 + 分组/目标/单队/纯脚本一键导出） ====================
-- Only teams committed by this import are eligible; later selection changes are irrelevant.
function ns:ShowImportedTargetConfirmation(teams, npcID, npcName)
    if not teams or #teams == 0 or (not npcID and not npcName) then return end
    if not ns.ImportTargetConfirmModal then
        local m = Theme:CreateModalFrame("WishPetTacticsImportTargetConfirmModal", UIParent, 440, 184, {
            hidden = true, followAlpha = true, useDialogDrag = true, addToSpecialFrames = true, closeBtn = false,
            titleText = ns.locale == "zhTW" and "匯入完成：關聯目前目標" or ns.locale == "zhCN" and "导入完成：关联当前目标" or "Import complete: assign target",
        })
        m.message = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        m.message:SetPoint("TOPLEFT", 16, -44)
        m.message:SetWidth(408)
        m.message:SetJustifyH("LEFT")
        m.message:SetWordWrap(true)
        local no = Theme:CreateFlatButton(m, 128, 28, ns.locale == "zhTW" and "否，保留匯入結果" or ns.locale == "zhCN" and "否，保留导入结果" or "No, keep imported")
        no:SetPoint("BOTTOMRIGHT", -16, 16)
        no:SetScript("OnClick", function() m:Hide() end)
        local yes = Theme:CreateFlatButton(m, 128, 28, ns.locale == "zhTW" and "是，關聯此目標" or ns.locale == "zhCN" and "是，关联此目标" or "Yes, assign target", "PRIMARY")
        yes:SetPoint("RIGHT", no, "LEFT", -8, 0)
        yes:SetScript("OnClick", function()
            local ok, routeKey = ns:AssignImportedTeamsToTarget(m.importedTeams or {}, m.targetInput)
            if not ok then routeKey = nil end
            if routeKey and ns.RoutingModal then
                ns.RoutingModal.pendingTargetID = nil
                ns.RoutingModal.pendingTargetName = nil
                ns.RoutingModal.selectedKey = routeKey
                ns.RoutingModal.teamOffset = 0
            end
            m:Hide()
            if ns.RefreshAllUI then ns:RefreshAllUI() end
        end)
        m.yesButton = yes
        m.noButton = no
        m:HookScript("OnHide", function(self) self.importedTeams = nil; self.targetInput = nil end)
        ns.ImportTargetConfirmModal = m
    end
    local m = ns.ImportTargetConfirmModal
    m:SetParent(ns:GetRoutingDialogParent())
    m.importedTeams = teams
    m.targetInput = ns:FormatTargetInput(npcID, npcName)
    local fmt = ns.locale == "zhTW" and "是否將本次匯入的 %d 支隊伍目標設為：\n|cff38bdf8%s|r？\n\n選擇「是」會取代這些隊伍原有的目標關聯。"
        or ns.locale == "zhCN" and "是否将本次导入的 %d 支队伍目标设为：\n|cff38bdf8%s|r？\n\n选择「是」会替换这些队伍原有的目标关联。"
        or "Assign the selected target to all %d imported team(s)?\n|cff38bdf8%s|r\n\nYes replaces their existing target associations."
    m.message:SetText(string.format(fmt, #teams, m.targetInput))
    m:Show()
    ns:BringModalToFront(m)
end

BuildScrollableTextEditor = function(parentFrame, scrollFrameName, topOffset, bottomOffset)
    local editHolder = CreateFrame("Frame", nil, parentFrame, "BackdropTemplate")
    editHolder:SetPoint("TOPLEFT", 16, topOffset)
    editHolder:SetPoint("BOTTOMRIGHT", -16, bottomOffset)
    editHolder:SetClipsChildren(true)
    Theme:ApplyBackdrop(editHolder, Theme.Colors.bgInput, Theme.Colors.border)

    local scrollFrame = CreateFrame("ScrollFrame", scrollFrameName, editHolder)
    scrollFrame:SetPoint("TOPLEFT", 10, -10)
    scrollFrame:SetPoint("BOTTOMRIGHT", -20, 10)
    scrollFrame:EnableMouseWheel(true)
    parentFrame.scrollFrame = scrollFrame

    local SyncScrollThumb
    local scrollTrack = Theme:CreateCustomScrollBar(editHolder, {
        trackType = "Frame", fallbackTrackH = 260,
        onRatioChange = function(ratio)
            scrollFrame:UpdateScrollChildRect()
            local maxScroll = math.max(0, scrollFrame:GetVerticalScrollRange())
            if maxScroll <= 0 then return end
            scrollFrame:SetVerticalScroll(ratio * maxScroll)
            SyncScrollThumb()
        end,
    })

    local editBox = CreateFrame("EditBox", nil, scrollFrame)
    editBox:SetMultiLine(true)
    editBox:SetFontObject("ChatFontNormal")
    editBox:SetWidth(514)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scrollFrame:SetScrollChild(editBox)
    parentFrame.editBox = editBox

    local syncingThumb = false
    SyncScrollThumb = function()
        syncingThumb = true
        scrollFrame:UpdateScrollChildRect()
        local maxScroll = math.max(0, scrollFrame:GetVerticalScrollRange())
        local curScroll = math.max(0, math.min(maxScroll, scrollFrame:GetVerticalScroll()))
        local viewH = scrollFrame:GetHeight() or 260
        local active = maxScroll > 2
        scrollTrack:SyncThumb(active and (curScroll / maxScroll) or 0, viewH / (viewH + maxScroll), active)
        syncingThumb = false
    end
    parentFrame.SyncImportScrollThumb = SyncScrollThumb
    parentFrame.SyncScrollThumb = SyncScrollThumb

    local function ResetScrollTopDeferred()
        scrollFrame:SetVerticalScroll(0)
        SyncScrollThumb()
    end
    parentFrame.ResetScrollTopDeferred = ResetScrollTopDeferred

    local thumbSyncPending = false
    local function RunQueuedThumbSync()
        thumbSyncPending = false
        if parentFrame:IsShown() then
            SyncScrollThumb()
        end
    end

    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        self:UpdateScrollChildRect()
        local maxScroll = math.max(0, self:GetVerticalScrollRange())
        local nextScroll = math.max(0, math.min(maxScroll, self:GetVerticalScroll() - delta * 36))
        self:SetVerticalScroll(nextScroll)
        SyncScrollThumb()
    end)

    local function QueueThumbSync()
        if not syncingThumb and not thumbSyncPending then
            thumbSyncPending = true
            C_Timer.After(0, RunQueuedThumbSync)
        end
    end

    scrollFrame:SetScript("OnScrollRangeChanged", QueueThumbSync)

    editBox:SetScript("OnTextChanged", QueueThumbSync)
    editBox:SetScript("OnCursorChanged", function(_, _, y, _, h)
        if parentFrame._suppressCursorJump then return end
        scrollFrame:UpdateScrollChildRect()
        local viewH = scrollFrame:GetHeight() or 260
        local curScroll = scrollFrame:GetVerticalScroll()
        local cursorTop = -(y or 0)
        local cursorBottom = cursorTop + (h or 14)
        if cursorTop < curScroll then
            scrollFrame:SetVerticalScroll(math.max(0, cursorTop - 8))
        elseif cursorBottom > (curScroll + viewH) then
            local maxScroll = math.max(0, scrollFrame:GetVerticalScrollRange())
            scrollFrame:SetVerticalScroll(math.min(maxScroll, cursorBottom - viewH + 8))
        end
        SyncScrollThumb()
    end)

    editHolder:EnableMouse(true)
    editHolder:SetScript("OnMouseDown", function() editBox:SetFocus() end)
    scrollFrame:EnableMouse(true)
    scrollFrame:SetScript("OnMouseDown", function() editBox:SetFocus() end)

    return editHolder, scrollFrame, editBox
end

-- ==================== 1A. 独立「导入」窗口（仅负责导入队伍字符串或对战脚本） ====================
function ns:ShowImportModal(defaultMode, targetContext, isExport)
    if isExport then
        return self:ShowExportModal(defaultMode or "TEAM", { targetContext = targetContext })
    end
    local f = self.MainFrame
    if f and f:IsShown() and (f.compactDraft or self.staging.isDirty) then
        self:RequestHomeAction(function() self:ShowImportModal(defaultMode, targetContext) end)
        return
    end
    local routing = ns.RoutingModal
    if not targetContext and (defaultMode or "TEAM") == "TEAM" and routing and routing:IsVisible() then
        local routeKey = routing.selectedKey
        local route = routeKey and ns.db and ns.db.routeMappings and ns.db.routeMappings[routeKey]
        if route then
            targetContext = { routeKey = routeKey, npcID = route.npcID, npcName = route.npcName }
        end
    end
    if self.HideTransientMenus then self:HideTransientMenus() else self:HideAllPopups() end
    if ns.ExportChoiceModal then ns.ExportChoiceModal:Hide() end
    if ns.ExportModal then ns.ExportModal:Hide() end

    if not ns.ImportModal then
        local m = Theme:CreateModalFrame("WishPetTacticsImportModal", UIParent, 580, 440, {
            frameLevel = 130, addToSpecialFrames = true, titleText = MODAL_LOCALE_TEXT.importTitle,
        })
        m:HookScript("OnHide", function(self)
            self.targetContext = nil
            self.importCompletionToken = nil
            if self.ResetPreview then self:ResetPreview() end
        end)

        local tabTeam = Theme:CreateActionButton(m, 195, 26, MODAL_LOCALE_TEXT.tabTeam, "new-team")
        tabTeam:SetPoint("TOPLEFT", 16, -42)
        local tabScript = Theme:CreateActionButton(m, 185, 26, MODAL_LOCALE_TEXT.tabScript, "script")
        tabScript:SetPoint("LEFT", tabTeam, "RIGHT", 8, 0)
        m.tabTeam = tabTeam
        m.tabScript = tabScript

        local editHolder, scrollFrame, editBox = BuildScrollableTextEditor(
            m, "WishPetTacticsImportScrollFrame", -76, 72
        )

        local conflictBox = CreateFrame("Frame", nil, editHolder, "BackdropTemplate")
        conflictBox:SetPoint("BOTTOMLEFT", 4, 4)
        conflictBox:SetPoint("BOTTOMRIGHT", -14, 4)
        conflictBox:SetHeight(64)
        conflictBox:SetFrameLevel(editBox:GetFrameLevel() + 10)
        conflictBox:EnableMouse(true)
        Theme:ApplyBackdrop(conflictBox, { 0.133, 0.133, 0.133, 0.96 }, Theme.Colors.borderBlue)
        conflictBox:Hide()
        m.conflictBox = conflictBox

        local confTxt = conflictBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        confTxt:SetPoint("TOPLEFT", 10, -8)
        confTxt:SetPoint("TOPRIGHT", -10, -8)
        confTxt:SetJustifyH("LEFT")
        Theme:HookLocalizedFontString(confTxt)
        conflictBox.txt = confTxt

        local overwriteBtn = Theme:CreateActionButton(conflictBox, 130, 24, "精准覆盖已有队伍", "overwrite", nil, "WARNING")
        overwriteBtn:SetPoint("BOTTOMRIGHT", -148, 6)

        local skipDupBtn = Theme:CreateActionButton(conflictBox, 130, 24, "跳过重复(仅导新队)", "validate", nil, "PRIMARY")
        skipDupBtn:SetPoint("BOTTOMRIGHT", -10, 6)

        local statusTxt = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        statusTxt:SetPoint("TOPLEFT", editHolder, "BOTTOMLEFT", 2, -8)
        statusTxt:SetPoint("TOPRIGHT", editHolder, "BOTTOMRIGHT", -2, -8)
        statusTxt:SetJustifyH("LEFT")
        statusTxt:SetWordWrap(false)
        statusTxt:SetTextColor(0.6, 0.7, 0.9, 1)
        Theme:HookLocalizedFontString(statusTxt)
        m.statusTxt = statusTxt

        local previewPanel = CreateFrame("Frame", nil, m, "BackdropTemplate")
        previewPanel:SetPoint("TOPLEFT", editHolder, "TOPLEFT", 0, 0)
        previewPanel:SetPoint("BOTTOMRIGHT", editHolder, "BOTTOMRIGHT", 0, 0)
        previewPanel:SetFrameLevel(editHolder:GetFrameLevel() + 20)
        previewPanel:EnableMouse(true)
        Theme:ApplyBackdrop(previewPanel, Theme.Colors.bgInput, Theme.Colors.borderBlue)
        previewPanel:Hide()
        local previewScroll = CreateFrame("ScrollFrame", nil, previewPanel, "UIPanelScrollFrameTemplate")
        previewScroll:SetPoint("TOPLEFT", 16, -16)
        previewScroll:SetPoint("BOTTOMRIGHT", -35, 46)
        local previewContent = CreateFrame("Frame", nil, previewScroll)
        previewContent:SetWidth(470)
        previewContent:SetHeight(1)
        previewScroll:SetScrollChild(previewContent)
        local previewText = previewContent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        previewText:SetPoint("TOPLEFT", 0, 0)
        previewText:SetWidth(470)
        previewText:SetJustifyH("LEFT")
        previewText:SetJustifyV("TOP")
        previewText:SetWordWrap(true)
        local backBtn = Theme:CreateActionButton(previewPanel, 115, 25, ns:UXText("back"), "restore")
        backBtn:SetPoint("BOTTOMLEFT", 12, 10)
        backBtn:SetScript("OnClick", function()
            previewPanel:Hide()
            m.previewData = nil
            if m.confirmBtn then m.confirmBtn.text:SetText(ns:UXText("preview")) end
            editBox:SetFocus()
        end)
        m.previewPanel = previewPanel
        m.previewText = previewText

        local function CompleteImport(committedTeams, npcID, npcName)
            if ns.ShowUIFeedback then ns:ShowUIFeedback(ns:UXText("imported")) end
            local mode = m.mode
            local token = {}
            m.importCompletionToken = token
            C_Timer.After(0.6, function()
                if m.importCompletionToken ~= token then return end
                m:Hide()
                if mode == "TEAM" and committedTeams and #committedTeams > 0 and (npcID or npcName) then
                    ns:ShowImportedTargetConfirmation(committedTeams, npcID, npcName)
                end
            end)
        end

        local function FinishImportWithResolution(resMode)
            local preview = m.previewData
            if not preview or not preview.valid or preview.raw ~= (editBox:GetText() or "") or preview.mode ~= m.mode then
                m:ResetPreview()
                statusTxt:SetText(ns:UXText("previewChanged"))
                return
            end
            conflictBox:Hide()
            previewPanel:Hide()
            local npcID, npcName = ns.AutoRouting:GetUnitNPCID("target")
            local ok, msg, committedTeams = ns:ImportTeamOrScript(preview.raw, preview.mode, resMode, preview.targetContext, preview)
            statusTxt:SetText(ok and ("|cff10b981" .. tostring(msg) .. "|r") or ("|cffef4444" .. tostring(msg) .. "|r"))
            if ok then
                CompleteImport(committedTeams, npcID, npcName)
            else
                ns:PrintError(msg)
            end
        end

        overwriteBtn:SetScript("OnClick", function() FinishImportWithResolution("OVERWRITE") end)
        skipDupBtn:SetScript("OnClick", function() FinishImportWithResolution("SKIP") end)

        local confirmBtn = Theme:CreateActionButton(m, 96, 28, ns:UXText("preview"), "import", ns:UXText("preview"), "PRIMARY")
        confirmBtn:SetPoint("BOTTOMRIGHT", -16, 12)
        m.confirmBtn = confirmBtn

        local function ResetPreview()
            m.previewData = nil
            conflictBox:Hide()
            previewPanel:Hide()
            confirmBtn.text:SetText(ns:UXText("preview"))
        end
        m.ResetPreview = ResetPreview
        editBox:HookScript("OnTextChanged", function()
            if m.previewData or conflictBox:IsShown() then ResetPreview() end
        end)

        confirmBtn:SetScript("OnClick", function()
            local currentText = editBox:GetText() or ""
            if not m.previewData or m.previewData.raw ~= currentText or m.previewData.mode ~= m.mode then
                conflictBox:Hide()
                local result = ns:BuildImportPreview(currentText, m.mode)
                result.raw, result.mode = currentText, m.mode
                if m.targetContext then
                    result.targetContext = {npcID=m.targetContext.npcID, npcName=m.targetContext.npcName, routeKey=m.targetContext.routeKey}
                end
                m.previewData = result
                previewText:SetText(ns:FormatImportPreview(result))
                previewContent:SetHeight(math.max(1, previewText:GetStringHeight() + 12))
                previewScroll:SetVerticalScroll(0)
                previewPanel:Show()
                confirmBtn.text:SetText(ns:UXText("confirm"))
                statusTxt:SetText(result.valid and ns:UXText("previewHint") or (result.error or ns:UXText("invalid")))
                return
            end
            if not m.previewData.valid then
                statusTxt:SetText(m.previewData.error or ns:UXText("invalid"))
                return
            end
            local npcID, npcName = ns.AutoRouting:GetUnitNPCID("target")
            local ok, msgOrConflicts, committedTeams = ns:ImportTeamOrScript(currentText, m.mode, nil, m.previewData.targetContext, m.previewData)
            if ok == "CONFLICT" then
                previewPanel:Hide()
                local cList = msgOrConflicts
                local sep = (ns.locale == "zhCN" or ns.locale == "zhTW") and "、" or ", "
                local preview = table.concat(cList, sep, 1, math.min(3, #cList))
                if #cList > 3 then preview = preview .. MODAL_LOCALE_TEXT.etcSuffix end
                conflictBox.txt:SetText(string.format(MODAL_LOCALE_TEXT.conflictFmt, #cList, preview))
                conflictBox:Show()
                statusTxt:SetText(MODAL_LOCALE_TEXT.conflictHint)
                return
            end
            statusTxt:SetText(ok and ("|cff10b981" .. tostring(msgOrConflicts) .. "|r") or ("|cffef4444" .. tostring(msgOrConflicts) .. "|r"))
            if ok then
                CompleteImport(committedTeams, npcID, npcName)
            else
                ResetPreview()
                ns:PrintError(msgOrConflicts)
            end
        end)

        function m:SetMode(mode)
            self:ResetPreview()
            self.importCompletionToken = nil
            self.mode = mode
            conflictBox:Hide()
            tabTeam:SetSelected(mode == "TEAM")
            tabScript:SetSelected(mode == "SCRIPT")
            self.editBox:SetText("")
            self.scrollFrame:SetVerticalScroll(0)
            self.SyncImportScrollThumb()

            if mode == "TEAM" then
                local ctx = self.targetContext
                local hasCtx = ctx and ((tonumber(ctx.npcID) or 0) > 0 or (ctx.npcName and ctx.npcName ~= ""))
                if hasCtx then
                    local tLbl = (ctx.npcName and ctx.npcName ~= "") and ctx.npcName or ("#" .. tostring(ctx.npcID))
                    self.statusTxt:SetText(string.format(MODAL_LOCALE_TEXT.modeTeamCtxFmt, tLbl))
                else
                    self.statusTxt:SetText(MODAL_LOCALE_TEXT.modeTeamHint)
                end
            else
                self.statusTxt:SetText(MODAL_LOCALE_TEXT.modeScriptHint)
            end
        end

        tabTeam:SetScript("OnClick", function() m:SetMode("TEAM") end)
        tabScript:SetScript("OnClick", function() m:SetMode("SCRIPT") end)
        ns.ImportModal = m
    end

    ns.ImportModal:SetParent((self.GetActiveUIParent and self:GetActiveUIParent()) or UIParent)
    if self.MatchMainUIScale then self:MatchMainUIScale(ns.ImportModal) end
    ns.ImportModal.targetContext = targetContext
    ns.ImportModal:SetMode(defaultMode or "TEAM")
    ns.ImportModal:Show()
    ns:BringModalToFront(ns.ImportModal)
end

-- ==================== 1B. 点击「导出」弹出的类型选择弹窗（选队伍还是脚本，选择其一只启用一个窗口） ====================
function ns:ShowExportChoiceModal(context)
    if self.HideTransientMenus then self:HideTransientMenus() else self:HideAllPopups() end
    if ns.ImportModal then ns.ImportModal:Hide() end
    if ns.ExportModal then ns.ExportModal:Hide() end

    if not ns.ExportChoiceModal then
        local m = Theme:CreateModalFrame("WishPetTacticsExportChoiceModal", UIParent, 368, 152, {
            frameLevel = 160, borderColor = Theme.Colors.borderBlue, followAlpha = true,
            addToSpecialFrames = true, titleOffset = { 18, -14 }, titleText = MODAL_LOCALE_TEXT.exportChoiceTitle,
        })

        local subTxt = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subTxt:SetPoint("TOPLEFT", 18, -42)
        subTxt:SetPoint("TOPRIGHT", -18, -42)
        subTxt:SetJustifyH("LEFT")
        subTxt:SetWordWrap(true)
        Theme:HookLocalizedFontString(subTxt)
        subTxt:SetText(MODAL_LOCALE_TEXT.exportChoiceSub)
        m.subTxt = subTxt

        local teamBtn = Theme:CreateActionButton(m, 154, 34, "导出队伍", "export", "导出队伍配置字符串（含目标与脚本）", "PRIMARY")
        teamBtn:SetPoint("BOTTOMLEFT", 20, 20)
        teamBtn:SetScript("OnClick", function()
            local ctx = m.exportContext
            m:Hide()
            ns:ShowExportModal("TEAM", ctx)
        end)
        m.teamBtn = teamBtn

        local scriptBtn = Theme:CreateActionButton(m, 154, 34, "导出脚本", "script", "仅导出纯对战脚本", "PRIMARY")
        scriptBtn:SetPoint("BOTTOMRIGHT", -20, 20)
        scriptBtn:SetScript("OnClick", function()
            local ctx = m.exportContext
            m:Hide()
            ns:ShowExportModal("SCRIPT", ctx)
        end)
        m.scriptBtn = scriptBtn

        m:HookScript("OnHide", function(self)
            self.exportContext = nil
        end)

        ns.ExportChoiceModal = m
    end

    local m = ns.ExportChoiceModal
    m:SetParent((self.GetActiveUIParent and self:GetActiveUIParent()) or UIParent)
    if self.MatchMainUIScale then self:MatchMainUIScale(m) end
    m.exportContext = context
    m:Show()
    ns:BringModalToFront(m)
end

-- ==================== 1C. 独立单模式「导出」窗口（队伍导出窗口 / 脚本导出窗口，带明确导出按钮） ====================
function ns:ShowExportModal(mode, context, initialText, initialStatus)
    if not mode then
        return self:ShowExportChoiceModal(context)
    end
    if self.HideTransientMenus then self:HideTransientMenus() else self:HideAllPopups() end
    if ns.ImportModal then ns.ImportModal:Hide() end
    if ns.ExportChoiceModal then ns.ExportChoiceModal:Hide() end

    if not ns.ExportModal then
        local m = Theme:CreateModalFrame("WishPetTacticsExportModal", UIParent, 580, 440, {
            frameLevel = 145, addToSpecialFrames = true, titleFont = "GameFontNormal",
        })

        local subTitle = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subTitle:SetPoint("TOPLEFT", 16, -44)
        subTitle:SetPoint("TOPRIGHT", -16, -44)
        subTitle:SetJustifyH("LEFT")
        subTitle:SetWordWrap(false)
        Theme:HookLocalizedFontString(subTitle)
        m.subTitle = subTitle

        local editHolder, scrollFrame, editBox = BuildScrollableTextEditor(
            m, "WishPetTacticsExportScrollFrame", -68, 72
        )

        local statusTxt = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        statusTxt:SetPoint("TOPLEFT", editHolder, "BOTTOMLEFT", 2, -8)
        statusTxt:SetPoint("TOPRIGHT", editHolder, "BOTTOMRIGHT", -2, -8)
        statusTxt:SetJustifyH("LEFT")
        statusTxt:SetWordWrap(false)
        statusTxt:SetTextColor(0.6, 0.7, 0.9, 1)
        Theme:HookLocalizedFontString(statusTxt)
        m.statusTxt = statusTxt

        local exportBtn = Theme:CreateActionButton(m, 136, 28, "导出当前队伍", "export", "导出当前队伍或对战脚本", "PRIMARY")
        exportBtn:SetPoint("BOTTOMRIGHT", -16, 12)
        m.exportBtn = exportBtn

        local exportAllBtn = Theme:CreateActionButton(m, 136, 28, "导出全部队伍", "export", "导出全部队伍（含脚本）")
        exportAllBtn:SetPoint("RIGHT", exportBtn, "LEFT", -10, 0)
        m.exportAllBtn = exportAllBtn

        function m:FillExportText(textStr, msgStr)
            self._suppressCursorJump = true
            self.editBox:SetText(textStr or "")
            self.scrollFrame:SetVerticalScroll(0)
            self.SyncScrollThumb()
            self.editBox:HighlightText()
            self.editBox:SetFocus()
            if msgStr and msgStr ~= "" then
                self.statusTxt:SetText(msgStr)
            end
            C_Timer.After(0.03, function()
                self._suppressCursorJump = false
                if self:IsShown() then
                    self.ResetScrollTopDeferred()
                end
            end)
        end

        function m:DoExportCurrent(silentIfEmpty)
            local ctx = self.exportContext or {}
            if self.mode == "SCRIPT" then
                if ctx.routeKey then
                    local scriptStr, cnt = ns:ExportTargetRouteScripts(ctx.routeKey)
                    if not scriptStr or scriptStr == "" or (cnt or 0) <= 0 then
                        local err = ns:T("该目标下暂无对战脚本可导出！")
                        self.statusTxt:SetText("|cffff6565" .. err .. "|r")
                        if not silentIfEmpty then ns:PrintError(err) end
                        return false
                    end
                    local rLbl = ctx.routeLabel or tostring(ctx.routeKey)
                    local msg = ns:TF("|cff10b981已单独导出目标 [%s] 的对战脚本(%d队)，按 Ctrl+C 复制|r", rLbl, cnt)
                    self:FillExportText(scriptStr, msg)
                    return true
                end
                local team = ctx.team or (ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx])
                if not team and ns.db and ns.db.teams and #ns.db.teams > 0 then
                    team = ns.db.teams[1]
                end
                local scriptStr = ""
                if ctx.fromScriptEditor and ctx.liveScript and ctx.liveScript ~= "" then
                    scriptStr = ctx.liveScript
                elseif ns.ScriptWorkspaceModal and ns.ScriptWorkspaceModal:IsShown() and ns.ScriptEditBox then
                    local raw = ns.ScriptEditBox:GetText() or ""
                    scriptStr = ns.Syntax and strtrim(ns.Syntax:StripColors(raw)) or strtrim(raw)
                elseif team then
                    scriptStr = ns:ExportSingleTeamScript(team) or ""
                end
                if not scriptStr or strtrim(scriptStr) == "" then
                    local err = ns:T("该队伍暂无对战脚本可导出！")
                    self.statusTxt:SetText("|cffff6565" .. err .. "|r")
                    if not silentIfEmpty then ns:PrintError(err) end
                    return false
                end
                local tName = team and team.name or ns:T("当前队伍")
                local msg = ns:TF("|cff10b981已单独导出队伍 [%s] 的纯对战脚本，按 Ctrl+C 复制|r", tName)
                self:FillExportText(scriptStr, msg)
                return true
            else
                if ctx.routeKey then
                    local exportStr, cnt = ns:ExportTargetRouteTeamsString(ctx.routeKey)
                    if not exportStr or exportStr == "" or (cnt or 0) <= 0 then
                        local err = ns:T("该目标下暂无可导出的队伍！")
                        self.statusTxt:SetText("|cffff6565" .. err .. "|r")
                        if not silentIfEmpty then ns:PrintError(err) end
                        return false
                    end
                    local rLbl = ctx.routeLabel or tostring(ctx.routeKey)
                    local msg = "|cff10b981" .. ns:TF("已导出 %d 支队伍（含目标与脚本），目标：%s。按 Ctrl+C 复制。", cnt, rLbl) .. "|r"
                    self:FillExportText(exportStr, msg)
                    return true
                end
                local team = ctx.team or (ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx])
                if not team and ns.db and ns.db.teams and #ns.db.teams > 0 then
                    team = ns.db.teams[1]
                end
                if not team then
                    local allStr, allCnt = ns:ExportAllTeamsString()
                    if allStr and allStr ~= "" and (allCnt or 0) > 0 then
                        self:FillExportText(allStr, string.format(MODAL_LOCALE_TEXT.exportAllDoneFmt, allCnt))
                        return true
                    end
                    self.statusTxt:SetText(ns:T("暂无可导出的队伍！"))
                    return false
                end
                local isCur = (team == (ns.db and ns.db.teams and ns.db.teams[ns.db.selectedTeamIdx]))
                local exportStr = ns:ExportSingleTeamString(team, isCur)
                local msg = ns:TF("|cff10b981已导出队伍 [%s] 字符串(含目标与脚本)，按 Ctrl+C 复制|r", team.name or ns:T("未命名队伍"))
                self:FillExportText(exportStr, msg)
                return true
            end
        end

        function m:DoExportAll()
            local exportStr, cnt = ns:ExportAllTeamsString()
            if not exportStr or exportStr == "" or (cnt or 0) <= 0 then
                local err = ns:T("暂无可导出的队伍！")
                self.statusTxt:SetText("|cffff6565" .. err .. "|r")
                ns:PrintError(err)
                return false
            end
            self:FillExportText(exportStr, string.format(MODAL_LOCALE_TEXT.exportAllDoneFmt, cnt))
            return true
        end

        exportBtn:SetScript("OnClick", function()
            m:DoExportCurrent(false)
        end)
        exportAllBtn:SetScript("OnClick", function()
            m:DoExportAll()
        end)

        function m:SetMode(targetMode, ctx)
            self.mode = (targetMode == "SCRIPT") and "SCRIPT" or "TEAM"
            self.exportContext = ctx
            self.editBox:SetText("")
            self.scrollFrame:SetVerticalScroll(0)
            self.SyncScrollThumb()
            if self.mode == "SCRIPT" then
                self.title:SetText(MODAL_LOCALE_TEXT.exportScriptTitle)
                self.subTitle:SetText(ns:T("|cff9ca3af单模式窗口：仅导出纯对战脚本（点击下方按钮生成并按 Ctrl+C 复制）|r"))
                self.exportBtn.text:SetText(ns:T("导出脚本"))
                self.exportAllBtn:Hide()
                self.statusTxt:SetText(MODAL_LOCALE_TEXT.exportScriptDone)
            else
                self.title:SetText(MODAL_LOCALE_TEXT.exportTeamTitle)
                self.subTitle:SetText(ns:T("|cff9ca3af单模式窗口：导出队伍配置字符串（含目标与脚本，点击下方按钮生成并按 Ctrl+C 复制）|r"))
                self.exportBtn.text:SetText(ns:T("导出队伍"))
                self.exportAllBtn.text:SetText(ns:T("导出全部队伍"))
                self.exportAllBtn:Show()
                self.statusTxt:SetText(MODAL_LOCALE_TEXT.exportOneDone)
            end
        end

        m:HookScript("OnHide", function(self)
            self.exportContext = nil
        end)

        ns.ExportModal = m
    end

    local m = ns.ExportModal
    m:SetParent((self.GetActiveUIParent and self:GetActiveUIParent()) or UIParent)
    if self.MatchMainUIScale then self:MatchMainUIScale(m) end
    m:SetMode(mode, context)
    m:Show()
    ns:BringModalToFront(m)
    if initialText ~= nil then
        m:FillExportText(initialText, initialStatus)
    else
        m:DoExportCurrent(true)
    end
end

-- 通用导出展示入口：使用独立单模式导出窗口自动填入内容、置顶滚动条并全选高亮以便 Ctrl+C
function ns:ShowExportModalWithText(exportText, statusMessage, tabMode)
    self:ShowExportModal(tabMode or "TEAM", nil, exportText or "", statusMessage)
end

-- ==================== 2. 纯净「队伍重命名 & 所属分类」弹窗（静态事件绑定） ====================
function ns:ShowTeamEditModal(teamIndex)
    self:HideAllPopups()
    local team = ns.db.teams[teamIndex]
    if not team then return end

    if not ns.TeamEditModal then
        local m = Theme:CreateModalFrame("WishPetTacticsTeamEditModal", ns.MainFrame or UIParent, 440, 146, {
            frameLevel = 150, closeBtn = false, titleText = MODAL_LOCALE_TEXT.editTeamTitle,
        })

        local nameLbl = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        nameLbl:SetPoint("TOPLEFT", 16, -42)
        Theme:HookLocalizedFontString(nameLbl)
        nameLbl:SetText(ns:T("队伍名称："))

        local nameBox = Theme:CreateFlatEditBox(m, 240, 26, MODAL_LOCALE_TEXT.editTeamNamePh)
        nameBox:SetPoint("TOPLEFT", 16, -60)
        m.nameBox = nameBox

        local grpLbl = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        grpLbl:SetPoint("TOPLEFT", 268, -42)
        Theme:HookLocalizedFontString(grpLbl)
        grpLbl:SetText(MODAL_LOCALE_TEXT.editTeamGrpLbl)

        local grpBox = Theme:CreateFlatEditBox(m, 156, 26, MODAL_LOCALE_TEXT.editTeamGrpPh)
        grpBox:SetPoint("TOPLEFT", 268, -60)
        m.grpBox = grpBox

        local cancelBtn = Theme:CreateFlatButton(m, 95, 28, "取消")
        cancelBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        cancelBtn:SetScript("OnClick", function() m:Hide() end)

        local saveBtn = Theme:CreateActionButton(m, 120, 28, "保存", "save", "保存修改", "PRIMARY")
        saveBtn:SetPoint("RIGHT", cancelBtn, "LEFT", -8, 0)
        saveBtn:SetScript("OnClick", function()
            local tIdx = m.editingTeamIndex
            local curTeam = tIdx and ns.db and ns.db.teams and ns.db.teams[tIdx]
            if not curTeam then
                m:Hide()
                return
            end
            local newName = strtrim(m.nameBox:GetText() or "")
            if newName ~= "" and newName ~= curTeam.name then
                ns:RenameTeam(tIdx, newName)
            end
            local newGrp = strtrim(m.grpBox:GetText() or "")
            if newGrp == "" or newGrp == ns:T("未分组队伍") then newGrp = "未分组队伍" end
            curTeam.group = ns:EnsureTeamGroup(newGrp)
            if ns.MarkRoutesDirty then
                ns:MarkRoutesDirty()
            elseif ns.TeamMatrixModal then
                ns.TeamMatrixModal._treeDirty = true
            end
            m:Hide()
            ns:RefreshAllUI()
        end)
        m.saveBtn = saveBtn

        nameBox:SetScript("OnEnterPressed", function() saveBtn:Click() end)
        grpBox:SetScript("OnEnterPressed", function() saveBtn:Click() end)

        ns.TeamEditModal = m
    end

    local m = ns.TeamEditModal
    m:SetParent(ns:GetRoutingDialogParent())
    m.editingTeamIndex = teamIndex
    m.nameBox:SetText(team.name or "")
    m.nameBox.placeholder:Hide()
    m.grpBox:SetText((not team.group or team.group == "" or team.group == "未分组队伍") and ns:T("未分组队伍") or team.group)
    m.grpBox.placeholder:Hide()

    m:Show()
    ns:BringModalToFront(m)
    m.nameBox:HighlightText()
    m.nameBox:SetFocus()
end

-- ==================== 3. 宠物重命名与设定备注弹窗（静态事件绑定） ====================
local function RefreshAfterPetRename()
    if ns.InvalidatePetAndTeamCache then ns:InvalidatePetAndTeamCache() end
    if ns.RefreshAllUI then ns:RefreshAllUI() end
end

function ns:ShowPetRenameModal(petID, currentName)
    self:HideAllPopups()
    if not petID then return end
    if not ns.PetRenameModal then
        local m = Theme:CreateModalFrame("WishPetTacticsPetRenameModal", ns.MainFrame or UIParent, 360, 150, {
            frameLevel = 140, closeBtn = false, titleText = MODAL_LOCALE_TEXT.renamePetTitle,
        })

        local box = Theme:CreateFlatEditBox(m, 328, 28, MODAL_LOCALE_TEXT.renamePetPh)
        box:SetPoint("TOPLEFT", 16, -48)
        m.box = box

        local closeBtn = Theme:CreateFlatButton(m, 80, 26, "取消")
        closeBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        closeBtn:SetScript("OnClick", function() m:Hide() end)

        local resetBtn = Theme:CreateActionButton(m, 104, 26, "恢复默认名", "restore")
        resetBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
        resetBtn:SetScript("OnClick", function()
            if m.targetPetID then
                C_PetJournal.SetCustomName(m.targetPetID, "")
            end
            m:Hide()
            C_Timer.After(0.2, RefreshAfterPetRename)
        end)
        m.resetBtn = resetBtn

        local okBtn = Theme:CreateActionButton(m, 104, 26, "确认改名", "rename", nil, "PRIMARY")
        okBtn:SetPoint("RIGHT", resetBtn, "LEFT", -8, 0)
        okBtn:SetScript("OnClick", function()
            if m.targetPetID then
                C_PetJournal.SetCustomName(m.targetPetID, strtrim(m.box:GetText() or ""))
            end
            m:Hide()
            C_Timer.After(0.2, RefreshAfterPetRename)
        end)
        m.okBtn = okBtn

        box:SetScript("OnEnterPressed", function() okBtn:Click() end)

        ns.PetRenameModal = m
    end

    local m = ns.PetRenameModal
    m.targetPetID = petID
    m.box:SetText(currentName or "")
    m.box.placeholder:Hide()
    m:Show()
    ns:BringModalToFront(m)
end

function ns:ShowPetNoteModal(speciesID, petName)
    self:HideAllPopups()
    if not speciesID then return end
    if not ns.PetNoteModal then
        local m = Theme:CreateModalFrame("WishPetTacticsPetNoteModal", ns.MainFrame or UIParent, 380, 180, {
            frameLevel = 140, closeBtn = false, titleFont = "GameFontNormal",
        })

        local box = Theme:CreateFlatEditBox(m, 348, 28, MODAL_LOCALE_TEXT.notePetPh)
        box:SetPoint("TOPLEFT", 16, -54)
        m.box = box

        local closeBtn = Theme:CreateFlatButton(m, 80, 26, "取消")
        closeBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        closeBtn:SetScript("OnClick", function() m:Hide() end)

        local function ApplyNoteAndRefresh(newNote)
            if m.targetSpeciesID then
                ns.db.petNotes = ns.db.petNotes or {}
                ns.db.petNotes[m.targetSpeciesID] = newNote
                if ns.InvalidatePetListResults then ns:InvalidatePetListResults() end
            end
            m:Hide()
            if ns.PetPickerModal and ns.PetPickerModal:IsShown() and ns.PetPickerModal.Refresh then
                ns.PetPickerModal:Refresh()
            end
            if ns.RefreshAllUI then ns:RefreshAllUI() end
        end

        local clearBtn = Theme:CreateActionButton(m, 96, 26, "清空备注", "clear")
        clearBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
        clearBtn:SetScript("OnClick", function()
            ApplyNoteAndRefresh(nil)
        end)
        m.clearBtn = clearBtn

        local okBtn = Theme:CreateActionButton(m, 90, 26, "保存", "save", "保存备注", "PRIMARY")
        okBtn:SetPoint("RIGHT", clearBtn, "LEFT", -8, 0)
        okBtn:SetScript("OnClick", function()
            local txt = strtrim(m.box:GetText() or "")
            ApplyNoteAndRefresh(txt ~= "" and txt or nil)
        end)
        m.okBtn = okBtn

        box:SetScript("OnEnterPressed", function() okBtn:Click() end)

        ns.PetNoteModal = m
    end

    local m = ns.PetNoteModal
    m.targetSpeciesID = speciesID
    m.title:SetText(MODAL_LOCALE_TEXT.notePetTitle .. (petName or ""))
    ns.db.petNotes = ns.db.petNotes or {}
    m.box:SetText(ns.db.petNotes[speciesID] or "")
    m.box.placeholder:SetShown(m.box:GetText() == "")

    m:Show()
    ns:BringModalToFront(m)
end

-- ==================== 4. 手动输入 NPC ID 或名称添加新目标弹窗 ====================
