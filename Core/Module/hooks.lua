if BG.IsBlackListPlayer then return end
local AddonName, ns = ...

local GetItemQualityColor = GetItemQualityColor or C_Item.GetItemQualityColor

local LibBG = ns.LibBG
local L = ns.L
local GetClassColor = ns.GetClassColor

local Size = ns.Size
local RGB = ns.RGB
local RGB_16 = ns.RGB_16
local GetClassRGB = ns.GetClassRGB
local SetClassCFF = ns.SetClassCFF
local GetText_T = ns.GetText_T
local AddTexture = ns.AddTexture
local GetItemID = ns.GetItemID

local GetLootMethod = GetLootMethod or C_PartyInfo.GetLootMethod

local Maxb = ns.Maxb

local pt = print
local realmID = BG.realmID

local myClassFileName = select(2, UnitClass('player'))
local r, g, b = GetClassRGB(nil, "player")

BG.Init2(function()
    local itemFucs = {}
    local unitFucs = {}
    local tooltipTypes = BG.IsNewUI and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType
    -- 单位
    do
        -- 鼠标提示玩家的欠款和罚款
        do
            local fk = {}
            local qk = {}
            local cachedFB, expiresAt
            local function UpdateCache(FB, now)
                if cachedFB == FB and expiresAt and now < expiresAt then return end
                wipe(fk)
                wipe(qk)
                BG.PairFBItem(function(item, buyer, money, b, i)
                    local name = buyer:GetText()
                    if name ~= '' then
                        fk[name] = fk[name] or 0
                        qk[name] = qk[name] or 0
                        if b == Maxb[FB] then
                            fk[name] = fk[name] + (tonumber(money:GetText()) or 0)
                        end
                        qk[name] = qk[name] + (tonumber(BiaoGe[FB]["boss" .. b]["qiankuan" .. i]) or 0)
                    end
                end)
                cachedFB = FB
                expiresAt = now + 2
            end

            local function AddUnitInfo(self, unit, name)
                if BiaoGe.options["mouseFK"] ~= 1 then return end
                if not IsInRaid(1) then return end
                UpdateCache(BG.FB1, GetTime())
                local fkMoney = fk[name] or 0
                local qkMoney = qk[name] or 0
                if fkMoney ~= 0 then
                    self:AddLine(L["罚款："] .. BG.STC_w1(BG.FormatNumber(fkMoney, 2)), 1, .82, 0)
                end
                if qkMoney ~= 0 then
                    self:AddLine(L["欠款："] .. BG.STC_w1(BG.FormatNumber(qkMoney, 2)), 1, .82, 0)
                end
                if fkMoney ~= 0 or qkMoney ~= 0 then
                    self:Show()
                end
            end
            tinsert(unitFucs, AddUnitInfo)
        end

        -- 星团长
        if BG.MeetingHornRegimentData then
            local function AddUnitInfo(self, unit, name)
                if BiaoGe.options["MeetingHorn_starRaidLeader"] ~= 1 then return end
                local currentLevel = BG.MeetingHornRegimentData[name]
                if not currentLevel then return end
                currentLevel = currentLevel.level
                -- local currentLevel = 5 -- test
                local nextText = _G["GameTooltipTextLeft1"]
                local str = nextText:GetText() or ''
                nextText:SetFormattedText('%s|T%s%s|t', str, BG.MeetingHornStarTexture(currentLevel), BG.MeetingHornGetCoords("tooltip"))
                self:Show()
            end
            tinsert(unitFucs, AddUnitInfo)
        end
    end

    -- 物品
    do
        -- 鼠标提示装备的历史价格区间
        do
            local function GetPriceText(rows)
                if rows.priceText then return rows.priceText end
                local low, high
                for _, row in ipairs(rows) do
                    if not low or row.money < low then low = row.money end
                    if not high or row.money > high then high = row.money end
                end
                if low then
                    local text = BG.FormatNumber(low, 2)
                    if low ~= high then
                        text = L["%s-%s"]:format(text, BG.FormatNumber(high, 2))
                    end
                    rows.priceText = text .. " " .. AddTexture(237618)
                else
                    rows.priceText = L["无"]
                end
                return rows.priceText
            end

            local function UpdatePrice(rows, itemID)
                local tooltip = GameTooltip
                if not tooltip:IsShown() then return end
                local _, link = tooltip:GetItem()
                if BG.IsSecret(link) or not link then return end
                if BG.GetLeiTingItem(GetItemID(link)) ~= itemID then return end
                for i = tooltip:NumLines(), 1, -1 do
                    local left = _G["GameTooltipTextLeft" .. i]
                    local right = _G["GameTooltipTextRight" .. i]
                    local label = left and left:GetText()
                    local value = right and right:GetText()
                    if not BG.IsSecret(label) and not BG.IsSecret(value)
                        and label == L["BiaoGe历史价格"] and value == L["读取中"] then
                        right:SetText(GetPriceText(rows))
                        tooltip:Show()
                        return
                    end
                end
            end

            local function AddInfo(self, itemID)
                if not (BiaoGe.options["mouseHistoryMoney"] == 1 and IsInRaid(1)) then return end
                local rows = BG.GetHistoryMoney(itemID, BG.FB1, UpdatePrice, "tooltip")
                local text = rows and GetPriceText(rows) or L["读取中"]
                self:AddDoubleLine(L["BiaoGe历史价格"], text, 1, 0.82, 0, 1, 1, 1)
                self:Show()
            end
            tinsert(itemFucs, AddInfo)
        end

        -- 预设拍卖价格
        do
            local function AddInfo(self, _, link)
                if not IsAltKeyDown() then return end
                local money, tips = BG.GetPresetMoney(link)
                if money then
                    self:AddLine(L["预设起拍价：|cffffffff"] .. BG.FormatNumber(money, 2), 1, 0.82, 0, true)
                    if tips then
                        self:AddLine(L["预设起拍语：|cffffffff"] .. tips, 1, 0.82, 0, true)
                    end
                    self:Show()
                end
            end
            tinsert(itemFucs, AddInfo)
        end

        -- 预设心理价格
        do
            local function AddInfo(self, itemID)
                if not BG.GetBestPrice then return end
                local money = BG.GetBestPrice(itemID)
                if not money then return end

                local tooltipName = self:GetName()
                local nextText = tooltipName and _G[tooltipName .. "TextLeft2"]
                if nextText then
                    local text = nextText:GetText() or ""
                    nextText:SetFormattedText("|cffFFD100%s%s|r\n%s", L["心理价格"], BG.FormatNumber(money, 2), text)
                    nextText:SetWidth(max(150, nextText:GetWidth() + 5))
                    self:Show()
                end
            end
            tinsert(itemFucs, AddInfo)
        end

        -- MOP在正义奖章和一袋岩石碎片里显示正义点数数量
        if BG.IsMOP then
            local itemIDs = {
                [247796] = 395,
                [256883] = 395,
                [248329] = 3350,
                [266272] = 3414,
                [276085] = 3416,
            }

            local function AddInfo(self, itemID, link, name)
                if BiaoGe.options["showCurrencyCount"] ~= 1 then return end
                local currency = itemIDs[itemID]
                if currency then
                    local info = C_CurrencyInfo.GetCurrencyInfo(currency)
                    local name = info.name
                    local count = info.quantity
                    local maxCount = info.maxQuantity
                    local tex = info.iconFileID
                    local quality = info.quality
                    local r, g, b = GetItemQualityColor(quality)
                    self:AddLine(" ")
                    self:AddLine("< BiaoGe >", 0, .75, 1)
                    if not info.useTotalEarnedForMaxQty then
                        self:AddDoubleLine(AddTexture(tex) .. name, BG.FormatNumber(count) .. "/" .. BG.FormatNumber(maxCount), r, g, b, 1, 1, 1)
                    else
                        local totalEarned = info.totalEarned
                        self:AddDoubleLine(AddTexture(tex) .. name,
                            format(L["%s(总上限:%s/%s)"], count, BG.FormatNumber(totalEarned), BG.FormatNumber(maxCount)), r, g, b, 1, 1, 1)
                    end
                    self:Show()
                    return
                end
            end
            tinsert(itemFucs, AddInfo)
        end

        -- 背包提示已拍未交易
        local tradeTimePattern = BIND_TRADE_TIME_REMAINING and BIND_TRADE_TIME_REMAINING:gsub("%%s", "(.+)")
        local function HasTradeTime(self)
            if not tradeTimePattern then return false end
            for i = 1, self:NumLines() do
                local line = _G["GameTooltipTextLeft" .. i]
                local text = line and line:GetText()
                if not BG.IsSecret(text) and text and text:match(tradeTimePattern) then return true end
            end
            return false
        end

        -- 只索引当前拍卖记录，保留原记录引用以读取最新交易状态。
        local function GetBagAuctions(log, itemID)
            local index = BG.bagAuctionIndex
            if not index or index.log ~= log or index.count ~= #log then
                index = { log = log, count = #log }
                for _, v in ipairs(log) do
                    local id = GetItemID(v.zhuangbei)
                    if id then
                        index[id] = index[id] or {}
                        tinsert(index[id], v)
                    end
                end
                BG.bagAuctionIndex = index
            end
            return index[itemID]
        end

        local function SetBagItem(self, b, i)
            if not BG.ImMLorLeader() then return end
            local log = BiaoGe[BG.FB1].auctionLog
            if type(log) ~= "table" or not next(log) then return end
            local info = C_Container.GetContainerItemInfo(b, i)
            if not info or (BG.IsRetail and not info.hyperlink) then return end
            local itemID = info.itemID or GetItemID(info.hyperlink)
            if not itemID then return end
            local records = GetBagAuctions(log, itemID)
            if not records then return end

            -- 先显示已交易，再显示未交易，不为每次刷新创建临时表。
            local added = false
            for pass = 1, 2 do
                for _, v in ipairs(records) do
                    local group = v.trade and 1 or 2
                    if v.type == 1 and group == pass
                        and (not BG.IsRetail or BG.IsSameItem(info.hyperlink, v.zhuangbei)) then
                        if not added then
                            if info.isBound and not HasTradeTime(self) then return end
                            self:AddLine(" ")
                            added = true
                        end
                        local text = BG.FormatNumber(v.jine, 2) .. "(|c" .. select(4, GetClassColor(v.class)) .. v.maijia .. "|r)"
                        if v.trade then
                            self:AddDoubleLine(L["已拍已交易"], text, 0, 1, 0)
                        else
                            self:AddDoubleLine(L["已拍未交易"], text, 1, 0, 0)
                        end
                    end
                end
            end
            if added then self:Show() end
        end
        -- 新版复用物品提示回调，避免直接 Hook SetBagItem。
        if tooltipTypes and tooltipTypes.Item and GameTooltip.GetProcessingTooltipInfo then
            local function AddBagInfo(self)
                local info = self:GetProcessingTooltipInfo()
                if not info or info.getterName ~= "GetBagItem" then return end
                local args = info.getterArgs
                if not args then return end
                local b, i = args[1], args[2]
                if BG.IsSecret(b) or BG.IsSecret(i) or not b or not i then return end
                SetBagItem(self, b, i)
            end
            tinsert(itemFucs, AddBagInfo)
        else
            hooksecurefunc(GameTooltip, "SetBagItem", SetBagItem)
        end

        -- 表格/背包高亮对应物品
        do
            local i = 1
            while _G["ChatFrame" .. i] do
                _G["ChatFrame" .. i]:HookScript("OnHyperlinkEnter", function(self, link, text)
                    BG.Show_AllHighlight(link, "chat")
                end)
                _G["ChatFrame" .. i]:HookScript("OnHyperlinkLeave", BG.Hide_AllHighlight)
                i = i + 1
            end

            -- 物品提示会反复刷新，只有换格或换物品时才重新高亮。
            local hover = CreateFrame("Frame")
            hover:Hide()
            local owner, itemID, elapsed
            local function ClearBagHover()
                hover:Hide()
                owner, itemID = nil, nil
                if BG.highlightSource == "bag" then BG.Hide_AllHighlight() end
            end
            hover:SetScript("OnUpdate", function(_, dt)
                elapsed = elapsed + dt
                if elapsed < .1 then return end
                elapsed = 0
                local id, bag, slot = BG.GetBagButtonItem(owner)
                if id ~= itemID or not owner:IsMouseOver() or BiaoGe.options.HighOnterItem ~= 1 then
                    ClearBagHover()
                elseif BG.highlightSource ~= "bag" then
                    local link = C_Container.GetContainerItemLink(bag, slot)
                    if not BG.IsSecret(link) and GetItemID(link) == id then
                        BG.Show_AllHighlight(link, "bag")
                    end
                end
            end)
            local function BagHover(bt, link)
                if BG.HookBagAuctionButton then BG.HookBagAuctionButton(bt) end
                if BiaoGe.options.HighOnterItem ~= 1 then return end
                local id = BG.GetBagButtonItem(bt)
                if not id or (link and GetItemID(link) ~= id) then
                    if owner then ClearBagHover() end
                    return
                end
                if owner == bt and itemID == id then return end
                ClearBagHover()
                owner, itemID, elapsed = bt, id, 0
                hover:Show()
            end
            -- GetBagItem 和直接设置物品链接的插件都走这里，过滤交易、过期提示等非背包来源。
            tinsert(itemFucs, function(self, _, link)
                BagHover(self:GetOwner(), link)
            end)
            GameTooltip:HookScript("OnHide", ClearBagHover)
            if ContainerFrameItemButton_OnEnter then
                hooksecurefunc("ContainerFrameItemButton_OnEnter", function(bt)
                    BagHover(bt)
                end)
            end
            if ContainerFrameItemButton_OnLeave then
                hooksecurefunc("ContainerFrameItemButton_OnLeave", ClearBagHover)
            end
        end
    end

    -- 执行
    do
        local function UnitGo(self)
            if InCombatLockdown() then return end
            if BG.InBoss() then return end
            local _, unit = self:GetUnit()
            if BG.IsSecret(unit) then return end
            if not unit or not UnitIsPlayer(unit) then return end
            local name = BG.GN(unit)
            for _, fuc in ipairs(unitFucs) do
                fuc(self, unit, name)
            end
        end
        if tooltipTypes and tooltipTypes.Unit then
            TooltipDataProcessor.AddTooltipPostCall(tooltipTypes.Unit, UnitGo)
        elseif GameTooltip:HasScript("OnTooltipSetUnit") then
            GameTooltip:HookScript("OnTooltipSetUnit", UnitGo)
        end

        local function ItemGo(self)
            if self ~= GameTooltip then return end
            local name, link = self:GetItem()
            if BG.IsSecret(link) or not link then return end
            local itemID = GetItemID(link)
            if not itemID then return end
            itemID = BG.GetLeiTingItem(itemID)
            for _, fuc in ipairs(itemFucs) do
                fuc(self, itemID, link, name)
            end
        end
        if tooltipTypes and tooltipTypes.Item then
            TooltipDataProcessor.AddTooltipPostCall(tooltipTypes.Item, ItemGo)
        elseif GameTooltip:HasScript("OnTooltipSetItem") then
            GameTooltip:HookScript("OnTooltipSetItem", ItemGo)
        end
    end
end)
