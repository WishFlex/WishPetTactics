# 更新说明 / Changelog

## 6.2.29

### 中文
- 大幅优化换队与战后状态提示的响应速度，并继续保持与实际阵容严格对齐：
  - 将切目标换队、临时队伍切回与全队阵亡回退的固定 0.6 秒盲等改为即时状态校验（`ScheduleTeamStatusNotice`）：3 号槽装宠后 **0.18 秒**立即核对实际出战状态，已就绪或已知未就绪时当即播报；仅在技能异步尚未同步完成时短暂补检（0.34 秒 / 0.56 秒），避免误报。
  - 将战后（`PET_BATTLE_CLOSE`）播报由原来的 0.6s + 0.65s（1.25 秒）优化为 0.35 秒评估，无需换队时 **0.35 秒**立即播报，需要换队时最快 **0.53 秒**完成校验并播报。

### English
- Significantly reduced team-swap and post-battle notification latency while keeping alerts strictly verified against the live loadout:
  - Replaced fixed 0.6s waits in target switching, temporary-team restores, and all-dead fallbacks with `ScheduleTeamStatusNotice`: checks the real loadout at **0.18s** (right after Slot 3 equips) and notifies immediately once ready or known-unready, only retrying briefly (0.34s / 0.56s) if abilities are still syncing.
  - Optimized post-battle (`PET_BATTLE_CLOSE`) reporting from 1.25s (0.6s + 0.65s) down to **0.35s** when no swap occurs and as fast as **0.53s** when a swap is verified ready.

## 6.2.28

### 中文
- 练级队列设置菜单新增「跳过已有满级宠并去重」开关（默认开启，自动保存），同时满足「去重跳过满级宠」与「继续练重复宠物」两种需求：
  - **开启（默认）**：批量导入未满级宠物、批量导入未满级稀有宠物，以及右键分组/目标/队伍将未满级宠物加入队列时，自动跳过已拥有 25 级同名宠的物种，并对同物种多只未满级宠物按「品质优先 → 等级优先」自动去重只加入 1 只（若队列中已有该物种亦不重复添加）。
  - **关闭**：不再跳过已有 25 级同名宠，也不做同物种去重，可将 2 号/3 号重复未满级宠物全部导入练级队列。

### English
- Added a persistent "Skip max-level species & deduplicate" toggle (enabled by default) in the Leveling Queue settings menu to support both workflows:
  - **Enabled (default)**: Bulk importing under-level/rare pets and right-clicking a group, target, or team to enqueue under-level pets automatically skip species already owned at level 25 and deduplicate multiple under-level copies by selecting only the highest-rarity, highest-level copy per species (also skipping species already present in the queue).
  - **Disabled**: Includes all under-level copies regardless of whether a level-25 copy exists and without species deduplication, allowing players to level duplicate pets after finishing their first round.

## 6.2.27

### 中文
- 修复使用「临时队伍」后点击或对话已绑定目标 NPC 的换队与提示问题：自动还原临时修改前备份的原队伍数据，并强制重新按健康优先级装队（1 队健康切 1 队，1 队阵亡且 2 队健康切 2 队，全队阵亡则切回 1 队），在装宠与技能同步完成后依据实际出战状态精准提示「已从临时队伍切换到 X 号队伍」（若未就绪则红字提示「已从临时队伍切换到 X 号队伍 · 尚未就绪」），彻底消除换队提示与实际阵容不符的问题。

### English
- Fixed team switching and notifications when clicking or talking to a bound NPC after using a temporary team: the backed-up original team data is restored before evaluating health priority (loading Team 1 if healthy, Team 2 if Team 1 is dead, or falling back to Team 1 if all teams are dead), and after pet/ability sync completes the addon reports the exact active team and readiness as "Switched from temporary team to Team X" (or red "Switched from temporary team to Team X · not ready yet"), preventing any mismatch between notices and actual loadouts.

## 6.2.26

### 中文
- 优化临时改宠未保存场景下的目标换队体验：临时换入抓宠宠物且未保存时，野外抓宠与非绑定目标期间继续保护临时阵容不被冲掉；回来点击或对话已绑定目标 NPC 时自动放弃临时修改并切回该目标的可用对战队伍。
- 新增全队阵亡回退 1 队与红字提醒：当该目标的所有候选队伍均已阵亡/不可用时，点击或对话该目标 NPC 依然切回 1 号队伍并弹出红色「1 号队伍 · 尚未就绪」提示，方便直接打绷带或施放复活；该逻辑仅在全部候选队伍均无法出战后触发，完全不影响 2 队/3 队正常自动顺延，也不会在后台刷新时反复装队或刷屏提示。

### English
- Improved target switching when returning from unsaved temporary pet swaps (such as wild pet catching): unsaved edits remain protected while battling wild pets or selecting unbound targets, while targeting or talking to a bound NPC automatically discards the temporary edit and loads that target's ready battle team.
- Added an all-teams-dead fallback to Team 1 with a red unready notice: when every candidate team for a bound target is dead or unavailable, clicking or talking to the target still switches back to Team 1 and displays a red "Team 1 · Not Ready" alert for quick bandaging or reviving. This runs only after all normal fallback passes fail, preserving automatic switching to usable Team 2/3+ loadouts and avoiding repeated background re-equip or notice spam.

## 6.2.25

### 中文
- 修复更新日志弹窗卡片过多时超出底边的问题：将过往版本条目归档至「历史更新」滚动区，卡片按正文实际高度自适应排版，并动态计算弹窗高度与滚动区锚点，避免内容溢出框体。
- 新增宠物对战动作条按键反馈：点击或通过快捷键 `1`-`6` 触发技能、换宠、陷阱、待命与投降时，按钮立即播放高亮闪光动画、选中边框高亮与清脆点击音效；换宠界面打开、待命或陷阱被选中时边框持续保持高亮提示。

### English
- Fixed changelog cards overflowing the bottom of the update guide popup by archiving older releases into the scrollable history section, auto-sizing each card to its wrapped text height, and anchoring the scroll area dynamically.
- Added visual and audio press feedback to pet battle action buttons: clicking or pressing hotkeys `1`-`6` for abilities, Swap, Trap, Pass, or Forfeit now triggers a flash pulse, highlighted border, and click sound, with persistent active borders while Swap, Trap, or Pass is selected.

## 6.2.24

### 中文
- 设置面板新增「使用复活宠物切换到1队」全局开关（默认开启），并同步更新目标管理面板文案；施放「复活战斗宠物」时即使当前未选中 NPC 目标，也会自动识别当前队伍所属目标并切回该目标的 1 队。
- 修复战后换队提示与实际不一致的三个问题：`GetBattleReportRoute` 在未选中目标时回退读取当前队伍所属目标路线（避免报出错误分组序号）；`IsCurrentLoadoutHealthyAndReady` 在练级队列无存活宠、经验槽已由非队列存活宠补位时不再误报「尚未就绪」；`PET_BATTLE_CLOSE` 立即执行换队评估并在异步换宠与技能同步完成后播报，避免播报旧队伍状态。

### English
- Added a global "Revive switches to Team 1" toggle (enabled by default) in the Display Settings panel and aligned the Target Routing panel label; casting Revive Battle Pets now returns to Team 1 of the current team's bound route even when no NPC is targeted.
- Fixed three causes of mismatched post-battle team notices: `GetBattleReportRoute` now falls back to `FindRouteContainingTeam` so team sequence numbers match the target route rather than the group index; `IsCurrentLoadoutHealthyAndReady` no longer flags a living fallback filler pet as unready when no living queue pets remain; and `PET_BATTLE_CLOSE` now runs team switching immediately before the delayed status report so notices reflect the actual active team.

## 6.2.23

### 中文
- 修复宠物对战期间数字快捷键（特别是 `6` 键待命）与 OPie 等插件冲突的问题：在 `ApplyBattleHotKeyBinding` 中为对战动作键 `1`-`6` 注册最高优先级覆盖绑定（不覆盖用户自定义战斗脚本热键），退出宠物对战或编辑脚本时自动释放，不影响战外 OPie 等按键。
- 修复宠物对战打开换宠界面（点击 `4` 换宠或当前宠物阵亡强制换宠）时按 `1`、`2`、`3` 无法切换到对应宠物的问题：现在换宠界面开启时按 `1`/`2`/`3` 直接调用 `C_PetBattles.ChangePet(1/2/3)` 切换至对应槽位宠物。

### English
- Fixed pet battle numeric hotkeys (especially key `6` for Pass) conflicting with addons such as OPie: `ApplyBattleHotKeyBinding` now registers priority override bindings for battle keys `1`-`6` during pet battles (preserving any custom auto-battle hotkey) and clears them cleanly on battle exit or when editing scripts.
- Fixed pressing `1`, `2`, or `3` while the pet-selection panel is open (manual swap via `4` or forced swap on pet death) failing to switch pets: keys `1`/`2`/`3` now invoke `C_PetBattles.ChangePet(1/2/3)` directly when selecting a pet.

## 6.2.22

### 中文
- 修复练级队列宠物全部阵亡后，经验槽通过 `GetSlotFallback` 误填入与当前目标队伍（含主力槽位/其他候选队伍）相同物种宠物的问题：在 `RestoreSlotFallback`、`CanTeamFight`、`ApplyTeamData` 与 `IsCurrentLoadoutHealthyAndReady` 中对 `GetSlotFallback` 返回值统一施加 `IsPetReservedByTargetTeams` 过滤，确保经验槽绝不复用本目标任何队伍里的宠物或同物种宠物。

### English
- Fixed leveling slots pulling a duplicate species already used by the current target's teams via `GetSlotFallback` after all queued leveling pets die: applied `IsPetReservedByTargetTeams` filtering to `GetSlotFallback` in `RestoreSlotFallback`, `CanTeamFight`, `ApplyTeamData`, and `IsCurrentLoadoutHealthyAndReady` so leveling slots never reuse pets or species belonging to any team of the same target.

## 6.2.21

### 中文
- 修复 `CompactLayout.lua` 中 `GetSortedPetAbilities` 多返回值被 `and / or` 截断导致 `sortedLevels` 恒为 `nil`、1 级宠物仍显示未学会的 2、3 号技能图标的问题。
- 修复 `FindRandomAvailablePet` 读取不存在的 `cache.allCollected` 导致依赖原生 `GetNumPets()` 筛选结果的问题，改为直接遍历 `cache.entries`（含 `GetOwnedPetIDs()` 补齐），确保队列无存活宠时能稳定选出存活未满级宠物。
- 统一 `CanTeamFight`、`IsCurrentLoadoutHealthyAndReady` 使用 `ns:GetLevelingSlotCount(team) > 0` 判定经验槽状态，同步 `HasHealthyBattleCandidate` 两段评估逻辑，并新增 `/wpteamdebug` 换队诊断命令。

### English
- Fixed `CompactLayout.lua` truncating the multi-return `GetSortedPetAbilities` call via `and / or` (which made `sortedLevels` always `nil` and left unlearned slot 2 and 3 icons visible on low-level pets).
- Fixed `FindRandomAvailablePet` checking a nonexistent `cache.allCollected` field and falling back to filter-sensitive `GetNumPets()`; it now scans `cache.entries` with `C_PetJournal.GetOwnedPetIDs()` fallback.
- Standardized leveling-slot checks in `CanTeamFight` and `IsCurrentLoadoutHealthyAndReady` via `ns:GetLevelingSlotCount(team) > 0`, aligned `HasHealthyBattleCandidate` with two-pass evaluation, and added `/wpteamdebug` for live team-switch diagnostics.

## 6.2.20

### 中文
- 修复低等级宠物尚未学会 2、3 号技能时，对战动作条（`HUD.lua`）与队伍槽位卡片（`CompactLayout.lua`）仍显示未学会技能的问题：对战动作条不再回退读取宠物手册里未解锁的槽位技能 ID，队伍卡片按技能解锁等级自动隐藏未学会技能。
- 修复练级宠物阵亡且队列中无其他存活练级宠物时无法顺延换队/补位的问题：在 `CanTeamFight` 与 `LoadTeamWithFallbackChain` 中新增两段评估——队列无存活宠时优先切换到不依赖练级队列的 2 队；若所有候选队伍均包含经验槽，则自动回退挑选本目标其他队伍之外的存活未满级宠物补位并同步加入队列。

### English
- Fixed low-level pets displaying unlearned slot 2 and 3 abilities on the battle action bar (`HUD.lua`) and team slot cards (`CompactLayout.lua`): removed the `GetPetLoadOutInfo` fallback in the battle HUD so unlearned battle abilities stay hidden, and gated team card ability icons on unlock levels.
- Fixed team switching stalling when the queued leveling pet dies and no living leveling pets remain in the queue: added two-pass evaluation in `CanTeamFight` and `LoadTeamWithFallbackChain` so routes prefer a ready non-leveling Team 2 first, and if all candidate teams have leveling slots, automatically fall back to a living unleveled pet (excluding this target's other teams) and sync it into the queue.

## 6.2.19

### 中文
- 修复同目标从 1 队顺延切换到 2 队后，多切换几次未绑定目标再点击对话目标导致误恢复 1 队、经验槽位置变成与 1 队一致的问题：`LoadTargetTeam` 不再把同路线队伍记作 `teamBeforeTarget`，并在 `GOSSIP_SHOW` 直接命中对话目标时确保加载该目标的可用队伍。
- 修复 2 队经验槽/随机槽补位时误用 1 队宠物的问题：新增 `CollectTargetTeamPets` 与 `IsPetReservedByTargetTeams`，在 `CanTeamFight`、`ApplyTeamData`、`RestoreSlotFallback`、`FillRandomUnleveledPetForSlot`、`ResolveRandomSlots` 及 `IsCurrentLoadoutHealthyAndReady` 中统一排除该目标所有候选队伍（含备用宠）的宠物与物种，且跨队评估时不再沿用上一队非经验槽里的宠物。

### English
- Fixed fallback Team 2 reverting to Team 1 (and showing Team 1's leveling slot layout) after switching targets and talking to the bound NPC: `LoadTargetTeam` no longer records a team from the same route as `teamBeforeTarget`, and `GOSSIP_SHOW` now loads the ready route team whenever `matchedTalkTarget` matches the dialog NPC.
- Fixed leveling and random slot fillers borrowing pets from Team 1 or other teams of the same target: added `CollectTargetTeamPets` and `IsPetReservedByTargetTeams` across `CanTeamFight`, `ApplyTeamData`, `RestoreSlotFallback`, `FillRandomUnleveledPetForSlot`, `ResolveRandomSlots`, and `IsCurrentLoadoutHealthyAndReady`, and prevented `CanTeamFight` from reusing a live pet from another team's non-leveling slot.

## 6.2.16

### 中文
- 普通宠物槽位未设置血量阈值时，默认要求满血，不满血会尝试替换符合条件的宠物。经验槽默认只要求存活，已设置阈值的槽位继续按阈值判断。
- 开启复活回队选项后，成功使用「复活战斗宠物」才恢复当前目标的 1 队原始宠物，冷却就绪提示与回队触发分开处理。
- 修复抓宠队伍被上一次训练师路线替换的问题。仅选中已绑定目标时自动装队，清除目标或切到未绑定目标时恢复之前手动选择的队伍，保留已启用的临时队伍。
- 加快 Rematch 重复同步，跳过内容未变的队伍并合并列表刷新，同时继续同步目标下的队伍顺序。
- 同步简中、繁中和英文设置说明与更新引导。Lua 语法、本地化检查及模拟回归通过，尚未完成游戏内实测。

### English
- Ordinary pet slots now require full health when no health threshold is configured and attempt to replace injured pets with eligible alternatives. Leveling slots accept living pets by default, while configured thresholds continue to apply.
- With the revive-return option enabled, successfully casting Revive Battle Pets restores the selected target's original Team 1 pets. Cooldown-ready notices and team-return triggers are handled separately.
- Fixed capture teams being replaced by a previous trainer's route. Automatic team loading requires a selected bound target. Clearing it or selecting an unbound target restores the previous manual team or preserves an active temporary team.
- Improved repeated Rematch synchronization by skipping unchanged team writes and redundant list refreshes while continuing to synchronize team order for each target.
- Updated settings text and the guide in Simplified Chinese, Traditional Chinese and English. Lua syntax, localization checks and simulated regressions passed. Live gameplay validation remains pending.

## 6.2.12

### 中文
- 更新引导改为纯内容展示，移除条目的点击跳转、箭头及点击完成标记。
- 关闭引导后，当前版本不再自动弹出；更新到新版本后再次提示，侧边栏仍可手动查看更新日志。
- 同步简中、繁中和英文说明。Lua 语法、多语言静态检查、三语言模拟及版本提示模拟检查通过；尚未完成游戏内实测。

### English
- Made update entries informational, removing click navigation, arrows and completion marks.
- Closing the guide dismisses automatic prompts for the current version until the next update. The changelog remains accessible from the sidebar.
- Updated Simplified Chinese, Traditional Chinese and English text. Lua syntax, localization checks, three-locale simulations and version-prompt simulations passed; live gameplay validation remains pending.

## 6.2.11

### 中文
- 修正宠物属性判定，与 BattlePetBreedID v1.44.1 的正式服物种数据及计算规则对齐；修复深渊幼蛇等宠物在“所有宠物”中误标 P/P 的问题，无法确定时显示问号。
- 对战中的己方宠物属性改用图鉴里的原始数据判定。增速等战斗效果仍更新实时数值，但不会把原本 P/P 的属性标签误显示为 S/S。
- 完整模式的队伍技能图标及技能选择菜单标明第 1／第 2 个技能。
- 修复已绑定目标的自动装队路线状态；启用复活就绪回队时，优先恢复 1 队原始宠物。
- 简中、繁中、英文更新引导已同步。Lua 语法、属性算法对照及模拟回归通过；尚未完成游戏内实测。

### English
- Aligned Retail species data and breed calculations with BattlePetBreedID v1.44.1. Fixed incorrect P/P labels in All Pets, including Abyssal Slitherlings; uncertain breeds display a question mark.
- Allied pets in battle now use their original Pet Journal stats for breed labels. Speed buffs still update live numbers without changing a P/P label to S/S.
- Full-mode team ability icons and picker choices now mark the first or second ability in each slot.
- Fixed bound-target auto-loading route state. When the revive-ready return option is enabled, the original Team 1 pets take priority.
- Updated the guide in Simplified Chinese, Traditional Chinese and English. Lua syntax checks, breed parity checks and simulated regressions passed; live gameplay validation remains pending.

## 6.2.8

### 中文
- 查看战术备注窗口新增“新建”“编辑”“保存”按钮，支持修改已有备注、新建备注及清空备注；只有点击保存才写入，取消或关闭不保存。
- 修复空备注编辑区难以点击的问题，没有备注的队伍也可直接输入和保存；普通队伍和目标关联队伍菜单均可打开备注窗口。
- 新增文案与更新引导同步简中、繁中、英文。备注编辑、导入保护、换队提示及双经验槽模拟回归通过，Lua 语法与本地化检查通过；真实游戏内显示仍需确认。

### English
- Added New, Edit and Save actions to the strategy notes viewer. Existing notes can be edited, new notes created, and notes cleared; only Save commits changes, while cancelling or closing discards unsaved edits.
- Fixed the empty editor's clickable area so teams without notes can accept and save text. Notes remain accessible from regular and target-linked team menus.
- Localized new text and guide entries in Simplified Chinese, Traditional Chinese and English. Notes, import protection, team reporting and dual-slot mocked regressions passed, along with Lua syntax and localization checks; live UI validation remains pending.

## 6.2.7

### 中文
- 修复对战中导入队伍后，选中队伍和脚本变化但场上宠物无法切换造成的不匹配：新队伍只保存，当前战斗继续使用原队伍与脚本；覆盖正在对战的队伍需在战后进行，并在写入前检查整批导入。
- 换队提示延后核验实际就绪状态，避免异步装队尚未完成就误报成功；失效的延迟提示会取消。
- 补齐不同物种备用宠物的换宠提示；未就绪的队伍显示准确状态，屏幕与本地聊天内容保持一致。
- 就绪检查增加重复宠物及配置技能校验；战斗锁定时不再更改选中队伍并误报加载成功。
- 新提示和更新引导同步简中、繁中、英文。Lua 语法、本地化及模拟回归通过；真实游戏内完整验证仍待确认。

### English
- Fixed active script/loadout mismatches caused by importing teams during battle. New teams are saved without replacing the active selection or script; overwriting the active team requires leaving battle, with the entire batch checked before writes.
- Delayed switch notices until actual readiness is verified, preventing premature success reports during asynchronous equipping and cancelling stale notices.
- Added different-species backup replacement reports and accurate unready status, with matching toast and local chat messages.
- Added duplicate-pet and configured-ability readiness checks, and prevented selection changes or false load success while switching is blocked.
- Localized new notices and guide entries in Simplified Chinese, Traditional Chinese and English. Lua syntax, localization and mocked regressions passed; full live validation remains pending.

## 6.2.5

### 中文
- 修复原生宠物手册搜索或筛选为空时，练级队列有宠物却显示数量为 0 的问题：队列计数改为按已保存宠物 ID 校验，不再因原生列表为空直接返回 0。
- 图鉴尚未加载完成时保留未解析的队列项目，并在后续访问中重试；宠物信息可用后正常清理满级或重复项目。
- 更新引导同步简中、繁中和英文。Lua 语法、本地化及相关模拟回归检查通过；实际游戏内显示仍需确认。

### English
- Fixed the leveling queue reporting zero despite containing pets when native Pet Journal search or filters return an empty list. Counts now validate saved queue pet IDs instead of immediately returning zero.
- Preserved unresolved queue entries while journal data loads and retried them on later accesses; max-level and duplicate entries are pruned once data is available.
- Updated the guide in Simplified Chinese, Traditional Chinese and English. Lua syntax, localization and relevant mocked regressions passed; live UI validation remains pending.

## 6.2.4

### 中文
- 完整模式与极简模式均显示侧边栏练级队列图标；完整模式点击后打开现有队列抽屉。
- 完整模式及宠物抽屉在空队列时仍保留队列入口，不再因队列为空自动跳回宠物列表，方便导入与筛选。
- 保留已有队列宠物；同步侧边栏打开状态、清空撤销入口及简中、繁中、英文提示。
- Lua 语法、本地化与相关模拟回归检查通过；实际游戏内显示效果仍需确认。

### English
- Made the leveling queue sidebar icon available in both full and minimal modes; full mode opens the existing queue drawer.
- Kept queue tabs accessible when empty and removed automatic switching back to the pet list, allowing imports and filtering.
- Preserved existing queued pets and updated open-state indicators, undo access and Simplified Chinese, Traditional Chinese and English notices.
- Lua syntax, localization and relevant mocked regression checks passed; live UI validation remains pending.

## 6.2.3

### 中文
- 修复经验槽已有升级宠物时不显示「升级队列」的问题：新增 `ns.Leveling:EnsurePetInQueueIfUnleveled`，在 `RestoreSlotFallback`（保留当前健康未满级宠物或自动随机填入）与 `ApplyTeamData`（空队列切队自动填入未满级宠物）时同步将该未满级宠物写入 `manualQueueOrder`，确保练级队列面板与列表正常显示。

### English
- Fixed the Leveling Queue not appearing when a leveling slot already had an unleveled pet: added `ns.Leveling:EnsurePetInQueueIfUnleveled` and wired it into `RestoreSlotFallback` (when retaining or randomly filling an unleveled pet) and `ApplyTeamData` (when empty-queue team loading picks an unleveled pet) so the pet is synced into `manualQueueOrder` and the queue UI displays immediately.

## 6.2.2

### 中文
- 修复经验槽弹出「已填入随机宠物开启练级队列」提示但槽位卡片仍显示为空槽的问题：移除 `CompactLayout` 在 `levelingPaused`（队列为空）时将槽位实际宠物强行置空的逻辑，使已填入的随机宠物或默认宠物正常显示；同时优化 `FillRandomUnleveledPetForSlot` 复用不受暴雪筛选器影响的零分配随机挑选，并在异步装备后自动延迟 0.2 秒刷新界面。

### English
- Fixed the leveling slot card still rendering as empty after showing the "random pet filled" notification: stopped `CompactLayout` from clearing the live `petID` when `levelingPaused` (empty queue) is true, updated `FillRandomUnleveledPetForSlot` to use the filter-independent zero-allocation picker, and added a 0.2s deferred UI refresh after async equipping.

## 6.2.1

### 中文
- 修复暴雪原生「宠物手册」筛选器/搜索框处于过滤状态时，导致插件「所有宠物」列表空白及已拥有宠物误报「没有 / 缺失」的问题：在原生手册未打开时自动恢复全量筛选，并通过不受筛选器影响的 `C_PetJournal.GetOwnedPetIDs()` 兜底补齐全部已拥有宠物。
- 清理 `Engine.lua` 中重复声明的 `local lastScenarioSig`。

### English
- Fixed Blizzard's native Pet Journal filter/search state causing the addon's *All Pets* list to appear empty and owned pets to be falsely flagged as missing: automatically restores unfiltered journal views when the native journal is closed, and backfills all owned pets via filter-independent `C_PetJournal.GetOwnedPetIDs()`.
- Removed a shadowed duplicate `local lastScenarioSig` declaration in `Engine.lua`.

## 6.2

### 中文
- 版本号正式升级至 **6.2**，支持魔兽世界正式服 12.1.7（Interface `120107`）。
- 同步更新插件内「更新引导」三语（简中 / 繁中 / 英文）版本条目，涵盖空队列经验槽血量校验与零分配抽样、原生换宠框完整还原、蓄力释放高亮修复、脚本编辑焦点热键保护、战斗重载回合同步与战斗锁定安全防护。

### English
- Bumped the release version series to **6.2** with Retail WoW 12.1.7 (`Interface 120107`) support.
- Updated the in-game trilingual (zhCN / zhTW / enUS) update guide for 6.2, covering unified empty-queue leveling health checks with zero-allocation sampling, full native pet-selection frame restoration, charge release tracking, script-editor focus hotkey protection, mid-playback reload sync, and combat-lockdown guards.

## 6.1.107

### 中文
- 修复空队列经验槽在就绪校验与实际装备时的血量阈值不一致问题，以及多经验槽场景下未排除已占用宠物的问题。
- 修复切换回暴雪原生界面时换宠选择框未还原锚点、层级及隐藏控件的问题，并为原生刷新钩子补齐启用状态守卫。
- 修复蓄力技能释放轮次重复触发蓄力登记、战斗中编辑脚本输入空格触发覆盖热键、回合动画中重载 `sideRound` 不同步及 `GOSSIP_SHOW` 延迟回调未复查编辑态的问题；清理全局变量泄漏 `lastScenarioSig`。
- 性能优化：空队列随机选宠改为零表分配蓄水池抽样并复用单次评估缓存；缓存换宠面板隐藏列表消除每 0.8 秒重复建表与重排；补充受保护框体战斗锁定守卫与 `PET_BATTLE_CLOSE` 状态清理。

### English
- Unified health-threshold checks between `CanTeamFight` and `ApplyTeamData` for empty-queue leveling slots, and passed reserved-pet exclusions in `IsCurrentLoadoutHealthyAndReady` for multi-leveling-slot teams.
- Restored Blizzard's native `PetSelectionFrame` anchors, strata, textures, and widgets cleanly when switching back to the default UI, and gated the `PetBattlePetSelectionFrame_Update` skin hook on `ns._battleUISuppressed`.
- Fixed charge-ability re-arming during release turns, script-editor focus hotkey overrides, mid-playback reload `sideRound` drift, delayed gossip edit-state rechecks, and an undeclared global `lastScenarioSig`.
- Performance & safety: switched empty-queue random pet selection to zero-allocation reservoir sampling with per-evaluation stat caching, cached pet-selection hide lists to eliminate recurring 0.8s table allocations, and added combat-lockdown protected-frame guards plus `PET_BATTLE_CLOSE` cleanup.

## 6.1.106

### 中文
- 新增魔兽世界正式服 12.1.7（Interface 120107）及 12.1.5（120105）的加载声明，保留已有版本声明。
- 核对固定版本宠物对战 UI 源码与相关生成式 API 文档；本次未改动宠物对战、双经验槽或自动对话逻辑。
- 更新引导同步简中、繁中和英文。Lua 语法、本地化及相关模拟回归检查通过；尚未完成 12.1.7 游戏内实测。

### English
- Added Retail WoW 12.1.7 (Interface 120107) and 12.1.5 (120105) load declarations while retaining existing declarations.
- Checked pinned pet battle UI sources and relevant generated API documentation. Pet battle, dual leveling-slot and auto-gossip logic remain unchanged in this update.
- Updated the guide in Simplified Chinese, Traditional Chinese and English. Lua syntax, localization and relevant mocked regressions passed; live 12.1.7 testing remains pending.

## 6.1.105

### 中文
- 新增双经验槽：可在槽位右键设置或队伍构建窗口中分别开启两个经验槽，最多两个。
- 两个经验槽按练级队列分配不同的存活宠物，并避开普通槽位已使用的宠物；队列非空但可用宠物不足时显示未就绪。
- 支持两个经验槽的保存、独立取消、槽位交换、默认宠物恢复及队伍导入导出，兼容已有单经验槽队伍。
- 新增设置及提示同步简中、繁中、英文。模拟回归、多语言及 Lua 语法检查通过；真实游戏内战后补位和三语言排版仍待验证。

### English
- Added support for up to two leveling slots, configured independently through slot context menus or the team builder.
- Each leveling slot receives a different living queued pet, excluding pets used by ordinary slots. Teams are marked unready when a non-empty queue lacks enough eligible pets.
- Added two-slot persistence, independent toggling, slot swapping, per-slot fallback pets, and team import/export support while preserving compatibility with existing single-slot teams.
- Localized new settings and notices in Simplified Chinese, Traditional Chinese and English. Mocked regression, localization and Lua syntax checks passed; live post-battle behavior and three-language layouts remain unverified.

## 6.1.104

### 中文
- 将战斗备用宠物头像的属性文字移至血条下方，保留间距，避免文字与血条重叠。
- 属性文字按完整血条背景居中，避免随当前血量变化而偏移。
- 更新引导同步简体中文、繁体中文和英文。

### English
- Moved reserve pet breed labels below their health bars with spacing to prevent overlap.
- Centered the labels beneath the full health bar background so they remain stable as health changes.
- Updated the in-game guide in Simplified Chinese, Traditional Chinese and English.

## 6.1.103

### 中文
- 补齐“同类宠物”的繁体中文精确译文。
- 将可有属性提示统一到语言表，同步维护简中、繁中和英文。
- 精简备用宠物按钮英文，降低固定宽度按钮文字拥挤风险。
- 已检查繁中、英文各 992 个精确键及 485 处字面量翻译调用，三语言模拟、语法及相关回归检查通过；三语言实际游戏内排版尚待验证。

### English
- Added the missing exact Traditional Chinese translation for similar pets.
- Centralized possible-breed text in the locale dictionary for Simplified Chinese, Traditional Chinese and English.
- Shortened the English backup-pet button label to reduce crowding.
- Validated 992 exact keys per translated language and 485 literal translation calls. Three-locale simulations, syntax checks and relevant regressions passed; in-game layout across all three languages remains unverified.

## 6.1.102

### 中文
- 战斗宠物悬浮提示新增该物种可有的属性种数和完整属性列表（如 B/B、S/S）；未收录的物种显示暂无数据。
- 调整当前属性文字位置，使其显示在宠物名称下方，避免与头像下方的收集数量重叠。
- 重置筛选时同时清空对应搜索框的查找内容，支持完整与极简模式。

### English
- Battle pet tooltips now show the species' possible breed count and full breed list, such as B/B and S/S. Unknown species display no data.
- Moved the current breed below the visible pet name to avoid overlapping collection counts beneath the portrait.
- Resetting filters also clears the matching search box in full and minimal modes.

## 6.1.98

### 中文
- 修正分组、目标和队伍批量加入练级队列的筛选：按队伍槽位物种加入其所有未满级宠物，该物种已有 25 级宠物时跳过，并自动去重。
- “导入未满级宠物”和“导入未满级稀有宠物”等批量入口同样跳过已有 25 级宠物的物种。
- 保留手动指定单只宠物入队的能力，不自动清空现有队列；更新游戏内引导说明。

### English
- Fixed bulk leveling queue selection for groups, targets and teams: add all under-level pets of each team slot species, skip species already owned at level 25, and avoid duplicate queue entries.
- Bulk imports, including under-level and rare under-level pet imports, also skip species already owned at level 25.
- Explicit manual additions remain available, existing queues are preserved, and the in-game update guide describes the revised behavior.

## 6.1.96

### 中文
- 修复升级队列为空时经验槽被清空并提示未就绪的问题：当练级队列没有需要升级的宠物且无可用默认宠物时，经验槽现在会自动从图鉴中随机填入一只存活可对战宠物（优先未满级宠物，全部满级时随机填入 25 级健康宠物），并在已有健康宠物时稳定保留不乱换。

### English
- Fixed leveling slots being cleared and marked unready when the leveling queue is empty: if no queued pet or healthy fallback is available, the leveling slot now automatically fills a random living battle pet from your journal (preferring pets under level 25, or any healthy level 25 pet if all are maxed) and preserves it while healthy.

## 6.1.95

### 中文
- 补全繁中（`zhTW`）与英文（`enUS`）缺失的精确本地化键值（队伍数量汇总、放生宠物确认弹窗），全插件 `T()`/`TF()` 翻译覆盖率达到 100%。
- 进一步优化 3D 宠物悬停卡片流畅度：新增技能信息静态缓存（消除每次渲染重复查询 API），并将 3D 模型异步加载升级为 60ms 令牌防抖机制，杜绝快速划过时连续加载模型造成的抽帧。

### English
- Completed the remaining exact `zhTW` and `enUS` locale keys (team count summaries and pet release confirmation prompt), reaching 100% `T()`/`TF()` localization coverage across the addon.
- Further smoothed 3D pet card hover performance by caching ability metadata (eliminating repeated `C_PetJournal.GetPetAbilityInfo` calls per hover) and upgrading asynchronous 3D model loading to a 60ms token-debounced trigger to prevent micro-stutters during rapid mouse sweeps.

## 6.1.94

### 中文
- 分组、目标和队伍右键菜单均支持批量加入未满级宠物到练级队列，自动跳过已满级宠物并去重。
- 队伍宠物槽位可搜索同名宠物；手动替换宠物保留槽位已选择的可用技能。
- 修正宠物查找相关队伍，支持匹配备用宠物；支持查看导入的战术备注及队伍未就绪原因。
- 修正关闭血量保护后仍要求满血导致队伍未就绪的问题。
- 复活与换队提示移至屏幕上方，显示设置可分别关闭；修正假死等状态触发重复复活提示。
- 新建队伍放入未满级宠物保持普通槽位，仅通过右键手动设为经验槽。

### English
- Group, target and team context menus can queue under-level pets in bulk, skipping max-level pets and duplicates.
- Find same-species pets from team slots; manual replacements retain the slot's selected abilities when available.
- Fixed related-team searches, including backup species; added imported strategy notes and explanations for teams that are not ready.
- Fixed teams incorrectly requiring full health when health protection is disabled.
- Moved revive and team notices higher on screen, added separate display toggles, and prevented repeated revive alerts from usability changes such as Feign Death.
- Under-level pets added to new teams remain in ordinary slots; enable a leveling slot explicitly with its right-click menu.

## 6.1.91

### 中文
- 宠物右键菜单新增装入笼中选项；可在宠物悬浮详情中查看该种宠物的已收藏数量与上限。
- 点击新宠物收集提示可打开宠物列表并定位对应宠物。
- 自动更新引导仅显示本次更新，过去的内容可在侧边栏更新日志中查看。
- 极简模式的宠物列表和练级队列新增筛选按钮，装笼选项调整到召唤下方。

### English
- Added a cage option to the pet context menu and collection counts to pet tooltips.
- Click a new-pet collection alert to open the pet list and locate the pet.
- The automatic update guide shows current changes; previous updates remain available in the sidebar log.
- Added filter buttons to the Minimal-mode pet list and leveling queue, and placed the cage option below Summon.

## 6.1.87

### 中文
- 为队伍的每个宠物槽位配置有序备用宠物及各自技能；优先使用符合血量要求的同种宠物，再按备用顺序选择。血量换宠仅在战斗结束后进行。
- 自动保存血量换宠设置；复活宠物冷却就绪时可切回 1 队及保存的原始宠物。
- 宠物搜索支持使用中英文逗号组合多个条件，例如“增压，召唤闪电”。
- 新增更新引导，点击条目可进入相关功能；完整和极简模式侧边栏均可打开更新日志。
- 优化目标窗口与宠物悬浮卡，减少打开和快速划过宠物时的额外工作，并调整显示设置的间距。

### English
- Configure ordered backup pets and abilities for each team slot. Eligible duplicates of the same species are prioritized; health-based replacements happen after battle.
- Save health thresholds immediately and optionally restore team 1 and its saved original pets when Revive Battle Pets becomes ready.
- Combine pet search terms with Chinese or English commas, such as “Supercharge, Call Lightning”.
- Added an update guide with links to related features and a sidebar entry in both Full and Minimal modes.
- Reduced extra work in the target window and when moving across pet tooltips, and tightened display-settings spacing.

## 6.1.71

### 中文
- 修复宠物对战中重载（`/reload`）后无法继续按脚本释放技能的问题。
- 优化换宠选择界面：移除多余木框、头像框、血条与暗色遮罩，仅保留纯净的 3D 宠物模型并在阵亡模型上显示红色死亡 X 图标。
- 调整战斗监控面板角色经验条高度（增加 2 像素）并将边框改为 50% 灰色。

### English
- Fixed script execution failing to resume after `/reload` during pet battles.
- Streamlined the pet selection strip by removing extra frames, icons, health bars, and dark overlays, leaving only clean 3D pet models with a standalone red X icon on dead pets.
- Increased the battle monitor player XP bar height by 2px and updated its border color to 50% gray.

## 6.1.50

### 中文
- 显示 HUB 时，隐藏按钮带有“隐藏界面”文字。隐藏后，恢复提示在图标上方显示两秒。
- 放大恢复图标，将它移至屏幕右下侧并提升显示层级，避开原生对战操作区。

### English
- Added a Hide HUB label to the button. After hiding the HUB, the restore hint stays above the icon for two seconds.
- Enlarged the restore icon and moved it to a higher layer near the lower right, away from the default battle controls.

## 6.1.49

### 中文
- 隐藏 HUB 后仅保留图标，并在图标上方短暂显示“点击图标显示 HUB”提示。
- HUB 底部的执行脚本、编辑脚本和快捷键按钮按可用宽度等宽排列，缩放控件与按钮间距统一。

### English
- When the HUB is hidden, only its icon remains; a brief “Click the icon to show the HUB” hint appears above it.
- The execute, edit script, and hotkey buttons share the available bottom-row width equally, with consistent spacing around the scale controls.

## 6.1.48

### 中文
- 缩小目标队伍宠物悬浮卡，合并等级、品质、品种、宠物类型和战斗属性，减少空白。
- 每个 GitHub Release 都从本文件读取对应版本的中英文更新说明。

### English
- Reduced target-team pet tooltip size by combining level, quality, breed, pet type, and battle stats into compact rows.
- GitHub Releases now include the Chinese and English notes for each version from this changelog.
