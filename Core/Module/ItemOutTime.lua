if BG.IsBlackListPlayer then return end
local AddonName, ns = ...

local GetItemInfoInstant = GetItemInfoInstant or C_Item.GetItemInfoInstant

local LibBG = ns.LibBG
local L = ns.L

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

local pt = print
local RealmID = BG.realmID

BG.Init(function()
    BiaoGe.options.showGuoQiFrame = BiaoGe.options.showGuoQiFrame or 0
    BiaoGe.lastGuoQiTime = BiaoGe.lastGuoQiTime or 0

    local function GetMaxButton()
        return floor((BG.FBHeight[BG.FB1] - 35) / 20 - 1)
    end
    local maxButton = GetMaxButton()

    local bt = CreateFrame("Button", nil, BG.MainFrame)
    do
        bt:SetPoint("LEFT", BG.ButtonAuctionLog, "RIGHT", BG.TopLeftButtonJianGe, 0)
        bt:SetNormalFontObject(BG.FontGreen15)
        bt:SetDisabledFontObject(BG.FontDis15)
        bt:SetHighlightFontObject(BG.FontWhite15)
        bt:SetText(L["装备过期"])
        bt:SetSize(bt:GetFontString():GetWidth(), 20)
        BG.SetTextHighlightTexture(bt)
        BG.ButtonGuoQi = bt
        bt:SetScript("OnClick", function(self)
            if BG.itemGuoQiFrame:IsVisible() then
                BiaoGe.options.showGuoQiFrame = 0
                BG.itemGuoQiFrame:Hide()
            else
                BiaoGe.options.showGuoQiFrame = 1
                BG.itemGuoQiFrame:Show()
            end
            BG.PlaySound(1)
        end)
        bt:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetPoint("TOPLEFT", self, "BOTTOMLEFT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
            GameTooltip:AddLine(L["显示背包里的团本装备还有多久不能交易（过期）。"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        bt:SetScript("OnLeave", GameTooltip_Hide)
    end

    local f = CreateFrame("Frame", nil, BG.MainFrame, "BackdropTemplate")
    do
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        f:SetBackdropColor(0, 0, 0, 0.8)
        f:SetBackdropBorderColor(GetClassRGB(nil, "player", BG.borderAlpha))
        f:SetSize(200, BG.FBHeight[BG.FB1])
        f:SetPoint("TOPLEFT", BG.MainFrame, "TOPRIGHT", -1, 0)
        f:EnableMouse(true)
        BG.itemGuoQiFrame = f
        BG.itemGuoQiFrame.maxButton = maxButton
        if BiaoGe.options.showGuoQiFrame ~= 1 then
            f:Hide()
        else
            f:Show()
        end
        f:SetScript("OnMouseUp", function(self)
            BG.MainFrame:GetScript("OnMouseUp")(BG.MainFrame)
        end)
        f:SetScript("OnMouseDown", function(self)
            BG.MainFrame:GetScript("OnMouseDown")(BG.MainFrame)
        end)
        local pending
        local function RefreshBag()
            pending = nil
            if f:IsVisible() then BG.UpdateItemGuoQiFrame() end
        end
        f:SetScript("OnShow", function(self)
            BG.UpdateItemGuoQiFrame()
            self:RegisterEvent("BAG_UPDATE_DELAYED")
        end)
        f:SetScript("OnHide", function(self)
            self:UnregisterEvent("BAG_UPDATE_DELAYED")
        end)
        f:SetScript("OnEvent", function(self)
            if pending then return end
            pending = true
            BG.After(0.2, RefreshBag)
        end)

        BG.CreateCloseButton(f)
        f.CloseButton:HookScript("OnClick", function(self)
            BiaoGe.options.showGuoQiFrame = 0
        end)

        local t = f:CreateFontString()
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetPoint("TOP", f, "TOP", 0, -5)
        t:SetText(L["装备过期剩余时间"])
    end

    BG.itemGuoQiFrame.tbl = {}
    BG.itemGuoQiFrame.buttons = {}

    local function UpdateFrameSize()
        BG.itemGuoQiFrame:SetHeight(BG.FBHeight[BG.FB1])
        maxButton = GetMaxButton()
        f.maxButton = maxButton
    end

    local maxTradeMinutes = BG.IsNewUI and 240 or 120
    local tradePattern = BIND_TRADE_TIME_REMAINING:gsub("%%s", "(.+)")
    local hourPattern = "(%d+)" .. L["小时"]
    local minutePattern = "(%d+)" .. L["分钟"]
    local function GetTradeTime(b, i)
        -- 支持直接读取提示数据时，省去创建和排版物品提示的开销。
        local data = C_TooltipInfo and C_TooltipInfo.GetBagItem and C_TooltipInfo.GetBagItem(b, i)
        local lines = data and data.lines
        if not lines or #lines == 0 then
            lines = nil
            BiaoGeTooltip3:SetOwner(UIParent, "ANCHOR_NONE", 0, 0)
            BiaoGeTooltip3:ClearLines()
            BiaoGeTooltip3:SetBagItem(b, i)
        end
        for n = 1, lines and #lines or BiaoGeTooltip3:NumLines() do
            local text
            if lines then
                text = lines[n].leftText
            else
                local line = _G["BiaoGeTooltip3TextLeft" .. n]
                text = line and line:GetText()
            end
            if not BG.IsSecret(text) and text then
                local remaining = text:match(tradePattern)
                if remaining then
                    local h = tonumber(remaining:match(hourPattern))
                    local m = tonumber(remaining:match(minutePattern))
                    if h or m then return (h or 0) * 60 + (m or 0) end
                    return
                end
            end
        end
    end

    local function UpdateTime()
        wipe(BG.itemGuoQiFrame.tbl)
        for b = 0, BG.IsNewUI and NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS do
            for i = 1, C_Container.GetContainerNumSlots(b) do
                local info = C_Container.GetContainerItemInfo(b, i)
                if info and info.isBound ~= false then
                    local time = GetTradeTime(b, i)
                    if time then
                        local link = info.hyperlink or C_Container.GetContainerItemLink(b, i)
                        if link then
                            local itemID = info.itemID or GetItemInfoInstant(link)
                            tinsert(BG.itemGuoQiFrame.tbl, { time = time, link = link, itemID = itemID, b = b, i = i })
                        end
                    end
                end
            end
        end
        sort(BG.itemGuoQiFrame.tbl, function(a, b)
            return a.time < b.time
        end)
        -- debug
        -- if BGDEBUG then
        --     tinsert(BG.itemGuoQiFrame.tbl,{ time = 120, link = "|cffa335ee|Hitem:94735::::::::90::255::::::::|h[兴盛之夜披风]|h|r", itemID = 94735, b = 0, i = 1 })
        --     tinsert(BG.itemGuoQiFrame.tbl, { time = 30, link = "|cffa335ee|Hitem:94735::::::::90::255::::::::|h[兴盛之夜披风]|h|r", itemID = 94735, b = 0, i = 1 })
        -- end
        -- BG.itemGuoQiFrame.tbl = {
        --     { time = 120, link = "|cffa335ee|Hitem:45485::::::::80:::::::::|h[生命火花面甲]|h|r", itemID = 45485, b = 0, i = 1 },
        --     { time = 90, link = "|cffa335ee|Hitem:45289::::::::80:::::::::|h[生命火花面甲]|h|r", itemID = 45289, b = 0, i = 1 },
        --     { time = 28, link = "|cffa335ee|Hitem:45289::::::::80:::::::::|h[生命火花面甲]|h|r", itemID = 45289, b = 0, i = 1 },
        --     { time = 28, link = "|cffa335ee|Hitem:45289::::::::80:::::::::|h[生命火花面甲]|h|r", itemID = 45289, b = 0, i = 1 },
        -- }
    end

    -- 按行号复用控件，buttons 只保留当前显示的行，供筛选和高亮遍历。
    local buttonPool = {}
    local function CreateButton(ii)
        local f = CreateFrame("Frame", nil, BG.itemGuoQiFrame, "BackdropTemplate")
        f:SetSize(BG.itemGuoQiFrame:GetWidth() - 4, 20)
        if ii == 1 then
            f:SetPoint("TOPRIGHT", BG.itemGuoQiFrame, "TOPRIGHT", -2, -30)
        else
            f:SetPoint("TOPRIGHT", BG.itemGuoQiFrame.buttons[ii - 1], "BOTTOMRIGHT", 0, 0)
        end
        f:EnableMouse(true)
        f.filterLinkIdentity = true

        local tex = f:CreateTexture(nil, "BACKGROUND")
        tex:SetAllPoints()
        if ii % 2 == 0 then
            tex:SetColorTexture(0, 0, 0, .25)
        else
            tex:SetColorTexture(.5, .5, .5, .15)
        end

        local ds = f:CreateTexture()
        ds:SetAllPoints()
        ds:SetColorTexture(.5, .5, .5, .5)
        ds:Hide()

        f:SetScript("OnMouseDown", function(self, button)
            if IsShiftKeyDown() then
                BG.PlaySound(1)
                BG.InsertLink(self.link)
            elseif IsAltKeyDown() then
                BG.StartAuction(self.link, self, true, nil, button == "RightButton")
            end
        end)
        f:SetScript("OnEnter", function(self)
            ds:Show()
            if not BG.IsHideTooltipKeyDown() then
                GameTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:SetBagItem(self.b, self.i)
                GameTooltip:AddLine(L['< 按住CTRL+SHIFT隐藏此界面 >'], 0, 1, 0, true)
                GameTooltip:Show()
            end
            BG.Show_AllHighlight(self.link, "outtime")
            BG.SetHistoryMoney(self.itemID)
            if IsAltKeyDown() and BG.IsML and BiaoGe.options["autoAuctionStart"] == 1 then
                SetCursor("interface/cursor/repair")
            end
            if BG.IsML then
                BG.canShowStartAuctionCursor = true
            end
            BG.DressUpLastButton = self
        end)
        f:SetScript("OnLeave", function()
            ds:Hide()
            GameTooltip:Hide()
            BG.Hide_AllHighlight()
            BG.HideHistoryMoney()
            SetCursor(nil)
            BG.canShowStartAuctionCursor = false
            BG.DressUpLastButton = nil
        end)

        local icon = f:CreateTexture(nil, 'ARTWORK')
        icon:SetPoint('LEFT', 1, 0)
        icon:SetSize(16, 16)
        f.icon = icon

        local t = f:CreateFontString()
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetPoint("LEFT", 18, 0)
        t:SetJustifyH("LEFT")
        f.itemName = t
        t:SetWidth(90)
        t:SetWordWrap(false)

        local sb = CreateFrame("StatusBar", nil, f)
        sb:SetPoint("LEFT", t, "RIGHT", 2, 0)
        sb:SetSize(55, 15)
        sb:SetMinMaxValues(0, maxTradeMinutes)
        f.bar = sb
        sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
        local label = sb:CreateFontString()
        label:SetFont(BIAOGE_TEXT_FONT, 12, "OUTLINE")
        f.timeLabel = label
        f.hover = ds
        buttonPool[ii] = f
        return f
    end

    local function UpdateButton(bt, item)
        local changed = bt.link ~= item.link or bt.b ~= item.b or bt.i ~= item.i or bt.itemID ~= item.itemID
        local time = item.time
        bt.link, bt.itemID, bt.time = item.link, item.itemID, time
        bt.b, bt.i = item.b, item.i
        if changed then
            bt.filterLink = item.link
            bt:SetAlpha(1)
            bt.icon:SetTexture(select(5, GetItemInfoInstant(item.link)))
            bt.itemName:SetText(item.link:gsub("%[", ""):gsub("%]", ""))
        end
        BG.UpdateFilter(bt, item.link)

        local bar, label = bt.bar, bt.timeLabel
        bar:SetValue(time)
        label:ClearAllPoints()
        label:SetPoint("LEFT", bar:GetWidth() * time / maxTradeMinutes, 0)
        label:SetText(time .. "m")
        local r, g = time >= 30 and 0 or 1, time >= 30 and 1 or 0
        bar:SetStatusBarColor(r, g, 0)
        label:SetTextColor(r, g, 0)
        if changed and bt.hover:IsShown() then
            bt:GetScript("OnEnter")(bt)
        end
        bt:Show()
    end

    local overflow = f:CreateFontString()
    overflow:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    overflow:SetTextColor(1, 0.82, 0)
    overflow:SetText("......")
    overflow:Hide()

    local notItem = f:CreateFontString()
    notItem:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    notItem:SetPoint("TOP", f, "TOP", 0, -30)
    notItem:SetWidth(f:GetWidth() - 20)
    notItem:SetText(L["背包里没有可交易的装备。"])
    notItem:SetTextColor(1, 0, 0)
    notItem:Hide()

    function BG.RefreshItemGuoQiLayout()
        if not f:IsVisible() then return end
        UpdateFrameSize()
        local buttons, items = f.buttons, f.tbl
        local count = math.min(#items, maxButton)
        for i = #buttons, count + 1, -1 do
            local bt = buttons[i]
            if bt.hover:IsShown() then bt:GetScript("OnLeave")(bt) end
            bt.pendingFilter, bt.filterLink, bt.link = nil, nil, nil
            bt:Hide()
            buttons[i] = nil
        end
        for i = 1, count do
            local bt = buttonPool[i] or CreateButton(i)
            buttons[i] = bt
            UpdateButton(bt, items[i])
        end
        notItem:SetShown(#items == 0)
        overflow:SetShown(#items > count)
        if #items > count then
            overflow:ClearAllPoints()
            overflow:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -30 - count * 20)
        end
    end

    function BG.UpdateItemGuoQiFrame()
        UpdateTime()
        BG.RefreshItemGuoQiLayout()
    end

    C_Timer.NewTicker(30, function()
        if BG.itemGuoQiFrame:IsVisible() or (BiaoGe.options.guoqiRemind == 1 and BG.IsML) then
            BG.UpdateItemGuoQiFrame()
        end
        if BiaoGe.options.guoqiRemind == 1 and BG.IsML then
            for i, v in ipairs(BG.itemGuoQiFrame.tbl) do
                if v.time < BiaoGe.options.guoqiRemindMinTime then
                    if GetServerTime() - BiaoGe.lastGuoQiTime >= 60 * 5 then
                        BiaoGe.lastGuoQiTime = GetServerTime()
                        local link = "|cffFFFF00|Hgarrmission:" .. "BiaoGeGuoQi:" .. L["详细"] ..
                            "|h[" .. L["详细"] .. "]|h|r"
                        local link2 = "|cffFFFF00|Hgarrmission:" .. "BiaoGeGuoQi:" .. L["设置为1小时内不再提醒"] ..
                            "|h[" .. L["设置为1小时内不再提醒"] .. "]|h|r"
                        local msg = BG.STC_r1(format(L["你有装备快过期了。%s %s"], link, link2))
                        BG.FrameLootMsg:AddMessage(msg)
                        BG.PlaySound("guoqi")
                        return
                    end
                end
            end
        end
    end)
end)
