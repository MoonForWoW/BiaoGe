if BG.IsBlackListPlayer then return end
local AddonName, ns = ...

local GetItemInfo = GetItemInfo or C_Item.GetItemInfo
local GetItemInfoInstant = GetItemInfoInstant or C_Item.GetItemInfoInstant
local GetItemQualityColor = GetItemQualityColor or C_Item.GetItemQualityColor

local LibBG = ns.LibBG
local L = ns.L
local GetClassColor = ns.GetClassColor

local RR = ns.RR
local NN = ns.NN
local RN = ns.RN
local Size = ns.Size
local RGB = ns.RGB
local RGB_16 = ns.RGB_16
local GetClassRGB = ns.GetClassRGB
local SetClassCFF = ns.SetClassCFF
local GetText_T = ns.GetText_T
local AddTexture = ns.AddTexture
local GetItemID = ns.GetItemID

local Maxb = ns.Maxb

local pt = print
local RealmId = BG.realmID

local saveZaXiangNum = 0
local saveZaXiangTbl = {}

local r, g, b = GetClassRGB(nil, "player")

local LOOT_ITEM_SELF_MULTIPLE = LOOT_ITEM_SELF_MULTIPLE:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
local LOOT_ITEM_PUSHED_SELF_MULTIPLE = LOOT_ITEM_PUSHED_SELF_MULTIPLE:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
local LOOT_ITEM_MULTIPLE = LOOT_ITEM_MULTIPLE:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
local LOOT_ITEM_PUSHED_MULTIPLE = LOOT_ITEM_PUSHED_MULTIPLE:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
local LOOT_ITEM_SELF = LOOT_ITEM_SELF:gsub("%%s", "(.+)")
local LOOT_ITEM_PUSHED_SELF = LOOT_ITEM_PUSHED_SELF:gsub("%%s", "(.+)")
local LOOT_ITEM = LOOT_ITEM:gsub("%%s", "(.+)")
local LOOT_ITEM_PUSHED = LOOT_ITEM_PUSHED:gsub("%%s", "(.+)")
local LOOT_ITEM_BONUS_ROLL_SELF = LOOT_ITEM_BONUS_ROLL_SELF:gsub("%%s", "(.+)")
local LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE = LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")

BG.Init(function()
    -- 拾取事件通报到屏幕中上
    local name = "lootTime"
    BG.options[name .. "reset"] = 8
    local f = CreateFrame("ScrollingMessageFrame", "BG.FrameLootMsg", UIParent, "BackdropTemplate")
    do
        f:SetSpacing(3)                                                       -- 行间隔
        f:SetFadeDuration(1)                                                  -- 淡出动画的时间
        f:SetTimeVisible(BiaoGe.options[name] or BG.options[name .. "reset"]) -- 可见时间
        f:SetJustifyH("LEFT")                                                 -- 对齐格式
        f:SetSize(700, 170)                                                   -- 大小
        f:SetFont(BIAOGE_TEXT_FONT, BiaoGe.options["lootFontSize"] or 20, "OUTLINE")
        f:SetFrameStrata("HIGH")
        f:SetFrameLevel(130)
        f:SetClampedToScreen(true)
        f:SetHyperlinksEnabled(true)
        f.name = L["装备记录通知"]
        f.homepoin = { "TOPLEFT", nil, "TOP", -200, 0 }
        if BiaoGe.point[f:GetName()] then
            BiaoGe.point[f:GetName()][2] = nil
            f:SetPoint(unpack(BiaoGe.point[f:GetName()]))
        else
            f:SetPoint(unpack(f.homepoin)) --设置显示位置
        end
        tinsert(BG.Movetable, f)
        BG.FrameLootMsg = f

        f.name = f:CreateFontString()
        f.name:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        f.name:SetTextColor(1, 1, 1, 1)
        f.name:SetText(L["装备记录通知"])
        f.name:SetPoint("TOP", 0, -5)
        f.name:Hide()

        BG.FrameLootMsg:SetScript("OnHyperlinkEnter", function(self, link, text, button)
            local arg1, arg2, arg3 = strsplit(":", link)
            if arg2 == "BiaoGeGuoQi" and arg3 == L["详细"] then
                GameTooltip:SetOwner(self, "ANCHOR_CURSOR", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(L["装备过期剩余时间"], 1, 1, 1)
                GameTooltip:AddLine(" ", 1, 1, 1)
                if #BG.itemGuoQiFrame.tbl == 0 then
                    GameTooltip:AddLine(L["背包里没有可交易的装备。"], 1, 0, 0)
                else
                    for i, v in ipairs(BG.itemGuoQiFrame.tbl) do
                        if i > 20 then
                            GameTooltip:AddLine("......", 1, 0.82, 0)
                            break
                        end
                        local link, itemID, time, b, i = v.link, v.itemID, v.time, v.b, v.i
                        local name, _, quality, level, _, _, _, _, _,
                        Texture, _, typeID, _, bindType = GetItemInfo(itemID)

                        local r, g, b = 0, 1, 0
                        if time < 30 then
                            r, g, b = 1, 0, 0
                        end
                        GameTooltip:AddDoubleLine(AddTexture(Texture) .. link, time .. "m", 1, 1, 1, r, g, b)
                    end
                end
                GameTooltip:Show()
            else
                local itemID = GetItemID(link)
                if itemID then
                    GameTooltip:SetOwner(self, "ANCHOR_CURSOR", 0, 0)
                    GameTooltip:ClearLines()
                    GameTooltip:SetHyperlink(BG.SetSpecIDToLink(link))
                    BG.SetZUGSetTooltip(itemID, BG.CursorIsInRight() and 'LEFT' or 'RIGHT')
                end
            end
        end)
        BG.FrameLootMsg:SetScript("OnHyperlinkLeave", function(self, link, text, button)
            GameTooltip:Hide()
        end)
        BG.FrameLootMsg:SetScript("OnHyperlinkClick", function(self, link, text, button)
            local arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11 = strsplit(":", link)
            if arg2 == "BiaoGeGuoQi" and arg3 == L["详细"] then
                BG.MainFrame:Show()
                BG.itemGuoQiFrame:Show()
                BG.ClickTabButton(BG.FBMainFrameTabNum)
            elseif arg2 == "BiaoGeGuoQi" and arg3 == L["设置为1小时内不再提醒"] then
                BiaoGe.lastGuoQiTime = GetServerTime() + 60 * 55
                BG.FrameLootMsg:AddMessage(BG.STC_b1(L["已设置为1小时内不再提醒。"]))
            elseif arg2 == "BiaoGeInSertItem" then
                local _saveZaXiangNum, itemID, FB, Texture, level, Hope, count, typeID, lootplayer = arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11
                if Hope == "0" then Hope = nil end
                _saveZaXiangNum = tonumber(_saveZaXiangNum)
                itemID = tonumber(itemID)
                Texture = tonumber(Texture)
                level = tonumber(level)
                count = tonumber(count)
                typeID = tonumber(typeID)
                if not saveZaXiangTbl[_saveZaXiangNum] then
                    saveZaXiangTbl[_saveZaXiangNum] = true
                    local numb = Maxb[FB] - 1
                    local link = select(2, GetItemInfo(itemID))
                    BG.AddLootItem(FB, numb, link, Texture, level, Hope, count, typeID, lootplayer)
                end
            else
                local name, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(link)
                if link then
                    if button == "RightButton" then
                        BG.CancelGuanZhu(link)
                    end
                    if IsShiftKeyDown() then
                        BG.InsertLink(text)
                    elseif IsAltKeyDown() then
                        if BG.IsML then -- 开始拍卖
                            BG.StartAuction(link, nil, nil, nil, button == "RightButton")
                        else            -- 关注装备
                            if button ~= "RightButton" then
                                BG.AddGuanZhu(link)
                            end
                        end
                    end
                end
            end
        end)
    end

    -- 部分BOSS自动切分配品质
    if BG.IsTitan or BGDEBUG then
        local map = {
            [309] = true,
            -- [0] = true,
        }
        local zone = {
            [L['疯狂之缘']] = 2,
            [L['血神祭坛']] = 2,
            -- [L['旧城区']] = 2,
        }
        local boss = {
            [788] = true,
            [793] = true,
        }

        local state, lastLootNum
        local GetLootMethod = GetLootMethod or C_PartyInfo.GetLootMethod
        local SetLootMethod = SetLootMethod or C_PartyInfo.SetLootMethod

        local function IsMasterloot()
            return UnitIsGroupLeader("player") and GetLootMethod() == 2
        end

        -- state：1 已进入指定区域，等待下次脱战时切换分配品质
        -- state：2 已切换分配品质，BOSS结束后或者离开指定区域时切换回原来的分配
        BG.RegisterEvent('ZONE_CHANGED', function(self)
            if BiaoGe.options.autoSetLootNum ~= 1 then return end
            local mapID = select(8, GetInstanceInfo())
            if not map[mapID] then return end
            local inZone = zone[GetSubZoneText()]
            if not inZone and state == 2 and lastLootNum then
                -- 离开目标区域但阈值未恢复，恢复它
                SetLootThreshold(lastLootNum)
                state, lastLootNum = nil, nil
            elseif inZone and IsMasterloot() then
                state = 1
            end
        end)

        BG.RegisterEvent('PLAYER_REGEN_ENABLED', function(self)
            if BiaoGe.options.autoSetLootNum ~= 1 then return end
            local mapID = select(8, GetInstanceInfo())
            if not map[mapID] then return end
            local lootNum = zone[GetSubZoneText()]
            if lootNum and IsMasterloot() and GetLootThreshold() > lootNum and state == 1 then
                lastLootNum = GetLootThreshold()
                BG.After(1.5, function()
                    SetLootThreshold(lootNum)
                    BG.After(1, function()
                        if GetLootThreshold() == lootNum then
                            BG.SendSystemMessage(format(L['已自动把分配品质切换至|c%s%s|r。'], select(4, GetItemQualityColor(2)), _G['ITEM_QUALITY' .. '2' .. '_DESC']))
                            state = 2
                        end
                    end)
                end)
            end
        end)
        BG.RegisterEvent('ENCOUNTER_END', function(self, event, ...)
            if BiaoGe.options.autoSetLootNum ~= 1 then return end
            local bossID, _, _, _, success = ...
            if success == 1 and boss[bossID] and IsMasterloot() and state == 2 and lastLootNum then
                BG.After(3, function()
                    SetLootThreshold(lastLootNum)
                    state, lastLootNum = nil, nil
                end)
            end
        end)
    end

    local trade
    local buy
    local quest

    BG.RegisterEvent("TRADE_ACCEPT_UPDATE", function(self, event, arg1) -- 屏蔽交易添加
        if arg1 == 1 then
            for i = 1, 6 do
                if GetTradeTargetItemInfo(i) then
                    trade = true
                    return
                end
            end
        end
        trade = nil
    end)
    BG.RegisterEvent("TRADE_CLOSED", function(self, event)
        trade = nil
    end)
    BG.RegisterEvent("MERCHANT_UPDATE", function(self, event) -- 屏蔽购买物品
        buy = true
        C_Timer.After(0.5, function()
            buy = nil
        end)
    end)
    BG.RegisterEvent({ "QUEST_TURNED_IN", "QUEST_FINISHED" }, function(self, event) -- 屏蔽任务物品
        quest = true
        C_Timer.After(0.5, function()
            quest = nil
        end)
    end)

    -- 装备未拾取提醒
    local remindUpdateFrame = CreateFrame("Frame")
    local function NotLootRemind()
        if BiaoGe.options.autoLoot == 1 and BiaoGe.options.autolootRemind == 1
            and IsMasterLooter() then
            remindUpdateFrame.t = 0
            remindUpdateFrame:SetScript("OnUpdate", function(self, t)
                self.t = self.t + t
                if self.t >= 30 then
                    if IsMasterLooter() then
                        BG.FrameLootMsg:AddMessage(BG.STC_r1(L["提醒：你可能还没拾取刚击杀BOSS的掉落哦！"]))
                        PlaySoundFile(ns.Interface .. "Media\\sound\\other\\remind.mp3", "Master")
                    end
                    self:SetScript("OnUpdate", nil)
                end
            end)
        end
    end

    local numb
    local lasttime = 0
    local _time
    local start
    local function NormalizeEncounterName(name)
        return (name:gsub("‧", "·"):gsub("・", "·"))
    end
    local function GetEncounterIndex(FB, bossID, bossName)
        if not BG.IsForever then return BG.GetBossIndexByBossID(bossID, FB) end
        if bossID then
            local index = BG.GetBossIndexByBossID(bossID, FB)
            if index then return index end
        end
        local rows = BG.Loot.encounterNames[FB]
        if rows and bossName then
            bossName = NormalizeEncounterName(bossName)
            for index, names in ipairs(rows) do
                for _, name in ipairs(names) do
                    if NormalizeEncounterName(name) == bossName then return index end
                end
            end
        end
    end
    local function IsBWLsod_boss5orboss6(bossID)
        if BG.IsVanilla_Sod and (bossID == 614 or bossID == 615) then
            return 5
        end
    end
    -- 获取BOSS战ID
    BG.RegisterEvent("ENCOUNTER_START", function(self, event, ...)
        local bossID, bossName = ...
        local FB = BG.FB2
        if not FB then return end
        start = true
        if IsBWLsod_boss5orboss6(bossID) then
            numb = IsBWLsod_boss5orboss6(bossID)
            lasttime = GetTime()
        else
            local _numb = GetEncounterIndex(FB, bossID, bossName)
            if _numb then
                numb = _numb
                lasttime = GetTime()
            end
        end
    end)
    BG.RegisterEvent("ENCOUNTER_END", function(self, event, ...)
        local bossID, bossName, _, _, success = ...
        local FB = BG.FB2
        if not FB then return end
        if bossID == 1191 or success == 1 then
            if IsBWLsod_boss5orboss6(bossID) then
                numb = IsBWLsod_boss5orboss6(bossID)
                lasttime = GetTime()
            else
                local _numb = GetEncounterIndex(FB, bossID, bossName)
                if _numb then
                    numb = _numb
                    lasttime = GetTime()
                    start = nil
                    BiaoGe[FB].raidRoster = { time = GetServerTime(), realm = BG.realmName, roster = {} }
                    for i, v in ipairs(BG.raidRosterInfo) do
                        tinsert(BiaoGe[FB].raidRoster.roster, v.name)
                    end
                    NotLootRemind()
                end
            end
            BG.ShowNotLootTips(bossID)
        else
            numb = Maxb[FB] - 1
            start = nil
        end
    end)
    -- 击杀BOSS x秒后进入下一次战斗，就变回杂项
    BG.RegisterEvent("PLAYER_REGEN_DISABLED", function(self, event)
        local FB = BG.FB2
        if not FB then return end
        if start then return end
        _time = GetTime()
        if numb ~= Maxb[FB] - 1 then
            if _time - lasttime >= 45 then
                numb = Maxb[FB] - 1
            end
        end
    end)

    -- 记录拾取信息
    local lootLogItem
    local function AddLootLog(FB, numb, i, lootplayer, count)
        if lootplayer and lootplayer ~= "" then
            BiaoGe[FB]["boss" .. numb]["loot" .. i] = BiaoGe[FB]["boss" .. numb]["loot" .. i] or {}
            tinsert(BiaoGe[FB]["boss" .. numb]["loot" .. i], {
                time = GetServerTime(),
                player = lootplayer,
                class = select(2, UnitClass(lootplayer)),
                count = count,
                itemID = lootLogItem,
            })
        end
    end

    -- 记录物品进表格
    local biaogefull
    local function AddLootItem(FB, numb, link, Texture, level, Hope, count, typeID, lootplayer, notlater, fromLast, hasItem)
        local itemID = GetItemID(link)
        local icon
        if hasItem == nil then
            hasItem = BG.GetItemCount(itemID) ~= 0
        end
        if hasItem then
            icon = AddTexture("interface/raidframe/readycheck-ready")
        else
            icon = BG.LootFilterClassItem(link)
        end
        local levelText = ""
        if typeID == 2 or typeID == 4 then
            levelText = "(" .. level .. ")"
        end
        local startI, endI, addI = 1, BG.GetMaxi(FB, numb), 1
        if fromLast then
            startI, endI, addI = BG.GetMaxi(FB, numb), 1, -1
        end
        for i = startI, endI, addI do
            local zb = BG.Frame[FB]["boss" .. numb]["zhuangbei" .. i]
            local zbNext = BG.Frame[FB]["boss" .. numb]["zhuangbei" .. (i + addI)]
            local duizhangzb = BG.DuiZhangFrame[FB]["boss" .. numb]["zhuangbei" .. i]
            if zb and zb:GetText() == "" then
                if Hope then
                    BiaoGe[FB]["boss" .. numb]["guanzhu" .. i] = true
                    BG.Frame[FB]["boss" .. numb]["guanzhu" .. i]:Show()
                end
                local text
                if count == 1 then
                    text = link
                    if BiaoGe.options["autolootNotice"] == 1 then
                        BG.FrameLootMsg:AddMessage(icon .. "|cff00BFFF" ..
                            format(L["已自动记入表格：%s%s%s => %s<%s>%s"], RR, (AddTexture(Texture) .. link),
                                levelText, "|cff" .. BG.Boss[FB]["boss" .. numb]["color"],
                                BG.Boss[FB]["boss" .. numb]["name2"], RR) .. icon)
                    end
                else
                    text = link .. "x" .. count
                    if BiaoGe.options["autolootNotice"] == 1 then
                        BG.FrameLootMsg:AddMessage(icon .. "|cff00BFFF" ..
                            format(L["已自动记入表格：%s%s%s x%d => %s<%s>%s"], RR, (AddTexture(Texture) .. link),
                                levelText, count, "|cff" .. BG.Boss[FB]["boss" .. numb]["color"],
                                BG.Boss[FB]["boss" .. numb]["name2"], RR) .. icon)
                    end
                end
                zb:SetText(text)
                if duizhangzb then duizhangzb:SetText(text) end
                if count == 1 then
                    zb:SetCursorPosition(0)
                    if duizhangzb then duizhangzb:SetCursorPosition(0) end
                end
                BiaoGe[FB]["boss" .. numb]["zhuangbei" .. i] = text
                AddLootLog(FB, numb, i, lootplayer, count)
                BG.UpdateCPMoney(itemID, count, FB, numb, i)
                return
            elseif zb and not zbNext then
                local inSertItem = ""
                if numb ~= Maxb[FB] - 1 then
                    local has
                    for i = 1, BG.GetMaxi(FB, numb) do
                        local zb = BG.Frame[FB]["boss" .. Maxb[FB] - 1]["zhuangbei" .. i]
                        if zb and zb:GetText() == "" then
                            has = true
                            break
                        end
                    end
                    if has then
                        local Hope = Hope and 1 or 0
                        saveZaXiangNum = saveZaXiangNum + 1
                        inSertItem = " |cffFFFF00|Hgarrmission:" .. format("BiaoGeInSertItem:%s:%s:%s:%s:%s:%s:%s:%s:%s",
                            saveZaXiangNum, itemID, FB, Texture, level, Hope, count, typeID, lootplayer or "") .. "|h[" .. L["点击记入杂项"] .. "]|h|r"
                    end
                end

                BG.FrameLootMsg:AddMessage(icon .. format(
                    "|cffDC143C" .. L["自动记录失败：%s%s%s。因为%s< %s >%s的格子满了"], RR,
                    (AddTexture(Texture) .. link), levelText, "|cff" .. BG.Boss[FB]["boss" .. numb]["color"],
                    BG.Boss[FB]["boss" .. numb]["name2"], RR) .. inSertItem .. icon)
                if not biaogefull then
                    biaogefull = true
                    BG.After(1, function()
                        biaogefull = false
                    end)
                    BG.PlaySound("biaogefull")
                end
                return
            end
        end
    end
    local function AddLootItem_stackCount(FB, numb, link, Texture, level, Hope, count, typeID, lootplayer, hasItem)
        local yes
        local levelText = ""
        if typeID == 2 or typeID == 4 then
            levelText = "(" .. level .. ")"
        end
        local itemID = GetItemID(link)
        for b = 1, Maxb[FB] do
            for i = 1, BG.GetMaxi(FB, b) do
                local zb = BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]
                local duizhangzb = BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i]
                if zb then
                    if itemID == GetItemID(zb:GetText()) then
                        if Hope then
                            BiaoGe[FB]["boss" .. b]["guanzhu" .. i] = true
                            BG.Frame[FB]["boss" .. b]["guanzhu" .. i]:Show()
                        end
                        AddLootLog(FB, b, i, lootplayer, count)
                        count = count + (tonumber(strmatch(zb:GetText(), "|h%[.*%]|h|r[*xX%s]-(%d+)")) or 1)
                        local text = link .. "x" .. count
                        zb:SetText(text)
                        if duizhangzb then duizhangzb:SetText(text) end
                        -- zb:SetCursorPosition(0)
                        -- duizhangzb:SetCursorPosition(0)
                        BiaoGe[FB]["boss" .. b]["zhuangbei" .. i] = text
                        local icon
                        if hasItem == nil then
                            hasItem = BG.GetItemCount(link) ~= 0
                        end
                        if hasItem then
                            icon = AddTexture("interface/raidframe/readycheck-ready")
                        else
                            icon = BG.LootFilterClassItem(link)
                        end
                        if BiaoGe.options["autolootNotice"] == 1 then
                            BG.FrameLootMsg:AddMessage(icon .. "|cff00BFFF" ..
                                format(L["已自动记入表格：%s%s%s x%d => %s<%s>%s"], RR, (AddTexture(Texture) .. link),
                                    levelText, count, "|cff" .. BG.Boss[FB]["boss" .. b]["color"],
                                    BG.Boss[FB]["boss" .. b]["name2"], RR) .. icon)
                        end
                        BG.UpdateCPMoney(itemID, count, FB, b, i)
                        return
                    end
                end
            end
        end
        -- 如果表格里没这个物品，则记录到杂项里
        if not yes then
            local numb = Maxb[FB] - 1
            AddLootItem(FB, numb, link, Texture, level, Hope, count, typeID, lootplayer, "notlater", nil, hasItem)
            return
        end
    end
    BG.AddLootItem_stackCount = AddLootItem_stackCount
    BG.AddLootItem = AddLootItem

    local lootQueue = {}
    local lootQueueHead = 1
    local lootQueueTail = 0
    local lootQueueFrame = CreateFrame("Frame")
    local lootQueueInterval = 0.1

    local function ProcessLootTask(task)
        local FB = task.FB
        local lootplayer = task.lootplayer
        local link = task.link
        local count = task.count
        local itemID = task.itemID
        local level = task.level
        local stackCount = task.stackCount
        local Texture = task.Texture
        local typeID = task.typeID
        local subclassID = task.subclassID
        local toZaxiang = task.toZaxiang
        local hasItem = task.hasItem
        local leiTingItemID = BG.GetLeiTingItem(itemID, FB)

        -- 更新装备库已掉落显示
        if BG.ItemLibMainFrame:IsVisible() then
            -- 装备库
            local count = BG.ItemLibMainFrame.buttoncount
            if count then
                for i = 1, count do
                    local get = BG.ItemLibMainFrame.buttons[i].get
                    local _itemID = BG.ItemLibMainFrame.buttons[i].itemID
                    if _itemID == leiTingItemID then
                        get.looted:Show()
                        break
                    end
                end
            end
            -- 心愿汇总
            for k, bt in pairs(BG.ItemLibMainFrame.Hope) do
                if type(bt) == "table" and bt.EquipLoc then
                    local _itemID = GetItemID(bt:GetText())
                    if _itemID == leiTingItemID then
                        bt.looted:Show()
                    end
                end
            end
        end
        -- 心愿装备
        local isHope = BG.IsHope(leiTingItemID, FB)
        if isHope then
            BG.FrameLootMsg:AddMessage(BG.STC_g1(format(L["你的心愿达成啦！！！>>>>> %s(%s) <<<<<"],
                (AddTexture(Texture) .. link), level)))
            BG.PlaySound("hope")
        end
        -- 特殊物品固定记录到对应BOSS
        local __b = BG.Loot.itemToBoss[FB] and BG.Loot.itemToBoss[FB][itemID]
        if __b then
            AddLootItem(FB, __b, link, Texture, level, isHope, count, typeID, lootplayer, nil, nil, hasItem)
            return
        end
        -- 可堆叠物品记录到杂项
        if stackCount ~= 1 then
            if FB == "TOCtitan" then
                -- 物品合并记录
                local gem = BG.Loot.itemPack[itemID]
                if gem then
                    BG.OnItemLoad(gem):ContinueOnItemLoad(function()
                        local _, link, _, level, _, _, _, _, _, Texture = GetItemInfo(gem)
                        lootLogItem = itemID
                        AddLootItem_stackCount(FB, nil, link, Texture, level, isHope, count, typeID, lootplayer, hasItem)
                        lootLogItem = nil
                    end)
                    return
                end
            end
            AddLootItem_stackCount(FB, nil, link, Texture, level, isHope, count, typeID, lootplayer, hasItem)
            return
        end
        -- 特殊物品总是记录到杂项
        if BG.Loot.zaXiangItems[itemID] or toZaxiang then
            local numb = Maxb[FB] - 1
            AddLootItem(FB, numb, link, Texture, level, isHope, count, typeID, lootplayer, nil, nil, hasItem)
            return
        end
        -- 图纸、坐骑记录到杂项
        if typeID == 9 or (typeID == 15 and subclassID == 5) then
            local numb = Maxb[FB] - 1
            AddLootItem(FB, numb, link, Texture, level, isHope, count, typeID, lootplayer, nil, typeID == 9, hasItem)
            return
        end
        -- TOC嘉奖宝箱通过读取掉落列表来记录装备
        if FB == "TOC" and itemID ~= 47242 then
            local difID = GetRaidDifficultyID()
            local hard
            if difID == 6 or difID == 194 then
                hard = "H25"
            elseif difID == 5 or difID == 193 then
                hard = "H10"
            elseif difID == 4 or difID == 176 then
                hard = "N25"
            elseif difID == 3 or difID == 175 then
                hard = "N10"
            end
            if hard == "H25" or hard == "H10" then
                for i, _itemID in ipairs(BG.Loot.TOC[hard].boss6) do
                    if itemID == _itemID then
                        local numb = 6
                        AddLootItem(FB, numb, link, Texture, level, isHope, count, typeID, lootplayer, nil, nil, hasItem)
                        return
                    end
                end
            end
            for b = 3, 4 do
                for i, _itemID in ipairs(BG.Loot.TOC[hard]["boss" .. b]) do
                    if itemID == _itemID then
                        local numb = b
                        AddLootItem(FB, numb, link, Texture, level, isHope, count, typeID, lootplayer, nil, nil, hasItem)
                        return
                    end
                end
            end
        end
        -- plus神庙老3
        if FB == "Temple" then
            for _, _itemID in pairs(BG.Loot.Temple.N.boss3) do
                if itemID == _itemID then
                    local numb = 3
                    AddLootItem(FB, numb, link, Texture, level, isHope, count, typeID, lootplayer, nil, nil, hasItem)
                    return
                end
            end
        end
        -- 正常拾取
        local numb = task.numb
        if not numb then
            numb = Maxb[FB] - 1 -- 第一个boss前的小怪设为杂项
        end
        AddLootItem(FB, numb, link, Texture, level, isHope, count, typeID, lootplayer, nil, nil, hasItem)
    end

    local function StopLootQueue()
        lootQueueFrame:SetScript("OnUpdate", nil)
        lootQueueFrame.elapsed = 0
        lootQueue = {}
        lootQueueHead = 1
        lootQueueTail = 0
    end

    local function ProcessLootQueue(self, elapsed)
        self.elapsed = (self.elapsed or 0) + elapsed
        if self.elapsed < lootQueueInterval then return end
        self.elapsed = 0

        local task = lootQueue[lootQueueHead]
        if not task then
            StopLootQueue()
            return
        end

        lootQueue[lootQueueHead] = nil
        lootQueueHead = lootQueueHead + 1
        ProcessLootTask(task)

        if lootQueueHead > lootQueueTail then
            StopLootQueue()
        end
    end

    local function AddLootTask(task)
        lootQueueTail = lootQueueTail + 1
        lootQueue[lootQueueTail] = task
        if not lootQueueFrame:GetScript("OnUpdate") then
            lootQueueFrame.elapsed = 0
            lootQueueFrame:SetScript("OnUpdate", ProcessLootQueue)
        end
    end

    -- 拾取事件监听
    local function LootItem(self, event, msg, ...)
        if BG.IsSecret(msg) then return end
        if BiaoGe.options["autoLoot"] ~= 1 then -- 有没勾选自动记录功能
            return
        end

        local FB = BG.FB2
        local outsideRaid
        if BG.DeBug then
            FB = BG.FB1
        elseif BG.IsForever and not IsInInstance() then
            if not IsInRaid(1) then return end
            outsideRaid = true
            FB = BG.FB1 -- 副本外分解所得记入当前表格
        elseif FB == 'UBRSforever' and not IsInRaid(1) then
            return
        end
        if not FB then return end

        if not outsideRaid then -- MOP幸运币ROLL到装备时自动删除心愿和关注
            local link = msg:match(LOOT_ITEM_BONUS_ROLL_SELF)
            if not link then
                link = msg:match(LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE)
            end
            if link then
                local itemID = GetItemID(link)
                BG.CancelGuanZhuAndHopeInTrade(itemID)
                return
            end
        end

        local lootplayer, link, count
        link, count = msg:match(LOOT_ITEM_SELF_MULTIPLE)
        if (not link) then
            link, count = msg:match(LOOT_ITEM_PUSHED_SELF_MULTIPLE)
            if (not link) then
                link = msg:match(LOOT_ITEM_SELF)
                if (not link) then
                    link = msg:match(LOOT_ITEM_PUSHED_SELF)
                    if (not link) then
                        lootplayer, link, count = msg:match(LOOT_ITEM_MULTIPLE)
                        if (not link) then
                            lootplayer, link, count = msg:match(LOOT_ITEM_PUSHED_MULTIPLE)
                            if (not link) then
                                lootplayer, link = msg:match(LOOT_ITEM)
                                if (not link) then
                                    lootplayer, link = msg:match(LOOT_ITEM_PUSHED)
                                end
                            end
                        end
                    end
                end
            end
        end

        if trade and not lootplayer then return end -- 你刚完成交易并获得物品
        if buy and not lootplayer then return end   -- 你刚购买了物品
        if quest and not lootplayer then return end -- 是否获得了任务物品
        if not link then return end
        local itemID = GetItemID(link)
        if outsideRaid and itemID ~= 274030 then return end
        if lootplayer and BG.IsForever then
            lootplayer = lootplayer:gsub("%-", " ")
        end
        if not lootplayer then
            lootplayer = BG.myName
        end
        count = tonumber(count)
        if not count then count = 1 end

        local name, _, quality, level, _, _, _, stackCount, _, Texture, _, typeID, subclassID, bindType = GetItemInfo(link)
        if bindType == 4 then return end             -- 属于任务物品的不记录
        if BG.Loot.blacklist[itemID] then return end -- 过滤黑名单物品
        if stackCount == 1 and BG.Loot.stackItems[itemID] then
            stackCount = 10
        end
        if stackCount ~= 1 and BG.Loot.noStackItems[itemID] then
            stackCount = 1
        end
        local toZaxiang
        local Iswhitelist = BG.Loot.whitelist[itemID] or BG.DeBug -- 过滤白名单物品
        if not Iswhitelist then
            if BG.verLess2 or BG.IsRetail then
                if typeID == 9 and quality >= 3 then -- 60服或正式服蓝色图纸
                    Iswhitelist = true
                end
            end
            if BG.IsRetail then
                local t = BG.GetTooltipTextLeftAll(link)
                if t:find(ITEM_ACCOUNTBOUND_UNTIL_EQUIP) then -- 装备前战团绑定
                    return
                elseif t:find(TOY) then
                    toZaxiang = true
                    Iswhitelist = true
                end
            end
            if not Iswhitelist then
                if quality < BG.lootQuality[FB] then
                    return
                end
                -- 不记录牌子、宝石、住宅
                if typeID == 10 or typeID == 3 or typeID == 20 then
                    return
                end
                -- 过滤附魔分解的物品（例如：深渊水晶），subclassID==0 是60年代的附魔材料子分类
                if typeID == 7 and (subclassID == 12 or subclassID == 0) then
                    return
                end
            end
        end
        remindUpdateFrame:SetScript("OnUpdate", nil)

        local countItemID = itemID
        if stackCount ~= 1 and FB == "TOCtitan" and BG.Loot.itemPack[itemID] then
            countItemID = BG.Loot.itemPack[itemID]
        end
        local hasItem = BG.GetItemCount(countItemID) ~= 0

        AddLootTask({
            FB = FB,
            numb = numb,
            lootplayer = lootplayer,
            link = link,
            count = count,
            itemID = itemID,
            level = level,
            stackCount = stackCount,
            Texture = Texture,
            typeID = typeID,
            subclassID = subclassID,
            toZaxiang = toZaxiang,
            hasItem = hasItem,
        })
    end
    ns.LootItem = LootItem

    BG.RegisterEvent("CHAT_MSG_LOOT", LootItem)
end)

-- 一键拾取
BG.Init2(function()
    local blackList = {
        52019, -- 小宝的丝带
        46110, -- 弗蕾亚 [炼金师的宝箱]
    }

    local assignedPlayers = {}
    local lootInfo = {}
    local lootGeneration = 0
    local GetInfos, lastMap
    local ShowRaidMember, UpdateAssignmentButton

    local function GetAssignmentKey(info)
        return info.key or (info.isGem and "gem" or info.itemID)
    end

    local function MatchesItem(info, itemID)
        return itemID and (info.itemID == itemID or
            (info.itemIDs and BG.ValueInTable(info.itemIDs, itemID)))
    end

    local function GetAssignedInfo(itemID)
        for _, info in ipairs(GetInfos()) do
            local player = assignedPlayers[GetAssignmentKey(info)]
            if player and MatchesItem(info, itemID) then
                return info, player
            end
        end
    end

    local function HideAssignmentFrames()
        for _, bt in ipairs(BG.autoLootButton.SPbuttons) do
            if bt.frame then bt.frame:Hide() end
        end
    end

    local function IsTrueLoot(quality, bindType, itemStackCount, typeID, itemLink)
        local _quality = GetLootThreshold()
        if _quality and quality and quality < _quality then
            return false
        end

        local itemID = GetItemID(itemLink)
        if itemID then
            if GetAssignedInfo(itemID) then
                return false
            end
            if BG.ValueInTable(blackList, itemID) then
                return false
            end
        end

        if bindType == 4 then                            -- 任务物品
            return false
        elseif bindType == 1 and itemStackCount > 1 then -- 拾取绑定且堆叠数量大于1
            return false
        end
        return true
    end

    local parent = ElvLootFrame or XLootFrame or LootFrame
    BG.autoLootButton = BG.CreateButton(parent)
    function BG.autoLootButton:OnEnter()
        self.isOnter = true
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
        GameTooltip:ClearLines()
        GameTooltip:AddLine(L["一键分配"], 1, 1, 1, true)
        GameTooltip:AddLine(L["把全部可交易的物品分配给自己。"], 1, 0.82, 0, true)
        GameTooltip:AddLine(BG.STC_dis(L["你可在插件设置-BiaoGe-其他功能里关闭这个功能。"]), 0.5, 0.5, 0.5, true)

        local items = {}
        for li = 1, GetNumLootItems() do
            if LootSlotHasItem(li) then
                local itemLink = GetLootSlotLink(li)
                if itemLink and GetItemID(itemLink) then
                    local name, link, quality, level, _, _, _, itemStackCount, _, Texture,
                    _, typeID, _, bindType = GetItemInfo(itemLink)
                    if level and IsTrueLoot(quality, bindType, itemStackCount, typeID, itemLink) then
                        tinsert(items, AddTexture(Texture, -3) .. link .. "|cffFFFFFF(" .. level .. ")|r")
                    end
                end
            end
        end
        GameTooltip:AddLine(" ", 1, 1, 0, true)
        GameTooltip:AddLine(L["点击后会把这些物品分配给你："], 1, 1, 0, true)
        if next(items) then
            for i, item in ipairs(items) do
                GameTooltip:AddLine(i .. ". " .. item, 1, 1, 0)
            end
        else
            GameTooltip:AddLine(BG.STC_dis(L["没有符合条件的物品。"]), 1, 1, 0, true)
        end

        for _, info in ipairs(GetInfos()) do
            local cpPlayer = assignedPlayers[GetAssignmentKey(info)]
            local items = {}
            for li = 1, cpPlayer and GetNumLootItems() or 0 do
                for ci = 1, GetNumGroupMembers() do
                    if LootSlotHasItem(li) and GetMasterLootCandidate(li, ci) == cpPlayer then
                        local itemLink = GetLootSlotLink(li)
                        if itemLink and GetItemID(itemLink) then
                            local itemID = GetItemID(itemLink)
                            if MatchesItem(info, itemID) then
                                local name, link, quality, level, _, _, _, itemStackCount, _, Texture,
                                _, typeID, _, bindType = GetItemInfo(itemLink)
                                if level then
                                    tinsert(items, AddTexture(Texture, -3) .. link .. "|cffFFFFFF(" .. level .. ")|r")
                                end
                            end
                        end
                        break
                    end
                end
            end
            if next(items) then
                GameTooltip:AddLine(" ", 1, 1, 0, true)
                GameTooltip:AddLine(format(L["这些物品分配给>%s<："], SetClassCFF(cpPlayer)), 1, 1, 0, true)
                for i, item in ipairs(items) do
                    GameTooltip:AddLine(i .. ". " .. item, 1, 1, 0)
                end
            end
        end
        GameTooltip:Show()
    end

    function BG.autoLootButton:GiveLoot(onlyAssigned, autoOnly)
        if not IsMasterLooter() then return end
        if not onlyAssigned then
            for li = GetNumLootItems(), 1, -1 do
                if LootSlotHasItem(li) then
                    local itemLink = GetLootSlotLink(li)
                    if itemLink and GetItemID(itemLink) then
                        local _, _, quality, _, _, _, _, itemStackCount, _, _,
                        _, typeID, _, bindType = GetItemInfo(itemLink)
                        if IsTrueLoot(quality, bindType, itemStackCount, typeID, itemLink) then
                            for ci = 1, GetNumGroupMembers() do
                                if GetMasterLootCandidate(li, ci) == BG.myName then
                                    GiveMasterLoot(li, ci)
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end

        local mapID = select(8, GetInstanceInfo())
        local generation = lootGeneration
        local assignments = {}
        for _, info in ipairs(GetInfos()) do
            local key = GetAssignmentKey(info)
            local player = assignedPlayers[key]
            if player and (not autoOnly or info.autoGive) then
                tinsert(assignments, { info = info, key = key, player = player })
            end
        end
        BG.After(0, function()
            if generation ~= lootGeneration or not IsMasterLooter() or select(8, GetInstanceInfo()) ~= mapID then return end
            for _, assignment in ipairs(assignments) do
                local info, player = assignment.info, assignment.player
                if assignedPlayers[assignment.key] == player then
                    for li = GetNumLootItems(), 1, -1 do
                        if LootSlotHasItem(li) and MatchesItem(info, GetItemID(GetLootSlotLink(li))) then
                            for ci = 1, GetNumGroupMembers() do
                                if GetMasterLootCandidate(li, ci) == player then
                                    GiveMasterLoot(li, ci)
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    do
        BG.autoLootButton:SetPoint("BOTTOM", parent, "TOP", 0, 0)
        BG.autoLootButton:SetText(L["一键分配"])
        BG.autoLootButton:SetSize(BG.autoLootButton:GetFontString():GetStringWidth() + 10, 25)
        BG.autoLootButton:SetFrameLevel(parent:GetFrameLevel() + 10)
        BG.autoLootButton:Hide()
        BG.autoLootButton = BG.autoLootButton
        BG.autoLootButton:SetScript("OnEnter", BG.autoLootButton.OnEnter)
        BG.autoLootButton:SetScript("OnLeave", function(self)
            self.isOnter = false
            GameTooltip:Hide()
        end)

        -- 拾取时一键拍装备
        local function GetAuctionLootItems()
            local itemInfo = {}
            local items = {}
            local FB = BG.FB1
            for li = 1, GetNumLootItems() do
                if LootSlotHasItem(li) then
                    local link = GetLootSlotLink(li)
                    if link then
                        local itemID = GetItemID(link)
                        local money = itemID and BG.GetPresetMoney(link, FB)
                        if money then
                            local _, _, _, level, _, _, _, _, _, texture = GetItemInfo(link)
                            if level and texture then
                                tinsert(items, format(L["%s%s|cffffffff(%s)|r |cffFFD100起拍价:%s|r"],
                                    AddTexture(texture, -3), link, level, money))
                                tinsert(itemInfo, { itemID = itemID, link = link, money = money })
                            end
                        end
                    end
                end
            end
            return itemInfo, items
        end

        local bt = BG.CreateButton(BG.autoLootButton)
        bt:SetPoint("LEFT", BG.autoLootButton, "RIGHT", 2, 0)
        bt:SetText(L["开拍"])
        bt:SetSize(bt:GetFontString():GetStringWidth() + 10, BG.autoLootButton:GetHeight())
        BG.auctionLootButton = bt

        local function StartLootAuction(itemInfo)
            bt:Disable()
            BG.After(5, function()
                bt:Enable()
            end)

            local isGen2 = BiaoGe.Auction.gen == 2
            local mod = BiaoGe.Auction.mod
            local resetThreshold = max(tonumber(BiaoGe.Auction.resetThreshold) or 0, 10)
            local duration = tonumber(BiaoGe.Auction.duration) or 0
            if duration <= 1 then
                duration = 40
            end

            for i, v in ipairs(itemInfo) do
                local itemID, money, link = v.itemID, v.money, v.link
                BG.After(i - 1, function()
                    BG.SendStartAuctionMsg(isGen2, itemID, money, duration, mod, link, resetThreshold)
                end)
            end
        end
        bt:SetScript("OnClick", function()
            if not IsMasterLooter() then return end
            local itemInfo = GetAuctionLootItems()
            if not next(itemInfo) then return end
            BG.PlaySound(1)
            StartLootAuction(itemInfo)
        end)
        BG.autoLootButton:SetScript("OnClick", function(self)
            BG.PlaySound(1)
            -- 分配后拾取槽可能清空，先记录待拍装备。
            local itemInfo
            if BiaoGe.options.auctionOnGiveLoot == 1 and bt:IsEnabled() and IsMasterLooter() then
                itemInfo = GetAuctionLootItems()
            end
            self:GiveLoot()
            if itemInfo and next(itemInfo) then
                StartLootAuction(itemInfo)
            end
        end)
        bt:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["开拍"], 1, 1, 1, true)
            GameTooltip:AddLine(L["对拾取框里有预设价格的装备发起拍卖。"], 1, 0.82, 0, true)

            local _, items = GetAuctionLootItems()
            GameTooltip:AddLine(" ", 1, 1, 0, true)
            if next(items) then
                GameTooltip:AddLine(L["点击后以下装备将发起拍卖："], 1, 1, 0, true)
                for i, item in ipairs(items) do
                    GameTooltip:AddLine(i .. ". " .. item, 1, 1, 0)
                end
            else
                GameTooltip:AddLine(L["拾取框里没有预设价格的装备。"], .5, .5, .5, true)
                GameTooltip:AddLine(L["在BiaoGe底部预设价格标签里设价格。"], .5, .5, .5, true)
            end
            GameTooltip:Show()
        end)
        bt:SetScript("OnLeave", GameTooltip_Hide)

        BG.autoLootButton.SPbuttons = {}
    end

    local function CreateAssignmentButton()
        local bt = CreateFrame("Button", nil, BG.autoLootButton)
        bt:SetSize(1, 20)
        bt:SetNormalFontObject(BG.FontGreen15)
        bt:SetDisabledFontObject(BG.FontDis15)
        bt:SetHighlightFontObject(BG.FontWhite15)
        bt:RegisterForClicks("AnyUp")
        bt.owner = BG.autoLootButton
        bt.ShowRaidMember = ShowRaidMember
        bt.Update = UpdateAssignmentButton
        BG.SetTextHighlightTexture(bt)
        bt:SetScript("OnClick", function(self, button)
            if self.clickTime and GetTime() < self.clickTime then return end
            BG.PlaySound(1)
            if button == "LeftButton" then
                if self.frame and self.frame:IsVisible() then
                    self.frame:Hide()
                else
                    HideAssignmentFrames()
                    self:ShowRaidMember()
                end
            elseif button == "RightButton" then
                if self.frame then self.frame:Hide() end
                assignedPlayers[self.key] = nil
                self.owner:UpdateAssignments()
            end
        end)
        bt:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(self.title, 1, 1, 1, true)
            GameTooltip:AddLine(AddTexture("LEFT") .. L["选择指定人员"], 1, 0.82, 0, true)
            GameTooltip:AddLine(AddTexture("RIGHT") .. L["清除指定人员"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        bt:SetScript("OnLeave", GameTooltip_Hide)
        return bt
    end

    ShowRaidMember = function(self)
        local mainFrame = CreateFrame("Frame", nil, self, "BackdropTemplate")
        do
            mainFrame:SetBackdrop({
                bgFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeSize = 1,
            })
            mainFrame:SetBackdropColor(0, 0, 0, .9)
            mainFrame:SetBackdropBorderColor(1, 1, 1, .5)
            mainFrame:SetSize(405, 330)
            mainFrame:SetPoint("TOPLEFT", self, "TOPRIGHT", 5, 0)
            mainFrame:SetFrameLevel(200)
            mainFrame:SetToplevel(true)
            mainFrame:EnableMouse(true)
            mainFrame:SetClampedToScreen(true)
            mainFrame.buttons = {}
            self.frame = mainFrame
            BG.CreateCloseButton(mainFrame)
            mainFrame:SetScript("OnHide", function(self)
                self:Hide()
            end)
        end

        local function CreateRaidButton(i)
            local f = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
            do
                f:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1,
                })
                f:SetBackdropColor(0, 0, 0, .2)
                f:SetBackdropBorderColor(1, 1, 1, .2)
                f:SetSize(90, 25)
                if i == 1 then
                    f:SetPoint("TOPLEFT", 15, -25)

                    local text = f:CreateFontString()
                    text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                    text:SetPoint("BOTTOM", f, "TOP", 0, 2)
                    text:SetText(1)
                    text:SetTextColor(.5, .5, .5)
                elseif i == 21 then
                    f:SetPoint("TOPLEFT", mainFrame.buttons[5], "BOTTOMLEFT", 0, -30)

                    local text = f:CreateFontString()
                    text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                    text:SetPoint("BOTTOM", f, "TOP", 0, 2)
                    text:SetText((i - 1) / 5 + 1)
                    text:SetTextColor(.5, .5, .5)
                elseif (i - 1) % 5 == 0 then
                    f:SetPoint("TOPLEFT", mainFrame.buttons[i - 5], "TOPRIGHT", 5, 0)

                    local text = f:CreateFontString()
                    text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                    text:SetPoint("BOTTOM", f, "TOP", 0, 2)
                    text:SetText((i - 1) / 5 + 1)
                    text:SetTextColor(.5, .5, .5)
                else
                    f:SetPoint("TOPLEFT", mainFrame.buttons[i - 1], "BOTTOMLEFT", 0, -1)
                end
                tinsert(mainFrame.buttons, f)

                local tex = f:CreateTexture()
                tex:SetPoint("CENTER", f, "TOPLEFT", 2, -2)
                tex:SetSize(10, 10)
                f.icon = tex

                local text = f:CreateFontString()
                text:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                text:SetPoint("LEFT", 2, 0)
                text:SetWidth(f:GetWidth() - 5)
                text:SetJustifyH("LEFT")
                text:SetWordWrap(false)
                f.nameText = text
            end

            function f:GetPlayer()
                return f.player
            end

            f:SetScript("OnMouseDown", function()
                if not f:GetPlayer() then return end
                BG.PlaySound(1)
                assignedPlayers[self.key] = f.player
                lastMap = select(8, GetInstanceInfo())
                mainFrame:Hide()
                self.owner:UpdateAssignments()
            end)

            f:SetScript("OnEnter", function()
                if f:GetPlayer() then
                    f:SetBackdropColor(.5, .5, .5, .2)
                end
            end)
            f:SetScript("OnLeave", function()
                f:SetBackdropColor(0, 0, 0, .2)
                GameTooltip:Hide()
            end)
        end

        for i = 1, 40 do
            CreateRaidButton(i)
        end

        for i, v in ipairs(BG.raidRosterInfo) do
            local team = v.subgroup
            local bt
            for i = 1, 5 do
                if not mainFrame.buttons[(team - 1) * 5 + i].player then
                    bt = mainFrame.buttons[(team - 1) * 5 + i]
                    break
                end
            end
            bt.player = v.name
            bt.nameText:SetText(v.name)
            local r, g, b = GetClassColor(v.class)
            bt.nameText:SetTextColor(r, g, b)

            if v.rank == 2 then
                bt.icon:SetTexture("interface/groupframe/ui-group-leadericon")
            elseif v.role == "MAINTANK" then
                bt.icon:SetTexture(132064)
            elseif v.role == "MAINASSIST" then
                bt.icon:SetTexture(132063)
            elseif v.rank == 1 then
                bt.icon:SetTexture("interface/groupframe/ui-group-assistanticon")
            end
        end
    end

    UpdateAssignmentButton = function(self, info, onShow)
        if self.info ~= info and self.frame then self.frame:Hide() end
        self.info = info
        self.key = GetAssignmentKey(info)
        self.title = info.title or L["|cffff8000橙片"]
        if onShow then self.clickTime = GetTime() + .5 end
        local player = assignedPlayers[self.key]
        self:SetText(self.title .. L['：'] .. (player and SetClassCFF(player) or L["|cffff0000未指定|r"]))
        self:SetWidth(self:GetFontString():GetStringWidth() + 10)
        self:Show()
    end

    function BG.autoLootButton:UpdateAssignments(onShow)
        if lastMap and lastMap ~= select(8, GetInstanceInfo()) then
            wipe(assignedPlayers)
            lastMap = nil
            HideAssignmentFrames()
        end
        local infos = GetInfos()
        local width = self:GetFontString():GetStringWidth() + 10
        for i, info in ipairs(infos) do
            local bt = self.SPbuttons[i]
            if not bt then
                bt = CreateAssignmentButton()
                self.SPbuttons[i] = bt
            end
            bt:ClearAllPoints()
            bt:SetPoint("BOTTOM", i == 1 and self or self.SPbuttons[i - 1], "TOP", 0, 0)
            bt:Update(info, onShow)
            width = max(width, bt:GetWidth())
        end
        for i = #infos + 1, #self.SPbuttons do
            local bt = self.SPbuttons[i]
            if bt.frame then bt.frame:Hide() end
            bt.info = nil
            bt:Hide()
        end
        self:SetWidth(width)
    end

    -- 时光服世界BOSS
    if BG.IsTitan then
        local FB = "Worldtitan"
        BG.saveWorldBossLoot = {}
        BG.saveWorldBossLoot.isSave = {}

        -- 记录到表格
        do
            local bt = BG.CreateButton(parent)
            bt:SetPoint("TOPLEFT", parent, "TOP", 0, 25)
            bt:SetPoint("BOTTOMRIGHT", parent, "TOPRIGHT", 0, 0)
            bt:SetText(L["记录到表格"])
            bt:SetSize(bt:GetFontString():GetWidth() + 10, 25)
            bt:Hide()
            BG.saveLootButton = bt
            bt:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
                GameTooltip:AddLine(L["把全部掉落记录到BOSS对应的表格。"], 1, 0.82, 0, true)
                GameTooltip:AddLine(" ", 1, 0.82, 0, true)
                GameTooltip:AddLine(L["如果BOSS格子里已有旧记录，则会自动清空旧记录。"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end)
            bt:SetScript("OnLeave", function(self)
                self.isOnter = false
                GameTooltip:Hide()
            end)
            bt:SetScript("OnClick", function(self)
                BG.PlaySound(1)
                wipe(BG.saveWorldBossLoot.isSave)
                BG.saveWorldBossLoot:AutoSave()
            end)

            function BG.saveWorldBossLoot:AutoSave()
                local guid = UnitGUID("target")
                if not self.isSave[guid] then
                    self.isSave[guid] = true
                    local numb = self.bossIndex
                    BG.ClearBiaoGeByIndex(FB, numb)
                    for li = 1, GetNumLootItems() do
                        if LootSlotHasItem(li) then
                            local count = select(3, GetLootSlotInfo(li)) or 1
                            local link = GetLootSlotLink(li)
                            if link then
                                local name, _, quality, level, _, _, _, itemStackCount, _, Texture,
                                _, typeID, _, bindType = GetItemInfo(link)
                                local isHope = BG.IsHope(BG.GetLeiTingItem(GetItemID(link), FB), FB)
                                if isHope and level then
                                    BG.FrameLootMsg:AddMessage(BG.STC_g1(format(L["你的心愿达成啦！！！>>>>> %s(%s) <<<<<"],
                                        (AddTexture(Texture) .. link), level)))
                                    BG.PlaySound("hope")
                                end
                                BG.AddLootItem(FB, numb, link, Texture, level, isHope, count, typeID)
                            end
                        end
                    end
                    BG.ClickTabButton(BG.FBMainFrameTabNum)
                    BG.ClickFBbutton(FB)
                end
            end
        end

        function BG.saveWorldBossLoot:OnShow()
            if BG.badManLootFrame then
                BG.badManLootFrame:Hide()
            end
            if BG.saveLootButton then
                BG.saveLootButton:Hide()
            end
            if BG.LootAuctionLogButton then
                BG.LootAuctionLogButton:Hide()
            end
            -- BG.saveLootButton:Show() -- debug
            -- BG.LootAuctionLogButton:Show() -- debug
            local guid = UnitGUID("target")
            if not IsInInstance() and guid then
                local npcID = BG.GetNpcID(guid)
                for index, _npcID in ipairs(BG.worldBossNpcID) do
                    if npcID == _npcID then
                        BG.saveWorldBossLoot.bossIndex = index
                        BG.saveWorldBossLoot:AutoSave()
                        BG.saveLootButton:Show()
                        BG.LootAuctionLogButton:Show()
                        BG.LootAuctionLogFrame:SetShown(BiaoGe.options.showLootAuctionLogFrame == 1)
                        BG.badManLootFrameUpdate()
                        break
                    end
                end
            end
        end

        -- 通报CD成员
        local isSend = {}
        function BG.badManLootFrameUpdate()
            if IsMasterLooter() then
                local list = {}
                local quality = GetLootThreshold()
                local point = BG.GetRaidPoint()
                for li = 1, GetNumLootItems() do
                    if LootSlotHasItem(li) then
                        local lootIcon, lootName, lootQuantity, currencyID, lootQuality = GetLootSlotInfo(li)
                        if lootQuality >= quality then
                            for ci = 1, GetNumGroupMembers() do
                                if not GetMasterLootCandidate(li, ci) then
                                    local unit = "raid" .. ci
                                    local name = GetUnitName(unit, true)
                                    if name and not list[name] then
                                        local colorName = SetClassCFF(name, unit)
                                        list[name] = { colorName = colorName, point = point[name] }
                                    end
                                end
                            end
                        end
                    end
                end
                if next(list) then
                    local f = CreateFrame("Frame", nil, parent)
                    f:SetSize(1, 1)
                    f:SetPoint("TOPLEFT", parent, "TOPRIGHT", 2, 0)
                    local t = f:CreateFontString()
                    t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
                    t:SetPoint("TOPLEFT")
                    t:SetTextColor(1, 0, 0)
                    t:SetText(L["以下玩家无法分配装备：\n(已有CD或没进战斗)"])
                    t:SetJustifyH("LEFT")
                    BG.badManLootFrame = f
                    local count = 0
                    local sendTbl = {}
                    for name, v in pairs(list) do
                        local colorName = v.colorName
                        local point = v.point
                        local pointStr = point and L["（%s）"]:format(point) or ""
                        count = count + 1
                        local t = f:CreateFontString()
                        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
                        t:SetPoint("TOPLEFT", 0, -count * 20 - 15)
                        t:SetText(count .. L["、"] .. colorName .. pointStr)
                        tinsert(sendTbl, { count .. L["、"] .. name .. pointStr })
                    end
                    local guid = UnitGUID("target")
                    if guid and not isSend[guid] then
                        isSend[guid] = true
                        tinsert(sendTbl, 1, { L["——通报CD异常玩家——"] })
                        tinsert(sendTbl, 2, { L["无法分配装备(已有CD或没进战斗)："] })
                        BG.SendMsgToRaid(sendTbl)
                    end
                end
            end
        end

        -- 拍卖记录
        do
            BiaoGe.options.showLootAuctionLogFrame = BiaoGe.options.showLootAuctionLogFrame or 1

            BG.LootAuctionLogButton = BG.CreateButton(parent)
            do
                BG.LootAuctionLogButton:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 25)
                BG.LootAuctionLogButton:SetPoint("BOTTOMRIGHT", parent, "TOP", 0, 0)
                BG.LootAuctionLogButton:Hide()
                BG.LootAuctionLogButton:SetScript("OnClick", function(self)
                    BG.PlaySound(1)
                    BG.LootAuctionLogFrame:SetShown(not BG.LootAuctionLogFrame:IsVisible())
                end)
                BG.LootAuctionLogButton:SetScript("OnShow", function(self)
                    BG.LootAuctionLogButton:UpdateText()
                end)

                function BG.LootAuctionLogButton:UpdateText()
                    self:SetText(BG.LootAuctionLogFrame:IsVisible() and L["关闭拍卖记录"] or L["显示拍卖记录"])
                end
            end

            local w, h = 220, 400
            BG.LootAuctionLogFrame = CreateFrame("Frame", nil, BG.LootAuctionLogButton, "BackdropTemplate")
            do
                BG.LootAuctionLogFrame:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1
                })
                BG.LootAuctionLogFrame:SetBackdropColor(0, 0, 0, 0.9)
                BG.LootAuctionLogFrame:SetBackdropBorderColor(r, g, b)
                BG.LootAuctionLogFrame:SetSize(w, h)
                BG.LootAuctionLogFrame:SetPoint("TOPRIGHT", parent, "TOPLEFT", -2, 0)
                BG.LootAuctionLogFrame:EnableMouse(true)
                BG.LootAuctionLogFrame:SetScale(1)
                BG.LootAuctionLogFrame.buttons = {}
                BG.LootAuctionLogFrame:SetShown(BiaoGe.options.showLootAuctionLogFrame == 1)
                BG.LootAuctionLogFrame:SetScript("OnShow", function(self)
                    BG.LootAuctionLogButton:UpdateText()
                    BiaoGe.options.showLootAuctionLogFrame = BG.LootAuctionLogFrame:IsShown() and 1 or 0
                    if self.cd then return end
                    self.cd = true
                    BG.After(0, function()
                        self.cd = nil
                    end)
                    BG.UpdateLootAuctionLogFrame()
                end)
                BG.LootAuctionLogFrame:SetScript("OnHide", function(self)
                    BG.LootAuctionLogButton:UpdateText()
                    BiaoGe.options.showLootAuctionLogFrame = BG.LootAuctionLogFrame:IsShown() and 1 or 0
                end)

                local t = BG.LootAuctionLogFrame:CreateFontString()
                t:SetFont(BIAOGE_TEXT_FONT, 16, "OUTLINE")
                t:SetPoint("TOP", BG.LootAuctionLogFrame, "TOP", 0, -5)
                t:SetText(L["拍卖记录"])
            end

            -- 滚动框
            do
                local frame = CreateFrame("Frame", nil, BG.LootAuctionLogFrame, "BackdropTemplate")
                frame:SetBackdrop({
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1,
                })
                frame:SetBackdropBorderColor(.5, .5, .5, .5)
                frame:SetBackdropColor(0, 0, 0, 0.8)
                frame:SetPoint("TOPLEFT", 5, -25)
                frame:SetSize(w - 10, h - 30)
                frame:EnableMouse(true)
                BG.LootAuctionLogFrame.frame = frame

                local scroll = CreateFrame("ScrollFrame", nil, frame, BG.scrollTemplate)
                scroll:SetWidth(frame:GetWidth() - 31)
                scroll:SetHeight(frame:GetHeight() - 9)
                scroll.ScrollBar.scrollStep = BG.scrollStep
                frame.scroll = scroll
                BG.CreateSrollBarBackdrop(scroll.ScrollBar)
                BG.HookScrollBarShowOrHide(scroll)
                BG.LootAuctionLogFrame.scroll = scroll

                scroll:SetPoint("TOPLEFT", 5, -5)
                scroll:SetWidth(frame:GetWidth() - 31)
                scroll:SetHeight(frame:GetHeight() - 9)

                local child = CreateFrame("Frame", nil, scroll)
                child:SetAllPoints()
                child:SetWidth(scroll:GetWidth())
                child:SetHeight(scroll:GetHeight())
                scroll:SetScrollChild(child)
                BG.LootAuctionLogFrame.child = child

                local t = child:CreateFontString()
                t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
                t:SetPoint("TOP", 0, 0)
                t:SetTextColor(1, 0, 0)
                t:SetText(L["没有自动拍卖记录。"])
                t:SetWidth(scroll:GetWidth())
                t:Hide()
                BG.LootAuctionLogFrame.notText = t
            end

            -- 列表内容
            local buttons = BG.LootAuctionLogFrame.buttons
            local function CreateButton(index, v)
                local bts = {}
                local width = BG.LootAuctionLogFrame.child:GetWidth()
                local link = v.zhuangbei
                local itemID = GetItemID(link)
                local icon, typeID = select(5, GetItemInfoInstant(link))
                local r, g, b = GetItemQualityColor(v.quality)
                bts.link = link
                bts.itemID = itemID
                bts.num = index
                -- 主框架
                do
                    local f = CreateFrame("Frame", nil, BG.LootAuctionLogFrame.child, "BackdropTemplate")
                    f:SetSize(width, 32)
                    if not next(buttons) then
                        f:SetPoint("TOPLEFT")
                    else
                        f:SetPoint("TOPLEFT", buttons[#buttons].frame, "BOTTOMLEFT", 0, 0)
                    end
                    f.link = link
                    bts.frame = f
                    f:SetScript("OnEnter", function(self)
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
                        GameTooltip:ClearLines()
                        local itemID = GetItemInfoInstant(link)
                        if itemID then
                            GameTooltip:SetHyperlink(BG.SetSpecIDToLink(link))
                        end
                        bts.ds:Show()
                    end)
                    f:SetScript("OnLeave", function(self)
                        GameTooltip:Hide()
                        bts.ds:Hide()
                    end)

                    local tex = bts.frame:CreateTexture(nil, "BACKGROUND")
                    tex:SetAllPoints()
                    if index % 2 == 0 then
                        tex:SetColorTexture(.5, .5, .5, .15)
                    else
                        tex:SetColorTexture(0, 0, 0, .25)
                    end
                    bts.tex = tex

                    local tex = bts.frame:CreateTexture()
                    tex:SetAllPoints()
                    tex:SetColorTexture(.5, .5, .5, .5)
                    tex:Hide()
                    bts.ds = tex

                    tinsert(buttons, bts)
                end
                -- 图标和装等
                do
                    local f = CreateFrame("Frame", nil, bts.frame, "BackdropTemplate")
                    f:SetBackdrop({
                        edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                        edgeSize = 1,
                    })
                    f:SetBackdropBorderColor(r, g, b)
                    f:SetSize(bts.frame:GetHeight() - 2, bts.frame:GetHeight() - 2)
                    f:SetPoint("LEFT")
                    bts.iconFrame = f
                    local tex = f:CreateTexture(nil, "BACKGROUND")
                    tex:SetAllPoints()
                    tex:SetTexture(icon)
                    tex:SetTexCoord(unpack(BG.iconTexCoord))
                    bts.icon = tex
                    f.level = f:CreateFontString()
                    f.level:SetFont(BIAOGE_TEXT_FONT, 11, "OUTLINE")
                    f.level:SetPoint("BOTTOM", bts.icon, 0, 1)
                    f.level:SetText((typeID == 2 or typeID == 4) and v.itemlevel or nil)
                    f.level:SetTextColor(r, g, b)
                    if v.bindType == 2 then
                        local text = bts.iconFrame:CreateFontString()
                        text:SetFont(BIAOGE_TEXT_FONT, 10, "OUTLINE")
                        text:SetPoint("TOP", bts.iconFrame, 0, -1)
                        text:SetText(L["装绑"])
                        text:SetTextColor(0, 1, 0)
                    end
                end
                -- 装备
                do
                    local text = bts.frame:CreateFontString()
                    text:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
                    text:SetWidth(width - bts.icon:GetWidth())
                    text:SetPoint("TOPLEFT", bts.icon, "TOPRIGHT", 1, 0)
                    text:SetText(link:gsub("%[", ""):gsub("%]", ""))
                    text:SetJustifyH("LEFT")
                    text:SetWordWrap(false)
                    bts.item = text
                end
                -- 买家和金额
                do
                    local text = bts.frame:CreateFontString()
                    text:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
                    text:SetPoint("BOTTOMLEFT", bts.icon, "BOTTOMRIGHT", 1, 0)
                    text:SetWidth(width - bts.icon:GetWidth())
                    text.LiuPaiText = BG.STC_r1(L["<流拍>"])
                    if v.type == 1 then
                        local color = "FFFFFF"
                        if v.color then
                            local r, g, b = unpack(v.color)
                            color = ns.RGB_16(nil, r, g, b)
                        end
                        text:SetText(format("%s |cff%s%s|r", BG.FormatNumber(v.jine, 2), color, v.maijia))
                    else
                        text:SetText(text.LiuPaiText)
                    end
                    text:SetJustifyH("LEFT")
                    text:SetWordWrap(false)
                    bts.money = text
                end
            end

            function BG.UpdateLootAuctionLogFrame()
                if not BG.LootAuctionLogFrame:IsVisible() then return end
                for i, v in ipairs(BG.LootAuctionLogFrame.buttons) do
                    v.frame:Hide()
                end
                wipe(BG.LootAuctionLogFrame.buttons)
                BG.LootAuctionLogFrame.notText:Show()
                local tbl = BiaoGe[FB].auctionLog
                if tbl then
                    for index, v in ipairs(tbl) do
                        CreateButton(index, v)
                    end
                end
                if tbl and next(tbl) then
                    BG.LootAuctionLogFrame.notText:Hide()
                end
            end
        end
    end

    -- 拾取框支持拍卖装备
    local HookClick
    do
        local function OnMouseDown(self, button)
            if IsAltKeyDown() and BG.IsML and LootSlotHasItem(self.slot) then
                local link = GetLootSlotLink(self.slot)
                if link then
                    BG.StartAuction(link, self, nil, nil, button == "RightButton")
                end
            end
        end
        local lootName = (ElvLootFrame and "ElvLootSlot") or (XLootFrame and "XLootFrameButton") or "LootButton"
        function HookClick()
            for i = 1, 20 do
                local bt = _G[lootName .. i]
                if bt and not bt.biaogeHook then
                    bt.biaogeHook = true
                    if not bt.slot then
                        bt.slot = i
                    end
                    bt:HookScript("OnMouseDown", OnMouseDown)
                    if lootName == 'LootButton' then
                        bt:SetScript("OnUpdate", nil)
                    end
                end
            end
        end
    end

    -- 拾取框显示
    do
        local function HasSP()
            for _, info in ipairs(GetInfos()) do
                if not info.isGem then
                    for li = 1, GetNumLootItems() do
                        if LootSlotHasItem(li) and MatchesItem(info, GetItemID(GetLootSlotLink(li))) then
                            return true
                        end
                    end
                end
            end
        end

        local function OnShow()
            lootGeneration = lootGeneration + 1
            BG.autoLootButton.isOnter = false
            BG.autoLootButton:Hide()
            if BiaoGe.options["allLootToMe"] == 1 and IsMasterLooter() and IsInInstance() then
                BG.autoLootButton:Show()
                BG.autoLootButton:UpdateAssignments(true)

                -- 仅对配置了autoGive的指定项自动分配
                BG.autoLootButton:GiveLoot(true, true)

                if BiaoGe.options["autoAllLootToMe"] == 1 and not IsModifierKeyDown() then
                    local generation = lootGeneration
                    BG.After(0.1, function()
                        if generation == lootGeneration and not HasSP() then
                            BG.autoLootButton:GiveLoot()
                        end
                    end)
                end
            end
            if BG.saveWorldBossLoot then
                BG.saveWorldBossLoot:OnShow()
            end
            BG.After(.1, function()
                HookClick()
            end)
        end

        BG.RegisterEvent("LOOT_OPENED", OnShow)
        BG.RegisterEvent("LOOT_CLOSED", function()
            lootGeneration = lootGeneration + 1
            HideAssignmentFrames()
        end)

        -- 当物品被捡走时，刷新鼠标提示工具
        BG.RegisterEvent("LOOT_SLOT_CLEARED", function(self, event)
            if BG.autoLootButton.isOnter and BG.autoLootButton:IsEnabled() then
                BG.autoLootButton:OnEnter()
            end
        end)
    end

    -- 各副本的指定分配物品
    do
        if BG.IsVanilla_60 then
            lootInfo = {
                -- NAXX
                [533] = {
                    { itemID = 22726 }
                },
            }
        elseif BG.IsWLK then
            lootInfo = {
                -- ICC
                [631] = {
                    { itemID = 50274, diff = { 4, 6, 176, 194 } }, -- 25人橙斧
                    { itemID = 45038, diff = { 3, 5, 175, 193 } }, -- 10人橙锤
                },
                -- NAXX
                [533] = {
                    { itemID = 22726 }
                },
                -- 祖格
                [309] = {
                    gem = {
                        itemIDs = { 19708, 19713, 19715, 19711, 19710, 19712, 19707, 19714, 19709, 19706, 19701, 19700, 19699, 19704, 19705, 19702, 19703, 19698, },
                        isGem = true,
                        title = L["|cff0070dd宝石"],
                        autoGive = true,
                    },
                },
                -- TOC
                [649] = {
                    gem = {
                        itemIDs = { 47556 },
                        isGem = true,
                        title = L["|cffffff00十字军宝珠"],
                    },
                },
                -- ULD
                [603] = {
                    gem = {
                        itemIDs = { 45087 },
                        isGem = true,
                        title = L["|cffffff00符文宝珠"],
                    },
                    {
                        key = "fragment",
                        itemID = BG.IsTitan and 270187 or 45038,
                        title = L["|cffff8000橙片"],
                    },
                },
            }
        elseif BG.IsCTM then
            lootInfo = {
                [967] = {
                    { itemID = 77952 },
                },
            }
        elseif BG.IsMOP then
            if BGDEBUG then
                lootInfo = {
                    [34] = {
                        gem = {
                            itemIDs = {
                                3202,
                                3740,
                                5967,
                                2168,
                                3065,
                                63344,
                                63345,
                                63346,
                                -- 1959,
                                1934,
                                6567,
                            },
                            isGem = true,
                            title = L["|cffffff00符文宝珠"],
                            -- autoGive = true,
                        },
                        {
                            key = "fragment",
                            -- itemID = 1959,
                            itemID = 9813,
                            title = L["|cffff8000橙片"],
                        },
                    },
                }
            end
        end

        function GetInfos()
            local mapID = select(8, GetInstanceInfo())
            local info = lootInfo[mapID]
            local infos = {}
            if info then
                if info.gem then tinsert(infos, info.gem) end
                local diff = GetRaidDifficultyID()
                for _, item in ipairs(info) do
                    if not item.diff or BG.ValueInTable(item.diff, diff) then
                        tinsert(infos, item)
                    end
                end
            end
            return infos
        end

        local function ClearAssignments()
            wipe(assignedPlayers)
            lastMap = nil
            HideAssignmentFrames()
            BG.autoLootButton:UpdateAssignments()
        end

        BG.RegisterEvent("GROUP_ROSTER_UPDATE", function(self, event)
            BG.After(.5, function()
                if not IsInRaid(1) then
                    ClearAssignments()
                end
            end)
        end)

        BG.RegisterEvent("RAID_INSTANCE_WELCOME", function(self, event, ...)
            if lastMap then
                local mapID = select(8, GetInstanceInfo())
                if lastMap ~= mapID then
                    ClearAssignments()
                end
            end
        end)
    end
end)
