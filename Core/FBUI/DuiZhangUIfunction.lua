local _, ns = ...

local GetItemInfo = GetItemInfo or C_Item.GetItemInfo

local LibBG = ns.LibBG
local L = ns.L

local RR = ns.RR
local NN = ns.NN
local RN = ns.RN
local Size = ns.Size
local RGB = ns.RGB
local GetClassRGB = ns.GetClassRGB
local SetClassCFF = ns.SetClassCFF
local Maxb = ns.Maxb
local BossNum = ns.BossNum
local AddTexture = ns.AddTexture
local GetItemID = ns.GetItemID

local pt = print

local p = {}
local preWidget
local framedown
local frameright
local red, greed, blue = 1, 1, 1
local touming1, touming2, touming3 = 0.1, 0.1, BG.highLightAlpha

local function ShowTardeHighLightItem_MyJine(self)
    local b = self.bossnum
    local i = self.i
    local FB = BG.FB1
    local tradeInfo = BG.GetGeZiTardeInfo(FB, b, i)
    if tradeInfo then
        for _, v in ipairs(tradeInfo) do
            for b = 1, Maxb[FB] do
                for i = 1, BG.GetMaxi(FB, b) do
                    local myjine = BG.DuiZhangFrame[FB]["boss" .. b]["myjine" .. i]
                    if myjine and FB == v.FB and b == v.b and i == v.i then
                        local f = BG.CreateHighlightFrame(myjine, nil, { 0, 1, 0, 0.5 }, 4)
                        f:ClearAllPoints()
                        f:SetPoint("TOPLEFT", myjine, "TOPLEFT", -5, 0)
                        f:SetPoint("BOTTOMRIGHT", myjine, "BOTTOMRIGHT", 0, 0)
                    end
                end
            end
        end
    end
end

local function ShowTardeHighLightItem_OtherJine(self)
    local b = self.bossnum
    local i = self.i
    local FB = BG.FB1
    if self.tradeTbl then
        for i, v in ipairs(self.tradeTbl) do
            local otherjine = BG.DuiZhangFrame[FB]["boss" .. v.b]["otherjine" .. v.i]
            local f = BG.CreateHighlightFrame(otherjine, nil, { 0, 1, 0, 0.5 }, 4)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", otherjine, "TOPLEFT", -5, 0)
            f:SetPoint("BOTTOMRIGHT", otherjine, "BOTTOMRIGHT", 0, 0)
        end
    end
end

local function ShowSameItem(self)
    if self.sameItem then
        local FB = BG.FB1
        for i, v in ipairs(self.sameItem) do
            local b = v.b
            local i = v.i
            local target = BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i]
            local f = BG.CreateHighlightFrame(target, nil, { 0, 1, 0, 0.5 }, 4)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", target, "TOPLEFT", -2, 0)
            f:SetPoint("BOTTOMRIGHT", BG.DuiZhangFrame[FB]["boss" .. b]["otherjine" .. i], "BOTTOMRIGHT", 0, 0)
        end
    end
end

------------------标题------------------
function BG.DuiZhangBiaoTiUI(FB, t, b, bb, i, ii)
    local fontsize = 15
    if b == 1 and i == 1 then
        local version = BG["DuiZhangFrame" .. FB]:CreateFontString()
        if t == 1 then
            version:SetPoint("TOPLEFT", BG.MainFrame, "TOPLEFT", 13, -60)
        else
            version:SetPoint("TOPLEFT", frameright, "TOPLEFT", 105, 0)
        end
        version:SetFont(BIAOGE_TEXT_FONT, fontsize, "OUTLINE")
        version:SetTextColor(RGB(BG.y2))
        version:SetText(L["  项目"])
        preWidget = version

        local version = BG["DuiZhangFrame" .. FB]:CreateFontString()
        version:SetPoint("TOPLEFT", preWidget, "TOPLEFT", 70, 0);
        version:SetFont(BIAOGE_TEXT_FONT, fontsize, "OUTLINE")
        version:SetTextColor(RGB(BG.y2))
        version:SetText(L["装备"])
        preWidget = version
        p.preWidget0 = version

        local version = BG["DuiZhangFrame" .. FB]:CreateFontString()
        version:SetPoint("TOPLEFT", preWidget, "TOPLEFT", BG.zhuangbeiWidth + 5, 0);
        version:SetFont(BIAOGE_TEXT_FONT, fontsize, "OUTLINE")
        version:SetTextColor(RGB(BG.y2))
        version:SetText(L["我的金额"])
        version:SetTextColor(RGB("00BFFF"))
        preWidget = version

        local version = BG["DuiZhangFrame" .. FB]:CreateFontString()
        version:SetPoint("TOPLEFT", preWidget, "TOPLEFT", 90, 0);
        version:SetFont(BIAOGE_TEXT_FONT, fontsize, "OUTLINE")
        version:SetTextColor(RGB(BG.y2))
        version:SetText(L["对方金额"])
        version:SetTextColor(RGB("FF69B4"))
        preWidget = version
        frameright = version
    end
end

------------------装备------------------
local function OnTextChanged(self)
    local FB = self.FB
    local itemText = self:GetText()
    local itemID = GetItemID(itemText)
    if itemID then
        local item = BG.OnItemLoad(itemText)
        item:ContinueOnItemLoad(function()
            if self:GetText() ~= itemText then return end
            local name, link, quality, level, _, _, _, _, _, Texture,
            _, typeID, _, bindType = GetItemInfo(itemText)
            BG.AddHText(FB, itemText, itemID, self)
            self:SetCursorPosition(0)
            self.icon:SetTexture(Texture)
            BG.BindOnEquip(self, bindType)
            BG.LevelText(self, level, typeID)
            BG.IsHave(self)
        end)
    else
        self.icon:SetTexture(nil)
        BG.BindOnEquip(self)
        BG.LevelText(self)
        BG.IsHave(self)
    end
end
function BG.DuiZhangZhuangBeiUI(FB, t, b, bb, i, ii)
    local panel = BG["DuiZhangFrame" .. FB]
    local boss = BossNum(FB, b, t)
    local child = panel["scrollFrame" .. boss]
    local bt = CreateFrame("EditBox", nil, child or panel, BG.editTemplate)
    bt:SetSize(BG.zhuangbeiWidth, 20)
    bt:SetFrameLevel(110)
    if child and i == 1 then
        local below = b > 1 or BG.zaxiang[FB]
        child.owner:SetPoint("TOPLEFT", below and framedown or p.preWidget0, "BOTTOMLEFT",
            -child.leftInset, below and BG.GetFBHeightOffset(FB) or 0)
        bt:SetPoint("TOPLEFT", child, "TOPLEFT", child.leftInset, 0)
    elseif BG.zaxiang[FB] and boss == Maxb[FB] - 1 and i == BG.zaxiang[FB].i then
        bt:SetPoint("TOPLEFT", frameright, "TOPLEFT", 170, -18)
    elseif b > 1 and i == 1 then
        local previous = panel["scrollFrame" .. (boss - 1)]
        bt:SetPoint("TOPLEFT", previous and previous.owner or framedown, "BOTTOMLEFT",
            previous and previous.leftInset or 0, BG.GetFBHeightOffset(FB))
    else
        bt:SetPoint("TOPLEFT", p["preWidget" .. i - 1], "BOTTOMLEFT", 0, 0)
    end
    bt:SetAutoFocus(false)
    bt:SetEnabled(false)
    BG.SetBorderAlpha(bt)
    local b = boss
    bt.FB = FB
    bt.icon = bt:CreateTexture(nil, 'ARTWORK')
    bt.icon:SetPoint('LEFT', -22, 0)
    bt.icon:SetSize(16, 16)
    BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i] = bt
    preWidget = bt
    p["preWidget" .. i] = bt
    framedown = p["preWidget" .. ii]

    if bt == BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["zhuangbei1"] then
        bt:SetText(L["装备总收入"])
        bt:SetTextColor(RGB("00FF00"))
    end
    if bt == BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["zhuangbei2"] then
        bt:SetText(L["差额"])
        bt:SetTextColor(RGB("00FF00"))
    end

    -- 内容改变时
    bt:SetScript("OnTextChanged", OnTextChanged)
    if b < Maxb[FB] then
        local link = BiaoGe[FB]["boss" .. b]["zhuangbei" .. i]
        if link then bt:SetText(link) end
    end
    -- 发送装备到聊天输入框
    bt:SetScript("OnMouseDown", function(self, enter)
        if IsShiftKeyDown() then
            BG.InsertLink(self:GetText())
        end
    end)
    -- 鼠标悬停在装备时
    BG.OnEnterDelay(bt, function(self)
        if not tonumber(self:GetText()) then
            local link = bt:GetText()
            local itemID = select(1, GetItemID(link))
            BG.Show_AllHighlight(link, "biaoge")
            if itemID then
                if BG.ButtonIsInRight(self) then
                    GameTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0)
                else
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
                end
                GameTooltip:ClearLines()
                GameTooltip:SetHyperlink(BG.SetSpecIDToLink(link))
            end
        end
    end, BG.itemOnEnterDelay, nil, function(self)
        BG.DuiZhangFrameDs[FB .. 1]["boss" .. b]["ds" .. i]:Show()
    end)
    BG.OnLeaveDelay(bt, function(self)
        BG.DuiZhangFrameDs[FB .. 1]["boss" .. b]["ds" .. i]:Hide()
        GameTooltip:Hide()
    end)
end

------------------我的金额------------------
function BG.DuiZhangMyJinEUI(FB, t, b, bb, i, ii)
    local b = BossNum(FB, b, t)
    local bt = CreateFrame("EditBox", nil, BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i], BG.editTemplate);
    bt:SetSize(85, 20)
    bt:SetPoint("TOPLEFT", preWidget, "TOPRIGHT", 5, 0);
    bt:SetFrameLevel(110)
    bt:SetAutoFocus(false)
    bt:SetEnabled(false)
    bt:SetTextColor(RGB("00BFFF"))
    BG.SetBorderAlpha(bt)
    bt.FB = FB
    bt.bossnum = b
    bt.t = t
    bt.i = i
    if BiaoGe[FB]["boss" .. b]["jine" .. i] and b ~= Maxb[FB] and b ~= Maxb[FB] + 1 then
        bt:SetText(BiaoGe[FB]["boss" .. b]["jine" .. i])
    end
    preWidget = bt
    BG.DuiZhangFrame[FB]["boss" .. b]["myjine" .. i] = bt

    bt:SetScript("OnTextChanged", function(self)
        local sum = 0
        local n = 0
        for b = 1, Maxb[FB] - 1, 1 do
            for i = 1, BG.GetMaxi(FB, b), 1 do
                local myjine = BG.DuiZhangFrame[FB]["boss" .. b]["myjine" .. i]
                if myjine then
                    n = tonumber(myjine:GetText())
                    if n then
                        sum = sum + n
                    end
                end
            end
        end
        if sum == 0 then
            sum = ""
        end
        BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine1"]:SetText(sum)

        C_Timer.After(0.02, function()
            local myjine = tonumber(BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine1"]:GetText())
            local otherjine = tonumber(BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine1"]:GetText())
            if myjine and otherjine then
                if myjine > otherjine then
                    local c = myjine - otherjine
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText("")
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText(c)
                elseif myjine < otherjine then
                    local c = otherjine - myjine
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText(c)
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText("")
                elseif myjine == otherjine then
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText("")
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText("")
                end
            else
                BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText("")
                BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText("")
            end
        end)
    end)
    -- 鼠标悬停在装备时
    bt:SetScript("OnEnter", function(self)
        BG.DuiZhangFrameDs[FB .. 1]["boss" .. b]["ds" .. i]:Show()
        ShowSameItem(self)
        -- ShowTardeHighLightItem_MyJine(self)
        local maijia = BG.Frame[FB]["boss" .. b]["maijia" .. i]:GetText()
        if maijia ~= "" and self:GetText() ~= "" then
            local r, g, b = BG.Frame[FB]["boss" .. b]["maijia" .. i]:GetTextColor()
            if BG.ButtonIsInRight(self) then
                GameTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0)
            else
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
            end
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["|cffFFFFFF买家：|r"] .. maijia, r, g, b, true)
            GameTooltip:Show()
        end
    end)
    bt:SetScript("OnLeave", function(self)
        BG.DuiZhangFrameDs[FB .. 1]["boss" .. b]["ds" .. i]:Hide()
        GameTooltip:Hide()
        BG.Hide_AllHighlight()
    end)
end

------------------别人的金额------------------
function BG.DuiZhangOtherJinEUI(FB, t, b, bb, i, ii)
    local b = BossNum(FB, b, t)
    local bt = CreateFrame("EditBox", nil, BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i], BG.editTemplate);
    bt:SetSize(85, 20)
    bt:SetPoint("TOPLEFT", preWidget, "TOPRIGHT", 5, 0);
    bt:SetFrameLevel(110)
    bt:SetAutoFocus(false)
    bt:SetEnabled(false)
    bt:SetTextColor(RGB("FF69B4"))
    BG.SetBorderAlpha(bt)
    bt.FB = FB
    bt.bossnum = b
    bt.t = t
    bt.i = i
    preWidget = bt
    BG.DuiZhangFrame[FB]["boss" .. b]["otherjine" .. i] = bt

    local texture = bt:CreateTexture()
    texture:SetSize(16, 16)
    texture:SetPoint("RIGHT", 16, 0)
    BG.DuiZhangFrame[FB]["boss" .. b]["yes" .. i] = texture

    bt:SetScript("OnTextChanged", function(self)
        local sum = 0
        local n = 0
        for b = 1, Maxb[FB], 1 do
            for i = 1, BG.GetMaxi(FB, b), 1 do
                local otherjine = BG.DuiZhangFrame[FB]["boss" .. b]["otherjine" .. i]
                if otherjine then
                    n = tonumber(otherjine:GetText())
                    if n then
                        sum = sum + n
                    end
                end
            end
        end
        if sum == 0 then
            sum = ""
        end
        BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine1"]:SetText(sum)

        C_Timer.After(0.02, function()
            local myjine = tonumber(BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine1"]:GetText())
            local otherjine = tonumber(BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine1"]:GetText())
            if myjine and otherjine then
                if myjine > otherjine then
                    local c = myjine - otherjine
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText("")
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText(c)
                elseif myjine < otherjine then
                    local c = otherjine - myjine
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText(c)
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText("")
                elseif myjine == otherjine then
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText("")
                    BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText("")
                end
            else
                BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["myjine2"]:SetText("")
                BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1]["otherjine2"]:SetText("")
            end
        end)
    end)
    -- 鼠标悬停在装备时
    bt:SetScript("OnEnter", function(self)
        BG.DuiZhangFrameDs[FB .. 1]["boss" .. b]["ds" .. i]:Show()
        ShowSameItem(self)
        -- ShowTardeHighLightItem_OtherJine(self)
        local maijia = BG.DuiZhangFrame[FB]["boss" .. b]["maijia" .. i]
        local color = BG.DuiZhangFrame[FB]["boss" .. b]["color" .. i]
        if maijia and color and self:GetText() ~= "" then
            local r, g, b = unpack(color)
            if BG.ButtonIsInRight(self) then
                GameTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0)
            else
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
            end
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["|cffFFFFFF买家：|r"] .. maijia, r, g, b, true)
            GameTooltip:Show()
        end
    end)
    bt:SetScript("OnLeave", function(self)
        BG.DuiZhangFrameDs[FB .. 1]["boss" .. b]["ds" .. i]:Hide()
        GameTooltip:Hide()
        BG.Hide_AllHighlight()
    end)
end

------------------底色材质------------------
function BG.DuiZhangDiSeUI(FB, t, b, bb, i, ii)
    local b = BossNum(FB, b, t)
    local textrue = BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i]:CreateTexture()
    textrue:SetPoint("TOPLEFT", BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i], "TOPLEFT", -4, -2)
    textrue:SetPoint("BOTTOMRIGHT", BG.DuiZhangFrame[FB]["boss" .. b]["otherjine" .. i], "BOTTOMRIGHT", -2, 0)
    -- textrue:SetColorTexture(red, greed, blue, touming1)
    textrue:Hide()
    BG.DuiZhangFrameDs[FB .. 1]["boss" .. b]["ds" .. i] = textrue

    local textrue = BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i]:CreateTexture()
    textrue:SetPoint("TOPLEFT", BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i], "TOPLEFT", -4, -2)
    textrue:SetPoint("BOTTOMRIGHT", BG.DuiZhangFrame[FB]["boss" .. b]["otherjine" .. i], "BOTTOMRIGHT", -2, 0)
    textrue:SetColorTexture(1, 0, 0, touming3)
    textrue:Hide()
    BG.DuiZhangFrameDs[FB .. 3]["boss" .. b]["ds" .. i] = textrue
end
