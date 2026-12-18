local ADDON_NAME, ns = ...
local Theme = ns.Theme

-- Update this version and the localized entries whenever an addon version is released.
local UPDATE_VERSION = "6.2.29"
local entries = {
    {
        title = {"缺失宠物窗口内置 3D 模型与虚拟满级图鉴", "缺失寵物視窗內建 3D 模型與虛擬滿級圖鑑", "Built-in 3D model & virtual Lv25 inspector"},
        detail = {"缺失宠物窗口升级为 840×576 宽屏双栏：右侧直接展示可拖拽旋转的 3D 模型、25 级精良虚拟三维（支持点击切换 P/P、S/S 等可选属性实时重算血攻速与技能伤害）、获取途径与需求队伍定位。", "缺失寵物視窗升級為 840×576 寬螢幕雙欄：右側直接顯示可拖曳旋轉的 3D 模型、25 級精良虛擬三維（支援點擊切換 P/P、S/S 等可選屬性即時重算血攻速與技能傷害）、獲取途徑與需求隊伍定位。", "Upgraded Missing Pets into an 840×576 dual-pane inspector with a rotatable 3D model, exact Lv25 rare virtual stats (click available breeds like P/P or S/S to recalculate HP/Power/Speed and ability damage live), full sources, and clickable team jump."},
    },
    {
        title = {"主界面未收集宠物支持点击查看 3D 虚拟图鉴", "主介面未收集寵物支援點擊檢視 3D 虛擬圖鑑", "Click uncollected pets for 3D virtual card"},
        detail = {"在插件自己的「所有宠物」列表（完整/极简模式）中左键点击未收集宠物，或在缺失宠物窗口点击「在图鉴中查看」，均可留在插件 UI 内直接弹出可旋转 3D 模型、25 级虚拟三维、背景故事与获取途径。", "在外掛自己的「所有寵物」清單（完整/極簡模式）中左鍵點擊未收集寵物，或在缺失寵物視窗點擊「在圖鑑中查看」，皆可留在外掛 UI 內直接彈出可旋轉 3D 模型、25 級虛擬三維、背景故事與獲取途徑。", "Left-clicking an uncollected pet in our All Pets list (Full/Minimal mode) or clicking View in Journal stays inside WishPetTactics and pins a full 3D card with virtual Lv25 stats, lore, and acquisition source."},
    },
    {
        title = {"修复更新说明自适应高度与排序按钮报错", "修復更新說明自適應高度與排序按鈕報錯", "Fixed update guide sizing & sort hover error"},
        detail = {"更新引导弹窗与每张卡片按实际文字换行高度动态撑开，不再超出框体；同步修复缺失宠物窗口排序按钮移出时的空值报错。", "更新導覽彈窗與每張卡片依實際文字換行高度動態撐開，不再超出框體；同步修復缺失寵物視窗排序按鈕移出時的空值報錯。", "Update guide cards and modal height now auto-size to wrapped text without overflowing, and fixed the hover-leave Lua error on the Missing Pets sort button."},
    },
}
local history = {
    {
        title = {"搜索队伍与查看槽位详情", "搜尋隊伍與查看欄位詳情", "Search teams and inspect slots"},
        detail = {"两种模式均可按目标或宠物名搜索队伍。悬停队伍状态可查看各槽位情况和未保存的修改。", "兩種模式均可依目標或寵物名稱搜尋隊伍。游標移到隊伍狀態可查看各欄位情況和未儲存的變更。", "Search teams by target or pet name in either mode. Hover over team status to review each slot and unsaved changes."},
    },
    {
        title = {"查看筛选后的队列位置", "查看篩選後的佇列位置", "Check filtered queue positions"},
        detail = {"筛选练级队列时可查看匹配数和总数。宠物编号对应手动队列中的原始位置。", "篩選練級佇列時可查看符合數量和總數。寵物編號對應手動佇列中的原始位置。", "See matching and total counts when filtering the leveling queue. Numbers refer to positions in the manual queue."},
    },
    {
        title = {"查看筛选详情与恢复列表", "查看篩選詳情與恢復清單", "Review filters and restore results"},
        detail = {"悬停漏斗可查看生效条件。列表为空时可根据提示清除搜索或重置筛选。", "游標移到漏斗上可查看生效條件。清單為空時可依提示清除搜尋或重設篩選。", "Hover over the funnel to review active filters. When no pets match, clear the search or reset filters from the list."},
    },
    {
        title = {"极简模式浏览未收集宠物", "極簡模式瀏覽未收集寵物", "Browse uncollected pets in Minimal mode"},
        detail = {"在「所有宠物」中勾选「未收集宠物」，按住 Shift 查看详情。出战与备用宠仍仅限已收集宠物。", "在「所有寵物」中勾選「未收集寵物」，按住 Shift 查看詳情。出戰與備用寵物仍限已收集寵物。", "Enable Uncollected Pets in All Pets and hold Shift for details. Battle and backup slots still require collected pets."},
    },
    {
        title = {"修复未收集宠物筛选", "修復未收藏寵物篩選", "Fixed the uncollected pet filter"},
        detail = {"插件筛选未收集宠物时不再受原生宠物手册的搜索和筛选限制。", "插件篩選未收藏寵物時不再受原生寵物手冊的搜尋和篩選限制。", "The addon's uncollected pet filter works independently of the default Pet Journal search and filters."},
    },
    {
        title = {"筛选生效高亮与右键一键重置", "篩選生效高亮與右鍵一鍵重設", "Active filter highlight & right-click reset"},
        detail = {"宠物列表与练级队列启用筛选后，漏斗图标常亮青色并显示生效条件数量，悬停可查看数量，右键点击漏斗即可一键重置全部筛选。", "寵物清單與練級佇列啟用篩選後，漏斗圖示常亮青色並顯示生效條件數量，懸停可查看數量，右鍵點擊漏斗即可一鍵重設所有篩選。", "When filters are active in the pet list or leveling queue, the filter icon stays highlighted in cyan with an active count badge; right-click the icon to reset all filters immediately."},
    },
    {
        title = {"队伍右键菜单按功能分组", "隊伍右鍵選單依功能分組", "Grouped team context menu"},
        detail = {"保留全部 12 项一级队伍操作，移除多余的「取消」项，并用 1px 细分隔线清晰划分为队伍与脚本、整理与队列、导出、删除 4 个区块。", "保留全部 12 項一級隊伍操作，移除多餘的「取消」項，並以 1px 細分隔線清晰劃分為隊伍與腳本、整理與佇列、匯出、刪除 4 個區塊。", "All 12 top-level team actions remain directly accessible, now organized into 4 clean sections (Team & Script, Organize & Queue, Export, Delete) separated by 1px dividers without the redundant Cancel row."},
    },
    {
        title = {"悬浮详情卡显示物种全部属性", "懸浮詳情卡顯示物種全部屬性", "Show all species breeds on pet hover card"},
        detail = {"在宠物列表与队伍槽位的 3D 悬浮详情卡中默认展示该物种所有可能出现的属性组合（如 P/P、P/S、S/S 等），未收集宠物同样支持查看。", "在寵物清單與隊伍欄位的 3D 懸浮詳情卡中預設顯示該物種所有可能出現的屬性組合（如 P/P、P/S、S/S 等），未收藏寵物同樣支援檢視。", "The 3D pet detail hover card for the pet list and team slots now displays all possible breeds for each species (such as P/P, P/S, S/S) by default, including uncollected pets."},
    },
    {
        title = {"修复 Rematch 队伍同步跳过问题", "修復 Rematch 隊伍同步略過問題", "Fixed skipped teams during Rematch sync"},
        detail = {"兼容 Rematch 5 忽略槽位（ZI/ignored）、空槽位（ZE/empty）、带后缀随机宠、未指定技能或过时技能 ID、失效 GUID 及三经验槽队伍，避免因单槽格式差异跳过整支队伍。", "相容 Rematch 5 忽略欄位（ZI/ignored）、空欄位（ZE/empty）、帶後綴隨機寵、未指定技能或過時技能 ID、失效 GUID 及三經驗欄位隊伍，避免因單欄格式差異略過整支隊伍。", "Improved Rematch 5 sync compatibility for ignored/empty slots, extended random pet tags, partial or outdated ability IDs, stale pet GUIDs, and 3-leveling-slot teams instead of skipping the entire team."},
    },
    {
        title = {"快捷键、练级队列与对战 HUD 优化", "快捷鍵、練級佇列與對戰 HUD 最佳化", "Hotkeys, leveling queue & battle HUD improvements"},
        detail = {"新增打开主界面快捷键（支持组合键）；练级队列支持常驻开关及空队列一键导入未满级宠物；经验槽不再因拖入满级宠物自动关闭；修复对战 1–6 快捷键、换宠按 1–3 切换、未学会技能隐藏及待命/换宠按键高亮。", "新增開啟主介面快捷鍵（支援組合鍵）；練級佇列支援常駐開關及空佇列一鍵匯入未滿級寵物；經驗欄位不再因拖入滿級寵物自動關閉；修復對戰 1–6 快捷鍵、換寵按 1–3 切換、未學會技能隱藏及待命/換寵按鍵高亮。", "Added main window toggle hotkey (with modifiers), always-show leveling queue setting with one-click empty-queue import, manual-only leveling slot toggle, and battle HUD fixes for 1–6 keys, 1–3 pet swap, unlearned ability hiding, and Pass/Swap selection highlights."},
    },
    {
        title = {"交互体验与换队播报修复", "互動體驗與換隊播報修復", "UI interactions & team switch report fixes"},
        detail = {"修复战术备注关闭后界面卡死；统一编辑/新建队伍弹窗并按队伍/脚本大类整理右键菜单；目标框体打开脚本不再关闭目标窗；按住 Shift 连续划过宠物实时切换 3D 详情；修复战后换队编号错位与反复横跳。", "修復戰術備註關閉後介面卡死；統一編輯/新建隊伍彈窗並依隊伍/腳本大類整理右鍵選單；目標框體開啟腳本不再關閉目標視窗；按住 Shift 連續劃過寵物即時切換 3D 詳情；修復戰後換隊編號錯位與反覆切換。", "Fixed UI freeze after closing strategy notes, unified team editor/creator popups, grouped context menus by team/script, kept the target hub open when editing scripts, enabled continuous Shift-hover 3D card switching, and fixed post-battle team sequence and bounce-back reports."},
    },
    {
        title = {"修复切目标经验槽错位与误填同目标宠物", "修復切目標經驗欄位錯位與誤填同目標寵物", "Fixed target-switch leveling slot drift & route pet reuse"},
        detail = {"修复从同目标 1 队顺延至 2 队后，切换未绑定目标误恢复 1 队导致经验槽位置错乱的问题；经验槽与随机槽补位时排除该目标所有候选队伍的宠物，不再借用 1 队宠物。", "修復從同目標 1 隊順延至 2 隊後，切換未綁定目標誤恢復 1 隊導致經驗欄位位置錯亂的問題；經驗欄位與隨機欄位補位時排除該目標所有候選隊伍的寵物，不再借用 1 隊寵物。", "Fixed switching to unbound targets reverting a fallback Team 2 back to Team 1 (causing leveling slot mismatch); leveling and random slot fillers now exclude pets belonging to all teams bound to the same target."},
    },
    {
        title = {"修复经验槽与多队伍装载", "修復經驗欄位與多隊伍載入", "Fixed leveling slots and multi-team loading"},
        detail = {"空队列的经验槽复用同一套选宠结果，避免判断与装队不一致；复活后按实时血量选宠，装队期间抑制重复自动加载。", "空佇列的經驗欄位沿用同一套選寵結果，避免判斷與載入不一致；復活後依即時血量選寵，載入期間抑制重複自動載入。", "Empty-queue leveling slots reuse their evaluated pet choices. Revived pets use live health, and automatic reloads wait while pets are being equipped."},
    },
    {
        title = {"修复队伍耗尽后反复装队", "修復隊伍耗盡後反覆載入", "Fixed repeated loading of unavailable teams"},
        detail = {"经验宠全部死亡或所有候选队伍不可用时，停止强制装入第一个队伍并误报加载成功；仍按顺序选择后续可用队伍。", "經驗寵全部死亡或所有候選隊伍無法使用時，停止強制載入第一個隊伍並誤報載入成功；仍依序選擇後續可用隊伍。", "When all leveling pets are dead or no candidate team is usable, loading returns failure instead of forcing the first team. Later usable teams are still selected in order."},
    },
    {
        title = {"换宠血量与复活回队", "換寵血量與復活回隊", "Pet health swaps and revive return"},
        detail = {"普通槽位未设血量时要求满血；经验槽默认存活即可，已设阈值按阈值判断。开启回队选项后，成功使用复活宠物才恢复当前目标的1队原始宠物。", "一般欄位未設血量時要求滿血；經驗欄位預設存活即可，已設門檻依門檻判斷。開啟回隊選項後，成功使用復活戰寵才恢復目前目標的1隊原始寵物。", "Ordinary slots default to full health, while leveling slots accept living pets unless a threshold is set. With return enabled, successfully casting Revive restores the selected target's original Team 1 pets."},
    },
    {
        title = {"加快 Rematch 队伍同步", "加快 Rematch 隊伍同步", "Faster Rematch team sync"},
        detail = {"跳过内容未变的队伍，减少重复写入和列表刷新；目标下的队伍顺序仍会同步。", "跳過內容未變的隊伍，減少重複寫入和清單重新整理；目標下的隊伍順序仍會同步。", "Skip unchanged teams and repeated list refreshes while continuing to sync team order for each target."},
    },
    {
        title = {"仅为选中的目标自动装队", "僅為選中的目標自動載入隊伍", "Auto-load only for the selected target"},
        detail = {"选中已绑定目标才自动装队。清除目标或切到未绑定目标时，恢复手动选择的队伍，保留已启用的临时队伍。", "選中已綁定目標才自動載入隊伍。清除目標或切到未綁定目標時，恢復手動選擇的隊伍，保留已啟用的臨時隊伍。", "Teams load automatically only for a selected bound target. Clearing or changing to an unbound target restores the manually selected team or keeps the active temporary team."},
    },
    {
        title = {"修复抓宠队伍被换走", "修復捕捉隊伍被換走", "Fixed unwanted capture team switches"},
        detail = {"抓宠时，未绑定目标的队伍不会沿用上一次的训练师路线，也不会被同分组中已绑定其他目标的队伍替换。", "捕捉寵物時，未綁定目標的隊伍不會沿用上一次的訓練師路線，也不會被同分組中已綁定其他目標的隊伍替換。", "Capture teams without a bound target no longer inherit the previous trainer's route or fall back to a team bound to a different target."},
    },
    {
        title = {"更新引导简化", "更新導覽簡化", "Simplified update guide"},
        detail = {"更新条目仅展示内容；关闭后当前版本不再自动弹出，新版本更新时再次提示。侧边栏可手动查看更新日志。", "更新項目僅展示內容；關閉後目前版本不再自動彈出，新版本更新時再次提示。側邊欄可手動查看更新日誌。", "Update entries are informational. Closing dismisses automatic prompts for this version until the next update. Reopen the changelog from the sidebar."},
    },
    {
        title = {"修复己方战斗属性显示", "修復己方戰鬥屬性顯示", "Fixed allied pet breed labels"},
        detail = {"己方宠物的属性按图鉴数据判定，增速等战斗效果只改变实时数值，不改变 P/P 或 S/S 等属性标签。", "己方寵物的屬性依圖鑑資料判定，加速等戰鬥效果只改變即時數值，不改變 P/P 或 S/S 等屬性標籤。", "Allied pet breeds use journal stats. Battle effects such as speed buffs change live stats while the P/P or S/S breed label stays fixed."},
        action = "pets",
    },

    {
        title = {"技能图标标注 1 / 2", "技能圖示標註 1 / 2", "Ability icons show 1 or 2"},
        detail = {"完整模式队伍卡片的技能图标及候选菜单显示该栏第一或第二个技能。", "完整模式隊伍卡片的技能圖示及候選選單顯示該欄第一或第二個技能。", "Full-mode team cards and the ability picker mark the first or second ability in each slot."},
        action = "slot",
    },
    {
        title = {"宠物属性判定对齐", "寵物屬性判定對齊", "Battle pet breed matching"},
        detail = {"同步 BattlePetBreedID v1.44.1 正式服数据与属性判定规则。", "同步 BattlePetBreedID v1.44.1 正式服資料與屬性判定規則。", "Synced Retail breed data and calculation rules with BattlePetBreedID v1.44.1."},
        action = "pets",
    },
    {
        title = {"修复目标自动装队", "修復目標自動載入隊伍", "Fixed target team loading"},
        detail = {"切到已绑定目标时正确更新路线并装入队伍。开启复活就绪回队时，优先恢复原始 1 队。", "切到已綁定目標時正確更新路線並載入隊伍。開啟復活就緒回隊時，優先恢復原始 1 隊。", "Selecting a bound target updates its route and loads its team. When enabled, a ready Revive Battle Pets prioritizes the original Team 1."},
        action = "targets",
    },

    {
        title = {"修复宠物属性误判", "修復寵物屬性誤判", "Fixed pet breed labels"},
        detail = {"宠物列表按物种和面板数值识别属性，修复深渊幼蛇 P/S 显示为 P/P 的问题。无法确定时显示问号。", "寵物清單依物種和面板數值辨識屬性，修復深淵幼蛇 P/S 顯示為 P/P 的問題。無法確定時顯示問號。", "The pet list identifies breeds using species and journal stats, fixing P/S Abyssal Slitherlings shown as P/P. Uncertain breeds appear as a question mark."},
        action = "pets",
    },

    {
        title = {"队伍战术备注编辑", "隊伍戰術備註編輯", "Editable team strategy notes"},
        detail = {"查看战术备注窗口新增新建、编辑和保存按钮；支持空备注输入，点击保存生效，取消或关闭不保存。", "查看戰術備註視窗新增新增、編輯與儲存按鈕；支援空備註輸入，點擊儲存生效，取消或關閉不儲存。", "Added New, Edit and Save actions to strategy notes, including empty notes. Save commits changes; cancelling or closing leaves stored notes unchanged."},
        action = "targets",
    },

    {
        title = {"对战中导入保护", "對戰中匯入保護", "In-battle import protection"},
        detail = {"对战中导入新队伍只保存，不切换当前队伍与脚本；覆盖当前对战队伍需战后进行，避免脚本与场上宠物不匹配。", "對戰中匯入新隊伍僅儲存，不切換目前隊伍與腳本；覆寫目前對戰隊伍需戰後進行，避免腳本與場上寵物不符。", "Importing teams during battle saves them without changing the active team or script. Overwrite the active team after battle to avoid script/loadout mismatches."},
        action = "targets",
    },

    {
        title = {"换队与提示一致性", "換隊與提示一致性", "Team switch and notice consistency"},
        detail = {"换队提示延后核验实际就绪状态；补齐不同物种备用宠提示，并检查重复占槽与技能配置，屏幕和本地聊天信息保持一致。", "換隊提示延後核驗實際就緒狀態；補齊不同物種備用寵提示，並檢查重複占欄與技能設定，畫面與本機聊天資訊保持一致。", "Verify readiness before switch notices, report different-species backup replacements, check duplicate pets and configured abilities, and keep toast and local chat messages consistent."},
        action = "targets",
    },

    {
        title = {"练级队列数量修正", "練級佇列數量修正", "Leveling queue count fix"},
        detail = {"修复原生宠物手册筛选为空时队列有宠物却显示0的问题；按已保存宠物校验计数，保留加载中的队列数据。", "修復原生寵物手冊篩選為空時佇列有寵物卻顯示0的問題；依已儲存寵物檢核計數，保留載入中的佇列資料。", "Fixed the queue reporting zero when native journal filters hide all pets. Count saved queue IDs and preserve unresolved entries while loading."},
        action = "pets",
    },

    {
        title = {"练级队列入口常驻", "練級佇列入口常駐", "Always-visible leveling queue"},
        detail = {"完整与极简模式的侧边栏均显示练级队列图标；空队列入口也保持显示，不再自动跳回宠物列表。", "完整與極簡模式的側邊欄皆顯示練級佇列圖示；空佇列入口也保持顯示，不再自動跳回寵物清單。", "The leveling queue sidebar icon is available in both full and minimal modes. Empty queue tabs remain accessible without switching back to the pet list."},
        action = "pets",
    },

    {
        title = {"修复经验槽有宠时不显示升级队列", "修復經驗欄位有寵時不顯示升級佇列", "Fixed leveling queue not showing for slotted pets"},
        detail = {"修复经验槽自动保留或随机填入未满级宠物时未同步写入练级队列、导致升级队列不显示的问题。", "修復經驗欄位自動保留或隨機填入未滿級寵物時未同步寫入練級佇列、導致升級佇列不顯示的問題。", "Fixed leveling slots auto-retaining or randomly filling an unleveled pet without adding it to the leveling queue, which prevented the queue panel from appearing."},
    },
    {
        title = {"修复空经验槽填入随机宠不显示", "修復空經驗欄位填入隨機寵物不顯示", "Fixed random leveling pet not displaying"},
        detail = {"修复提示「已填入随机宠物开启练级队列」但槽位界面仍显示空槽的问题，并在装备后自动延迟刷新 UI。", "修復提示「已填入隨機寵物開啟練級佇列」但欄位介面仍顯示空欄位的問題，並在裝備後自動延遲重新整理 UI。", "Fixed the leveling slot still rendering as empty after filling a random pet, and added a deferred UI refresh after equipping."},
    },
    {
        title = {"修复图鉴为空与宠物误判缺失", "修復圖鑑為空與寵物誤判缺失", "Fixed empty pet list & false missing pets"},
        detail = {"修复暴雪原生宠物手册筛选器导致插件「所有宠物」看不见、已拥有宠物提示缺失的问题，自动通过 GetOwnedPetIDs 全量补齐已拥有宠物。", "修復暴雪原生寵物手冊篩選器導致插件「所有寵物」看不見、已擁有寵物提示缺失的問題，自動透過 GetOwnedPetIDs 全量補齊已擁有寵物。", "Fixed Blizzard Pet Journal filters hiding pets or falsely marking owned pets as missing by restoring unfiltered journal views and backfilling owned pets via GetOwnedPetIDs."},
    },
    {
        title = {"6.2 稳定性与性能优化", "6.2 穩定性與效能優化", "6.2 Stability & Performance"},
        detail = {"统一空队列经验槽血量校验与零分配随机抽样，修复切回原生界面换宠框还原、蓄力释放高亮、脚本编辑热键冲突与战斗重载回合同步。", "統一空佇列經驗欄位血量檢核與零配置隨機抽樣，修復切回原生介面換寵框還原、蓄力釋放高亮、腳本編輯熱鍵衝突與戰鬥重載回合同步。", "Unified empty-queue leveling slot health checks with zero-allocation sampling, fixed native pet-selection restoration, charge release tracking, script-editor hotkey focus, and mid-playback reload sync."},
    },
    {
        title = {"12.1.7 版本适配", "12.1.7 版本適配", "WoW 12.1.7 compatibility"},
        detail = {"新增 12.1.5 与 12.1.7 加载声明；保留已有版本声明。已核对相关宠物对战 UI 源码，游戏内实测仍待确认。", "新增 12.1.5 與 12.1.7 載入宣告；保留既有版本宣告。已核對相關寵物對戰 UI 原始碼，遊戲內實測仍待確認。", "Added load declarations for 12.1.5 and 12.1.7 while preserving existing declarations. Relevant pet battle UI sources were checked; in-game validation remains pending."},
    },

    {
        title = {"双经验槽", "雙經驗欄位", "Two leveling slots"},
        detail = {"右键分别开启两个经验槽，保存后按练级队列分配不同宠物；支持导入导出和独立取消。", "右鍵分別開啟兩個經驗欄位，儲存後依練級佇列分配不同寵物；支援匯入匯出與獨立取消。", "Enable two leveling slots from their right-click controls and save. Each receives a different queued pet; import, export and independent toggling are supported."},
        action = "slot",
    },

    {
        title = {"备用宠物属性位置", "備用寵物屬性位置", "Reserve pet breed position"},
        detail = {"战斗备用宠物头像的属性文字移至血条下方，避免重叠。", "戰鬥備用寵物頭像的屬性文字移至血條下方，避免重疊。", "Moved reserve pet breed labels below their health bars to prevent overlap."},
        action = "guide",
    },
    {
        title = {"多语言完善", "多語言完善", "Localization improvements"},
        detail = {"补齐同类宠物的繁中译文，统一属性提示翻译，精简备用宠物按钮英文。", "補齊同類寵物的繁中譯文，統一屬性提示翻譯，精簡備用寵物按鈕英文。", "Added the missing Traditional Chinese similar-pet translation, centralized breed text, and shortened the English backup button label."},
        action = "pets",
    },

    {
        title = {"重置筛选清空搜索", "重設篩選清空搜尋", "Clear search on filter reset"},
        detail = {"重置筛选同时清空对应宠物列表的搜索框，完整与极简模式均支持。", "重設篩選同時清空對應寵物清單的搜尋框，完整與極簡模式皆支援。", "Resetting filters also clears the matching pet list search box in full and minimal modes."},
        action = "pets",
    },
    {
        title = {"捕捉宠物属性提示", "捕捉寵物屬性提示", "Possible pet breeds"},
        detail = {"战斗悬浮提示显示可有属性种数和列表；当前属性移至宠物名称下方，避免与收集数量重叠。", "戰鬥懸浮提示顯示可有屬性種數與清單；目前屬性移至寵物名稱下方，避免與收藏數量重疊。", "Battle tooltips show possible breeds. The current breed sits below the pet name to avoid overlapping collection counts."},
        action = "guide",
    },

    {
        title = {"练级队列批量筛选修正", "練級佇列批次篩選修正", "Bulk leveling queue fix"},
        detail = {"队伍批量入队添加槽位物种的所有未满级宠物；批量入队和导入跳过已有25级宠物的物种。", "隊伍批次入隊新增欄位物種的所有未滿級寵物；批次入隊與匯入跳過已有25級寵物的物種。", "Team shortcuts queue all under-level copies of the slot species. Bulk additions skip species already owned at level 25."},
        action = "targets",
    },

    {
        title = {"批量加入练级队列", "批次加入練級佇列", "Batch leveling queue"},
        detail = {"分组、目标和队伍右键均可加入未满级宠物，自动去重。", "分組、目標與隊伍右鍵皆可加入未滿級寵物，自動去重。", "Right-click a group, target or team to queue its under-level pets without duplicates."},
        action = "targets",
    },

    {
        title = {"新建队伍的经验槽", "新建隊伍的經驗欄位", "Leveling slots in new teams"},
        detail = {"放入未满级宠物保持普通槽位；右键手动设为经验槽。", "放入未滿級寵物維持普通欄位；右鍵手動設為經驗欄位。", "Under-level pets remain in ordinary slots. Use the slot's right-click action to enable leveling."},
        action = "slot",
    },

    {
        title = {"队伍宠物与练级", "隊伍寵物與練級", "Team pets and leveling"},
        detail = {"右键槽位搜索同名宠物；分组可批量加入练级队列；替换宠物继承槽位技能。", "右鍵欄位搜尋同名寵物；分組可批次加入練級佇列；替換寵物繼承欄位技能。", "Find same-species pets, queue a group's under-level pets, and retain slot abilities when replacing pets."},
        action = "slot",
    },
    {
        title = {"队伍查找与战术备注", "隊伍尋找與戰術備註", "Team search and strategy notes"},
        detail = {"相关队伍按宠物物种查找；队伍右键可查看导入备注；悬停查看未就绪原因。", "相關隊伍依寵物物種尋找；隊伍右鍵可查看匯入備註；懸停查看未就緒原因。", "Find teams by species, view imported notes, and hover a target team to see why it is not ready."},
        action = "targets",
    },
    {
        title = {"提示设置", "提示設定", "Notice settings"},
        detail = {"复活和换队提示移至上方，可在显示设置关闭；修正假死等状态引起的重复提示。", "復活與換隊提示移至上方，可在顯示設定關閉；修正假死等狀態引起的重複提示。", "Notices are higher on screen and can be disabled in display settings; usability changes no longer trigger revive alerts."},
        action = "display",
    },
    {
        title = {"极简模式筛选", "極簡模式篩選", "Minimal-mode filters"},
        detail = {"宠物列表与练级队列新增筛选按钮；装笼选项移到召唤下方。", "寵物列表與練級佇列新增篩選按鈕；裝籠選項移到召喚下方。", "Filter pets and leveling queues in minimal mode; the cage option is below Summon."},
        action = "pets",
    },
    {
        title = {"新宠物与更新引导", "新寵物與更新導覽", "New pet alerts and update guide"},
        detail = {"点击收集提示查看宠物；自动引导仅显示本次更新，历史内容可在更新日志中查看。", "點擊收集提示查看寵物；自動導覽僅顯示本次更新，歷史內容可在更新日誌中查看。", "Click a new-pet alert to find it; the automatic guide now shows current changes only."},
    },
    {
        title = {"宠物装笼与收藏数量", "寵物裝籠與收藏數量", "Pet cages and collection counts"},
        detail = {"右键可交易宠物可装入笼中；悬浮详情显示已收集数量和上限。", "右鍵可交易寵物可裝入籠中；懸浮詳情顯示已收集數量和上限。", "Right-click a tradable pet to cage it; details show collected count and limit."},
    },
    {
        title = {"槽位备用宠物", "欄位備用寵物", "Backup pets per slot"},
        detail = {"右键宠物槽位，开启血量换宠后配置备用宠物和技能。", "右鍵寵物欄位，開啟血量換寵後設定備用寵物與技能。", "Right-click a slot and enable health-based swapping to configure backups."},
        action = "slot",
    },
    {
        title = {"组合搜索", "組合搜尋", "Combined search"},
        detail = {"用逗号分隔条件，例如：增压，召唤闪电。", "用逗號分隔條件，例如：增壓，召喚閃電。", "Separate search terms with commas to match them together."},
        action = "pets",
    },
    {
        title = {"备用宠物与复活", "備用寵物與復活", "Backups and revive cooldown"},
        detail = {"备用宠物按顺序上场；复活 CD 就绪后切回 1 队原始宠物。", "備用寵物按順序上場；復活冷卻就緒後切回 1 隊原始寵物。", "Backups are used in order; when revive is ready, restore team 1's original pets."},
        action = "targets",
    },
    {
        title = {"更新引导", "更新導覽", "Update guide"},
        detail = {"更新条目仅展示内容；关闭后本版本不再自动提示，侧边栏图标可重新打开。", "更新項目僅展示內容；關閉後本版本不再自動提示，側邊欄圖示可重新開啟。", "Read update details; closing dismisses prompts for this version. Reopen from the sidebar."},
        action = "guide",
    },
}

local function Localized(values)
    return values[ns.locale == "zhCN" and 1 or ns.locale == "zhTW" and 2 or 3]
end

local GUIDE_PANEL_W = 520
local GUIDE_CARD_W = GUIDE_PANEL_W - 36
local GUIDE_TEXT_W = GUIDE_CARD_W - 22
local GUIDE_CARD_GAP = 8
local GUIDE_HEADER_H = 66

local function LayoutUpdateGuide(panel, showHistory)
    if not panel then return end
    local subH = (panel.subtitle and panel.subtitle.GetStringHeight and panel.subtitle:GetStringHeight()) or 14
    local y = -(44 + math.max(14, math.ceil(subH)) + 10)
    if y > -GUIDE_HEADER_H then y = -GUIDE_HEADER_H end

    for index, row in ipairs(panel.rows or {}) do
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 18, y)
        row:SetWidth(GUIDE_CARD_W)

        row.title:SetWidth(GUIDE_TEXT_W)
        row.detail:SetWidth(GUIDE_TEXT_W)

        local titleH = (row.title.GetStringHeight and row.title:GetStringHeight()) or 0
        if titleH < 14 then titleH = 16 end
        local detailH = (row.detail.GetStringHeight and row.detail:GetStringHeight()) or 0
        if detailH < 14 then
            local raw = row.detail:GetText() or ""
            local estLines = math.max(1, math.ceil(#raw / 64))
            detailH = estLines * 16
        end

        row.detail:ClearAllPoints()
        row.detail:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -6)
        row.detail:SetWidth(GUIDE_TEXT_W)

        local rowH = math.max(58, math.ceil(10 + titleH + 6 + detailH + 12))
        row:SetHeight(rowH)
        if row.UpdatePixelBorders then row:UpdatePixelBorders(true) end
        y = y - rowH - GUIDE_CARD_GAP
    end

    local entriesBottom = math.abs(y) - GUIDE_CARD_GAP
    if showHistory then
        local histTop = -(entriesBottom + 10)
        panel.historyScroll:ClearAllPoints()
        panel.historyScroll:SetPoint("TOPLEFT", 24, histTop)
        panel.historyScroll:SetPoint("BOTTOMRIGHT", -34, 16)
        local histH = (panel.history and panel.history.GetStringHeight and panel.history:GetStringHeight()) or 1
        panel.historyChild:SetHeight(math.max(1, math.ceil(histH) + 10))
        local totalH = math.min(640, math.max(540, entriesBottom + 230))
        panel:SetHeight(totalH)
    else
        local totalH = math.min(640, entriesBottom + 18)
        panel:SetHeight(totalH)
    end
    if panel.UpdatePixelBorders then panel:UpdatePixelBorders(true) end
end

function ns:ShowUpdateGuide(showHistory)
    if showHistory == nil then showHistory = true end
    if not self.db or InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return false end
    local main = self:CreateMainFrame()
    if not main:IsShown() then self:ShowMainFrame("HOME") end
    if not self.UpdateGuide then
        local panel = CreateFrame("Frame", "WishPetTacticsUpdateGuide", UIParent, "BackdropTemplate")
        panel:Hide()
        panel:SetSize(GUIDE_PANEL_W, 240)
        panel:SetPoint("CENTER")
        panel:SetClampedToScreen(true)
        panel:EnableMouse(true)
        panel:SetMovable(true)
        panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart", panel.StartMoving)
        panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
        Theme:ApplyBackdrop(panel, Theme.Colors.bgPopup, Theme.Colors.border, false)
        if ns.MakeModal then ns:MakeModal(panel) end
        if UISpecialFrames then tinsert(UISpecialFrames, panel:GetName()) end
        panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        panel.title:SetPoint("TOPLEFT", 18, -16)
        panel.title:SetPoint("RIGHT", -44, 0)
        panel.title:SetJustifyH("LEFT")
        panel.historyScroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
        panel.historyScroll:SetPoint("TOPLEFT", 24, -180)
        panel.historyScroll:SetPoint("BOTTOMRIGHT", -34, 16)
        panel.historyChild = CreateFrame("Frame", nil, panel.historyScroll)
        panel.historyChild:SetSize(GUIDE_PANEL_W - 64, 1)
        panel.historyScroll:SetScrollChild(panel.historyChild)
        panel.history = panel.historyChild:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        panel.history:SetPoint("TOPLEFT")
        panel.history:SetWidth(GUIDE_PANEL_W - 64)
        panel.history:SetJustifyH("LEFT")
        panel.history:SetJustifyV("TOP")
        panel.history:SetWordWrap(true)
        if panel.history.SetSpacing then panel.history:SetSpacing(2) end
        local subtitle = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        subtitle:SetPoint("TOPLEFT", 18, -43)
        subtitle:SetWidth(GUIDE_CARD_W)
        subtitle:SetJustifyH("LEFT")
        subtitle:SetWordWrap(true)
        subtitle:SetText(Localized({"关闭后本版本不再自动提示；侧边栏可查看更新日志", "關閉後本版本不再自動提示；側邊欄可查看更新日誌", "Dismiss until the next update; reopen the changelog from the sidebar."}))
        panel.subtitle = subtitle
        local close = Theme:CreateCloseIconButton(panel, function() panel:Hide() end)
        close:SetPoint("TOPRIGHT", -14, -14)
        panel.rows = {}
        for index, entry in ipairs(entries) do
            local row = CreateFrame("Frame", nil, panel, "BackdropTemplate")
            row:SetSize(GUIDE_CARD_W, 68)
            row:SetPoint("TOPLEFT", 18, -GUIDE_HEADER_H - (index - 1) * 76)
            Theme:ApplyBackdrop(row, Theme.Colors.bgCard, Theme.Colors.border, false)
            row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            row.title:SetPoint("TOPLEFT", 11, -10)
            row.title:SetWidth(GUIDE_TEXT_W)
            row.title:SetJustifyH("LEFT")
            row.title:SetWordWrap(true)
            row.title:SetText(Localized(entry.title))
            row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.detail:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -6)
            row.detail:SetWidth(GUIDE_TEXT_W)
            row.detail:SetJustifyH("LEFT")
            row.detail:SetJustifyV("TOP")
            row.detail:SetWordWrap(true)
            if row.detail.SetSpacing then row.detail:SetSpacing(3) end
            row.detail:SetText(Localized(entry.detail))
            panel.rows[index] = row
        end
        panel:HookScript("OnHide", function() if ns.db then ns.db.lastSeenUpdateVersion = UPDATE_VERSION end end)
        self.UpdateGuide = panel
    end
    self.UpdateGuide.title:SetText(Localized({"本次更新", "本次更新", "What's new"}) .. " · " .. UPDATE_VERSION)
    local historicalLines = {}
    if showHistory then
        historicalLines[1] = Localized({"|cffffd100历史更新|r", "|cffffd100歷史更新|r", "|cffffd100Previous updates|r"})
        for _, item in ipairs(history) do
            historicalLines[#historicalLines + 1] = "\n|cff38bdf8" .. Localized(item.title) .. "|r\n" .. Localized(item.detail)
        end
    end
    self.UpdateGuide.history:SetText(table.concat(historicalLines, "\n"))
    self.UpdateGuide.historyScroll:SetShown(showHistory)
    self.UpdateGuide.historyScroll:SetVerticalScroll(0)
    LayoutUpdateGuide(self.UpdateGuide, showHistory)
    if self.UpdateGuide:IsShown() then
        LayoutUpdateGuide(self.UpdateGuide, showHistory)
        if self.BringModalToFront then self:BringModalToFront(self.UpdateGuide) end
        return true
    end
    self.UpdateGuide:Show()
    LayoutUpdateGuide(self.UpdateGuide, showHistory)
    if self.BringModalToFront then self:BringModalToFront(self.UpdateGuide) end
    return true
end

function ns:MaybeShowUpdateGuide()
    if not self.db or self.db.lastSeenUpdateVersion == UPDATE_VERSION then return end
    if InCombatLockdown() or (C_PetBattles and C_PetBattles.IsInBattle()) then return end
    if not self.MainFrame or not self.MainFrame:IsVisible() then return end
    for _, modal in ipairs(self.modalFrames or {}) do
        if modal ~= self.UpdateGuide and modal:IsVisible() then return end
    end
    self:ShowUpdateGuide(false)
end
