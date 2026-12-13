local ADDON_NAME, ns = ...

ns.Leveling     = {}
ns.AutoRouting  = {}
ns.ScriptEngine = {}
ns.BattleStats  = {
    sessionStartTime   = GetTime(),
    battlesCount       = 0,
    lastPlayerXP       = 0,
    lastPlayerMaxXP    = 1,
    lastPlayerLevel    = 1,
    lastBattlePlayerXP = 0,
    totalPlayerXP      = 0,
    lastBattleDuration = 0,
    battleStartTime    = 0,
}

-- 弱引用表记录队伍脚本技能同步状态，绝不污染 SavedVariables 磁盘存档
local syncedScriptByTeam = setmetatable({}, { __mode = "k" })

-- 技能静态元数据缓存（避免搜索筛选与光环判定时重复查询 C API）
local journalAbilityCache = {}
local battleAbilityCache  = {}

local function GetCachedJournalAbility(abilityID)
    local info = journalAbilityCache[abilityID]
    if info then return info.name, info.nameLower, info.petType, info.noHints end
    local abName, _, abPetType, noHints = C_PetJournal.GetPetAbilityInfo(abilityID)
    if abName then
        info = {
            name      = abName,
            nameLower = strlower(abName),
            petType   = abPetType,
            noHints   = noHints,
        }
        journalAbilityCache[abilityID] = info
        return info.name, info.nameLower, info.petType, info.noHints
    end
    return nil, nil, abPetType, noHints
end

local function GetCachedBattleAbility(abilityID)
    local info = battleAbilityCache[abilityID]
    if info then return info.name, info.nameLower, info.icon, info.petType, info.noHints end
    if C_PetBattles and C_PetBattles.GetAbilityInfoByID then
        local _, name, icon, _, _, _, petType, noHints = C_PetBattles.GetAbilityInfoByID(abilityID)
        if name then
            info = {
                name      = name,
                nameLower = strlower(name),
                icon      = icon,
                petType   = petType,
                noHints   = noHints,
            }
            battleAbilityCache[abilityID] = info
            return info.name, info.nameLower, info.icon, info.petType, info.noHints
        end
    end
    return nil, nil, nil, nil, nil
end

-- 检测是否处于禁止宠物对战的常规副本（五人本/大秘境/团本/战场/竞技场），用于后台自动休眠
local function IsInRestrictedCombatInstance()
    if not IsInInstance then return false end
    local inInst, instType = IsInInstance()
    if not inInst then return false end
    return instType == "party" or instType == "raid" or instType == "pvp" or instType == "arena"
end

function ns:IsSecretValue(val)
    if val == nil then return false end
    if issecretvalue and issecretvalue(val) then return true end
    if canaccessvalue and not canaccessvalue(val) then return true end
    return false
end

local REVIVE_PETS_SPELL_ID = 125439 -- 复活战斗宠物技能 ID

function ns:GetRevivePetCooldownRemain()
    local start, duration = 0, 0
    if C_Spell and C_Spell.GetSpellCooldown then
        local cdInfo = C_Spell.GetSpellCooldown(REVIVE_PETS_SPELL_ID)
        if cdInfo and not self:IsSecretValue(cdInfo.startTime) and not self:IsSecretValue(cdInfo.duration) then
            start = cdInfo.startTime or 0
            duration = cdInfo.duration or 0
        end
    elseif GetSpellCooldown then
        local s, d = GetSpellCooldown(REVIVE_PETS_SPELL_ID)
        if not self:IsSecretValue(s) and not self:IsSecretValue(d) then
            start, duration = s or 0, d or 0
        end
    end
    if not start or start == 0 or not duration or duration <= 1.5 then
        return 0
    end
    return math.max(0, (start + duration) - GetTime())
end

function ns:IsRevivePetCooldownReady()
    if self:GetRevivePetCooldownRemain() > 0 then
        return false
    end
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, usable = pcall(C_Spell.IsSpellUsable, REVIVE_PETS_SPELL_ID)
        if ok and not self:IsSecretValue(usable) and usable == false then
            return false
        end
    end
    return true
end

-- Load-time dependencies only. EventDispatcher releases the table after binding locals.
ns._engineParts = {}
ns._engineParts.GetCachedJournalAbility = GetCachedJournalAbility
ns._engineParts.GetCachedBattleAbility = GetCachedBattleAbility
ns._engineParts.IsInRestrictedCombatInstance = IsInRestrictedCombatInstance
ns._engineParts.REVIVE_PETS_SPELL_ID = REVIVE_PETS_SPELL_ID
ns._engineParts.syncedScriptByTeam = syncedScriptByTeam
