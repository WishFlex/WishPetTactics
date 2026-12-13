local ADDON_NAME, ns = ...
local GetCachedJournalAbility = ns._engineParts.GetCachedJournalAbility
local GetCachedBattleAbility = ns._engineParts.GetCachedBattleAbility

-- ==================== 5. 战斗脚本语法校验器与预编译执行引擎（完整支持 & / | 逻辑与零分配执行） ====================
ns.ScriptEngine.logs           = {}
ns.ScriptEngine.isPaused       = false
ns.ScriptEngine.currentRound   = 1
ns.ScriptEngine.lastCompletedRound = 0
ns.ScriptEngine.ignoredRoundEvents = 0
ns.ScriptEngine.lastLogKey     = ""
ns.ScriptEngine._lastExecTime  = 0
ns.ScriptEngine.sideRound      = { [1] = 1, [2] = 1 }
ns.ScriptEngine.lastActiveSlot = { [1] = 1, [2] = 1 }
ns.ScriptEngine.swappedInRound = { [1] = false, [2] = false }
ns.ScriptEngine.playedSlots    = { [1] = {}, [2] = {} }

local VALID_CONDITION_ROOTS = {
    ["self"]      = true,
    ["ally"]      = true,
    ["enemy"]     = true,
    ["weather"]   = true,
    ["round"]     = true,
    ["hp"]        = true,
    ["hpp"]       = true,
    ["trap"]      = true,
    ["collected"] = true,
    ["true"]      = true,
    ["false"]     = true,
}

local BARE_PET_PROPS = {
    ["hp"] = true, ["hpp"] = true, ["active"] = true, ["dead"] = true, ["alive"] = true,
    ["aura"] = true, ["buff"] = true, ["debuff"] = true, ["speed"] = true,
    ["power"] = true, ["level"] = true, ["quality"] = true, ["ability"] = true,
    ["count"] = true, ["id"] = true, ["type"] = true, ["exists"] = true,
    ["is"] = true, ["played"] = true,
}

local PET_TYPE_MAP = {
    ["1"] = 1, ["人型"] = 1, ["人形"] = 1, ["humanoid"] = 1,
    ["2"] = 2, ["龙类"] = 2, ["龙"] = 2, ["龍類"] = 2, ["龍"] = 2, ["dragonkin"] = 2, ["dragon"] = 2,
    ["3"] = 3, ["飞行"] = 3, ["飛行"] = 3, ["flying"] = 3,
    ["4"] = 4, ["亡灵"] = 4, ["亡靈"] = 4, ["不死族"] = 4, ["undead"] = 4,
    ["5"] = 5, ["小动物"] = 5, ["小動物"] = 5, ["critter"] = 5,
    ["6"] = 6, ["魔法"] = 6, ["magic"] = 6, ["magical"] = 6,
    ["7"] = 7, ["元素"] = 7, ["elemental"] = 7,
    ["8"] = 8, ["野兽"] = 8, ["野獸"] = 8, ["beast"] = 8,
    ["9"] = 9, ["水栖"] = 9, ["水棲"] = 9, ["aquatic"] = 9, ["water"] = 9,
    ["10"] = 10, ["机械"] = 10, ["機械"] = 10, ["mechanical"] = 10,
}
for i = 1, 10 do
    local locTypeName = _G["BATTLE_PET_NAME_" .. i]
    if type(locTypeName) == "string" and locTypeName ~= "" then
        PET_TYPE_MAP[strlower(locTypeName)] = i
    end
end

local QUALITY_MAP = {
    ["1"] = 1, ["弱小"] = 1, ["粗糙"] = 1, ["poor"] = 1,
    ["2"] = 2, ["普通"] = 2, ["common"] = 2,
    ["3"] = 3, ["优秀"] = 3, ["優秀"] = 3, ["uncommon"] = 3,
    ["4"] = 4, ["精良"] = 4, ["稀有"] = 4, ["rare"] = 4,
    ["5"] = 5, ["史诗"] = 5, ["史詩"] = 5, ["epic"] = 5,
    ["6"] = 6, ["传奇"] = 6, ["传说"] = 6, ["傳奇"] = 6, ["傳說"] = 6, ["legendary"] = 6,
}
for i = 1, 6 do
    local locQualName = _G["BATTLE_PET_BREED_QUALITY" .. i]
    if type(locQualName) == "string" and locQualName ~= "" then
        QUALITY_MAP[strlower(locQualName)] = i
    end
end

local function ParseTokenToNum(token, customMap)
    token = strtrim(token or "")
    if token == "" then return nil end
    local n = tonumber(token)
    if n then return n end
    local low = strlower(token)
    if customMap and customMap[low] then return customMap[low] end
    if PET_TYPE_MAP[low] then return PET_TYPE_MAP[low] end
    if QUALITY_MAP[low] then return QUALITY_MAP[low] end
    return nil
end

local function IsValidComparisonValueList(str)
    if not str or str == "" then return false end
    local hasToken = false
    for token in string.gmatch(str, "[^,]+") do
        token = strtrim(token)
        if token == "" or not ParseTokenToNum(token) then
            return false
        end
        hasToken = true
    end
    return hasToken
end

local function EvalNumericComparison(actualVal, op, rhsStr, customMap)
    if actualVal == nil or not op or not rhsStr then return false end
    rhsStr = strtrim(rhsStr)

    if op == "~" or ((op == "=" or op == "==") and string.find(rhsStr, ",", 1, true)) then
        for token in string.gmatch(rhsStr, "[^,]+") do
            local v = ParseTokenToNum(token, customMap)
            if v and actualVal == v then
                return true
            end
        end
        return false
    elseif op == "!~" or op == "~=" or op == "!=" then
        if op == "!~" or string.find(rhsStr, ",", 1, true) then
            for token in string.gmatch(rhsStr, "[^,]+") do
                local v = ParseTokenToNum(token, customMap)
                if v and actualVal == v then
                    return false
                end
            end
            return true
        end
        local v = ParseTokenToNum(rhsStr, customMap)
        return v ~= nil and (actualVal ~= v)
    end

    local v = ParseTokenToNum(rhsStr, customMap)
    if not v then return false end
    if op == "=" or op == "==" then return actualVal == v
    elseif op == "<" then return actualVal < v
    elseif op == "<=" then return actualVal <= v
    elseif op == ">" then return actualVal > v
    elseif op == ">=" then return actualVal >= v
    end
    return false
end

local function CheckBalancedDelimiters(str)
    local pDepth, bDepth = 0, 0
    for i = 1, #str do
        local c = string.sub(str, i, i)
        if c == "(" then
            pDepth = pDepth + 1
        elseif c == ")" then
            pDepth = pDepth - 1
            if pDepth < 0 then return false, ns:T("存在多余的右括号 ')'") end
        elseif c == "[" then
            bDepth = bDepth + 1
        elseif c == "]" then
            bDepth = bDepth - 1
            if bDepth < 0 then return false, ns:T("存在多余的右中括号 '[]'") end
        end
    end
    if pDepth ~= 0 then return false, ns:T("括号 '()' 未闭合") end
    if bDepth ~= 0 then return false, ns:T("条件中括号 '[]' 未闭合") end
    return true
end

local function ValidateConditionExpression(condExpr)
    condExpr = strtrim(condExpr or "")
    if condExpr == "" then
        return false, ns:T("条件表达式不能为空")
    end

    local okDelim, delimErr = CheckBalancedDelimiters(condExpr)
    if not okDelim then return false, delimErr end

    local normalized = string.gsub(condExpr, "%s+[aA][nN][dD]%s+", "&")
    normalized = string.gsub(normalized, "%s+[oO][rR]%s+", "|")
    normalized = string.gsub(normalized, "|", "&")

    -- Preserve empty operands: gmatch("[^&]+") silently accepts "& true"
    -- and "true && false", which the executor would then partly ignore.
    for part in string.gmatch(normalized .. "&", "(.-)&") do
        local single = strtrim(part)
        if single == "" then
            return false, ns:T("逻辑连接符前后缺少条件")
        end
        while true do
            if string.sub(single, 1, 1) == "!" then
                single = strtrim(string.sub(single, 2))
            elseif string.find(single, "^[nN][oO][tT]%s+") then
                single = strtrim(string.gsub(single, "^[nN][oO][tT]%s+", ""))
            else
                break
            end
        end

        if single == "" then
            return false, ns:T("逻辑取反 '!' 或 'not' 后缺少条件内容")
        end

        local lhs, op, rhs = string.match(single, "^(.-)%s*([=~<>!]+)%s*(.*)$")
        if op then
            if op ~= "=" and op ~= "==" and op ~= "~" and op ~= "!~" and op ~= "~=" and op ~= "!=" and op ~= "<" and op ~= "<=" and op ~= ">" and op ~= ">=" then
                return false, string.format(ns:T("无效的比较运算符 '%s'"), op)
            end
            if not rhs or strtrim(rhs) == "" then
                return false, string.format(ns:T("比较运算符 '%s' 右侧缺少数值"), op)
            end
            rhs = strtrim(rhs)
            if not IsValidComparisonValueList(rhs) and rhs ~= "true" and rhs ~= "false" then
                return false, string.format(ns:T("条件比较值 '%s' 必须是数字、列表或有效的属性/品质名"), rhs)
            end
            single = strtrim(lhs)
        end

        local rootWord = string.match(single, "^([a-zA-Z_]+)")
        if not rootWord then
            return false, string.format(ns:T("无法识别的条件表达式 '%s'"), single)
        end
        rootWord = strlower(rootWord)

        if BARE_PET_PROPS[rootWord] and not string.find(single, "^hp%.diff") and not string.find(single, "^hpp%.diff") then
            return false, string.format(ns:T("条件 '%s' 缺少目标前缀，请改为 self.%s 或 enemy.%s"), single, single, single)
        end

        if not VALID_CONDITION_ROOTS[rootWord] then
            return false, string.format(ns:T("未知的条件关键字 '%s'"), rootWord)
        end

        local petSlotArg = string.match(single, "^[a-zA-Z_]+%(([^%)]*)%)")
        if (rootWord == "self" or rootWord == "ally" or rootWord == "enemy") and petSlotArg then
            petSlotArg = strtrim(petSlotArg)
            if petSlotArg == "" then
                return false, string.format(ns:T("'%s()' 括号内缺少宠物槽位 (#1~#3) 或宠物名称/ID"), rootWord)
            end
            local hashSlot = string.match(petSlotArg, "^#(%d+)$")
            if hashSlot then
                local slotNum = tonumber(hashSlot)
                if not slotNum or slotNum < 1 or slotNum > 3 then
                    return false, string.format(ns:T("宠物槽位 '#%s' 超出范围，仅支持 #1、#2 或 #3"), hashSlot)
                end
            end
        elseif (rootWord == "weather" or string.find(single, "%.aura%(") or string.find(single, "%.buff%(") or string.find(single, "%.debuff%(") or string.find(single, "%.ability%(") or string.find(single, "%.is%(")) then
            local emptyCall = string.match(single, "%(%s*%)")
            if emptyCall then
                return false, string.format(ns:T("条件 '%s' 的括号内缺少名称或 ID 参数"), single)
            end
        end
    end

    return true
end

local function ExtractIfCondition(line, keyword)
    local patternPrefix = "^" .. keyword
    local body = string.match(line, patternPrefix .. "%s+(.+)%s+[tT][hH][eE][nN]$")
        or string.match(line, patternPrefix .. "%s*%((.+)%)%s*[tT][hH][eE][nN]$")
        or string.match(line, patternPrefix .. "%s*%[(.+)%]%s*[tT][hH][eE][nN]?$")
        or string.match(line, patternPrefix .. "%s*%((.+)%)$")
        or string.match(line, patternPrefix .. "%s+(.+)$")
    if body then
        body = strtrim(body)
        local innerBracket = string.match(body, "^%[(.+)%]$")
        if innerBracket then body = strtrim(innerBracket) end
    end
    return body
end

function ns.ScriptEngine:ValidateScript(rawScript)
    local cleanText = ns.Syntax and ns.Syntax:StripColors(rawScript or "") or (rawScript or "")
    if strtrim(cleanText) == "" then
        return true, nil, nil
    end

    local ifStack = {}
    local lineNum = 0
    local normalizedText = string.gsub(cleanText, "\r\n", "\n")

    for rawLine in string.gmatch(normalizedText .. "\n", "(.-)\n") do
        lineNum = lineNum + 1
        local line = strtrim(rawLine)

        if line ~= "" and not string.find(line, "^%-%-") and not string.find(line, "^#") then
            local commentPos = string.find(line, "--", 1, true)
            if commentPos and commentPos > 1 then
                line = strtrim(string.sub(line, 1, commentPos - 1))
            end

            local okDelim, delimErr = CheckBalancedDelimiters(line)
            if not okDelim then
                return false, string.format(ns:T("第 %d 行语法错误：%s"), lineNum, delimErr), lineNum, rawLine
            end

            local firstWord = strlower(string.match(line, "^([a-zA-Z_]+)") or "")

            if firstWord == "if" then
                local cond = ExtractIfCondition(line, "[iI][fF]")
                if not cond or cond == "" then
                    return false, string.format(ns:T("第 %d 行错误：'if' 语句缺少条件表达式"), lineNum), lineNum, rawLine
                end
                local okCond, condErr = ValidateConditionExpression(cond)
                if not okCond then
                    return false, string.format(ns:T("第 %d 行条件错误：%s"), lineNum, condErr), lineNum, rawLine
                end
                table.insert(ifStack, { line = lineNum, hasElse = false })

            elseif firstWord == "elseif" then
                if #ifStack == 0 then
                    return false, string.format(ns:T("第 %d 行错误：'elseif' 缺少对应的起始 'if'"), lineNum), lineNum, rawLine
                end
                if ifStack[#ifStack].hasElse then
                    return false, string.format(ns:T("第 %d 行错误：'else' 分支之后不能再出现 'elseif'"), lineNum), lineNum, rawLine
                end
                local cond = ExtractIfCondition(line, "[eE][lL][sS][eE][iI][fF]")
                if not cond or cond == "" then
                    return false, string.format(ns:T("第 %d 行错误：'elseif' 语句缺少条件表达式"), lineNum), lineNum, rawLine
                end
                local okCond, condErr = ValidateConditionExpression(cond)
                if not okCond then
                    return false, string.format(ns:T("第 %d 行条件错误：%s"), lineNum, condErr), lineNum, rawLine
                end

            elseif firstWord == "else" then
                if strlower(line) ~= "else" then
                    return false, string.format(ns:T("第 %d 行错误：'else' 后不能跟条件（如需条件请用 'elseif'）"), lineNum), lineNum, rawLine
                end
                if #ifStack == 0 then
                    return false, string.format(ns:T("第 %d 行错误：'else' 缺少对应的起始 'if'"), lineNum), lineNum, rawLine
                end
                if ifStack[#ifStack].hasElse then
                    return false, string.format(ns:T("第 %d 行错误：同一个 'if' 块中存在重复的 'else'"), lineNum), lineNum, rawLine
                end
                ifStack[#ifStack].hasElse = true

            elseif firstWord == "end" or firstWord == "endif" then
                if strlower(line) ~= "end" and strlower(line) ~= "endif" then
                    return false, string.format(ns:T("第 %d 行错误：'%s' 后存在多余字符"), lineNum, firstWord), lineNum, rawLine
                end
                if #ifStack == 0 then
                    return false, string.format(ns:T("第 %d 行错误：多余的 '%s'，找不到对应的 'if'"), lineNum, firstWord), lineNum, rawLine
                end
                table.remove(ifStack)

            else
                local actionPart, bracketCond = string.match(line, "^(.-)%s*%[(.+)%]%s*$")
                if not actionPart then
                    if string.find(line, "%[") or string.find(line, "%]") then
                        return false, string.format(ns:T("第 %d 行错误：条件中括号 '[]' 内容为空或格式错误"), lineNum), lineNum, rawLine
                    end
                    actionPart = line
                else
                    actionPart = strtrim(actionPart)
                    local okCond, condErr = ValidateConditionExpression(bracketCond)
                    if not okCond then
                        return false, string.format(ns:T("第 %d 行条件错误：%s"), lineNum, condErr), lineNum, rawLine
                    end
                end

                local actLower = strlower(actionPart)
                if actLower == "standby" or actLower == "pass" or actLower == "trap" or actLower == "catch" or actLower == "quit" or actLower == "test" then
                    -- 合法无参指令
                else
                    local cmdName, cmdArg, trailing = string.match(actionPart, "^([a-zA-Z_]+)%s*%(([^%)]*)%)(.*)$")
                    if not cmdName then
                        local bareCmd = string.match(actionPart, "^([a-zA-Z_]+)$")
                        if bareCmd and (strlower(bareCmd) == "use" or strlower(bareCmd) == "ability" or strlower(bareCmd) == "change") then
                            return false, string.format(ns:T("第 %d 行错误：指令 '%s' 缺少括号与参数，例如 %s(#1)"), lineNum, bareCmd, strlower(bareCmd)), lineNum, rawLine
                        end
                        return false, string.format(ns:T("第 %d 行错误：无法识别的指令 '%s'"), lineNum, actionPart), lineNum, rawLine
                    end

                    cmdName = strlower(cmdName)
                    cmdArg = strtrim(cmdArg or "")
                    trailing = strtrim(trailing or "")

                    if trailing ~= "" then
                        return false, string.format(ns:T("第 %d 行错误：指令末尾存在多余字符 '%s'（条件请用 [] 包裹）"), lineNum, trailing), lineNum, rawLine
                    end

                    if cmdName == "use" or cmdName == "ability" then
                        if cmdArg == "" then
                            return false, string.format(ns:T("第 %d 行错误：'%s()' 括号内缺少技能名称或槽位编号 (#1~#3)"), lineNum, cmdName), lineNum, rawLine
                        end
                        local slotHash = string.match(cmdArg, "^#(%d+)$")
                        if slotHash then
                            local n = tonumber(slotHash)
                            if not n or n < 1 or n > 3 then
                                return false, string.format(ns:T("第 %d 行错误：技能槽位 '#%s' 无效，仅支持 #1、#2 或 #3"), lineNum, slotHash), lineNum, rawLine
                            end
                        end
                    elseif cmdName == "change" then
                        if cmdArg == "" then
                            return false, string.format(ns:T("第 %d 行错误：'change()' 括号内缺少换宠目标 (next、#1~#3 或宠物名称/ID)"), lineNum), lineNum, rawLine
                        end
                        local slotHash = string.match(cmdArg, "^#(%d+)$")
                        if slotHash then
                            local n = tonumber(slotHash)
                            if not n or n < 1 or n > 3 then
                                return false, string.format(ns:T("第 %d 行错误：change(#%s) 槽位超出范围，仅支持 #1、#2 或 #3"), lineNum, slotHash), lineNum, rawLine
                            end
                        end
                    elseif cmdName == "test" then
                        -- test(任意调试消息)
                    else
                        return false, string.format(ns:T("第 %d 行错误：未知的动作指令 '%s'"), lineNum, cmdName), lineNum, rawLine
                    end
                end
            end
        end
    end

    if #ifStack > 0 then
        local lastOpen = ifStack[#ifStack]
        return false, string.format(ns:T("第 %d 行的 'if' 条件块缺少闭合的 'end' 或 'endif'"), lastOpen.line), lastOpen.line, ""
    end

    return true, nil, nil
end

function ns.ScriptEngine:AddLog(msg)
    local logKey = tostring(self.currentRound or 1) .. ":" .. tostring(msg)
    if self.lastLogKey == logKey then return end
    self.lastLogKey = logKey

    local timeStr = date("%H:%M:%S")
    table.insert(self.logs, 1, string.format("|cff6b7280[%s R%d]|r %s", timeStr, self.currentRound or 1, ns:T(msg)))
    while #self.logs > 2 do
        table.remove(self.logs)
    end
    if ns.UpdateBattleHUD then ns:UpdateBattleHUD() end
end

function ns.ScriptEngine:GetPetHPPct(owner, slot)
    if not slot or slot <= 0 then return 0 end
    local hp = C_PetBattles.GetHealth(owner, slot) or 0
    local maxHp = C_PetBattles.GetMaxHealth(owner, slot) or 1
    if maxHp <= 0 then return 0 end
    return math.floor((hp / maxHp) * 100)
end

-- 根据 #1~#3、宠物名称、SpeciesID 或 Name:ID 解析目标宠物所在的队伍槽位 (1..3)
function ns.ScriptEngine:ResolvePetSlot(owner, token, defaultActive)
    local activeSlot = C_PetBattles.GetActivePet(owner) or 1
    if not token or strtrim(token) == "" then
        return defaultActive and activeSlot or nil
    end
    token = strtrim(token)

    local hashNum = tonumber(string.match(token, "^#(%d+)$"))
    if hashNum then
        local numPets = C_PetBattles.GetNumPets(owner) or 0
        if hashNum >= 1 and hashNum <= numPets then
            return hashNum
        end
        return nil
    end

    local numPets = C_PetBattles.GetNumPets(owner) or 0
    local pureNum = tonumber(token)
    if pureNum and pureNum >= 1 and pureNum <= 3 then
        if pureNum <= numPets then
            return pureNum
        end
        return nil
    end

    local explicitID = tonumber(string.match(token, ":(%d+)$")) or pureNum
    local namePart = strtrim(string.match(token, "^([^:]+)") or token)
    local nameLower = strlower(namePart)

    for s = 1, numPets do
        if explicitID and explicitID > 3 then
            local spID = C_PetBattles.GetPetSpeciesID(owner, s)
            if spID == explicitID then
                return s
            end
        end
        if nameLower ~= "" and not tonumber(nameLower) then
            local cName, spName = C_PetBattles.GetName(owner, s)
            if (cName and strlower(cName) == nameLower) or (spName and strlower(spName) == nameLower) then
                return s
            end
        end
    end

    if nameLower ~= "" and not tonumber(nameLower) then
        for s = 1, numPets do
            local cName, spName = C_PetBattles.GetName(owner, s)
            if (cName and string.find(strlower(cName), nameLower, 1, true)) or (spName and string.find(strlower(spName), nameLower, 1, true)) then
                return s
            end
        end
    end

    return nil
end

-- 解析指定宠物槽位上的技能序号 (1..3) 及技能元数据
function ns.ScriptEngine:ResolvePetAbility(owner, slot, abToken)
    if not slot or not abToken then return nil, nil, nil, nil end
    abToken = strtrim(abToken)

    local hashIdx = tonumber(string.match(abToken, "^#(%d+)$"))
    if hashIdx and hashIdx >= 1 and hashIdx <= 3 then
        local id, _, _, _, _, _, petType, noHints = C_PetBattles.GetAbilityInfo(owner, slot, hashIdx)
        if id and not petType then
            local _, _, jType, jNoHints = GetCachedJournalAbility(id)
            petType = jType
            if noHints == nil then noHints = jNoHints end
        end
        return hashIdx, id, petType, noHints
    end

    local pureNum = tonumber(abToken)
    if pureNum and pureNum >= 1 and pureNum <= 3 then
        local id, _, _, _, _, _, petType, noHints = C_PetBattles.GetAbilityInfo(owner, slot, pureNum)
        if id and not petType then
            local _, _, jType, jNoHints = GetCachedJournalAbility(id)
            petType = jType
            if noHints == nil then noHints = jNoHints end
        end
        return pureNum, id, petType, noHints
    end

    local explicitID = tonumber(string.match(abToken, ":(%d+)$")) or pureNum
    local namePart = strtrim(string.match(abToken, "^([^:]+)") or abToken)
    local nameLower = strlower(namePart)

    for idx = 1, 3 do
        local id, name, _, _, _, _, petType, noHints = C_PetBattles.GetAbilityInfo(owner, slot, idx)
        if id then
            if explicitID and id == explicitID then
                if not petType then
                    local _, _, jType, jNoHints = GetCachedJournalAbility(id)
                    petType = jType
                    if noHints == nil then noHints = jNoHints end
                end
                return idx, id, petType, noHints
            end
            if name and nameLower ~= "" and (strlower(name) == nameLower or string.find(strlower(name), nameLower, 1, true)) then
                if not petType then
                    local _, _, jType, jNoHints = GetCachedJournalAbility(id)
                    petType = jType
                    if noHints == nil then noHints = jNoHints end
                end
                return idx, id, petType, noHints
            end
        end
    end

    return nil, nil, nil, nil
end

function ns.ScriptEngine:GetAttackMultiplier(attackType, targetType, noHints)
    if noHints or not attackType or not targetType or attackType <= 0 or targetType <= 0 then
        return 1.0
    end
    if C_PetBattles and C_PetBattles.GetAttackModifier then
        local mult = C_PetBattles.GetAttackModifier(attackType, targetType)
        if mult then return mult end
    end
    if ns.Theme and ns.Theme.StrongAgainstMap and ns.Theme.StrongAgainstMap[attackType] == targetType then
        return 1.5
    elseif ns.Theme and ns.Theme.ToughAgainstMap and ns.Theme.ToughAgainstMap[targetType] == attackType then
        return 2 / 3
    end
    return 1.0
end

-- 计算 caster 的自爆 (Explode, 机械系技能) 对 target 造成的伤害及是否能直接击杀
function ns.ScriptEngine:CanExplodeKill(casterOwner, casterSlot, targetOwner, targetSlot)
    if not casterSlot or not targetSlot then return false end
    local casterMaxHP = C_PetBattles.GetMaxHealth(casterOwner, casterSlot) or 0
    local targetHP = C_PetBattles.GetHealth(targetOwner, targetSlot) or 0
    if casterMaxHP <= 0 or targetHP <= 0 then return false end

    local targetType = C_PetBattles.GetPetType(targetOwner, targetSlot) or 1
    local mult = self:GetAttackMultiplier(10, targetType, false)
    local explodeDamage = math.floor(casterMaxHP * 0.4 * mult)
    return targetHP < explodeDamage
end

function ns.ScriptEngine:CanSwapToSlot(targetSlot)
    if not targetSlot or targetSlot < 1 or targetSlot > 3 then return false end
    local owner = Enum.BattlePetOwner.Ally
    local activeSlot = C_PetBattles.GetActivePet(owner)
    if targetSlot == activeSlot then return false end
    local hp = C_PetBattles.GetHealth(owner, targetSlot) or 0
    if hp <= 0 then return false end
    if C_PetBattles.CanPetSwapIn then
        return C_PetBattles.CanPetSwapIn(targetSlot)
    end
    return true
end

function ns.ScriptEngine:HasAura(owner, slot, auraToken)
    if not auraToken or not slot then return false, 0 end
    local targetID = tonumber(string.match(auraToken, ":(%d+)$")) or tonumber(auraToken)
    local targetName = string.match(auraToken, "^([^:]+):") or auraToken
    targetName = strtrim(targetName)
    local targetNameLower = (targetName ~= "") and strlower(targetName) or ""

    local targetLocalName, _, targetIcon = nil, nil, nil
    if targetID and targetID > 0 then
        targetLocalName, _, targetIcon = GetCachedBattleAbility(targetID)
        if not targetLocalName then
            targetLocalName = GetCachedJournalAbility(targetID)
        end
    end

    local function CheckSlotAuras(checkSlot)
        local num = C_PetBattles.GetNumAuras(owner, checkSlot) or 0
        for i = 1, num do
            local auraID, _, turnsRemaining = C_PetBattles.GetAuraInfo(owner, checkSlot, i)
            if auraID then
                if targetID and auraID == targetID then
                    return true, turnsRemaining or 0
                end
                local auraName, auraNameLower, auraIcon = GetCachedBattleAbility(auraID)
                if not auraName then
                    auraName, auraNameLower = GetCachedJournalAbility(auraID)
                end
                if auraName then
                    if targetLocalName and auraName == targetLocalName then
                        return true, turnsRemaining or 0
                    end
                    if targetNameLower ~= "" and auraNameLower and string.find(auraNameLower, targetNameLower, 1, true) then
                        return true, turnsRemaining or 0
                    end
                end
                if targetIcon and auraIcon and targetIcon == auraIcon and targetID and math.abs(auraID - targetID) <= 5 then
                    return true, turnsRemaining or 0
                end
            end
        end
        return false, 0
    end

    local ok, turns = CheckSlotAuras(slot)
    if ok then return true, turns end
    return CheckSlotAuras(PET_BATTLE_PAD_INDEX or 0)
end

function ns.ScriptEngine:GetWeatherState(wArg)
    local wID, _, turnsRemaining = C_PetBattles.GetAuraInfo(Enum.BattlePetOwner.Weather, PET_BATTLE_PAD_INDEX or 0, 1)
    if not wID then return false, 0 end
    if not wArg or strtrim(wArg) == "" then return true, turnsRemaining or 0 end

    local targetID = tonumber(string.match(wArg, ":(%d+)$")) or tonumber(wArg)
    if targetID and wID == targetID then
        return true, turnsRemaining or 0
    end

    local targetName = strtrim(string.match(wArg, "^([^:]+)") or wArg)
    local targetLower = strlower(targetName)

    local wName, wNameLower, wIcon = GetCachedBattleAbility(wID)
    if not wName then
        wName, wNameLower = GetCachedJournalAbility(wID)
    end

    if targetID and targetID > 0 then
        local tLocalName, _, tIcon = GetCachedBattleAbility(targetID)
        if not tLocalName then tLocalName = GetCachedJournalAbility(targetID) end
        if tLocalName and wName and tLocalName == wName then
            return true, turnsRemaining or 0
        end
        if tIcon and wIcon and tIcon == wIcon then
            return true, turnsRemaining or 0
        end
    end

    if targetLower ~= "" and wNameLower and string.find(wNameLower, targetLower, 1, true) then
        return true, turnsRemaining or 0
    end

    return false, 0
end

local function ParseTargetPrefix(expr)
    local who, arg, rest = string.match(expr, "^([a-zA-Z]+)%(([^%)]*)%)%.(.+)$")
    if who then
        local wLow = strlower(who)
        if wLow == "self" or wLow == "ally" or wLow == "enemy" then
            return wLow, strtrim(arg), rest
        end
    end
    who, rest = string.match(expr, "^([a-zA-Z]+)%.(.+)$")
    if who then
        local wLow = strlower(who)
        if wLow == "self" or wLow == "ally" or wLow == "enemy" then
            return wLow, nil, rest
        end
    end
    return nil, nil, nil
end

-- Use an explicit branch: Lua's a-and-b-or-c idiom cannot return false
-- from its middle expression, so it is not safe for boolean negation.
local function ApplyConditionNegation(result, neg)
    if neg then return not result end
    return result
end

function ns.ScriptEngine:EvalSingleCond(cond)
    cond = strtrim(cond or "")
    if cond == "" then return true end

    local neg = false
    while true do
        if string.sub(cond, 1, 1) == "!" then
            neg = not neg
            cond = strtrim(string.sub(cond, 2))
        elseif string.find(cond, "^[nN][oO][tT]%s+") then
            neg = not neg
            cond = strtrim(string.gsub(cond, "^[nN][oO][tT]%s+", ""))
        else
            break
        end
    end

    local condLower = strlower(cond)
    if condLower == "true" then return not neg end
    if condLower == "false" then return neg end

    local ally = Enum.BattlePetOwner.Ally
    local enemy = Enum.BattlePetOwner.Enemy
    local activeAlly = C_PetBattles.GetActivePet(ally) or 1
    local activeEnemy = C_PetBattles.GetActivePet(enemy) or 1
    local result = false

    -- 1. 全局回合判定：round = 1 / round ~ 1,4,6 / round !~ 2,3
    local rOp, rVal = string.match(condLower, "^round%s*([=~<>!]+)%s*(.+)$")
    if rOp and rVal then
        result = EvalNumericComparison(self.currentRound or 1, rOp, rVal)
        return ApplyConditionNegation(result, neg)
    end

    -- 2. 天气判定：weather(月光) / weather(月光).exists / weather(月光).duration < 3
    local wArg, wTail = string.match(cond, "^[wW][eE][aA][tT][hH][eE][rR]%(([^%)]+)%)%.(.+)$")
    if not wArg then
        wArg = string.match(cond, "^[wW][eE][aA][tT][hH][eE][rR]%(([^%)]+)%)$")
    end
    if wArg then
        local hasWeather, wTurns = self:GetWeatherState(wArg)
        if not wTail or strlower(wTail) == "exists" then
            result = hasWeather
        else
            local dOp, dVal = string.match(strlower(wTail), "^duration%s*([=~<>!]+)%s*(.+)$")
            if dOp and dVal then
                result = hasWeather and EvalNumericComparison(wTurns, dOp, dVal) or false
            end
        end
        return ApplyConditionNegation(result, neg)
    end

    -- 3. 解析以 self / ally / enemy 开头的全部条件
    local who, petToken, propExpr = ParseTargetPrefix(cond)
    if who then
        local own = (who == "enemy") and enemy or ally
        local oppOwn = (own == enemy) and ally or enemy
        local activeOwnSlot = (own == enemy) and activeEnemy or activeAlly
        local activeOppSlot = (own == enemy) and activeAlly or activeEnemy
        local propLower = strlower(propExpr)

        -- 3.1 入场宠物数量 (Ext: self.count<3，本局战斗中阵亡不影响)
        local countOp, countVal = string.match(propLower, "^count%s*([=~<>!]+)%s*(.+)$")
        if countOp and countVal then
            local totalSlotted = (C_PetBattles and C_PetBattles.GetNumPets and C_PetBattles.GetNumPets(own)) or 0
            result = EvalNumericComparison(totalSlotted, countOp, countVal)
            return ApplyConditionNegation(result, neg)
        end

        -- 3.2 我方/敌方当前宠物的登场轮数：self.round = 1 / enemy.round = 1
        local srOp, srVal = string.match(propLower, "^round%s*([=~<>!]+)%s*(.+)$")
        if srOp and srVal then
            local pRound = (self.sideRound and self.sideRound[own]) or 1
            result = EvalNumericComparison(pRound, srOp, srVal)
            return ApplyConditionNegation(result, neg)
        end

        -- 解析目标宠物槽位
        local slot = self:ResolvePetSlot(own, petToken, true)

        -- 3.3 exists 判断宠物是否存在于本局战斗
        if propLower == "exists" then
            result = (slot ~= nil and (C_PetBattles.GetPetSpeciesID(own, slot) ~= nil))
            return ApplyConditionNegation(result, neg)
        end

        if not slot then
            return neg and true or false
        end

        -- 3.4 active / dead / alive / played / is(...)
        if propLower == "active" then
            result = (slot == activeOwnSlot)
            return ApplyConditionNegation(result, neg)
        elseif propLower == "dead" then
            result = ((C_PetBattles.GetHealth(own, slot) or 0) <= 0)
            return ApplyConditionNegation(result, neg)
        elseif propLower == "alive" then
            result = ((C_PetBattles.GetHealth(own, slot) or 0) > 0)
            return ApplyConditionNegation(result, neg)
        elseif propLower == "played" then
            result = (slot == activeOwnSlot) or (self.playedSlots and self.playedSlots[own] and self.playedSlots[own][slot] == true) or false
            return ApplyConditionNegation(result, neg)
        end

        local isArg = string.match(propExpr, "^[iI][sS]%(([^%)]+)%)$")
        if isArg then
            local matchedSlot = self:ResolvePetSlot(own, isArg, false)
            if matchedSlot == slot then
                result = true
            else
                local checkID = tonumber(string.match(isArg, ":(%d+)$")) or tonumber(isArg)
                if checkID and C_PetBattles.GetPetSpeciesID(own, slot) == checkID then
                    result = true
                else
                    local checkName = strlower(strtrim(string.match(isArg, "^([^:]+)") or isArg))
                    local cName, spName = C_PetBattles.GetName(own, slot)
                    if (cName and strlower(cName) == checkName) or (spName and strlower(spName) == checkName) then
                        result = true
                    end
                end
            end
            return ApplyConditionNegation(result, neg)
        end

        -- 3.5 技能条件：ability(...).usable / .duration / .strong / .weak / .type
        local abArg, abProp = string.match(propExpr, "^[aA][bB][iI][lL][iI][tT][yY]%(([^%)]+)%)%.(.+)$")
        if abArg and abProp then
            local abIdx, abID, abPetType, noHints = self:ResolvePetAbility(own, slot, abArg)
            local abPropLower = strlower(abProp)
            if not abIdx or not abID then
                result = false
            elseif abPropLower == "usable" then
                local isUsable = C_PetBattles.GetAbilityState(own, slot, abIdx)
                result = (isUsable == true)
            elseif abPropLower == "strong" then
                local oppType = C_PetBattles.GetPetType(oppOwn, activeOppSlot)
                result = (self:GetAttackMultiplier(abPetType, oppType, noHints) > 1.05)
            elseif abPropLower == "weak" then
                local oppType = C_PetBattles.GetPetType(oppOwn, activeOppSlot)
                result = (self:GetAttackMultiplier(abPetType, oppType, noHints) < 0.95)
            else
                local dOp, dVal = string.match(abPropLower, "^duration%s*([=~<>!]+)%s*(.+)$")
                if dOp and dVal then
                    local _, cd, lockdown = C_PetBattles.GetAbilityState(own, slot, abIdx)
                    local remain = math.max(tonumber(cd) or 0, tonumber(lockdown) or 0)
                    result = EvalNumericComparison(remain, dOp, dVal)
                else
                    local tOp, tVal = string.match(abProp, "^[tT][yY][pP][eE]%s*([=~<>!]+)%s*(.+)$")
                    if tOp and tVal then
                        result = EvalNumericComparison(abPetType or 0, tOp, tVal, PET_TYPE_MAP)
                    end
                end
            end
            return ApplyConditionNegation(result, neg)
        end

        -- 3.6 光环条件：aura(...).exists / .duration
        local auraArg, auraProp = string.match(propExpr, "^[aA][uU][rR][aA]%(([^%)]+)%)%.(.+)$")
        if not auraArg then
            auraArg, auraProp = string.match(propExpr, "^[bB][uU][fF][fF]%(([^%)]+)%)%.(.+)$")
        end
        if not auraArg then
            auraArg, auraProp = string.match(propExpr, "^[dD][eE][bB][uU][fF][fF]%(([^%)]+)%)%.(.+)$")
        end
        if not auraArg then
            auraArg, auraProp = string.match(propExpr, "^%(([^%)]+)%)%.(.+)$")
        end
        if auraArg and auraProp then
            local has, turns = self:HasAura(own, slot, auraArg)
            local aPropLower = strlower(auraProp)
            if aPropLower == "exists" then
                result = has
            else
                local dOp, dVal = string.match(aPropLower, "^duration%s*([=~<>!]+)%s*(.+)$")
                if dOp and dVal then
                    result = has and EvalNumericComparison(turns, dOp, dVal) or false
                end
            end
            return ApplyConditionNegation(result, neg)
        end

        -- 3.7 血量衍生条件：hp.full / hp.high / hp.low / hp.can_explode / hp.explode
        if propLower == "hp.full" or propLower == "hpp.full" then
            local hp = C_PetBattles.GetHealth(own, slot) or 0
            local maxHp = C_PetBattles.GetMaxHealth(own, slot) or 1
            result = (hp > 0 and hp >= maxHp)
            return ApplyConditionNegation(result, neg)
        elseif propLower == "hp.high" then
            local myHp = C_PetBattles.GetHealth(own, slot) or 0
            local oppHp = C_PetBattles.GetHealth(oppOwn, activeOppSlot) or 0
            result = (myHp > oppHp)
            return ApplyConditionNegation(result, neg)
        elseif propLower == "hp.low" then
            local myHp = C_PetBattles.GetHealth(own, slot) or 0
            local oppHp = C_PetBattles.GetHealth(oppOwn, activeOppSlot) or 0
            result = (myHp < oppHp)
            return ApplyConditionNegation(result, neg)
        elseif propLower == "hp.explode" then
            if own == ally then
                result = self:CanExplodeKill(ally, slot, enemy, activeEnemy)
            else
                result = self:CanExplodeKill(ally, activeAlly, enemy, slot)
            end
            return ApplyConditionNegation(result, neg)
        elseif propLower == "hp.can_explode" then
            result = self:CanExplodeKill(oppOwn, activeOppSlot, own, slot)
            return ApplyConditionNegation(result, neg)
        end

        -- 3.8 绝对血量 (hp) 与百分比血量 (hpp) 数值比较
        local hpType, hpOp, hpVal = string.match(propLower, "^(hp+)%s*([=~<>!]+)%s*(.+)$")
        if hpType and hpOp and hpVal then
            local curVal = (hpType == "hpp") and self:GetPetHPPct(own, slot) or (C_PetBattles.GetHealth(own, slot) or 0)
            result = EvalNumericComparison(curVal, hpOp, hpVal)
            return ApplyConditionNegation(result, neg)
        end

        -- 3.9 速度衍生与比较：speed.fast / speed.slow / speed < 200
        if propLower == "speed.fast" then
            local mySpd = C_PetBattles.GetSpeed(own, slot) or 0
            local oppSpd = C_PetBattles.GetSpeed(oppOwn, activeOppSlot) or 0
            result = (mySpd > oppSpd)
            return ApplyConditionNegation(result, neg)
        elseif propLower == "speed.slow" then
            local mySpd = C_PetBattles.GetSpeed(own, slot) or 0
            local oppSpd = C_PetBattles.GetSpeed(oppOwn, activeOppSlot) or 0
            result = (mySpd < oppSpd)
            return ApplyConditionNegation(result, neg)
        end

        local spdOp, spdVal = string.match(propLower, "^speed%s*([=~<>!]+)%s*(.+)$")
        if spdOp and spdVal then
            result = EvalNumericComparison(C_PetBattles.GetSpeed(own, slot) or 0, spdOp, spdVal)
            return ApplyConditionNegation(result, neg)
        end

        -- 3.10 攻击 (power)、等级 (level / level.max)、物种ID (id)、品质 (quality)、类型 (type)
        local pwrOp, pwrVal = string.match(propLower, "^power%s*([=~<>!]+)%s*(.+)$")
        if pwrOp and pwrVal then
            result = EvalNumericComparison(C_PetBattles.GetPower(own, slot) or 0, pwrOp, pwrVal)
            return ApplyConditionNegation(result, neg)
        end

        if propLower == "level.max" then
            result = ((C_PetBattles.GetLevel(own, slot) or 1) >= 25)
            return ApplyConditionNegation(result, neg)
        end

        local lvOp, lvVal = string.match(propLower, "^level%s*([=~<>!]+)%s*(.+)$")
        if lvOp and lvVal then
            result = EvalNumericComparison(C_PetBattles.GetLevel(own, slot) or 1, lvOp, lvVal)
            return ApplyConditionNegation(result, neg)
        end

        local idOp, idVal = string.match(propLower, "^id%s*([=~<>!]+)%s*(.+)$")
        if idOp and idVal then
            result = EvalNumericComparison(C_PetBattles.GetPetSpeciesID(own, slot) or 0, idOp, idVal)
            return ApplyConditionNegation(result, neg)
        end

        local qOp, qVal = string.match(propExpr, "^[qQ][uU][aA][lL][iI][tT][yY]%s*([=~<>!]+)%s*(.+)$")
        if qOp and qVal then
            local rawQ = (C_PetBattles.GetBreedQuality(own, slot) or 0) + 1
            result = EvalNumericComparison(rawQ, qOp, qVal, QUALITY_MAP)
            return ApplyConditionNegation(result, neg)
        end

        local tOp, tVal = string.match(propExpr, "^[tT][yY][pP][eE]%s*([=~<>!]+)%s*(.+)$")
        if tOp and tVal then
            local pType = C_PetBattles.GetPetType(own, slot) or 1
            result = EvalNumericComparison(pType, tOp, tVal, PET_TYPE_MAP)
            return ApplyConditionNegation(result, neg)
        end
    end

    return ApplyConditionNegation(result, neg)
end

local function CompileConditionExpr(expr)
    if not expr or strtrim(expr) == "" then return nil, nil end
    local norm = string.gsub(expr, "%s+[aA][nN][dD]%s+", "&")
    norm = string.gsub(norm, "%s+[oO][rR]%s+", "|")

    if not string.find(norm, "|", 1, true) then
        local parts = {}
        for part in string.gmatch(norm, "[^&]+") do
            local trimmed = strtrim(part)
            if trimmed ~= "" then
                parts[#parts + 1] = trimmed
            end
        end
        return ((#parts > 0) and parts or nil), nil
    end

    local orGroups = {}
    for orBranch in string.gmatch(norm, "[^|]+") do
        local andParts = {}
        for part in string.gmatch(orBranch, "[^&]+") do
            local trimmed = strtrim(part)
            if trimmed ~= "" then
                andParts[#andParts + 1] = trimmed
            end
        end
        if #andParts > 0 then
            orGroups[#orGroups + 1] = andParts
        end
    end
    return nil, ((#orGroups > 0) and orGroups or nil)
end

function ns.ScriptEngine:EvalCondParts(parts)
    if not parts then return true end
    for i = 1, #parts do
        if not self:EvalSingleCond(parts[i]) then
            return false
        end
    end
    return true
end

function ns.ScriptEngine:EvalInstCond(inst)
    if inst.condOrGroups then
        local groups = inst.condOrGroups
        for i = 1, #groups do
            if self:EvalCondParts(groups[i]) then
                return true
            end
        end
        return false
    end
    if inst.condParts then
        return self:EvalCondParts(inst.condParts)
    end
    return true
end

function ns.ScriptEngine:GetCompiledOps(rawScript)
    rawScript = rawScript or "use(1)"
    if self._cachedRawScript == rawScript and self._cachedOps then
        return self._cachedOps
    end

    local scriptText = ns.Syntax and ns.Syntax:StripColors(rawScript) or rawScript
    local ops = {}

    for rawLine in string.gmatch(scriptText, "[^\r\n]+") do
        local line = strtrim(rawLine)
        if line ~= "" and not string.find(line, "^%-%-") and not string.find(line, "^#") then
            local commentPos = string.find(line, "--", 1, true)
            if commentPos and commentPos > 1 then
                line = strtrim(string.sub(line, 1, commentPos - 1))
            end

            local firstWord = strlower(string.match(line, "^([a-zA-Z_]+)") or "")
            local lineLower = strlower(line)

            if firstWord == "if" then
                local ifExpr = ExtractIfCondition(line, "[iI][fF]")
                local cParts, cOr = CompileConditionExpr(ifExpr)
                ops[#ops + 1] = { op = "IF", condParts = cParts, condOrGroups = cOr }
            elseif firstWord == "elseif" then
                local elseifExpr = ExtractIfCondition(line, "[eE][lL][sS][eE][iI][fF]")
                local cParts, cOr = CompileConditionExpr(elseifExpr)
                ops[#ops + 1] = { op = "ELSEIF", condParts = cParts, condOrGroups = cOr }
            elseif lineLower == "else" then
                ops[#ops + 1] = { op = "ELSE" }
            elseif lineLower == "end" or lineLower == "endif" then
                ops[#ops + 1] = { op = "END" }
            else
                local actionPart, bracketCond = string.match(line, "^(.-)%s*%[(.+)%]%s*$")
                if not actionPart then
                    actionPart = line
                    bracketCond = nil
                else
                    actionPart = strtrim(actionPart)
                end

                local cParts, cOr = CompileConditionExpr(bracketCond)
                local inst = {
                    op           = "ACT",
                    condParts    = cParts,
                    condOrGroups = cOr,
                }

                local actLower = strlower(actionPart)
                local changeArg = string.match(actionPart, "^[cC][hH][aA][nN][gG][eE]%s*%(([^%)]+)%)")
                local testArg = string.match(actionPart, "^[tT][eE][sS][tT]%s*%(([^%)]*)%)")

                if changeArg then
                    changeArg = strtrim(changeArg)
                    inst.isChange = true
                    inst.changeRawArg = changeArg
                    if strlower(changeArg) == "next" then
                        inst.changeNext = true
                    else
                        local slotNum = tonumber(string.match(changeArg, "^#(%d)$"))
                        if slotNum then
                            inst.changeSlot = slotNum
                        end
                    end
                elseif actLower == "quit" then
                    inst.isQuit = true
                elseif testArg ~= nil or actLower == "test" then
                    inst.isTest = true
                    inst.testMsg = (testArg and testArg ~= "") and testArg or ns:T("test 条件命中")
                else
                    local useArg = string.match(actionPart, "^[uU][sS][eE]%s*%(([^%)]+)%)")
                        or string.match(actionPart, "^[aA][bB][iI][lL][iI][tT][yY]%s*%(([^%)]+)%)")
                    if useArg then
                        useArg = strtrim(useArg)
                        inst.isUse = true
                        inst.useRawArg = useArg

                        local explicitID = tonumber(string.match(useArg, ":(%d+)$"))
                        local abIndex = nil
                        if not explicitID then
                            local pureNum = tonumber(string.match(useArg, "^#?(%d+)$"))
                            if pureNum and pureNum <= 3 then
                                abIndex = pureNum
                            elseif pureNum and pureNum > 3 then
                                explicitID = pureNum
                            end
                        end
                        inst.abIndex = abIndex
                        inst.explicitID = explicitID
                        if not abIndex and not explicitID then
                            local namePart = strtrim(string.match(useArg, "^([^:]+)") or useArg)
                            inst.nameLower = strlower(namePart)
                        end
                    elseif actLower == "standby" or actLower == "pass" then
                        inst.isPass = true
                    elseif actLower == "trap" or actLower == "catch" then
                        inst.isTrap = true
                    end
                end

                ops[#ops + 1] = inst
            end
        end
    end

    self._cachedRawScript = rawScript
    self._cachedOps = ops
    return ops
end

local execStackPool = {}

function ns.ScriptEngine:ExecuteStep()
    if ns.ScriptEditBox and ns.ScriptEditBox:HasFocus() then return end
    if not C_PetBattles or not C_PetBattles.IsInBattle() then return end
    if self.isPaused then return end
    if not self.battleStateKnown then
        if ns.ShowUIFeedback then ns:ShowUIFeedback(ns:T("重载后无法确认回合，请手动完成本场战斗")) end
        return
    end

    local now = GetTime()
    if now - (self._lastExecTime or 0) < 0.10 then return end
    self._lastExecTime = now

    local owner = Enum.BattlePetOwner.Ally
    local activeSlot = C_PetBattles.GetActivePet(owner)
    if not activeSlot then return end

    if self.playedSlots and self.playedSlots[owner] then
        self.playedSlots[owner][activeSlot] = true
    end
    local enemyOwner = Enum.BattlePetOwner.Enemy
    local activeEnemySlot = C_PetBattles.GetActivePet(enemyOwner)
    if activeEnemySlot and self.playedSlots and self.playedSlots[enemyOwner] then
        self.playedSlots[enemyOwner][activeEnemySlot] = true
    end

    local activeHP = C_PetBattles.GetHealth(owner, activeSlot) or 0
    local needPetSwap = (activeHP <= 0) or (C_PetBattles.ShouldShowPetSelect and C_PetBattles.ShouldShowPetSelect())

    if not needPetSwap and C_PetBattles.IsSkipAvailable and not C_PetBattles.IsSkipAvailable() then
        return
    end

    local team = ns.db.teams[ns.db.selectedTeamIdx]
    local ops = self:GetCompiledOps((team and team.script) or "use(1)")
    local stackDepth = 0
    local currentActive = true

    for i = 1, #ops do
        local inst = ops[i]
        local op = inst.op

        if op == "IF" then
            local parentActive = currentActive
            local condMet = parentActive and self:EvalInstCond(inst) or false
            stackDepth = stackDepth + 1
            local frame = execStackPool[stackDepth]
            if not frame then
                frame = {}
                execStackPool[stackDepth] = frame
            end
            frame.parentActive = parentActive
            frame.branchTaken  = condMet
            frame.active       = condMet
            currentActive = condMet

        elseif op == "ELSEIF" then
            local top = (stackDepth > 0) and execStackPool[stackDepth] or nil
            if top then
                if not top.parentActive or top.branchTaken then
                    top.active = false
                else
                    local condMet = self:EvalInstCond(inst)
                    top.active = condMet
                    if condMet then top.branchTaken = true end
                end
                currentActive = top.active
            end

        elseif op == "ELSE" then
            local top = (stackDepth > 0) and execStackPool[stackDepth] or nil
            if top then
                top.active = top.parentActive and (not top.branchTaken) or false
                top.branchTaken = true
                currentActive = top.active
            end

        elseif op == "END" then
            if stackDepth > 0 then
                stackDepth = stackDepth - 1
            end
            local top = (stackDepth > 0) and execStackPool[stackDepth] or nil
            if top then currentActive = top.active else currentActive = true end

        elseif currentActive and self:EvalInstCond(inst) then
            if inst.isTest then
                DEFAULT_CHAT_FRAME:AddMessage("|cff38bdf8[Wish Pet Tactics Test]|r " .. tostring(inst.testMsg))
                self:AddLog("|cff38bdf8test:|r " .. tostring(inst.testMsg))

            elseif inst.isQuit then
                if C_PetBattles and C_PetBattles.ForfeitGame then
                    C_PetBattles.ForfeitGame()
                    self:AddLog("|cffff4040" .. ns:T("quit (退出对战)") .. "|r")
                    return
                end

            elseif inst.isChange then
                if inst.changeNext then
                    for offset = 1, 2 do
                        local nextSlot = ((activeSlot - 1 + offset) % 3) + 1
                        if self:CanSwapToSlot(nextSlot) then
                            C_PetBattles.ChangePet(nextSlot)
                            self:AddLog(string.format("change -> |cff61afef#%d|r", nextSlot))
                            return
                        end
                    end
                else
                    local targetSlot = inst.changeSlot or self:ResolvePetSlot(owner, inst.changeRawArg, false)
                    if targetSlot and self:CanSwapToSlot(targetSlot) then
                        C_PetBattles.ChangePet(targetSlot)
                        self:AddLog(string.format("change -> |cff61afef#%d|r", targetSlot))
                        return
                    end
                end

            elseif not needPetSwap then
                if inst.isUse then
                    local abIndex = inst.abIndex
                    if not abIndex and inst.explicitID then
                        for idx = 1, 3 do
                            local id = C_PetBattles.GetAbilityInfo(owner, activeSlot, idx)
                            if id == inst.explicitID then
                                abIndex = idx
                                break
                            end
                        end
                    elseif not abIndex and inst.nameLower then
                        for idx = 1, 3 do
                            local _, name = C_PetBattles.GetAbilityInfo(owner, activeSlot, idx)
                            if name and string.find(strlower(name), inst.nameLower, 1, true) then
                                abIndex = idx
                                break
                            end
                        end
                    end

                    if abIndex and abIndex >= 1 and abIndex <= 3 then
                        local isUsable = C_PetBattles.GetAbilityState(owner, activeSlot, abIndex)
                        if isUsable then
                            local _, abName = C_PetBattles.GetAbilityInfo(owner, activeSlot, abIndex)
                            C_PetBattles.UseAbility(abIndex)
                            self:AddLog(string.format("use: |cff10b981%s (#%d)|r", abName or inst.useRawArg, abIndex))
                            return
                        end
                    end

                elseif inst.isTrap then
                    if C_PetBattles.IsTrapAvailable and C_PetBattles.IsTrapAvailable() and C_PetBattles.UseTrap then
                        C_PetBattles.UseTrap()
                        self:AddLog("|cff61afefcatch/trap|r")
                        return
                    end

                elseif inst.isPass then
                    if C_PetBattles.IsSkipAvailable and C_PetBattles.IsSkipAvailable() then
                        C_PetBattles.SkipTurn()
                        self:AddLog("|cfff59e0bstandby|r")
                        return
                    end
                end
            end
        end
    end

    if needPetSwap then
        for offset = 1, 2 do
            local nextSlot = ((activeSlot - 1 + offset) % 3) + 1
            if self:CanSwapToSlot(nextSlot) then
                C_PetBattles.ChangePet(nextSlot)
                self:AddLog(string.format("Dead Swap -> |cff3b82f6#%d|r", nextSlot))
                return
            end
        end
        return
    end

    for idx = 1, 3 do
        local isUsable = C_PetBattles.GetAbilityState(owner, activeSlot, idx)
        if isUsable then
            local _, abName = C_PetBattles.GetAbilityInfo(owner, activeSlot, idx)
            C_PetBattles.UseAbility(idx)
            self:AddLog(string.format("use: |cff10b981%s|r", abName or ("#" .. idx)))
            return
        end
    end

    if C_PetBattles.IsSkipAvailable and C_PetBattles.IsSkipAvailable() then
        C_PetBattles.SkipTurn()
    end
end
