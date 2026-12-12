local _, ns = ...
local SearchFilter = {}
ns.SearchFilter = SearchFilter

-- Ordered once for saved defaults, reset, badge, tooltip and cache signatures.
-- Only pet categories support both legacy scalar values and checkbox sets.
local petRules = {
    { key = "keyword", default = "", label = "搜索内容" },
    { key = "showCollected", default = true, label = "隐藏已收集宠物" },
    { key = "showUncollected", default = false, label = "显示未收集宠物" },
    { key = "onlyFav", default = false, label = "仅显示收藏宠物" },
    { key = "petType", default = -1, multi = true, label = "宠物类型" },
    { key = "strongVs", default = -1, multi = true, label = "重击对方 (+50%)" },
    { key = "toughVs", default = -1, multi = true, label = "被对方轻击 (-33%)" },
    { key = "source", default = -1, multi = true, label = "获取来源" },
    { key = "expansion", default = -1, multi = true, label = "资料片" },
    { key = "rarity", default = -1, multi = true, label = "品质" },
    { key = "levelType", default = "ALL", label = "宠物等级" },
    { key = "marker", default = -1, multi = true, label = "宠物标签" },
    { key = "healthMode", default = "ALL", label = "生命状态" },
    { key = "onlyInTeam", default = false, label = "仅显示已编队宠物" },
    { key = "onlyTradable", default = false, label = "仅显示可装笼宠物" },
    { key = "hasNotes", default = false, label = "带有自定义备注的宠物" },
    { key = "scriptFilter", default = "NONE", label = "脚本条件" },
    { key = "sortBy", default = "DEFAULT", label = "排序方式" },
    { key = "similarSpecies", label = "查找相似宠物" },
    { key = "movesetSpecies", label = "查找相同技能组" },
}
local queueRules = {
    { key = "keyword", default = "", label = "搜索内容" },
    { key = "levelRange", default = "ALL", label = "宠物等级" },
    { key = "rarity", default = -1, label = "最低品质" },
    { key = "petType", default = -1, label = "宠物类型" },
    { key = "onlyFav", default = false, label = "仅显示收藏宠物" },
    { key = "skipDead", default = true, label = "阵亡宠物不后置" },
}

local multiSelect = {}
for _, rule in ipairs(petRules) do
    if rule.multi then multiSelect[rule.key] = true end
end

function SearchFilter:IsMultiSelect(key)
    return multiSelect[key] == true
end

function SearchFilter:ApplyDefaults(isQueue, state)
    state = state or {}
    for _, rule in ipairs(isQueue and queueRules or petRules) do
        state[rule.key] = rule.default
    end
    if isQueue then state.minLv, state.maxLv = nil, nil end
    return state
end

function SearchFilter:GetQueueState()
    local state = (ns.db and type(ns.db.queueFilterState) == "table") and ns.db.queueFilterState or ns.queueFilterState
    -- Old saved filters are ignored and cleared, but breed labels remain visible.
    state.breed = nil
    ns.queueFilterState = state
    return state
end

function SearchFilter:GetPetState()
    local state = (ns.db and type(ns.db.petFilterState) == "table") and ns.db.petFilterState or ns.petFilterState
    state.breed = nil
    if state.scriptFilter == "SPEED300" or state.scriptFilter == "POWER300" or state.scriptFilter == "HEALTH1500" then
        state.scriptFilter = "NONE"
    end
    ns.petFilterState = state
    return state
end

-- Pet-list categories accept legacy scalar saves and new sets of checked values.
-- An empty selection means unrestricted; choices in one category are ORed.
function SearchFilter:IsPetFilterSelectionActive(selection)
    if type(selection) == "table" then
        for _, checked in pairs(selection) do
            if checked then return true end
        end
        return false
    end
    return selection ~= nil and selection ~= -1
end

function SearchFilter:IsPetFilterOptionSelected(selection, value)
    if value == -1 then return not self:IsPetFilterSelectionActive(selection) end
    if type(selection) == "table" then return selection[value] == true end
    return selection == value
end

function SearchFilter:TogglePetFilterOption(state, key, value)
    if value == -1 then state[key] = -1; return end
    local old = state[key]
    local selected = {}
    if type(old) == "table" then
        for option, checked in pairs(old) do
            if checked then selected[option] = true end
        end
    elseif old ~= nil and old ~= -1 then
        selected[old] = true
    end
    selected[value] = not selected[value] or nil
    state[key] = next(selected) and selected or -1
end

function SearchFilter:MatchPetFilterSelection(selection, value, matcher)
    if not self:IsPetFilterSelectionActive(selection) then return true end
    if type(selection) ~= "table" then
        if matcher then return matcher(self, value, selection) end
        return value == selection
    end
    if not matcher then return selection[value] == true end
    for option, checked in pairs(selection) do
        if checked and matcher(self, value, option) then return true end
    end
    return false
end

-- Old presets and custom bounds can coexist. Apply their intersection.
local ranges = { LV1_10 = {1, 10}, LV11_20 = {11, 20}, LV21_24 = {21, 24} }
function SearchFilter:QueueLevelBounds(state)
    local range = ranges[state.levelRange]
    local lo, hi = state.minLv or 1, state.maxLv or 25
    if range then return math.max(lo, range[1]), math.min(hi, range[2]) end
    return lo, hi
end

local function RuleValue(rule, state, query)
    if rule.key == "keyword" and query ~= nil then return query end
    local value = state[rule.key]
    if value == nil then return rule.default end
    return value
end

-- Only a hover needs the ordered list. Refreshing the counter allocates no tables.
function SearchFilter:CountActive(isQueue, query, details)
    local state = isQueue and self:GetQueueState() or self:GetPetState()
    local count = 0
    for _, rule in ipairs(isQueue and queueRules or petRules) do
        local value = RuleValue(rule, state, query)
        local active = value ~= rule.default
        if rule.multi then
            active = self:IsPetFilterSelectionActive(value)
        elseif rule.key == "keyword" then
            active = strtrim(value) ~= ""
        elseif rule.key == "levelRange" then
            local lo, hi = self:QueueLevelBounds(state)
            active = lo > 1 or hi < 25
        end
        if active then
            count = count + 1
            if details then details[count] = rule end
        end
    end
    return count
end

function SearchFilter:GetActivePetFilterCount(query)
    return self:CountActive(false, query)
end

function SearchFilter:GetActiveQueueFilterCount(query)
    return self:CountActive(true, query)
end

function SearchFilter:IsPetFilterActive(query)
    return self:GetActivePetFilterCount(query) > 0
end

function SearchFilter:IsQueueFilterActive(query)
    return self:GetActiveQueueFilterCount(query) > 0
end

local signatureParts = {}
function SearchFilter:Signature(isQueue, state, query)
    local rules = isQueue and queueRules or petRules
    for i, rule in ipairs(rules) do
        local value = RuleValue(rule, state, query)
        if rule.multi and type(value) == "table" then
            -- Distinguish a checked set (e.g. {1,2}) from a legacy scalar (3).
            local bits = 0
            for option, checked in pairs(value) do
                if checked and type(option) == "number" and option >= 1 and option <= 32 then
                    bits = bits + 2 ^ (option - 1)
                end
            end
            signatureParts[i] = "set" .. bits
        elseif rule.key == "levelRange" then
            local lo, hi = self:QueueLevelBounds(state)
            signatureParts[i] = lo .. "-" .. hi
        else
            signatureParts[i] = tostring(value)
        end
    end
    local n = #rules
    if isQueue then
        n = n + 1
        signatureParts[n] = ns.db.settings.levelingRule or "MANUAL"
    end
    return table.concat(signatureParts, "\031", 1, n)
end
