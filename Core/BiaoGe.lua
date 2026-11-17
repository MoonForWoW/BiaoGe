if BG.IsBlackListPlayer then return end
local AddonName, ns = ...

local GetItemInfo = GetItemInfo or C_Item.GetItemInfo
local GetItemInfoInstant = GetItemInfoInstant or C_Item.GetItemInfoInstant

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
local Round = ns.Round

local Maxb = ns.Maxb
local HopeMaxn = ns.HopeMaxn
local HopeMaxb = ns.HopeMaxb
local HopeMaxi = ns.HopeMaxi

local pt = print
local realmID = GetRealmID()
local IsAddOnLoaded = IsAddOnLoaded or C_AddOns.IsAddOnLoaded
local GetLootMethod = GetLootMethod or C_PartyInfo.GetLootMethod

BG.Init(function()
    ----------主界面----------
    do
        BG.MainFrame = CreateFrame("Frame", "BG.MainFrame", UIParent, "BackdropTemplate")
        BG.MainFrame:SetBackdrop({
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        BG.MainFrame:SetBackdropBorderColor(GetClassRGB(nil, "player", BG.borderAlpha))
        local savedPoint = BiaoGe.point[BG.MainFrame:GetName()]
        if savedPoint then
            BG.MainFrame:SetPoint(savedPoint[1], UIParent, savedPoint[3], savedPoint[4], savedPoint[5])
        else
            BG.MainFrame:SetPoint("CENTER")
        end
        BG.MainFrame:SetFrameLevel(100)
        BG.MainFrame:SetMovable(true)
        BG.MainFrame:SetToplevel(true)
        BG.MainFrame.IsForbidden = nil

        local r, g, b = GetClassRGB(nil, "player")
        local l = BG.MainFrame:CreateLine()
        l:SetColorTexture(r, g, b, BG.borderAlpha)
        l:SetStartPoint("TOPLEFT", 1, -21)
        l:SetEndPoint("TOPRIGHT", -1, -21)
        l:SetThickness(1)

        BG.MainFrame.titleBg = BG.MainFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
        BG.MainFrame.titleBg:SetPoint("TOPLEFT")
        BG.MainFrame.titleBg:SetPoint("BOTTOMRIGHT", BG.MainFrame, "TOPRIGHT", 0, -22)
        BG.MainFrame.titleBg:SetTexture("Interface\\Buttons\\WHITE8x8")
        BG.MainFrame.titleBg:SetGradient("VERTICAL", CreateColor(r, g, b, .2), CreateColor(r, g, b, .0))

        BG.MainFrame.Bg = BG.MainFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
        BG.MainFrame.Bg:SetAllPoints()

        BG.CreateCloseButton(BG.MainFrame)

        BG.MainFrame:SetScript("OnMouseUp", function(self)
            self:StopMovingOrSizing()
            local point, _, relativePoint, x, y = self:GetPoint(1)
            BiaoGe.point[self:GetName()] = { point, "UIParent", relativePoint, x, y }
        end)
        BG.MainFrame:SetScript("OnMouseDown", function(self)
            BG.FrameHide(0)
            LibBG:CloseDropDownMenus()
            BG.ClearFocus()
            self:StartMoving()
        end)
        BG.MainFrame:SetScript("OnHide", function(self)
            BG.FrameHide(0)
            BG.copy1 = nil
            BG.copy2 = nil
        end)
        BG.MainFrame:SetScript("OnShow", function(self)
            if not BiaoGe.options.SearchHistory.firstOpenMainFrame then
                local name = "scale"
                local ui = UIParent:GetScale()
                if tonumber(ui) >= 0.85 then
                    BG.options[name .. "reset"] = 0.7
                elseif tonumber(ui) >= 0.75 then
                    BG.options[name .. "reset"] = 0.8
                elseif tonumber(ui) >= 0.65 then
                    BG.options[name .. "reset"] = 0.9
                else
                    BG.options[name .. "reset"] = 1
                end

                if BiaoGe.Scale then
                    BiaoGe.options[name] = BiaoGe.Scale
                else
                    BiaoGe.options[name] = BG.options[name .. "reset"]
                end
                BG.MainFrame:SetScale(BiaoGe.options[name])
                BG.ReceiveMainFrame:SetScale(tonumber(BiaoGe.options[name]) * 0.95)
                if BG.FBCDFrame then
                    BG.FBCDFrame:SetScale(BiaoGe.options[name])
                end

                if BG.options["buttonscale"] then
                    BG.options["buttonscale"].edit:SetText(BiaoGe.options[name])
                    BG.options["buttonscale"]:SetValue(BiaoGe.options[name])
                end

                BiaoGe.options.SearchHistory.firstOpenMainFrame = true
            end

            if BG.ButtonOnLineCount then
                if BiaoGe.options["autoGetOnline"] == 1 then
                    BG.After(0.5, function()
                        BG.GetChannelMemberCount(BG.ButtonOnLineCount.channel)
                    end)
                end
            end
            -- 检查Frame中点是否超过屏幕边界
            if not self.CheckOutSide then
                self.CheckOutSide = true
                local frameCenterX, frameCenterY = self:GetCenter()
                local screenLeft = 0
                local screenRight = UIParent:GetWidth()
                local screenTop = UIParent:GetHeight()
                local screenBottom = 0
                if frameCenterX < screenLeft or frameCenterX > screenRight or
                    frameCenterY < screenBottom or frameCenterY > screenTop then
                    BG.MainFrame:ClearAllPoints()
                    BG.MainFrame:SetPoint("CENTER")
                end
            end

            if not IsInRaid(1) then
                local GuildRoster = GuildRoster or C_GuildInfo.GuildRoster
                GuildRoster()
            end
        end)

        BG.CreateFrameResizeHandle(BG.MainFrame, "scale", .5, 1.5, 15)

        local TitleText = BG.MainFrame:CreateFontString()
        TitleText:SetPoint("TOP", -0, -4);
        -- TitleText:SetPoint("TOP", -40, -4);
        TitleText:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        TitleText:SetTextColor(RGB("00BFFF"))
        TitleText:SetText(L["<%s> 金团表格"]:format(AddonName))
        BG.Title = TitleText
        local VerText = BG.MainFrame:CreateFontString()
        VerText:SetPoint("BOTTOMLEFT", TitleText, "BOTTOMRIGHT", 0, 0)
        VerText:SetFont(BIAOGE_TEXT_FONT, 12, "OUTLINE")
        VerText:SetTextColor(RGB("00BFFF"))
        VerText:SetText(BG.ver)
        BG.VerText = VerText

        -- 说明书
        local f = CreateFrame("Frame", nil, BG.MainFrame)
        f:SetPoint("TOPLEFT", BG.MainFrame, "TOPLEFT", 8, -1)
        f:SetHitRectInsets(0, 0, 0, 0)
        local t = f:CreateFontString()
        t:SetPoint("CENTER")
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetJustifyH("LEFT")
        t:SetText(L["说明书"])
        t:SetTextColor(0, 1, 0)
        f:SetSize(t:GetStringWidth(), 20)
        BG.ShuoMingShu = f
        BG.ShuoMingShuText = t
        local function AddLine(text)
            local strs = { BG.Split("  ", text) }
            for i, str in ipairs(strs) do
                if i ~= 1 then
                    local color = strs[1]:match("^(|cff......)")
                    if color then
                        str = color .. str
                    end
                end
                GameTooltip:AddLine((i == 1 and "" or "     ") .. str)
            end
        end
        f:SetScript("OnEnter", function(self)
            self.OnEnter = true
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetPoint("TOPLEFT", self, "BOTTOMLEFT")
            GameTooltip:ClearLines()
            for _, text in ipairs(ns.instructionsText) do
                AddLine(text)
            end
            for _, text in ipairs(ns.updateText_now) do
                AddLine(text)
            end
            for _, text in ipairs(ns.updateText_before) do
                AddLine(text)
            end
            GameTooltip:Show()
            t:SetTextColor(1, 1, 1)
        end)
        f:SetScript("OnLeave", function(self)
            self.OnEnter = false
            GameTooltip:Hide()
            t:SetTextColor(0, 1, 0)
        end)
        --[[ BG.RegisterEvent("MODIFIER_STATE_CHANGED", function(self, event, enter)
            if (enter == "LALT" or enter == "RALT") and f.OnEnter then
                OnEnter(f)
            end
        end) ]]

        BG.MainFrame:SetHeight(BG.FBHeight[BG.FB1])
        BG.MainFrame:SetWidth(BG.FBWidth[BG.FB1])

        -- 报错
        BG.MainFrame.ErrorText = BG.MainFrame:CreateFontString()
        BG.MainFrame.ErrorText:SetFont(BIAOGE_TEXT_FONT, 70, "OUTLINE")
        BG.MainFrame.ErrorText:SetPoint("CENTER")
        BG.MainFrame.ErrorText:SetWidth(BG.MainFrame:GetWidth() - 50)
        BG.MainFrame.ErrorText:SetTextColor(1, 0, 0)
        BG.MainFrame.ErrorText:SetText(L["插件加载错误。"])

        -- 更新日记窗口
        local function FiterVer(ver)
            for fullVer in pairs(BiaoGe.options.SearchHistory) do
                if fullVer:find(ver) then
                    return false
                end
            end
            return true
        end
        -- BiaoGe.options.SearchHistory[ns.updateText_now[1]] = nil
        local offset = 20
        if next(ns.updateText_now) and not BiaoGe.options.SearchHistory[ns.updateText_now[1]] then
            BiaoGe.options.SearchHistory[ns.updateText_now[1]] = true
            if BiaoGe.options.lastVer then
                local f = BG.CreateMainFrame()
                f:SetSize(450, 100)
                f:SetFrameStrata("HIGH")
                f.titleText:SetText(L["<BiaoGe> 金团表格"])
                f.texts = {}
                BG.updateFrame = f
                local w = 15
                for i, text in ipairs(ns.updateText_now) do
                    text = text:gsub("  ", "")
                    local t = f:CreateFontString()
                    t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
                    t:SetText(text)
                    if text:find("·") then
                        t.isSub = true
                    end
                    t:SetWidth(f:GetWidth() - w * 2 - (t.isSub and offset or 0))
                    if i == 1 then
                        t:SetPoint("TOPLEFT", w, -35)
                        t:SetJustifyH("CENTER")
                    else
                        local upText = f.texts[i - 1]
                        local x
                        if t.isSub then
                            if upText.isSub then
                                x = 0
                            else
                                x = offset
                            end
                        else
                            if upText.isSub then
                                x = -offset
                            else
                                x = 0
                            end
                        end
                        t:SetPoint("TOPLEFT", upText, "BOTTOMLEFT", x, -15)
                        t:SetJustifyH("LEFT")
                    end
                    t:SetTextColor(1, .82, 0)
                    tinsert(f.texts, t)
                end
                f:SetHeight(f:GetTop() - f.texts[#f.texts]:GetBottom() + 0)
            end
        end
        BiaoGe.options.lastVer = BG.ver
    end
    BG.MainFrame:Hide()
    tinsert(UISpecialFrames, "BG.MainFrame")

    ----------二级Frame----------
    do
        -- 当前表格
        BG.FBMainFrame = CreateFrame("Frame", nil, BG.MainFrame)
        do
            BG.FBMainFrame:Hide()
            for i, FB in ipairs(BG.FBtable) do
                BG["Frame" .. FB] = CreateFrame("Frame", "BG.Frame" .. FB, BG.FBMainFrame)
                BG["Frame" .. FB]:Hide()
            end
            BG.FBMainFrame:SetScript("OnShow", function(self)
                local FB = BG.FB1
                BG.FrameHide(0)
                for i, FB in ipairs(BG.FBtable) do
                    BG["Frame" .. FB]:Hide()
                end
                BG["Frame" .. FB]:Show()
                BiaoGe.lastFrame = "FB"

                BG.HistoryMainFrame:Hide()
                BG.History.List:Hide()
                BG.History.List:SetParent(self)
                BG.History.List:SetFrameLevel(BG.History.List.frameLevel)

                BG.History.HistoryButton:SetParent(self)
                BG.History.SaveButton:SetParent(self)
                BG.History.SendButton:SetParent(self)
                BG.History.DaoChuButton:SetParent(self)
                BG.History.HistoryButton:SetEnabled(true)
                BG.History.SaveButton:SetEnabled(true)
                BG.History.SendButton:SetEnabled(true)
                BG.History.DaoChuButton:SetEnabled(true)

                if BG.ButtonZhangDan then
                    BG.ButtonZhangDan:SetParent(self)
                end
                for i, bt in ipairs(BG.TongBaoButtons) do
                    bt:Enable()
                end

                BG.TabButtonsFB:Show()
                for i, FB in ipairs(BG.FBtable) do
                    BG["Button" .. FB]:SetEnabled(true)
                end
                BG["Button" .. BG.FB1]:SetEnabled(false)

                BG.ButtonQingKong:SetParent(self)
                BG.ButtonQingKong:SetEnabled(true)
                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Show()
                    LibBG:UIDropDownMenu_EnableDropDown(BG.NanDuDropDown.DropDown)
                end

                BG.UpdateBiaoGeAllIsHaved()

                BG.FilterClassItemMainFrame.Buttons2:SetParent(self)
                BG.FilterClassItemMainFrame:Hide()
                BG.FilterClassItemMainFrame.Buttons2:UpdatePoint()
            end)
        end
        -- 心愿清单
        BG.HopeMainFrame = CreateFrame("Frame", nil, BG.MainFrame)
        do
            BG.HopeMainFrame:Hide()
            for i, FB in ipairs(BG.FBtable) do
                BG["HopeFrame" .. FB] = CreateFrame("Frame", "BG.HopeFrame" .. FB, BG.HopeMainFrame)
                BG["HopeFrame" .. FB]:Hide()
            end
            BG.BackBiaoGe(BG.HopeMainFrame)
            BG.HopeMainFrame:SetScript("OnShow", function(self)
                local FB = BG.FB1
                BG.FrameHide(0)
                for i, FB in ipairs(BG.FBtable) do
                    BG["HopeFrame" .. FB]:Hide()
                end
                BG["HopeFrame" .. FB]:Show()
                -- BG.HopePlanMainFrame:Hide()
                BiaoGe.lastFrame = "Hope"

                BG.HistoryMainFrame:Hide()

                BG.TabButtonsFB:Show()
                for i, FB in ipairs(BG.FBtable) do
                    BG["Button" .. FB]:SetEnabled(true)
                end
                BG["Button" .. BG.FB1]:SetEnabled(false)

                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Show()
                    LibBG:UIDropDownMenu_EnableDropDown(BG.NanDuDropDown.DropDown)
                end

                BG.UpdateBiaoGeAllIsHaved()

                BG.FilterClassItemMainFrame.Buttons2:SetParent(self)
                BG.FilterClassItemMainFrame:Hide()
                BG.FilterClassItemMainFrame.Buttons2:UpdatePoint()

                if BG.ButtonImportHope then
                    BG.ButtonImportHope:SetParent(self)
                    BG.ButtonExportHope:SetParent(self)
                end
            end)
            -- 左下角文字介绍
            do
                local t = BG.HopeMainFrame:CreateFontString()
                t:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 75)
                t:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                t:SetTextColor(RGB(BG.g1))
                t:SetText(L["心愿清单："])
                local tt = t
                local t = BG.HopeMainFrame:CreateFontString()
                t:SetPoint("LEFT", tt, "RIGHT", 0, 0)
                t:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
                t:SetTextColor(RGB(BG.g2))
                t:SetText(L["你可以设置一些装备，这些装备只要掉落就会提醒，并且自动关注团长拍卖"])
            end
        end
        -- 装备库
        BG.ItemLibMainFrame = CreateFrame("Frame", nil, BG.MainFrame)
        do
            BG.ItemLibMainFrame:Hide()
            BG.BackBiaoGe(BG.ItemLibMainFrame)
            BG.ItemLibMainFrame:SetScript("OnShow", function(self)
                local FB = BG.FB1
                BG.FrameHide(0)
                BiaoGe.lastFrame = "ItemLib"

                BG.HistoryMainFrame:Hide()

                BG.TabButtonsFB:Show()
                for i, FB in ipairs(BG.FBtable) do
                    BG["Button" .. FB]:SetEnabled(true)
                end
                BG["Button" .. BG.FB1]:SetEnabled(false)

                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Hide()
                end

                BG.FilterClassItemMainFrame.Buttons2:SetParent(self)
                BG.FilterClassItemMainFrame:Hide()
                BG.FilterClassItemMainFrame.Buttons2:ClearAllPoints()
                BG.FilterClassItemMainFrame.Buttons2:SetPoint("LEFT", BG.ItemLibMainFrame.filtleText, "RIGHT", 10, 0)

                if BG.ButtonImportHope then
                    BG.ButtonImportHope:SetParent(self)
                    BG.ButtonExportHope:SetParent(self)
                end
            end)

            -- 左下角文字介绍
            do
                local t = BG.ItemLibMainFrame:CreateFontString()
                t:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
                t:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                t:SetTextColor(RGB(BG.g1))
                t:SetText(L["装备库："])
                local tt = t
                local t = BG.ItemLibMainFrame:CreateFontString()
                t:SetPoint("LEFT", tt, "RIGHT", 0, 0)
                t:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
                t:SetTextColor(RGB(BG.g2))
                t:SetText(L["查看所有适合你的装备"])
                local tt = t
                local t = BG.ItemLibMainFrame:CreateFontString()
                t:SetPoint("LEFT", tt, "RIGHT", 0, 0)
                t:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                -- t:SetTextColor(RGB(BG.dis))
                t:SetText(format(L["（ALT+%s设为心愿装备。部位按钮支持使用滚轮切换）"], AddTexture("LEFT")))
            end
        end
        -- 对账
        BG.DuiZhangMainFrame = CreateFrame("Frame", nil, BG.MainFrame)
        do
            BG.DuiZhangMainFrame:Hide()
            for i, FB in ipairs(BG.FBtable) do
                BG["DuiZhangFrame" .. FB] = CreateFrame("Frame", "BG.DuiZhangFrame" .. FB, BG.DuiZhangMainFrame)
                BG["DuiZhangFrame" .. FB]:Hide()
            end
            BG.BackBiaoGe(BG.DuiZhangMainFrame)
            BG.DuiZhangMainFrame:SetScript("OnShow", function(self)
                local FB = BG.FB1
                BG.FrameHide(0)
                for i, FB in ipairs(BG.FBtable) do
                    BG["DuiZhangFrame" .. FB]:Hide()
                end
                BG["DuiZhangFrame" .. FB]:Show()
                if BG.lastduizhangNum then
                    BG.DuiZhangSet(BG.lastduizhangNum)
                end
                BiaoGe.lastFrame = "DuiZhang"

                BG.HistoryMainFrame:Hide()

                BG.TabButtonsFB:Show()
                for i, FB in ipairs(BG.FBtable) do
                    BG["Button" .. FB]:SetEnabled(true)
                end
                BG["Button" .. BG.FB1]:SetEnabled(false)

                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Hide()
                end

                BG.DuiZhangMainFrame.msgBg:UpdatePoint()
                BG.UpdateBiaoGeAllIsHaved()
            end)
            -- 左下角文字介绍
            do
                local t = BG.DuiZhangMainFrame:CreateFontString()
                t:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
                t:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                t:SetTextColor(RGB(BG.g1))
                t:SetText(L["对账"])
            end
        end
        -- YY评价
        BG.YYMainFrame = CreateFrame("Frame", nil, BG.MainFrame)
        do
            BG.YYMainFrame:Hide()
            BG.BackBiaoGe(BG.YYMainFrame)
            BG.YYMainFrame:SetScript("OnShow", function(self)
                local FB = BG.FB1
                BG.FrameHide(0)
                BiaoGe.lastFrame = "YY"

                BG.HistoryMainFrame:Hide()

                BG.TabButtonsFB:Hide()

                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Hide()
                end
            end)
            -- 左下角文字介绍
            do
                local t = BG.YYMainFrame:CreateFontString()
                t:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
                t:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                t:SetTextColor(RGB(BG.g1))
                t:SetText(L["YY评价"])
            end
        end

        -- 团员成就
        --[=[         if BG.IsWLK or BG.IsMOP then
            local name = "AchievementMainFrame"
            BG[name] = CreateFrame("Frame", "BG." .. name, BG.MainFrame)
            do
                BG[name]:Hide()
                BG.BackBiaoGe(BG[name])
                BG[name]:SetScript("OnShow", function(self)
                    local FB = BG.FB1
                    BG.FrameHide(0)
                    BiaoGe.lastFrame = "Achievement"

                    BG.HistoryMainFrame:Hide()

                    BG.TabButtonsFB:Show()

                    if BG.NanDuDropDown then
                        BG.NanDuDropDown.DropDown:Hide()
                    end
                end)

                -- 左下角文字介绍
                do
                    local t = BG[name]:CreateFontString()
                    t:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
                    t:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                    t:SetTextColor(RGB(BG.g1))
                    t:SetText(L["团员成就："])
                    local tt = t
                    local t = BG[name]:CreateFontString()
                    t:SetPoint("LEFT", tt, "RIGHT", 0, 0)
                    t:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
                    t:SetTextColor(RGB(BG.g2))
                    t:SetText(L["查看团员的团本成就完成情况（该功能引用于比较成就里的API）"])
                end
            end
        end ]=]

        -- 团本攻略
        if BG.IsWLK_80 then
            BG.BossMainFrame = CreateFrame("Frame", nil, BG.MainFrame)
            do
                BG.BossMainFrame:Hide()
                for i, FB in ipairs(BG.FBtable) do
                    BG["BossFrame" .. FB] = CreateFrame("Frame", "BG.BossFrame" .. FB, BG.BossMainFrame)
                    BG["BossFrame" .. FB]:Hide()
                end
                BG.BackBiaoGe(BG.BossMainFrame)
                BG.BossMainFrame:SetScript("OnShow", function(self)
                    local FB = BG.FB1
                    BG.FrameHide(0)
                    for i, FB in ipairs(BG.FBtable) do
                        BG["BossFrame" .. FB]:Hide()
                    end
                    BG["BossFrame" .. FB]:Show()
                    BiaoGe.lastFrame = "Boss"

                    BG.HistoryMainFrame:Hide()

                    BG.TabButtonsFB:Show()
                    for i, FB in ipairs(BG.FBtable) do
                        BG["Button" .. FB]:SetEnabled(true)
                    end
                    BG["Button" .. BG.FB1]:SetEnabled(false)

                    if BG.NanDuDropDown then
                        BG.NanDuDropDown.DropDown:Hide()
                    end
                end)
                -- 左下角文字介绍
                do
                    local t = BG.BossMainFrame:CreateFontString()
                    t:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
                    t:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                    t:SetTextColor(RGB(BG.g1))
                    t:SetText(L["团本攻略"])
                end
            end
        end

        -- 交易记录
        BG.TradeHistoryMainFrame = CreateFrame("Frame", "BG.TradeHistoryMainFrame", BG.MainFrame)
        do
            local mainFrame = BG.TradeHistoryMainFrame
            mainFrame:Hide()
            BG.BackBiaoGe(mainFrame)
            BG.CreateDisableButton(mainFrame, "TradeHistory")
            mainFrame:SetScript("OnShow", function()
                BG.FrameHide(0)
                BiaoGe.lastFrame = "TradeHistory"
                BG.HistoryMainFrame:Hide()
                BG.TabButtonsFB:Hide()
                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Hide()
                end
            end)
            mainFrame:SetScript("OnHide", function(self)
                if not self:IsShown() and BiaoGe.lastFrame == "TradeHistory" then
                    BiaoGe.lastFrame = nil
                end
            end)

            local text = mainFrame:CreateFontString()
            text:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
            text:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
            text:SetTextColor(0, 1, 0)
            text:SetText(L["交易记录"])
        end

        -- 邮件记录
        BG.MailHistoryMainFrame = CreateFrame("Frame", "BG.MailHistoryMainFrame", BG.MainFrame)
        do
            local mainFrame = BG.MailHistoryMainFrame
            mainFrame:Hide()
            BG.BackBiaoGe(mainFrame)
            BG.CreateDisableButton(mainFrame, "MailHistory")
            mainFrame:SetScript("OnShow", function()
                BG.FrameHide(0)
                BiaoGe.lastFrame = "MailHistory"
                BG.HistoryMainFrame:Hide()
                BG.TabButtonsFB:Hide()
                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Hide()
                end
            end)
            mainFrame:SetScript("OnHide", function(self)
                if not self:IsShown() and BiaoGe.lastFrame == "MailHistory" then
                    BiaoGe.lastFrame = nil
                end
            end)

            local text = mainFrame:CreateFontString()
            text:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
            text:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
            text:SetTextColor(0, 1, 0)
            text:SetText(L["邮件记录"])
        end

        -- 随机本记录
        if BG.IsWLK or BG.IsMOP then
            BG.DungeonMainFrame = CreateFrame("Frame", "BiaoGeDungeonMainFrame", BG.MainFrame)
            do
                local mainFrame = BG.DungeonMainFrame
                mainFrame:Hide()
                BG.BackBiaoGe(mainFrame)
                BG.CreateDisableButton(mainFrame, "Dungeon", true)
                mainFrame:SetScript("OnShow", function()
                    BG.FrameHide(0)
                    BiaoGe.lastFrame = "Dungeon"
                    BG.HistoryMainFrame:Hide()
                    BG.TabButtonsFB:Hide()
                    if BG.NanDuDropDown then
                        BG.NanDuDropDown.DropDown:Hide()
                    end
                end)
                mainFrame:SetScript("OnHide", function(self)
                    if not self:IsShown() and BiaoGe.lastFrame == "Dungeon" then
                        BiaoGe.lastFrame = nil
                    end
                end)

                local text = mainFrame:CreateFontString()
                text:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
                text:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                text:SetTextColor(0, 1, 0)
                text:SetText(L["随机本记录"])
            end
        end

        -- 团长历史喊话
        BG.ChannelHistoryMainFrame = CreateFrame("Frame", "BiaoGeChannelHistoryMainFrame", BG.MainFrame)
        do
            local mainFrame = BG.ChannelHistoryMainFrame
            mainFrame:Hide()
            BG.BackBiaoGe(mainFrame)
            BG.CreateDisableButton(mainFrame, "ChannelHistory")
            mainFrame:SetScript("OnShow", function()
                BG.FrameHide(0)
                BiaoGe.lastFrame = "ChannelHistory"
                BG.HistoryMainFrame:Hide()
                BG.TabButtonsFB:Hide()
                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Hide()
                end
            end)
            mainFrame:SetScript("OnHide", function(self)
                if not self:IsShown() and BiaoGe.lastFrame == "ChannelHistory" then
                    BiaoGe.lastFrame = nil
                end
            end)

            local title = mainFrame:CreateFontString()
            title:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
            title:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
            title:SetTextColor(0, 1, 0)
            title:SetText(L["团长历史喊话："])
            local description = mainFrame:CreateFontString()
            description:SetPoint("LEFT", title, "RIGHT")
            description:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
            description:SetTextColor(RGB(BG.g2))
            description:SetText(L["查看团长在公共频道和集结号最近5小时的喊话内容，便于团员核对账单的补贴是否跟喊话一致"])
        end

        -- 预设价格
        BG.AuctionPresetMainFrame = CreateFrame("Frame", "BiaoGeAuctionPresetMainFrame", BG.MainFrame)
        do
            local mainFrame = BG.AuctionPresetMainFrame
            mainFrame:Hide()
            BG.BackBiaoGe(mainFrame)
            mainFrame:SetScript("OnShow", function()
                BG.FrameHide(0)
                BG.After(0, function()
                    BiaoGe.lastFrame = "AuctionPreset"
                end)
                BG.HistoryMainFrame:Hide()
                BG.TabButtonsFB:Show()
                if BG.NanDuDropDown then
                    BG.NanDuDropDown.DropDown:Hide()
                end
            end)
            mainFrame:SetScript("OnHide", function(self)
                if not self:IsShown() and BiaoGe.lastFrame == "AuctionPreset" then
                    BiaoGe.lastFrame = nil
                end
            end)

            local text = mainFrame:CreateFontString()
            text:SetPoint("BOTTOM", BG.MainFrame, "BOTTOM", 0, 10)
            text:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
            text:SetTextColor(RGB(BG.g2))
            text:SetText(BG.STC_g1(L["预设起拍价："]) ..
                format(L["ALT+%s点击表格/背包/聊天框装备时，直接按你的预设价开拍。"], AddTexture("RIGHT")))
        end

        -- 进组欢迎语
        if not (BG.IsRetail or BG.IsForever) then
            BG.WelcomeMainFrame = CreateFrame("Frame", "BiaoGeWelcomeMainFrame", BG.MainFrame)
            do
                local mainFrame = BG.WelcomeMainFrame
                mainFrame:Hide()
                BG.BackBiaoGe(mainFrame)
                BG.CreateDisableButton(mainFrame, "Welcome")
                mainFrame:SetScript("OnShow", function()
                    BG.FrameHide(0)
                    BiaoGe.lastFrame = "Welcome"
                    BG.HistoryMainFrame:Hide()
                    BG.TabButtonsFB:Hide()
                    if BG.NanDuDropDown then
                        BG.NanDuDropDown.DropDown:Hide()
                    end
                end)
                mainFrame:SetScript("OnHide", function(self)
                    if not self:IsShown() and BiaoGe.lastFrame == "Welcome" then
                        BiaoGe.lastFrame = nil
                    end
                end)

                local text = mainFrame:CreateFontString()
                text:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 35, 45)
                text:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                text:SetTextColor(0, 1, 0)
                text:SetText(L["进组欢迎语"])
            end
        end

        -- 历史表格
        BG.HistoryMainFrame = CreateFrame("Frame", "BG.HistoryMainFrame", BG.MainFrame)
        do
            BG.HistoryMainFrame:Hide()
            for i, FB in ipairs(BG.FBtable) do
                BG["HistoryFrame" .. FB] = CreateFrame("Frame", "BG.HistoryFrame" .. FB, BG.HistoryMainFrame)
                BG["HistoryFrame" .. FB]:Hide()
            end
            BG.HistoryMainFrame:SetScript("OnShow", function(self)
                local FB = BG.FB1
                for i, FB in ipairs(BG.FBtable) do
                    BG["HistoryFrame" .. FB]:Hide()
                end
                BG["HistoryFrame" .. FB]:Show()
                BG.FBMainFrame:Hide()
                BG.Title:Hide()
                BG.VerText:Hide()

                BG.History.SaveButton:SetEnabled(false)

                BG.History.List:SetParent(self)
                BG.History.List:SetFrameLevel(BG.History.List.frameLevel)

                BG.History.HistoryButton:SetParent(self)
                BG.History.SaveButton:SetParent(self)
                BG.History.SendButton:SetParent(self)
                BG.History.DaoChuButton:SetParent(self)

                if BG.ButtonZhangDan then
                    BG.ButtonZhangDan:SetParent(self)
                end
                for i, bt in ipairs(BG.TongBaoButtons) do
                    bt:Disable()
                end

                for i, FB in ipairs(BG.FBtable) do
                    BG["Button" .. FB]:SetEnabled(false)
                end

                BG.ButtonQingKong:SetParent(self)
                BG.ButtonQingKong:SetEnabled(false)
                -- BG.ButtonQingKong:Disable()

                if BG.NanDuDropDown then
                    LibBG:UIDropDownMenu_DisableDropDown(BG.NanDuDropDown.DropDown)
                end

                BG.UpdateBiaoGeAllIsHaved()

                BG.FilterClassItemMainFrame.Buttons2:SetParent(self)
                BG.FilterClassItemMainFrame:Hide()

                if BG.ButtonNewBee then
                    BG.ButtonNewBee:Hide()
                end
            end)
            BG.HistoryMainFrame:SetScript("OnHide", function(self)
                BG.Title:Show()
                BG.VerText:Show()

                if BG.ButtonNewBee then
                    BG.ButtonNewBee:Show()
                end
                if not self:IsShown() then
                    BG.History.chooseNum = nil
                end
            end)
        end
    end
    ----------生成各副本UI----------
    do
        for k, FB in pairs(BG.FBtable) do
            BG.CreateFBUI(FB, "FB")
            BG.HopeUI(FB)
        end
        securecall(BG.CreateBossModel)
        if not BG.IsRetail then
            securecall(BG.HopeDaoChuUI)
        end

        --通报UI
        BG.Init2(function()
            local lastbt
            lastbt = BG.ZhangDanUI(lastbt)
            lastbt = BG.LiuPaiUI(lastbt)
            lastbt = BG.XiaoFeiUI(lastbt)
            lastbt = BG.QianKuanUI(lastbt)
            BG.NotifyChannelUI(lastbt)
        end)

        securecall(BG.HistoryUI)
        securecall(BG.ReceiveUI)
        securecall(BG.DuiZhangUI)
        securecall(BG.DuiZhangList)
        securecall(BG.FilterClassItemUI)
        securecall(BG.ItemLibUI)
        securecall(BG.ClearBiaoGeUI)
    end
    ----------设置----------
    do
        BG.TopLeftButtonJianGe = 7
        -- 设置
        do
            local bt = CreateFrame("Button", nil, BG.MainFrame)
            bt:SetPoint("TOPLEFT", BG.ShuoMingShu, "TOPRIGHT", BG.TopLeftButtonJianGe, 0)
            bt:SetNormalFontObject(BG.FontGreen15)
            bt:SetDisabledFontObject(BG.FontDis15)
            bt:SetHighlightFontObject(BG.FontWhite15)
            bt:SetText(L["设置"])
            bt:SetSize(bt:GetFontString():GetWidth(), 20)
            BG.SetTextHighlightTexture(bt)
            BG.ButtonSheZhi = bt
            bt:SetScript("OnClick", function(self)
                BG.OpenOption()
                BG.MainFrame:Hide()
                BG.PlaySound(1)
            end)
            bt:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_NONE")
                GameTooltip:SetPoint("TOPLEFT", self, "BOTTOMLEFT")
                GameTooltip:ClearLines()
                GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
                GameTooltip:AddLine(L["快捷命令：/BGO"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end)
            BG.GameTooltip_Hide(bt)
        end

        -- 通知移动
        do
            -- 屏幕中央的退出按钮
            do
                local bt = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
                bt:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1,
                })
                bt:SetBackdropColor(0, 0, 0, 0.5)
                bt:SetBackdropBorderColor(RGB("00FF00", 1))
                bt:SetPoint("CENTER")
                bt:SetFrameStrata("FULLSCREEN_DIALOG")
                bt:SetFrameLevel(200)
                local font = bt:CreateFontString()
                font:SetTextColor(RGB("00FF00"))
                font:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
                bt:SetFontString(font)
                bt:SetText(L["锁定"])
                bt:SetSize(font:GetWidth() + 30, font:GetHeight() + 10)
                bt:Hide()
                BG.ButtonMoveLock = bt

                local text = bt:CreateFontString()
                text:SetFont(BIAOGE_TEXT_FONT, 12, "OUTLINE")
                text:SetAlpha(0.8)
                text:SetPoint("BOTTOMLEFT", bt, "BOTTOMRIGHT", 5, 0)
                text:SetText(AddTexture("RIGHT") .. L["框体可还原位置"])

                bt:SetScript("OnEnter", function(self)
                    font:SetTextColor(RGB("FFFFFF"))
                    bt:SetBackdropBorderColor(1, 1, 1, 1)
                end)
                bt:SetScript("OnLeave", function(self)
                    font:SetTextColor(RGB("00FF00"))
                    bt:SetBackdropBorderColor(RGB("00FF00", 1))
                end)
                bt:SetScript("OnClick", function()
                    BG.HideMove()
                end)
            end

            local itemID
            if BG.IsVanilla_Sod then
                itemID = 209562
            elseif BG.IsVanilla_60 then
                itemID = 19019
            elseif BG.IsTBC then
                itemID = 32837
            elseif BG.IsForever then
                itemID = 19019
            else
                itemID = 49623
            end

            function BG.HideMove()
                if not BG.boardReceiverMoveOnly then
                    for k, f in pairs(BG.Movetable) do
                        f:SetBackdropColor(0, 0, 0, 0)
                        f:SetBackdropBorderColor(0, 0, 0, 0)
                        f:SetMovable(false)
                        f:EnableMouse(false)
                        f:SetScript("OnUpdate", nil)
                        f.name:Hide()
                        f:Clear()
                    end
                end
                if BG.HideBoardReceiverMovePreview then
                    BG.HideBoardReceiverMovePreview()
                end
                BG.boardReceiverMoveOnly = nil
                BG.ButtonMoveLock:Hide()
                BG.ButtonMove:SetText(L["通知移动"])
            end

            -- 进入仅显示减伤链进度条的通知移动模式。
            function BG.MoveBoardReceiver()
                if InCombatLockdown and InCombatLockdown() then return end
                if BG.boardReceiverMoveOnly then
                    BG.HideMove()
                else
                    BG.boardReceiverMoveOnly = true
                    if BG.ShowBoardReceiverMovePreview then
                        BG.ShowBoardReceiverMovePreview()
                    end
                    BG.ButtonMoveLock:Show()
                    BG.MainFrame:Hide()
                end
                BG.PlaySound(1)
            end

            function BG.Move()
                if BG.boardReceiverMoveOnly or BG.FrameLootMsg:IsMovable() then
                    BG.HideMove()
                else
                    for k, f in pairs(BG.Movetable) do
                        f:SetBackdrop({
                            bgFile = "Interface/ChatFrame/ChatFrameBackground",
                            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                            edgeSize = 2,
                        })
                        f:SetBackdropColor(0, 0, 0, 0.5)
                        f:SetBackdropBorderColor(0, 0, 0, 1)
                        f:SetMovable(true)
                        f:SetScript("OnMouseUp", function(self, enter)
                            self:StopMovingOrSizing()
                            if enter == "RightButton" then
                                f:ClearAllPoints()
                                f:SetPoint(unpack(f.homepoin))
                            end
                            BiaoGe.point[f:GetName()] = { f:GetPoint(1) }
                        end)
                        f:SetScript("OnMouseDown", function(self)
                            self:StartMoving()
                        end)
                        f.name:Show()

                        local time1 = 0
                        local time_update = 1.5
                        if f == BG.FrameTradeMsg then
                            time_update = 4
                        end
                        local name, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(itemID)
                        local FB = BG.FB1
                        local num = Maxb[FB] - 2
                        f:SetScript("OnUpdate", function()
                            local time2 = GetTime()
                            if time2 - time1 >= time_update then
                                if link then
                                    if f == BG.FrameLootMsg then
                                        f:AddMessage("|cff00BFFF" ..
                                            format(L["已自动记入表格：%s%s(%s) => %s< %s >%s"], RR, (AddTexture(Texture) .. link), level, "|cffFF1493", BG.Boss[FB]["boss" .. num]["name2"], RR) .. BG.STC_r1(L[" （测试） "]))
                                    else
                                        f:AddMessage(format("|cff00BFFF" .. L["< 交易记账成功 >|r\n装备：%s\n买家：%s\n金额：%s%d|rg%s\nBOSS：%s%s|r"],
                                            (AddTexture(Texture) .. link), SetClassCFF(BG.myName, "Player"), "|cffFFD700", 10000, L["|cffFF0000（欠款2000）|r"], "|cff" .. BG.Boss[FB]["boss" .. num]["color"], BG.Boss[FB]["boss" .. num]["name2"]) .. BG.STC_r1(L[" （测试） "]))
                                    end
                                else
                                    name, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(itemID)
                                end
                                time1 = time2
                            end
                        end)
                    end
                    if BG.ShowBoardReceiverMovePreview then
                        BG.ShowBoardReceiverMovePreview()
                    end
                    BG.ButtonMoveLock:Show()
                    BG.MainFrame:Hide()
                    BG.ButtonMove:SetText(L["锁定"])
                end
                BG.PlaySound(1)
            end

            local bt = CreateFrame("Button", nil, BG.MainFrame)
            bt:SetPoint("TOPLEFT", BG.ButtonSheZhi, "TOPRIGHT", BG.TopLeftButtonJianGe, 0)
            bt:SetNormalFontObject(BG.FontGreen15)
            bt:SetDisabledFontObject(BG.FontDis15)
            bt:SetHighlightFontObject(BG.FontWhite15)
            bt:SetText(L["通知移动"])
            bt:SetSize(bt:GetFontString():GetWidth(), 20)
            BG.SetTextHighlightTexture(bt)
            BG.ButtonMove = bt
            bt:SetScript("OnClick", BG.Move)
            bt:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_NONE")
                GameTooltip:SetPoint("TOPLEFT", self, "BOTTOMLEFT")
                GameTooltip:ClearLines()
                GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
                GameTooltip:AddLine(L["调整装备记录通知、交易通知和减伤链进度条的位置。"], 1, 0.82, 0, true)
                GameTooltip:AddLine(L["快捷命令：/BGM"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end)
            bt:SetScript("OnLeave", function(self)
                GameTooltip:Hide()
            end)
            GetItemInfo(itemID) -- 提前缓存
        end

        -- 工资抹零
        do
            local name = "moLing"

            local FB = BG.FB1

            local function OnClick(self)
                if self:GetChecked() then
                    BiaoGe.options[self.name] = 1
                else
                    BiaoGe.options[self.name] = 0
                end
                for i, FB in ipairs(BG.FBtable) do
                    BG.Frame[FB]["boss" .. Maxb[FB] + 2]["jine5"]:SetText(BG.GetWages())
                    BG.Frame[FB]["boss" .. Maxb[FB] + 2]["jine5"]:SetCursorPosition(0)
                end
                BG.PlaySound(1)
            end
            local function OnEnter(self)
                GameTooltip:SetOwner(self.Text, "ANCHOR_TOPLEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(self.Text:GetText(), 1, 1, 1, true)
                GameTooltip:AddLine(L["抹去工资小数点"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end
            local function OnLeave(self)
                GameTooltip:Hide()
            end

            local bt = CreateFrame("CheckButton", nil, BG["Frame" .. FB]["scrollFrame" .. Maxb[FB] + 2].owner, "ChatConfigCheckButtonTemplate")
            bt:SetSize(25, 25)
            bt.Text:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            bt.Text:SetText(L["工资抹零"])
            bt.Text:SetTextColor(RGB(BG.b1))
            bt.Text:ClearAllPoints()
            bt.Text:SetHeight(20)
            bt.Text:SetPoint("TOPLEFT", bt:GetParent(), "BOTTOMLEFT", 3, 0)
            bt:SetPoint("LEFT", bt.Text, "RIGHT", 0, -1)
            bt:SetHitRectInsets(-bt.Text:GetWidth(), 0, 0, 0)
            bt.name = name
            if BiaoGe.options[name] == 1 then
                bt:SetChecked(true)
            else
                bt:SetChecked(false)
            end
            bt:SetScript("OnClick", OnClick)
            bt:SetScript("OnEnter", OnEnter)
            bt:SetScript("OnLeave", OnLeave)

            function BG.UpdateMoLingButton()
                local FB = BG.FB1
                bt:SetParent(BG["Frame" .. FB]["scrollFrame" .. Maxb[FB] + 2].owner)
                bt.Text:ClearAllPoints()
                bt.Text:SetPoint("TOPLEFT", bt:GetParent(), "BOTTOMLEFT", 3, -1)
            end
        end
    end
    ----------难度选择菜单----------
    if not BG.onlyOneHard then
        local tbl = {
            [3] = { ID = 3, name = L["10人|cff00BFFF普通|r"], sound = 12880 },
            [5] = { ID = 5, name = L["10人|cffFF0000英雄|r"], sound = 12873 },
            [4] = { ID = 4, name = L["25人|cff00BFFF普通|r"], sound = 12880 },
            [6] = { ID = 6, name = L["25人|cffFF0000英雄|r"], sound = 12873 },

            [175] = { ID = 3, name = L["10人|cff00BFFF普通|r"], sound = 12880 },
            [193] = { ID = 5, name = L["10人|cffFF0000英雄|r"], sound = 12873 },
            [176] = { ID = 4, name = L["25人|cff00BFFF普通|r"], sound = 12880 },
            [194] = { ID = 6, name = L["25人|cffFF0000英雄|r"], sound = 12873 },

            [14] = { ID = 14, name = L["|cff00BFFF普通|r"], sound = 12880 },
            [15] = { ID = 15, name = L["|cffFF0000英雄|r"], sound = 12873 },
            [16] = { ID = 16, name = L["|cffa335ee史诗|r"], sound = 12877 },
        }
        local function AddButton(diffID)
            local text = tbl[diffID].name
            local soundID = tbl[diffID].sound
            local info = LibBG:UIDropDownMenu_CreateInfo()
            info.text = text
            info.func = function()
                local yes, type = IsInInstance()
                if not yes then
                    SetRaidDifficultyID(diffID)
                    PlaySound(soundID)
                else
                    StaticPopupDialogs["QIEHUANFUBEN"].OnAccept = function()
                        SetRaidDifficultyID(diffID)
                        PlaySound(soundID)
                    end
                    StaticPopup_Show("QIEHUANFUBEN", text)
                end
                BG.FrameHide(0)
            end
            if tbl[GetRaidDifficultyID()].ID == diffID then
                info.checked = true
            end
            LibBG:UIDropDownMenu_AddButton(info)
        end
        StaticPopupDialogs["QIEHUANFUBEN"] = {
            text = L["确认切换难度为< %s >？"],
            button1 = L["是"],
            button2 = L["否"],
            OnCancel = function()
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
        }

        BG.NanDuDropDown = {}
        local dropDown = LibBG:Create_UIDropDownMenu("BG.NanDuDropDown.dropDown", BG.MainFrame)
        dropDown:SetPoint("BOTTOMLEFT", BG.MainFrame, "BOTTOMLEFT", 250, 37)
        LibBG:UIDropDownMenu_SetWidth(dropDown, 95)
        LibBG:UIDropDownMenu_SetAnchor(dropDown, 0, 0, "BOTTOM", dropDown, "TOP")
        BG.NanDuDropDown.DropDown = dropDown
        local text = dropDown:CreateFontString()
        text:SetPoint("RIGHT", dropDown, "LEFT", -5, 0)
        text:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        text:SetTextColor(RGB(BG.y2))
        text:SetText(L["当前难度："])
        BG.NanDuDropDown.title = text

        LibBG:UIDropDownMenu_Initialize(dropDown, function(self, level)
            BG.FrameHide(0)
            local info = LibBG:UIDropDownMenu_CreateInfo()
            info.text = L["切换副本难度"]
            info.isTitle = true
            info.notCheckable = true
            LibBG:UIDropDownMenu_AddButton(info)

            if BG.IsRetail then
                AddButton(14)
                AddButton(15)
                AddButton(16)
            else
                AddButton(3)
                AddButton(5)
                AddButton(4)
                AddButton(6)
            end
        end)

        BG.RegisterEvent("GROUP_ROSTER_UPDATE", function(self, event, ...)
            local info = tbl[GetRaidDifficultyID()]
            LibBG:UIDropDownMenu_SetText(dropDown, info and info.name or '')
        end)

        BG.Init2(function()
            local info = tbl[GetRaidDifficultyID()]
            LibBG:UIDropDownMenu_SetText(dropDown, info and info.name or '')
        end)

        local changeRaidDifficulty = ERR_RAID_DIFFICULTY_CHANGED_S:gsub("%%s", "(.+)")
        BG.RegisterEvent("CHAT_MSG_SYSTEM", function(self, event, msg, ...)
            if BG.IsSecret(msg) then return end
            if string.find(msg, changeRaidDifficulty) then
                local info = tbl[GetRaidDifficultyID()]
                LibBG:UIDropDownMenu_SetText(dropDown, info and info.name or '')
            end
        end)
    end
    ----------副本切换按钮----------
    do
        local last
        local lastClickFB = BG.FB1

        function BG.ClickFBbutton(FB)
            if FB == BG.FB1 then return end
            BG.FrameHide(0)
            if BG.FBMainFrame:IsVisible() then
                for i, FB in ipairs(BG.FBtable) do
                    BG["Frame" .. FB]:Hide()
                end
                BG["Frame" .. FB]:Show()
            elseif BG.HopeMainFrame:IsVisible() then
                for i, FB in ipairs(BG.FBtable) do
                    BG["HopeFrame" .. FB]:Hide()
                end
                BG["HopeFrame" .. FB]:Show()
            elseif BG.DuiZhangMainFrame:IsVisible() then
                for i, FB in ipairs(BG.FBtable) do
                    BG["DuiZhangFrame" .. FB]:Hide()
                end
                BG["DuiZhangFrame" .. FB]:Show()
                BG.DuiZhangMainFrame.msgBg:UpdatePoint(FB)
            elseif BG.BossMainFrame and BG.BossMainFrame:IsVisible() then
                for i, FB in ipairs(BG.FBtable) do
                    BG["BossFrame" .. FB]:Hide()
                end
                BG["BossFrame" .. FB]:Show()
            end

            for i, _FB in ipairs(BG.FBtable) do
                if _FB == FB then
                    BG["Button" .. _FB]:SetEnabled(false)
                else
                    BG["Button" .. _FB]:SetEnabled(true)
                end
            end
            BG.FB1 = FB
            BiaoGe.FB = FB
            BG.UpdateHistoryButton()
            BG.CreatHistoryListButton(FB)
            BG.FrameDongHua()

            BG.UpdateAllFilter()
            BG.UpdateHopeFrame_IsLooted_All()

            -- 装备库
            BG.itemLibNeedUpdate = true
            if BG.ItemLibMainFrame:IsShown() then
                local samePhaseFB
                for k, _FB in pairs(BG.phaseFBtable[lastClickFB]) do
                    if _FB == FB then
                        samePhaseFB = true
                        break
                    end
                end

                if samePhaseFB then
                    BG.UpdateItemLib_RightHope_All()
                    BG.UpdateItemLib_RightHope_IsHaved_All()
                    BG.UpdateItemLib_RightHope_IsLooted_All()
                else
                    BG.UpdateAllItemLib()
                end
            end
            lastClickFB = BG.FB1

            if BG.lastduizhangNum then
                BG.DuiZhangSet(BG.lastduizhangNum)
            end

            if BG.HopeSenddropDown and BG.HopeSenddropDown[FB] then
                LibBG:UIDropDownMenu_SetText(BG.HopeSenddropDown[FB], BG.HopeSendTable[BiaoGe["HopeSendChannel"]])
            end

            BG.UpdateMoLingButton()
            BG.UpdateBiaoGeAllIsHaved()
            BG.UpdateAuctionLogFrame()
            BG.UpdateItemGuoQiFrame()
            if BG.UpdateAchievementFrame then
                BG.UpdateAchievementFrame()
            end
            BG.UpdateButtonClearBiaoGeMoney()
            StaticPopup_Hide("BiaoGe_CreateBillByAuctionLog")
        end

        local function Create_FBButton(FB, parent, smallWidth)
            local bt = CreateFrame("Button", nil, parent)
            bt:SetHeight(parent:GetHeight())
            bt:SetNormalFontObject(BG.FontBlue15)
            bt:SetDisabledFontObject(BG.FontWhite15)
            bt:SetHighlightFontObject(BG.FontWhite15)
            if not last then
                bt:SetPoint("LEFT")
            else
                bt:SetPoint("LEFT", last, "RIGHT", 0, 0)
            end
            bt:SetText(BG.GetFBinfo(FB, "shortName"))
            local t = bt:GetFontString()
            bt:SetWidth(t:GetStringWidth() + (smallWidth and 10 or 20))
            parent:SetWidth(parent:GetWidth() + bt:GetWidth())
            bt:SetHighlightTexture("Interface/PaperDollInfoFrame/UI-Character-Tab-Highlight")
            last = bt

            bt:SetScript("OnClick", function(self)
                BG.ClickFBbutton(FB)
                BG.PlaySound(1)
            end)

            return bt
        end

        BG.TabButtonsFB = CreateFrame("Frame", nil, BG.MainFrame)
        BG.TabButtonsFB:SetPoint("TOP", BG.MainFrame, "TOP", 0, -28)
        BG.TabButtonsFB:SetHeight(20)

        if BG.IsWLK_80 then
            BG.TabButtonsFB_TBC = CreateFrame("Frame", nil, BG.TabButtonsFB)
            BG.TabButtonsFB_TBC:SetPoint("RIGHT", BG.TabButtonsFB, "LEFT", -40, -0)
            BG.TabButtonsFB_TBC:SetHeight(20)
        end

        for i, v in ipairs(BG.FBtable2) do
            local FB = v.FB
            if not (BG.IsWLK and BG.IsTBCFB(FB)) then
                BG["Button" .. v.FB] = Create_FBButton(v.FB, BG.TabButtonsFB)
            end
        end
        if BG.IsWLK_80 then
            last = nil
            for i, v in ipairs(BG.FBtable2) do
                local FB = v.FB
                if BG.IsTBCFB(FB) then
                    BG["Button" .. v.FB] = Create_FBButton(v.FB, BG.TabButtonsFB_TBC, true)
                end
            end
        end

        BG["Button" .. BG.FB1]:SetEnabled(false)

        local l = BG.TabButtonsFB:CreateLine()
        l:SetColorTexture(GetClassRGB(nil, "player", BG.borderAlpha))
        l:SetStartPoint("BOTTOMLEFT", -10, -3)
        l:SetEndPoint("BOTTOMRIGHT", 10, -3)
        l:SetThickness(1.5)

        if BG.IsWLK_80 then
            local l = BG.TabButtonsFB_TBC:CreateLine()
            l:SetColorTexture(GetClassRGB(nil, "player", BG.borderAlpha))
            l:SetStartPoint("BOTTOMLEFT", -10, -3)
            l:SetEndPoint("BOTTOMRIGHT", 10, -3)
            l:SetThickness(1.5)
        end
    end
    ----------模块切换按钮----------
    do
        BG.tabButtons = {}
        BG.mainTabDefaultOrder = {
            "FB",
            "ItemLib",
            "Hope",
            "DuiZhang",
            "YY",
            "Achievement",
            "Boss",
            "TradeHistory",
            "MailHistory",
            "Dungeon",
            "ChannelHistory",
            "Welcome",
            "AuctionPreset",
        }

        BG.FBMainFrameTabNum = 1
        BG.ItemLibMainFrameTabNum = 2
        BG.HopeMainFrameTabNum = 3
        BG.DuiZhangMainFrameTabNum = 4
        BG.YYMainFrameTabNum = 5
        BG.AchievementMainFrameTabNum = 6
        -- BG.ReportMainFrameTabNum = 7
        BG.BossMainFrameTabNum = 8
        BG.TradeHistoryMainFrameTabNum = 101
        BG.MailHistoryMainFrameTabNum = 102
        BG.ChannelHistoryMainFrameTabNum = 103
        BG.AuctionPresetMainFrameTabNum = 104
        BG.WelcomeMainFrameTabNum = 105
        BG.DungeonMainFrameTabNum = 106

        local mainTabKeyByNum = {
            [BG.FBMainFrameTabNum] = "FB",
            [BG.ItemLibMainFrameTabNum] = "ItemLib",
            [BG.HopeMainFrameTabNum] = "Hope",
            [BG.DuiZhangMainFrameTabNum] = "DuiZhang",
            [BG.YYMainFrameTabNum] = "YY",
            [BG.AchievementMainFrameTabNum] = "Achievement",
            [BG.BossMainFrameTabNum] = "Boss",
            [BG.TradeHistoryMainFrameTabNum] = "TradeHistory",
            [BG.MailHistoryMainFrameTabNum] = "MailHistory",
            [BG.DungeonMainFrameTabNum] = "Dungeon",
            [BG.ChannelHistoryMainFrameTabNum] = "ChannelHistory",
            [BG.WelcomeMainFrameTabNum] = "Welcome",
            [BG.AuctionPresetMainFrameTabNum] = "AuctionPreset",
        }

        local r, g, b = GetClassRGB(nil, "player")
        local blackup = CreateColor(.3, .3, .3, .7)
        local blackdown = CreateColor(0, 0, 0, .7)
        local classColorup = CreateColor(r, g, b, .7)
        local classColordown = CreateColor(r, g, b, .1)
        local onEnterDelay = .6
        local mainTabSpacing = 2

        local defaultOrderIndex = {}
        for i, key in ipairs(BG.mainTabDefaultOrder) do
            defaultOrderIndex[key] = i
        end

        local function NormalizeMainTabOrder()
            local oldOrder = BiaoGe.options.mainTabOrder
            local newOrder = {}
            local used = {}
            local valid = {}
            for key in pairs(defaultOrderIndex) do
                valid[key] = true
            end
            for _, v in ipairs(BG.tabButtons) do
                valid[v.key] = true
            end
            if type(oldOrder) == "table" then
                for _, key in ipairs(oldOrder) do
                    if valid[key] and not used[key] then
                        used[key] = true
                        tinsert(newOrder, key)
                    end
                end
            end
            for _, key in ipairs(BG.mainTabDefaultOrder) do
                if not used[key] then
                    used[key] = true
                    tinsert(newOrder, key)
                end
            end
            for _, v in ipairs(BG.tabButtons) do
                if not used[v.key] then
                    used[v.key] = true
                    tinsert(newOrder, v.key)
                end
            end
            BiaoGe.options.mainTabOrder = newOrder
            return newOrder
        end

        local function GetMainTabTotalWidth()
            local width = max(0, #BG.tabButtons - 1) * mainTabSpacing
            for _, v in ipairs(BG.tabButtons) do
                width = width + v.button:GetWidth()
            end
            return width
        end

        local function SetTabButtonPoint(bt, index)
            bt:ClearAllPoints()
            if index == 1 then
                bt:SetPoint("TOPLEFT", BG.MainFrame, "BOTTOM", -GetMainTabTotalWidth() / 2, 1)
            else
                bt:SetPoint("LEFT", BG.tabButtons[index - 1].button, "RIGHT", mainTabSpacing, 0)
            end
        end

        function BG.RefreshMainTabButtonPoints()
            for i, v in ipairs(BG.tabButtons) do
                SetTabButtonPoint(v.button, i)
            end
        end

        function BG.ApplyMainTabOrder()
            local order = NormalizeMainTabOrder()
            local orderIndex = {}
            for i, key in ipairs(order) do
                orderIndex[key] = i
            end
            sort(BG.tabButtons, function(a, b)
                local aIndex = orderIndex[a.key] or defaultOrderIndex[a.key] or math.huge
                local bIndex = orderIndex[b.key] or defaultOrderIndex[b.key] or math.huge
                if aIndex == bIndex then
                    return a.defaultIndex < b.defaultIndex
                end
                return aIndex < bIndex
            end)
            BG.RefreshMainTabButtonPoints()
        end

        function BG.SetMainTabOrder(visibleOrder)
            local order = NormalizeMainTabOrder()
            local available = {}
            local used = {}
            local newVisibleOrder = {}
            for _, v in ipairs(BG.tabButtons) do
                available[v.key] = true
            end
            if type(visibleOrder) == "table" then
                for _, key in ipairs(visibleOrder) do
                    if available[key] and not used[key] then
                        used[key] = true
                        tinsert(newVisibleOrder, key)
                    end
                end
            end
            for _, v in ipairs(BG.tabButtons) do
                if not used[v.key] then
                    used[v.key] = true
                    tinsert(newVisibleOrder, v.key)
                end
            end

            local visibleIndex = 1
            for i, key in ipairs(order) do
                if available[key] then
                    order[i] = newVisibleOrder[visibleIndex]
                    visibleIndex = visibleIndex + 1
                end
            end
            BiaoGe.options.mainTabOrder = order
            BG.ApplyMainTabOrder()
        end

        function BG.ResetMainTabOrder()
            BiaoGe.options.mainTabOrder = {}
            for i, key in ipairs(BG.mainTabDefaultOrder) do
                BiaoGe.options.mainTabOrder[i] = key
            end
            BG.ApplyMainTabOrder()
        end

        local function SetColor(bt, isOnEnter, alpha)
            alpha = alpha or BiaoGe.options.alpha
            local r, g, b
            if isOnEnter then
                r, g, b = GetClassRGB(nil, "player")
            else
                r, g, b = .01, .01, .01
            end
            bt.bg:SetColorTexture(r, g, b)
            bt.bg:SetAlpha(alpha)
        end
        function BG.ClickTabButton(num)
            for _, v in ipairs(BG.tabButtons) do
                local bt = v.button
                if v.num == num then
                    bt:Disable()
                    SetColor(bt, true, 1)
                    bt:GetFontString():SetTextColor(1, 1, 1)
                    v.frame:Show()
                else
                    bt:Enable()
                    SetColor(bt, false)
                    bt:GetFontString():SetTextColor(1, .82, 0)
                    v.frame:Hide()
                end
            end
            if BG.UpdateAuctionLogFrame then
                BG.UpdateAuctionLogFrame()
            end
            if num == BG.BossMainFrameTabNum then
                BG.RoadBossUI()
            end
        end

        function BG.Create_TabButton(num, text, frame, width) -- 1,L["当前表格 "],BG["Frame" .. BG.FB1],150
            local key = mainTabKeyByNum[num] or tostring(num)
            local bt = CreateFrame("Button", nil, BG.MainFrame, "BackdropTemplate")
            bt:SetBackdrop({
                edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeSize = 1,
            })
            bt:SetBackdropBorderColor(GetClassRGB(nil, "player", BG.borderAlpha))
            bt:SetSize(width or 85, 28)
            bt.bg = bt:CreateTexture(nil, "BACKGROUND")
            bt.bg:SetAllPoints()
            bt.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
            local t = bt:CreateFontString()
            t:SetAllPoints()
            t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            t:SetText(text)
            t:SetWordWrap(false)
            bt:SetFontString(t)
            tinsert(BG.tabButtons, {
                key = key,
                button = bt,
                frame = frame,
                num = num,
                text = text,
                defaultIndex = defaultOrderIndex[key] or (#BG.tabButtons + 1),
            })
            BG.RefreshMainTabButtonPoints()
            bt:RegisterForClicks("LeftButtonUp")
            bt:SetScript("OnClick", function()
                BG.ClickTabButton(num)
                BG.PlaySound(1)
            end)
            bt:SetScript("OnMouseUp", function(self, button)
                if button == "RightButton" then
                    LibBG:EasyMenu({ {
                        text = L["调整标签排序"],
                        notCheckable = true,
                        func = function()
                            if BG.CreateSortFrame then
                                BG.CreateSortFrame(self)
                            end
                        end,
                    } }, BG.dropDown, "cursor", 0, 0, "MENU")
                    BG.PlaySound(1)
                end
            end)
            bt:SetScript("OnEnter", function(self)
                SetColor(bt, true)
            end)
            bt:SetScript("OnLeave", function(self)
                GameTooltip:Hide()
                SetColor(bt)
                self:SetScript("OnUpdate", nil)
            end)
            return bt
        end

        local bt = BG.Create_TabButton(BG.FBMainFrameTabNum, L["表格"], BG.FBMainFrame)
        BG.OnEnterDelay(bt, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["< 表格 >"], 1, 1, 1, true)
            GameTooltip:AddLine(L["表格的核心功能都在这里"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end, onEnterDelay, true)

        local bt = BG.Create_TabButton(BG.ItemLibMainFrameTabNum, L["装备库"], BG.ItemLibMainFrame)
        BG.OnEnterDelay(bt, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["< 装备库 >"], 1, 1, 1, true)
            GameTooltip:AddLine(L["查看所有适合你的装备"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end, onEnterDelay, true)

        local bt = BG.Create_TabButton(BG.HopeMainFrameTabNum, L["心愿清单"], BG.HopeMainFrame)
        BG.OnEnterDelay(bt, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["< 心愿清单 >"], 1, 1, 1, true)
            GameTooltip:AddLine(L["你可以设置一些装备，这些装备只要掉落就会提醒，并且自动关注团长拍卖"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end, onEnterDelay, true)

        local bt = BG.Create_TabButton(BG.DuiZhangMainFrameTabNum, L["对账"], BG.DuiZhangMainFrame)
        BG.OnEnterDelay(bt, function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["< 对账 >"], 1, 1, 1, true)
            GameTooltip:AddLine(L["当团队有人通报BiaoGe/RaidLedger/大脚的账单，你可以选择该账单，来对账"], 1, 0.82, 0, true)
            GameTooltip:AddLine(L["只对比装备收入，不对比罚款收入，也不对比支出"], 1, 0.82, 0, true)
            GameTooltip:AddLine(L["别人账单会自动保存1天，过后自动删除"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end, onEnterDelay, true)

        local bt = BG.Create_TabButton(BG.YYMainFrameTabNum, L["YY评价"], BG.YYMainFrame)

        if BG.AchievementMainFrame then
            local bt = BG.Create_TabButton(BG.AchievementMainFrameTabNum, L["团员成就"], BG.AchievementMainFrame)
            BG.OnEnterDelay(bt, function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(L["< 团员成就 >"], 1, 1, 1, true)
                GameTooltip:AddLine(L["查看团员的团本成就完成情况（该功能引用于比较成就里的API）"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end, onEnterDelay, true)
        end
        if BG.BossMainFrame then
            local bt = BG.Create_TabButton(BG.BossMainFrameTabNum, L["团本攻略"], BG.BossMainFrame)
            BG.OnEnterDelay(bt, function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(L["< 团本攻略 >"], 1, 1, 1, true)
                GameTooltip:AddLine(L["了解BOSS技能和应对策略、职业职责"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end, onEnterDelay, true)
        end

        BG.Create_TabButton(BG.TradeHistoryMainFrameTabNum, L["交易记录"], BG.TradeHistoryMainFrame)
        BG.Create_TabButton(BG.MailHistoryMainFrameTabNum, L["邮件记录"], BG.MailHistoryMainFrame)
        if BG.DungeonMainFrame then
            BG.Create_TabButton(BG.DungeonMainFrameTabNum, L["随机本记录"], BG.DungeonMainFrame, 100)
        end
        BG.Create_TabButton(BG.ChannelHistoryMainFrameTabNum, L["历史喊话"], BG.ChannelHistoryMainFrame)
        if BG.WelcomeMainFrame then
            BG.Create_TabButton(BG.WelcomeMainFrameTabNum, L["进组欢迎语"], BG.WelcomeMainFrame, 100)
        end
        BG.Create_TabButton(BG.AuctionPresetMainFrameTabNum, L["预设价格"], BG.AuctionPresetMainFrame)
        BG.ApplyMainTabOrder()

        ----------更新已拥有----------
        do
            function BG.UpdateBiaoGeAllIsHaved()
                local FB = BG.FB1
                if BG.FBMainFrame:IsVisible() then
                    for b = 1, Maxb[FB] do
                        for i = 1, BG.GetMaxi(FB, b) do
                            local bt = BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]
                            if bt then
                                BG.IsHave(bt)
                            end
                        end
                    end
                elseif BG.HistoryMainFrame:IsVisible() then
                    for b = 1, Maxb[FB] do
                        for i = 1, BG.GetMaxi(FB, b) do
                            local bt = BG.HistoryFrame[FB]["boss" .. b]["zhuangbei" .. i]
                            if bt then
                                BG.IsHave(bt)
                            end
                        end
                    end
                elseif BG.HopeMainFrame:IsVisible() then
                    for n = 1, HopeMaxn[FB] do
                        for b = 1, Maxb[FB] do
                            for i = 1, BG.GetMaxi(FB, b) do
                                local bt = BG.HopeFrame[FB]["nandu" .. n]["boss" .. b]["zhuangbei" .. i]
                                if bt then
                                    BG.IsHave(bt)
                                end
                            end
                        end
                    end
                elseif BG.DuiZhangMainFrame:IsVisible() then
                    for b = 1, Maxb[FB] do
                        for i = 1, BG.GetMaxi(FB, b) do
                            local bt = BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i]
                            if bt then
                                BG.IsHave(bt)
                            end
                        end
                    end
                end
            end

            BG.RegisterEvent({ "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED" }, function()
                BG.After(0.1, function()
                    BG.UpdateBiaoGeAllIsHaved()
                end)
            end)
        end
    end
    ----------定时获取当前副本----------
    do
        -- 获取当前副本
        local lastZoneID
        C_Timer.NewTicker(5, function()               -- 每5秒执行一次
            BG.FB2 = nil
            local FBID = select(8, GetInstanceInfo()) -- 获取副本ID
            for _FBID, FB in pairs(BG.FBIDtable) do   -- 把副本ID转换为副本英文简写
                if FBID == _FBID then
                    if BG.IsTBCFB(FB) and not ns.canShowTBC then
                        break
                    end
                    BG.FB2 = FB
                    break
                end
            end
            if lastZoneID ~= FBID then
                if BG.FB2 then
                    BG.ClickFBbutton(BG.FB2)
                end
            end
            lastZoneID = FBID
        end)
    end
    ----------高亮团长发出的装备----------
    do
        local blackList = {
            '{rt7}拍卖取消{rt7}',
            '{rt7}流拍{rt7}',
            '{rt1}拍卖倒数{rt1}',

            '{rt7}拍賣取消{rt7}',
            '{rt1}拍賣倒數{rt1}',

            "{rt7}Auction Cancelled{rt7}",
            "{rt7}Auction Failed{rt7}",
            "{rt1}Auction Countdown{rt1}",

            "^%d+:", -- 屏蔽部分插件的掉落通报

            L['卡秒出价'],
        }
        local notShowGuanZhuTbl = {
            '{rt6}拍卖成功{rt6}',
            '{rt6}拍賣成功{rt6}',
            "{rt6}Auction Successful{rt6}",
        }

        BG.RegisterEvent({ "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_RAID" }, function(self, event, msg, playerName, ...)
            if BG.IsSecret(msg) then return end
            playerName = BG.GSN(playerName)
            if event == "CHAT_MSG_RAID" then
                if playerName ~= BG.masterLooter then
                    return
                end
            end
            for i, text in ipairs(blackList) do
                if msg:find(text) then
                    return
                end
            end
            -- 不提示关注拍卖
            local ShowGuanZhu = true
            for i, text in ipairs(notShowGuanZhuTbl) do
                if msg:find(text) then
                    ShowGuanZhu = false
                    break
                end
            end
            -- 收集全部物品ID
            local itemIDs = ""
            for itemID in string.gmatch(msg, "|Hitem:(%d+):") do
                itemIDs = itemIDs .. BG.GetLeiTingItem(itemID) .. " "
            end
            -- 开始
            local name1 = "auctionHigh"
            if BiaoGe.options[name1] ~= 1 then return end
            local name2 = "auctionHighTime"
            local yes
            local sound_yes = ""
            for _, FB in pairs(BG.FBtable) do
                for b = 1, Maxb[FB], 1 do
                    for i = 1, BG.GetMaxi(FB, b) do
                        if BG.Frame[FB]["boss" .. b]["zhuangbei" .. i] then
                            if BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]:GetText() ~= "" then
                                local itemID = GetItemID(BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]:GetText())
                                if itemID then
                                    local name, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(itemID)
                                    yes = string.find(itemIDs, tostring(itemID))
                                    if yes then
                                        BG.FrameDs[FB .. 3]["boss" .. b]["ds" .. i]:Show()
                                        BG.OnUpdateTime(function(self, elapsed)
                                            self.timeElapsed = self.timeElapsed + elapsed
                                            if BiaoGe.options[name1] ~= 1 or self.timeElapsed >= BiaoGe.options[name2] then
                                                BG.FrameDs[FB .. 3]["boss" .. b]["ds" .. i]:Hide()
                                                self:SetScript("OnUpdate", nil)
                                                self:Hide()
                                            end
                                        end)

                                        if not BG.IsSavingLedger and ShowGuanZhu and BiaoGe[FB]["boss" .. b]["guanzhu" .. i] then
                                            if not string.find(sound_yes, tostring(itemID)) then
                                                BG.FrameLootMsg:AddMessage(BG.STC_g1(format(L["你关注的装备开始拍卖了：%s（%s取消关注）"],
                                                    AddTexture(Texture) .. BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]:GetText(), AddTexture("RIGHT"))))
                                                BG.PlaySound("paimai")
                                                sound_yes = sound_yes .. itemID .. " "
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end

            if BG.HopeMainFrame:IsVisible() then
                local yes
                for _, FB in pairs(BG.FBtable) do
                    for n = 1, HopeMaxn[FB] do
                        for b = 1, HopeMaxb[FB] do
                            for i = 1, HopeMaxi do
                                if BG.HopeFrame[FB]["nandu" .. n]["boss" .. b]["zhuangbei" .. i] then
                                    local itemID = GetItemID(BG.HopeFrame[FB]["nandu" .. n]["boss" .. b]["zhuangbei" .. i]:GetText())
                                    if itemID then
                                        local name, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(itemID)
                                        yes = string.find(itemIDs, tostring(itemID))
                                        if yes then
                                            BG.HopeFrameDs[FB .. 3]["nandu" .. n]["boss" .. b]["ds" .. i]:Show()
                                            BG.OnUpdateTime(function(self, elapsed)
                                                self.timeElapsed = self.timeElapsed + elapsed
                                                if BiaoGe.options[name1] ~= 1 or self.timeElapsed >= BiaoGe.options[name2] then
                                                    BG.HopeFrameDs[FB .. 3]["nandu" .. n]["boss" .. b]["ds" .. i]:Hide()
                                                    self:SetScript("OnUpdate", nil)
                                                    self:Hide()
                                                end
                                            end)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end)
    end
    ----------点击聊天/背包添加装备----------
    do
        local function Insert(text)
            if not GetItemID(text) then return end
            if BG.lastfocuszhuangbei and BG.lastfocuszhuangbei:HasFocus() then
                BG.PlaySound(1)
                if BG.FrameZhuangbeiList then
                    BG.FrameZhuangbeiList:Hide()
                end
                BG.lastfocuszhuangbei:SetText(text)
                BG.lastfocuszhuangbei:SetCursorPosition(0)
                if BG.lastfocuszhuangbei2 then
                    BG.lastfocuszhuangbei2:SetFocus()
                    if BG.FrameZhuangbeiList then
                        BG.FrameZhuangbeiList:Hide()
                    end
                end
                return
            end
            if BG.auctionLogFrame_InsertLink(text) then
                return
            end
        end
        -- 聊天框
        hooksecurefunc("SetItemRef", function(link, text, button)
            local item, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(link)
            if not link then return end
            if IsAltKeyDown() then
                if BG.IsML then -- 开始拍卖
                    BG.StartAuction(link, nil, nil, nil, button == "RightButton")
                else            -- 关注装备
                    if button ~= "RightButton" then
                        BG.AddGuanZhu(link)
                    end
                end
            elseif IsShiftKeyDown() then
                Insert(link)
            end
        end)
        -- 背包
        local function func(self, button)
            if not IsShiftKeyDown() then return end
            local bagID = BG.IsNewUI and self:GetBagID() or self:GetParent():GetID()
            local link = C_Container.GetContainerItemLink(bagID, self:GetID())
            Insert(link)
        end
        if BG.IsNewUI then
            hooksecurefunc(ContainerFrameItemButtonMixin, "OnModifiedClick", func)
            hooksecurefunc("ContainerFrameItemButton_OnClick", func)
        else
            hooksecurefunc("ContainerFrameItemButton_OnModifiedClick", func)
        end
    end
    ----------离队入队染上职业颜色----------
    do
        local lastraidjoinname
        local lastpartyjoinname
        local function GetColorByName(name)
            local class = select(2, UnitClass(name))
            if class then
                return select(4, GetClassColor(class))
            end
        end
        local function MsgClassColor(self, event, msg, player, l, cs, t, flag, channelId, ...)
            if BiaoGe.options.ERR_CHAT_THROTTLED == 1 and msg == ERR_CHAT_THROTTLED then return true end
            if BiaoGe.options["joinorleavePlayercolor"] ~= 1 then return end
            if msg:match("%s$") then return end

            local raidleavename = strmatch(msg, ERR_RAID_MEMBER_REMOVED_S:gsub("%%s", "(.+)"))
            local raidjoinname = strmatch(msg, ERR_RAID_MEMBER_ADDED_S:gsub("%%s", "(.+)"))
            local partyleavename = strmatch(msg, ERR_LEFT_GROUP_S:gsub("%%s", "(.+)"))
            local partyjoinname = strmatch(msg, ERR_JOINED_GROUP_S:gsub("%%s", "(.+)"))
            -- 离开了团队
            if raidleavename then
                if BG.raidRosterInfo and type(BG.raidRosterInfo) == "table" then
                    for k, v in pairs(BG.raidRosterInfo) do
                        if raidleavename == v.name then
                            local raidleavenamelink = "|Hplayer:" .. raidleavename .. "|h[" .. raidleavename .. "]|h"
                            local c = select(4, GetClassColor(v.class))
                            local colorname = "|c" .. c .. raidleavenamelink .. "|r"
                            msg = format(ERR_RAID_MEMBER_REMOVED_S, colorname)
                            lastraidjoinname = nil
                            return false, msg, player, l, cs, t, flag, channelId, ...
                        end
                    end
                end
                -- 加入了团队
            elseif raidjoinname then
                C_Timer.After(0.5, function()
                    if not IsInRaid(1) then return end
                    if lastraidjoinname == raidjoinname then return end
                    local raidjoinnamelink = "|Hplayer:" .. raidjoinname .. "|h[" .. raidjoinname .. "]|h"
                    local color = GetColorByName(raidjoinname)
                    local colorname = color and "|c" .. color .. raidjoinnamelink .. "|r" or raidjoinnamelink
                    SendSystemMessage(format(ERR_RAID_MEMBER_ADDED_S .. " ", colorname))
                    lastraidjoinname = raidjoinname
                end)
                return true

                -- 离开了队伍
            elseif partyleavename then
                if BG.groupRosterInfo and type(BG.groupRosterInfo) == "table" then
                    for k, v in pairs(BG.groupRosterInfo) do
                        if partyleavename == v.name then
                            local partyleavenamelink = "|Hplayer:" .. partyleavename .. "|h[" .. partyleavename .. "]|h"
                            local c = select(4, GetClassColor(v.class))
                            local colorname = "|c" .. c .. partyleavenamelink .. "|r"
                            msg = format(ERR_LEFT_GROUP_S, colorname)
                            lastpartyjoinname = nil
                            return false, msg, player, l, cs, t, flag, channelId, ...
                        end
                    end
                end
                -- 加入了队伍
            elseif partyjoinname then
                C_Timer.After(0.5, function()
                    if not IsInGroup(1) then return end
                    if lastpartyjoinname == partyjoinname then return end
                    local partyjoinnamelink = "|Hplayer:" .. partyjoinname .. "|h[" .. partyjoinname .. "]|h"
                    local color = GetColorByName(partyjoinname)
                    local colorname = color and "|c" .. color .. partyjoinnamelink .. "|r" or partyjoinnamelink
                    SendSystemMessage(format(ERR_JOINED_GROUP_S .. " ", colorname))
                    lastpartyjoinname = partyjoinname
                end)
                return true
            end
        end
        ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", MsgClassColor)

        BG.RegisterEvent("GROUP_ROSTER_UPDATE", function()
            if not IsInRaid(1) then
                lastraidjoinname = nil
            end
            if not IsInGroup(1) then
                lastpartyjoinname = nil
            end
        end)
    end
    ----------拍卖倒数----------
    do
        local f = CreateFrame("Frame")
        local auctioning, needStop

        local function Channel(leader, assistant, looter, optionchannel)
            if leader then
                return optionchannel
            elseif assistant and looter then
                return optionchannel
            elseif looter then
                return "RAID"
            end
        end

        function BG.StartCountDown(link)
            if BG.InBoss() then return end
            if BiaoGe.options["countDown"] ~= 1 then return end
            if not link then return end
            if ItemRefTooltip:IsVisible() then
                ItemRefTooltip:Hide()
            end

            local leader
            local assistant
            local looter
            local player = BG.myName
            if BG.raidRosterInfo and type(BG.raidRosterInfo) == "table" then
                for index, v in ipairs(BG.raidRosterInfo) do
                    if v.rank == 2 and v.name == player then
                        leader = true
                    elseif v.rank == 1 and v.name == player then
                        assistant = true
                    end
                    if v.isML and v.name == player then
                        looter = true
                    end
                end
            end
            if not leader and not looter then return end

            local channel = Channel(leader, assistant, looter, BiaoGe.options["countDownSendChannel"])
            if auctioning then
                local text = L["{rt7}倒数暂停{rt7}"]
                SendChatMessage(text, channel)
                auctioning = nil
                f:SetScript("OnUpdate", nil)
                return
            end

            local Maxtime = BiaoGe.options["countDownDuration"]
            local text = link .. L[" {rt1}拍卖倒数{rt1}"]
            SendChatMessage(text, channel)
            auctioning = true

            local timeElapsed = 0
            local lasttime = Maxtime + 1
            f:SetScript("OnUpdate", function(self, elapsed)
                if needStop then
                    needStop = nil
                    BG.PlaySound("countDownStop")
                    local text = L["{rt7}倒数暂停{rt7}"]
                    SendChatMessage(text, channel)
                    auctioning = nil
                    f:SetScript("OnUpdate", nil)
                    return
                end
                timeElapsed = timeElapsed + elapsed
                if timeElapsed >= 1 then
                    lasttime = lasttime - format("%d", timeElapsed)
                    if lasttime <= 0 then
                        auctioning = nil
                        f:SetScript("OnUpdate", nil)
                        return
                    end
                    local text = "> " .. lasttime .. " <"
                    SendChatMessage(text, channel)
                    timeElapsed = 0
                end
            end)
        end

        BG.RegisterEvent({ "CHAT_MSG_RAID_WARNING", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID" }, function(self, event, msg)
            if BG.IsSecret(msg) then return end
            if not (BiaoGe.options["countDown"] == 1 and BiaoGe.options["countDownStop"] == 1) then return end
            if not auctioning then return end
            msg = msg:gsub("%s", "")
            if msg:match("^%d-%.-%d+$") or msg:match("^%d-%.-%d+[pP]$") or msg:match("^=+$") then
                needStop = true
            end
        end)

        hooksecurefunc("SetItemRef", function(link, text, button)
            if not BG.IsML then return end -- 如果是普通团员则退出
            local _type, name, line, chattype = strsplit(":", link)
            if _type == "item" and button == "RightButton" and not IsAltKeyDown() then
                local item, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(link)
                BG.StartCountDown(link)
            end
        end)
    end
    ----------撤销删除----------
    do
        local bt = BG.CreateButton(BG.FBMainFrame)
        bt:SetSize(80, 25)
        bt:SetPoint("TOPRIGHT", BG.MainFrame, "TOPRIGHT", -42, -27)
        -- bt:SetPoint("RIGHT", BG.ButtonZhangDan, "LEFT", -80, 0)
        bt:SetText(L["撤销删除"])
        bt:Hide()
        BG.ButtonCancelDelete = bt
        bt:SetScript("OnEnter", function(self)
            if not self.HighlightFrame then
                local f = CreateFrame("Frame", nil, self, "BackdropTemplate")
                f:SetBackdrop({
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 3,
                })
                f:SetBackdropBorderColor(0, 1, 0)
                self.HighlightFrame = f
                local flashGroup = f:CreateAnimationGroup()
                for i = 1, 3 do
                    local fade = flashGroup:CreateAnimation('Alpha')
                    fade:SetChildKey('flash')
                    fade:SetOrder(i * 2)
                    fade:SetDuration(.4)
                    fade:SetFromAlpha(.1)
                    fade:SetToAlpha(1)

                    local fade = flashGroup:CreateAnimation('Alpha')
                    fade:SetChildKey('flash')
                    fade:SetOrder(i * 2 + 1)
                    fade:SetDuration(.4)
                    fade:SetFromAlpha(1)
                    fade:SetToAlpha(.1)
                end
                flashGroup:Play()
                flashGroup:SetLooping("REPEAT")
            end
            self.HighlightFrame:Show()
            self.HighlightFrame:ClearAllPoints()
            self.HighlightFrame:SetPoint("TOPLEFT", BG.cancelDelete.bt, "TOPLEFT", -4, 0)
            self.HighlightFrame:SetPoint("BOTTOMRIGHT", BG.cancelDelete.bt, "BOTTOMRIGHT", -2, 0)
            self.HighlightFrame:SetFrameLevel(BG.cancelDelete.bt:GetFrameLevel() + 1)

            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
            GameTooltip:AddLine(L["撤销删除当前绿色高亮格子的内容。"], 1, 0.82, 0, true)
            GameTooltip:Show()
        end)
        bt:SetScript("OnLeave", function(self)
            self.HighlightFrame:Hide()
            GameTooltip:Hide()
        end)

        bt:SetScript("OnClick", function(self)
            BG.PlaySound(1)
            local FB = BG.cancelDelete.FB
            local b = BG.cancelDelete.b
            local i = BG.cancelDelete.i
            BG.cancelDelete.bt:SetText(BG.cancelDelete.text)
            if BG.cancelDelete.type == "zhuangbei" then
                BiaoGe[FB]["boss" .. b]["loot" .. i] = BG.cancelDelete.loot
                BiaoGe[FB]["boss" .. b]["guanzhu" .. i] = BG.cancelDelete.guanzhu
                BG.Frame[FB]["boss" .. b]["guanzhu" .. i]:SetShown(BiaoGe[FB]["boss" .. b]["guanzhu" .. i])
            elseif BG.cancelDelete.type == "maijia" then
                for k, v in pairs(BG.playerClass) do
                    BiaoGe[FB]["boss" .. b][k .. i] = BG.cancelDelete[k]
                end
                if BG.cancelDelete.color then
                    BG.cancelDelete.bt:SetTextColor(unpack(BG.cancelDelete.color))
                end
            elseif BG.cancelDelete.type == "jine" then
            end
            BG.ButtonCancelDelete.OnUpdate:SetScript("OnUpdate", nil)
            self:Hide()
        end)
        BG.CreateHighLightAnim(bt)
    end
    -- 悬浮框
    BG.Init2(function()
        local frameName = "BG.MainIcon"
        local f = CreateFrame("Frame", frameName, UIParent, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        f:SetBackdropColor(0, 0, 0, 0)
        f:SetBackdropBorderColor(0, 0, 0, 0)
        f:SetSize(100, 22)
        f:SetFrameStrata(BiaoGe.options.mainIconFrameLevel)
        f:SetScale(BiaoGe.options.mainIconScale)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetToplevel(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f.homepoin = { "TOP", nil, "TOP", 0, 0 }
        if BiaoGe.point[frameName] then
            BiaoGe.point[frameName][2] = nil
            f:SetPoint(unpack(BiaoGe.point[frameName]))
        else
            f:SetPoint(unpack(f.homepoin))
        end
        f:SetShown(BiaoGe.options.mainIcon == 1)
        BG.MainIcon = f
        f:SetScript("OnDragStart", function(self, button)
            self:StartMoving()
            self.isMoving = true
            if BG.FBCDFrame and not BG.FBCDFrame.click then
                BG.FBCDFrame:Hide()
            end
        end)
        f:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            BiaoGe.point[frameName] = { f:GetPoint(1) }
            self.isMoving = false
        end)
        f:SetScript("OnMouseUp", function(self, button)
            if self.isMoving then return end
            if button == "LeftButton" then
                BG.MainFrame:SetShown(not BG.MainFrame:IsVisible())
            elseif button == "RightButton" then
                if SettingsPanel:IsVisible() then
                    HideUIPanel(SettingsPanel)
                else
                    BG.OpenOption()
                    BG.MainFrame:Hide()
                end
            end
            BG.PlaySound(1)
        end)
        f:SetScript("OnEnter", function(self)
            if self.isMoving then return end
        end)
        f:SetScript("OnLeave", function(self)
            if BG.FBCDFrame and not BG.FBCDFrame.click then
                BG.FBCDFrame:Hide()
            end
            GameTooltip:Hide()
        end)

        local icon = f:CreateTexture()
        icon:SetSize(20, 20)
        icon:SetPoint("LEFT", 0, 0)
        icon:SetTexture(ns.Interface .. [[Media\icon\icon.tga]])
        local t = f:CreateFontString()
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetPoint("LEFT", icon, "RIGHT", 0, -1)
        t:SetTextColor(1, 0.82, 0)
        t:SetText(AddonName)
        function f:UpdateNameVisibility()
            local showName = BiaoGe.options.mainIconShowName ~= 0
            t:SetShown(showName)
            self:SetWidth(icon:GetWidth() + (showName and t:GetStringWidth() or 0))
        end
        f:UpdateNameVisibility()
    end)
    ----------幻化/鼠标材质----------
    do
        function BG.DressUp(type)
            local itemID
            local last = BG.DressUpLastButton
            if not last then return end
            if BG.DressUpFrame then
                BG.DressUpFrame:Hide()
            end
            local frame
            if IsControlKeyDown() and not IsShiftKeyDown() and not IsAltKeyDown() and (last.GetText or last.itemID) then
                if BG.ItemLibMainFrame:IsVisible() then
                    itemID = last.itemID
                    if itemID then
                        frame = 1
                    else
                        itemID = GetItemID(last.GetText and last:GetText())
                        frame = 2
                    end
                elseif BG.FBMainFrame:IsVisible() or BG.HopeMainFrame:IsVisible() then
                    itemID = GetItemID(last.GetText and last:GetText())
                    frame = 3
                end
                GameTooltip:Hide()
            elseif type == 1 then
                last:GetScript("OnEnter")(last)
            end
            if not itemID then return end
            if type and type ~= 1 then return end
            local equipLoc, _, type = select(4, GetItemInfoInstant(itemID))
            local creatureID = BG.Mount[itemID] and BG.Mount[itemID][2]
            if not (type == 2 or type == 4 or creatureID) then
                return
            end
            if type == 4 and
                (equipLoc == "INVTYPE_NECK" or equipLoc == "INVTYPE_FINGER" or equipLoc == "INVTYPE_TRINKET")
            then
                return
            end
            if not BG.DressUpFrame then
                local bg = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
                bg:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1,
                })
                bg:SetBackdropColor(0, 0, 0, .8)
                bg:SetBackdropBorderColor(1, 1, 1, .8)
                bg:SetSize(430, 480)
                bg:SetFrameStrata("TOOLTIP")
                bg:SetClampedToScreen(true)
                local f = CreateFrame("DressUpModel", nil, bg)
                f:SetPoint("TOPLEFT", bg, "TOPLEFT", 5, -5)
                f:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -5, 5)
                f.defaultRotation = MODELFRAME_DEFAULT_ROTATION
                f:SetRotation(MODELFRAME_DEFAULT_ROTATION)
                f.minZoom = 0
                f.maxZoom = 1.0
                f.curRotation = MODELFRAME_DEFAULT_ROTATION
                f.zoomLevel = f.minZoom
                f.zoomLevelNew = f.zoomLevel
                f:SetPortraitZoom(f.zoomLevel)
                -- f.Reset = _G.Model_Reset
                bg.modFrame = f
                BG.DressUpFrame = bg
            end
            local bg = BG.DressUpFrame
            bg:Show()
            bg:ClearAllPoints()
            local f = BG.DressUpFrame.modFrame
            f:ClearModel()
            if creatureID then
                f:SetCreature(creatureID)
                f:SetCamDistanceScale(BG.verLess2 and 2 or 1)
                f:SetPortraitZoom(f.zoomLevel)
            else
                f:SetCamDistanceScale(1)
                if not BG.verLess2 then
                    f:SetUseTransmogSkin(true)
                    f:SetUseTransmogChoices(true)
                    f:SetObeyHideInTransmogFlag(true)
                end
                f:SetUnit("player")
                f:Undress()
                f:SetDoBlend(false)
                local info = { GetItemInfo(itemID) }
                if equipLoc == "INVTYPE_CLOAK" then
                    f:SetRotation(f.curRotation + math.pi)
                elseif equipLoc == "INVTYPE_SHIELD" or equipLoc == "INVTYPE_HOLDABLE" or equipLoc == "INVTYPE_WEAPONOFFHAND" then
                    f:SetRotation(f.curRotation + (math.pi * 1.5))
                else
                    f:SetRotation(f.curRotation)
                end
                f:SetPortraitZoom(f.zoomLevelNew)
                f:TryOn(info[2])
            end
            if frame == 1 then
                bg:SetSize(430, 480)
                if BG.ButtonIsInRight(BG.ItemLibMainFrame.bg) then
                    bg:SetPoint("TOPRIGHT", BG.ItemLibMainFrame.bg.tooltip2, "BOTTOMLEFT", 0, -1)
                else
                    bg:SetPoint("TOPLEFT", BG.ItemLibMainFrame.bg.tooltip, "BOTTOMRIGHT", 0, -1)
                end
            elseif frame == 2 or frame == 3 then
                bg:SetSize(280, 330)
                if BG.ButtonIsInRight(last) then
                    bg:SetPoint("BOTTOMRIGHT", last, "TOPLEFT", 0, 1)
                else
                    bg:SetPoint("BOTTOMLEFT", last, "TOPRIGHT", 0, 1)
                end
            end
        end

        BG.RegisterEvent("MODIFIER_STATE_CHANGED", function(self, event, mod, type)
            if BG.IsHideTooltipKeyDown() then
                GameTooltip:Hide()
            end
            if BG.IsHideTooltipKeyDown() or BG.IsSetBestPriceKeyDown() then
                SetCursor(nil)
                if BG.DressUpFrame then
                    BG.DressUpFrame:Hide()
                end
                return
            end
            BG.DressUp(type)
            if mod == "LCTRL" or mod == "RCTRL" then
                if type == 1 then
                    if BG.canShowInspectCursor then
                        SetCursor("Interface/Cursor/Inspect")
                    elseif BG.canShowTrunToItemLibCursor then
                        SetCursor("Interface/Cursor/Inspect")
                    end
                else
                    SetCursor(nil)
                end
            elseif mod == "LALT" or mod == "RALT" then
                if type == 1 then
                    if BG.canShowStartAuctionCursor and BiaoGe.options["autoAuctionStart"] == 1 then
                        SetCursor("interface/cursor/repair")
                    elseif BG.canShowHopeCursor then
                        SetCursor("Interface/Cursor/quest")
                    end
                else
                    SetCursor(nil)
                end
            end
        end)
    end
    -- 鼠标提示工具美化
    BG.Init2(function()
        local color
        if IsAddOnLoaded("NDui") then
            color = { 0, 0, 0, 0.6 }
        elseif IsAddOnLoaded("ElvUI") then
            color = { .05, .05, .05, 0.6 }
        end
        if IsAddOnLoaded("NDui") or IsAddOnLoaded("ElvUI") then
            local function S(tooltip)
                if tooltip.NineSlice then tooltip.NineSlice:SetAlpha(0) end
                if tooltip.SetBackdrop then tooltip:SetBackdrop(nil) end

                local f = CreateFrame("Frame", nil, tooltip, "BackdropTemplate")
                f:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1,
                })
                f:SetBackdropColor(unpack(color))
                f:SetBackdropBorderColor(0, 0, 0, 1)
                f:SetAllPoints()
                f:SetFrameLevel(f:GetParent():GetFrameLevel())
                tooltip.bg = f
            end

            S(BiaoGeTooltip2)
            -- for i = 11, 15 do
            --     local frameName = "BiaoGeTooltip" .. i
            --     S(_G[frameName])
            -- end
        end
    end)
    -- 屏蔽你太快了
    do
        local oldFuc = UIErrorsFrame.AddMessage

        local blockedErrorTexts = {
            ERR_GENERIC_THROTTLE, -- "你太快了"
        }

        -- 自定义的过滤方法
        function UIErrorsFrame:AddMessage(text, ...)
            if not text then
                return oldFuc(self, text, ...)
            end

            for _, blockedText in ipairs(blockedErrorTexts) do
                if text == blockedText then
                    return
                end
            end

            return oldFuc(self, text, ...)
        end
    end
    -- 橙片单价
    do
        BiaoGe.cp = BiaoGe.cp or {}

        function BG.UpdateCPMoney(itemID, count, FB, b, i)
            local money = tonumber(BiaoGe.cp[itemID])
            if money and money ~= 0 then
                local sum = money * count
                BG.Frame[FB]["boss" .. b]["jine" .. i]:SetText(sum)
                BiaoGe[FB]["boss" .. b]["jine" .. i] = sum
            end
        end

        function BG.SetBiaoGeCPMoney(FB, onlyItemID)
            local FB = FB or BG.FB1
            local items = BG.spFB and BG.spFB[FB]
            if not items then return end
            for _, itemID in ipairs(items) do
                local money = tonumber(BiaoGe.cp[itemID])
                if (not onlyItemID or onlyItemID == itemID) and money and money ~= 0 then
                    BG.PairFBItem(function(item, _, _, b, i)
                        local text = item:GetText()
                        if GetItemID(text) == itemID then
                            local count = tonumber(strmatch(text, "x(%d+)$"))
                            if not count and text:match("|h|r$") then
                                count = 1
                            end
                            if count then
                                BG.UpdateCPMoney(itemID, count, FB, b, i)
                            end
                        end
                    end, nil, nil, FB)
                end
            end
        end

        for FB, items in pairs(BG.spFB or {}) do
            for index, itemID in ipairs(items) do
                local t = BG["Frame" .. FB]:CreateFontString()
                t:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
                t:SetPoint("TOPLEFT", BG.MainFrame, "TOPLEFT", 20 + (index - 1) * 210, -30)
                t:SetTextColor(1, 1, 1)
                t:SetText(L["橙片单价："])

                local edit = CreateFrame("EditBox", nil, BG["Frame" .. FB], BG.editTemplate)
                edit:SetSize(100, 20)
                edit:SetPoint("LEFT", t, "RIGHT", 10, 0)
                edit:SetText(BiaoGe.cp[itemID] or "")
                edit:SetAutoFocus(false)
                edit:SetNumeric(true)
                edit:SetScale(.9)
                edit.itemID = itemID
                edit.FB = FB
                BG.SetEditBaseClass(edit)
                edit:SetScript("OnTextChanged", function(self)
                    if not self:HasFocus() then return end
                    BiaoGe.cp[self.itemID] = tonumber(self:GetText())
                    BG.SetBiaoGeCPMoney(self.FB, self.itemID)
                end)
                BG.OnEnterDelay(edit, function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
                    GameTooltip:ClearLines()
                    GameTooltip:AddLine(L["橙片单价"], 1, 1, 1, true)
                    GameTooltip:AddLine(format(L["设置好单价后，表格会根据橙片%s数量自动计算其总价。"], select(2, GetItemInfo(self.itemID)) or ""), 1, 0.82, 0, true)
                    GameTooltip:Show()
                end)
                BG.OnLeaveDelay(edit)
            end
        end
    end

    ----------初始显示----------
    BG.Init2(function()
        if BiaoGe.lastFrame and BiaoGe.lastFrame ~= "DuiZhang" and BG[BiaoGe.lastFrame .. "MainFrameTabNum"] and BG[BiaoGe.lastFrame .. "MainFrame"] then
            BG.ClickTabButton(BG[BiaoGe.lastFrame .. "MainFrameTabNum"])
        else
            BG.ClickTabButton(BG.FBMainFrameTabNum)
        end
    end)
    ----------检查版本过期----------
    do
        -- 把版本号转换为纯数字
        function BG.GetVerNum(ver)
            ver = ver:gsub("%s-[Bb]eta%d+", ""):gsub("%s-[Aa]lpha%d+", "")
            local lastString = tonumber(strsub(ver, strlen(ver), strlen(ver)))
            if lastString then
                ver = ver .. "0"
            end
            ver = ver:gsub("a", 1)
            ver = ver:gsub("b", 2)
            ver = ver:gsub("c", 3)
            ver = ver:gsub("d", 4)
            ver = ver:gsub("e", 5)
            ver = ver:gsub("f", 6)
            ver = ver:gsub("g", 7)
            ver = ver:gsub("h", 8)
            ver = ver:gsub("i", 9)
            local start, middle, last = strsplit(".", ver)
            if not middle or not last then
                return 0
            end
            if middle:len() == 1 then
                middle = "0" .. middle
            end
            ver = start .. middle .. last
            ver = ver:gsub("%D", "")
            if ver:len() >= 6 then
                return 0
            else
                ver = tonumber(ver)
                return ver
            end
        end

        -- 比较版本
        local function VerGuoQi(BGVer, ver)
            -- if ver:find("[Bb]eta") or ver:find("[Aa]lpha") then return false end
            -- if BG.GetVerNum(ver) > BG.GetVerNum(BGVer) then
            --     return true
            -- end
        end
        -- 自己是否为测试版本
        local function IsTestVer()
            if BG.ver:find("[Bb]eta") or BG.ver:find("[Aa]lpha") then
                return true
            end
        end

        local close
        local CDing = {}
        BG.RegisterEvent("CHAT_MSG_ADDON", function(self, event, ...)
            local prefix, msg, channel, sender = ...
            if not (prefix == "BiaoGe" and channel == "GUILD") then return end
            sender = BG.GSN(sender)
            if msg == "VersionCheck" and not CDing[sender] and not IsTestVer() then
                C_ChatInfo.SendAddonMessage("BiaoGe", format("MyVer-%s-%s", BG.ver, ""), channel)
                CDing[sender] = true
                BG.After(10, function()
                    CDing[sender] = nil
                end)
            elseif strfind(msg, "MyVer") and not close then
                if BiaoGe.options.addonsOutTime == 1 then
                    local _, version, isYes = strsplit("-", msg)
                    if (not isYes or isYes == "") and VerGuoQi(BG.ver, version) then
                        BG.VerText:SetTextColor(1, 0, 0)
                        close = true
                    end
                end
            end
        end)
        BG.Init2(function()
            -- 开始发送版本请求
            C_Timer.After(5, function()
                if IsInGuild() then
                    C_ChatInfo.SendAddonMessage("BiaoGe", "VersionCheck", "GUILD")
                end
            end)
            -- x秒后关闭检测版本是否过期的功能
            C_Timer.After(10, function()
                close = true
            end)
        end)

        BG.After(10, function()
            if not IsTestVer() and BG.GetVerNum(BG.ver) < 11500 then
                BG.SendSystemMessage(L["你的BiaoGe插件存在问题，请删除本地插件再重新安装一次（需要大退）。"])
            end
        end)
    end
    -- abc:Hide()
    BG.MainFrame.ErrorText:Hide()
end)

----------刷新团队成员信息----------
do
    BG.raidRosterInfo = {}
    BG.groupRosterInfo = {}
    BG.raidRosterGUID = {}
    BG.raidRosterName = {}
    BG.raidRosterIsOnline = {}

    function BG.UpdateRaidRosterInfo()
        wipe(BG.raidRosterInfo)
        wipe(BG.groupRosterInfo)
        wipe(BG.raidRosterGUID)
        wipe(BG.raidRosterName)
        wipe(BG.raidRosterIsOnline)

        BG.raidLeader = nil
        BG.masterLooter = nil
        BG.IsML = nil
        BG.IsLeader = nil

        if IsInRaid(1) then
            for i = 1, GetNumGroupMembers() do
                local name, rank, subgroup, level, class2, class, zone, online, isDead, role, isML, combatRole =
                    GetRaidRosterInfo(i)
                if name then
                    local a = {
                        name = name,
                        rank = rank,
                        subgroup = subgroup,
                        level = level,
                        class2 = class2,
                        class = class,
                        zone = zone,
                        online = online,
                        isDead = isDead,
                        role = role,
                        isML = isML,
                        combatRole = combatRole,
                        unitIndex = i,
                    }
                    for k, v in pairs(BG.playerClass) do
                        a[k] = select(v.select, v.func("raid" .. i))
                    end
                    table.insert(BG.raidRosterInfo, a)
                    if rank == 2 then
                        BG.raidLeader = name
                    end
                    if isML then
                        BG.masterLooter = name
                    end
                    if name == BG.myName and (rank == 2 or isML) then
                        BG.IsML = true
                    end
                    if name == BG.myName and (rank == 2) then
                        BG.IsLeader = true
                    end
                    local guid = UnitGUID("raid" .. i)
                    if guid then
                        BG.raidRosterGUID[guid] = name
                    end
                    BG.raidRosterName[name] = true
                    BG.raidRosterIsOnline[name] = online
                end
            end
        elseif IsInGroup(1) then
            for i = 1, GetNumGroupMembers() do
                local name = BG.GN("party" .. i)
                local _, class = UnitClass("party" .. i)
                local a = { name = name, class = class }
                table.insert(BG.groupRosterInfo, a)
            end
        end
    end

    function BG.ImMLorLeader()
        if IsMasterLooter() or BG.IsLeader then
            return true
        end
        return nil
    end

    function BG.ImML()
        if IsMasterLooter() then
            return true
        end
        local loot = GetLootMethod()
        if loot ~= 2 and BG.IsLeader then
            return true
        end
        return nil
    end

    function BG.GetMLName()
        return BG.masterLooter or BG.raidLeader
    end

    function BG.IsMLByName(name)
        local loot = GetLootMethod()
        if loot == "master" or loot == 2 then
            if BG.masterLooter and BG.masterLooter == name then
                return true
            end
        else
            if BG.raidLeader == name then
                return true
            end
        end
    end

    BG.Init2(function()
        C_Timer.After(1, function()
            BG.UpdateRaidRosterInfo()
        end)
    end)
    BG.RegisterEvent("GROUP_ROSTER_UPDATE", function()
        C_Timer.After(0.5, function()
            BG.UpdateRaidRosterInfo()
        end)
    end)
    BG.RegisterEvent("UNIT_CONNECTION", function()
        C_Timer.After(0.5, function()
            BG.UpdateRaidRosterInfo()
        end)
    end)
end

-- 插件命令
BG.Init2(function()
    SlashCmdList["BIAOGE"] = function()
        BG.MainFrame:SetShown(not BG.MainFrame:IsVisible())
    end
    SLASH_BIAOGE1 = "/biaoge"
    SLASH_BIAOGE2 = "/biaogex"
    SLASH_BIAOGE3 = "/gbg"
    SLASH_BIAOGE4 = "/bgx"

    -- 解锁位置
    SlashCmdList["BIAOGEMOVE"] = function()
        BG.Move()
    end
    SLASH_BIAOGEMOVE1 = "/bgm"

    -- 设置
    SlashCmdList["BIAOGEOPTIONS"] = function()
        BG.OpenOption()
        BG.MainFrame:Hide()
    end
    SLASH_BIAOGEOPTIONS1 = "/bgo"

    -- 站位图
    if BG.MapFrame then
        SlashCmdList["BiaoGeAIMap"] = function()
            BG.ShowMap()
        end
        SLASH_BiaoGeAIMap1 = "/biaogemap"
        SLASH_BiaoGeAIMap2 = "/bgmap"
        SLASH_BiaoGeAIMap3 = "/biaogeaimap"
        SLASH_BiaoGeAIMap4 = "/aimap"
        SLASH_BiaoGeAIMap5 = "/tjmap"
    end
end)
