if BG.IsBlackListPlayer then return end
local l = GetLocale()
if not (BG.IsForever and (l == "zhCN" or l == "zhTW" or l == 'enUS')) then return end

local AddonName, ns = ...
local L = ns.L

ns.canUseSimplifyTooltip = true

BG.Init(function()
    BiaoGe.options.simplifyTooltip = BiaoGe.options.simplifyTooltip or 0

    local replacements = {
        TOOLTIP_ITEM_STAT_SPELL_POWER_INCREASE = L["装备：+%1$d 法术强度。"],
        TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE_DAMAGE_INCREASE = L["装备：+%1$d 法术治疗，+%2$d 法术伤害。"],
        TOOLTIP_ITEM_STAT_SPELL_DAMAGE_INCREASE = L["装备：+%1$d 法术伤害。 "],
    }

    local stats = {
        CRIT_PERCENT = ITEM_MOD_CRIT_RATING_SHORT,
        HIT_PERCENT = ITEM_MOD_HIT_RATING_SHORT,
        HASTE_PCT = ITEM_MOD_HASTE_RATING_SHORT,
        EXPERTISE_PCT = ITEM_MOD_EXPERTISE_RATING_SHORT,
        DODGE_PCT = ITEM_MOD_DODGE_RATING_SHORT,
        PARRY_PCT = ITEM_MOD_PARRY_RATING_SHORT,
        BLOCK_CHANCE = ITEM_MOD_BLOCK_RATING_SHORT,
        BLOCK_VALUE = ITEM_MOD_BLOCK_VALUE_SHORT,
        DEFENSE = ITEM_MOD_DEFENSE_SKILL_RATING_SHORT,
        ARMOR_PENETRATION = ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT,
        SPELL_PENETRATION = ITEM_MOD_SPELL_PENETRATION_SHORT,
    }
    for stat, name in pairs(stats) do
        replacements["TOOLTIP_ITEM_STAT_" .. stat .. "_INCREASE"] = L["装备：+%1$d %s。"]:gsub("%%s", name)
    end

    local schools = {
        ARCANE = L["奥术"],
        FIRE = L["火焰"],
        FROST = L["冰霜"],
        NATURE = L["自然"],
        SHADOW = L["暗影"],
        HOLY = L["神圣"],
    }
    for english, name in pairs(schools) do
        local key = "TOOLTIP_ITEM_STAT_" .. english .. "_DAMAGE_INCREASE"
        replacements[key] = L["装备：+%1$d %s伤害。 "]:gsub("%%s", name)
    end

    local creatures = {
        BEAST = L["野兽"],
        DEMON = L["恶魔"],
        DRAGONKIN = L["龙类"],
        ELEMENTAL = L["元素生物"],
        GIANT = L["巨人"],
        HUMANOID = L["人形生物"],
        MECHANICAL = L["机械"],
        UNDEAD = L["亡灵"],
    }
    for creature, name in pairs(creatures) do
        local key = "TOOLTIP_ITEM_STAT_SD_VS_" .. creature .. "_INCREASE"
        replacements[key] = L["装备：+%1$d 对%s法术伤害。"]:gsub("%%s", name)
    end

    local allowed = {
        GameTooltip = true,
        ItemRefTooltip = true,
        ShoppingTooltip1 = true,
        ShoppingTooltip2 = true,
        ItemRefShoppingTooltip1 = true,
        ItemRefShoppingTooltip2 = true,
    }

    -- 只读取本地化模板。按参数编号映射捕获位置，兼容治疗、伤害顺序不同的语言。
    local rules = {}
    local function AddRule(original, replacement)
        if type(original) ~= "string" then return end
        local slots, count = {}, 0
        local pattern = original:gsub("%%(%d+)%$([.%d]*[df])", function(index, fmt)
            count = count + 1
            -- 百分比词条保留原始小数位，替换串中的 %% 输出一个百分号。
            local percent = fmt == ".1f"
            slots[index] = "%" .. count .. (percent and "%%" or "")
            return percent and "\002" or "\001"
        end)
        if not slots["1"] or (replacement:find("%2$d", 1, true) and not slots["2"]) then return end
        pattern = pattern:gsub("%s+$", ""):gsub("%%%%", "%%")
        pattern = pattern:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
        pattern = pattern:gsub("\001", "(%%d+)"):gsub("\002", "(%%d+[.,]?%%d*)")
        rules[#rules + 1] = {
            pattern = "^" .. pattern .. "%s*$",
            text = replacement:gsub("%%(%d+)%$d", slots):gsub("%s+$", ""),
        }
    end
    for key, replacement in pairs(replacements) do
        AddRule(_G[key], replacement)
    end

    local cache, cacheSize = {}, 0
    local function SimplifyText(text)
        if cache[text] ~= nil then return cache[text] end
        if not text:find("%d") then return end
        local result = false
        for _, rule in ipairs(rules) do
            local short, matches = text:gsub(rule.pattern, rule.text, 1)
            if matches > 0 then
                result = short
                break
            end
        end
        if cacheSize >= 512 then
            wipe(cache)
            cacheSize = 0
        end
        cache[text] = result
        cacheSize = cacheSize + 1
        return result
    end

    local function SimplifyTooltip(tooltip)
        if BiaoGe.options.simplifyTooltip ~= 1 or not allowed[tooltip:GetName()] then return end
        local lines = tooltip:NumLines()
        if issecretvalue(lines) then return end
        lines = min(lines, 30)
        for i = 2, lines do
            local fs = tooltip:GetLeftLine(i)
            local text = fs and fs:GetText()
            if not issecretvalue(text) and text then
                local short = SimplifyText(text)
                if short and short ~= text then
                    fs:SetText(short)
                end
            end
        end
    end

    local registered = false
    function BG.UpdateSimplifyTooltip()
        if registered or BiaoGe.options.simplifyTooltip ~= 1 then return end
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, SimplifyTooltip)
        registered = true
    end

    BG.UpdateSimplifyTooltip()
end)
