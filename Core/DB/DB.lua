local AddonName, ns    = ...

local L                = ns.L
local RGB              = ns.RGB
local GetClassColor    = ns.GetClassColor

local pt               = print

local LibBG            = ns.Menu -- BiaoGeX 独立菜单库
ns.LibBG               = LibBG

local realmID          = BG.realmID
local realmName        = BG.realmName
local GetAddOnMetadata = GetAddOnMetadata or C_AddOns.GetAddOnMetadata
local IsAddOnLoaded    = IsAddOnLoaded or C_AddOns.IsAddOnLoaded
local LoadAddOn        = LoadAddOn or C_AddOns.LoadAddOn

ns.Interface           = "Interface\\AddOns\\" .. AddonName .. "\\"

C_ChatInfo.RegisterAddonMessagePrefix("BiaoGe")
C_ChatInfo.RegisterAddonMessagePrefix("BiaoGe2")

BiaoGeTooltip = CreateFrame("GameTooltip", "BiaoGeTooltip", UIParent, "GameTooltipTemplate")   -- 用于装备过滤功能
BiaoGeTooltip2 = CreateFrame("GameTooltip", "BiaoGeTooltip2", UIParent, "GameTooltipTemplate") -- 用于装备库
BiaoGeTooltip2:SetClampedToScreen(false)
BiaoGeTooltip3 = CreateFrame("GameTooltip", "BiaoGeTooltip3", UIParent, "GameTooltipTemplate") -- 用于装备过期提醒
BiaoGeTooltip4 = CreateFrame("GameTooltip", "BiaoGeTooltip4", UIParent, "GameTooltipTemplate") -- 用于装等获取
BiaoGeTooltip5 = CreateFrame("GameTooltip", "BiaoGeTooltip5", UIParent, "GameTooltipTemplate") -- 用于显示已装备的同部位装备
BiaoGeTooltip5:SetClampedToScreen(false)

-- 用于提示套装属性
for i = 11, 15 do
    local frameName = "BiaoGeTooltip" .. i
    CreateFrame("GameTooltip", frameName, UIParent, "GameTooltipTemplate")
    _G[frameName]:SetClampedToScreen(false)
end

-- 游戏按键设置
BINDING_HEADER_BIAOGE     = AddonName
BINDING_NAME_BIAOGE       = L["打开/关闭表格"]
BINDING_NAME_RoleOverview = L["打开/关闭角色总览"]

-- 全局变量
do
    BG.FBtable = {}
    BG.FBtable2 = {}
    BG.FBIDtable = {}
    BG.lootQuality = {}
    BG.difficultyTable = {}
    BG.diffIDTbl = {}
    BG.phaseFBtable = {}
    BG.bossPositionStartEnd = {}
    BG.FBfromBossPosition = {}
    BG.Movetable = {}
    BG.options = {}
    BG.dropDown = LibBG:Create_UIDropDownMenu(nil, UIParent)
    BG.onEnterAlpha = 0.1
    BG.highLightAlpha = 0.2
    BG.otherEditAlpha = 0.3
    BG.scrollStep = 80
    BG.borderAlpha = .5
    BG.ver = "v" .. GetAddOnMetadata(AddonName, "Version")
    BG.BG = "|cff00BFFF<" .. AddonName .. ">|r "
    BG.rareIcon = "|A:nameplates-icon-elite-silver:0:0|a"
    BG.iconTexCoord = { .07, .93, .07, .93 }
    BG.zaxiang = {} -- 杂项如果太多，则需要换列
    BG.zhuangbeiWidth = 140
    BG.zhuangbeiWidth2 = 235
    BG.maijiaWidth = 90
    BG.jineWidth = 90
    BG.spFB = {}
    BG.fakuanIsFirst = {}
    BG.editTemplate = "BiaoGe_InputBoxTemplate" or "InputBoxTemplate"
    BG.editSearchTemplate = "BiaoGe_SearchBoxTemplate" or "SearchBoxTemplate"
    BG.scrollTemplate = "BiaoGe_ModernScrollFrameTemplate" or "UIPanelScrollFrameTemplate"
    BG.notLootBossIDs = {}
    BG.itemOnEnterDelay = 0.02
    BG.addonChannelCount = 10
    BG.LastBagItemFrame = {}
    BG.saveDays = {
        { day = 3, text = "3" .. L["天"] },
        { day = 7, text = "7" .. L["天"] },
        { day = 15, text = "15" .. L["天"] },
        { day = 30, text = "30" .. L["天"] },
        { day = 60, text = "60" .. L["天"] },
        { day = 90, text = "90" .. L["天"] },
        { day = 0, text = L["永久"] },
    }
    if BG.IsNewUI then
        BG.CloseButtonOffset = 0
    else
        BG.CloseButtonOffset = 5
    end

    if C_GameRules and C_GameRules.IsHardcoreActive and C_GameRules.IsHardcoreActive() then
        BG.IsBlackListPlayer = true
        local frameName = 'BiaoGeYingHeError'
        if not StaticPopupDialogs[frameName] then
            StaticPopupDialogs[frameName] = {
                text = L["BiaoGe插件提醒：由于暴雪对插件UI数量的限制，本插件无法在硬核服务器使用，请你自行禁用。"],
                button1 = L["好的"],
                OnAccept = function()
                end,
                whileDead = true,
                showAlert = true,
            }
        end
        StaticPopup_Show(frameName)
    end
end

-- 初始化
do
    BG.Maxi                                    = 40
    BG.FBWidth                                 = {}
    BG.FBHeight                                = {}
    BG.BossNumtbl                              = {}
    local mainFrameWidth                       = 1275
    local mainFrameWidth2                      = 1685
    local Maxt, Maxb, Maxi, HopeMaxb, HopeMaxn = {}, {}, {}, {}, {}
    -- 表格大小、排列方式、BOSS格子数
    do
        local function AddDB(FB, width, height, maxt, maxb,
                             bossNumTbl, diffTbl, diffIDTbl, maxiTbl, zaxiangI,
                             payMaxi)
            BG.FBWidth[FB] = width
            BG.FBHeight[FB] = height
            Maxt[FB] = maxt
            Maxb[FB] = maxb
            BG.BossNumtbl[FB] = bossNumTbl
            HopeMaxb[FB] = maxb - 1
            BG.difficultyTable[FB] = diffTbl or { "N" }
            HopeMaxn[FB] = #BG.difficultyTable[FB]
            BG.diffIDTbl[FB] = diffIDTbl or {
                [3] = "N",
                [175] = "N",
                [4] = "N",
                [176] = "N",
                [5] = "H",
                [193] = "H",
                [6] = "H",
                [194] = "H",
                [14] = "N",
                [15] = "H",
                [16] = "M",
            }
            Maxi[FB] = maxiTbl
            -- 设置支出格子为x个
            tinsert(Maxi[FB], payMaxi or 8)
            -- 设置总览工资格子为x个
            tinsert(Maxi[FB], 5)
            if zaxiangI then
                BG.zaxiang[FB] = { i = zaxiangI }
            elseif maxb - bossNumTbl[#bossNumTbl] == 1 then
                BG.fakuanIsFirst[FB] = true
            end
        end

        if BG.IsVanilla_Sod then
            AddDB("BD", mainFrameWidth, 810, 3, 9, { 0, 5, 9 }, nil, nil,
                { 5, 5, 5, 5, 5, 5, 5, 5, 10, })
            AddDB("Gno", mainFrameWidth, 810, 3, 8, { 0, 5, 8 }, nil, nil,
                { 5, 5, 5, 5, 5, 10, 8, 8, })
            AddDB("Temple", mainFrameWidth, 885, 3, 10, { 0, 6, 9, }, nil, nil,
                { 5, 5, 5, 4, 4, 4, 4, 6, 25, 9, }, 20)
            AddDB("MCsod", mainFrameWidth, 940, 3, 13, { 0, 6, 11 }, nil, nil,
                { 5, 5, 5, 5, 5, 5, 5, 5, 6, 8, 6, 11, 6, })
            AddDB("ZUGsod", mainFrameWidth, 810, 3, 12, { 0, 6, 11 }, nil, nil,
                { 4, 4, 4, 4, 4, 4, 4, 4, 4, 9, 10, 6, }, 5)
            AddDB("BWLsod", mainFrameWidth, 810, 3, 9, { 0, 5, 7 }, nil, nil,
                { 4, 4, 4, 4, 8, 5, 21, 7, 5, })
            AddDB("Worldsod", mainFrameWidth, 810, 3, 10, { 0, 4, 9 }, nil, nil,
                { 10, 5, 5, 5, 5, 5, 5, 5, 4, 5 })
        end
        if BG.IsVanilla_60 then
            AddDB("MC", mainFrameWidth, 810, 3, 13, { 0, 7, 12 }, nil, nil,
                { 4, 4, 4, 4, 4, 4, 4, 4, 4, 6, 8, 15, 10, }, 8, 6)
            AddDB("BWL", mainFrameWidth, 810, 3, 10, { 0, 5, 9 }, nil, nil,
                { 6, 6, 6, 5, 6, 6, 6, 6, 12, 17, })
            AddDB("ZUG", mainFrameWidth, 810, 3, 12, { 0, 6, 11 }, nil, nil,
                { 4, 4, 5, 5, 5, 5, 5, 5, 5, 5, 9, 17, })
            AddDB("AQL", mainFrameWidth, 810, 3, 8, { 0, 5, 7 }, nil, nil,
                { 6, 6, 5, 6, 6, 6, 28, 13, }, 26)
            AddDB("TAQ", mainFrameWidth, 810, 3, 11, { 0, 6, 10 }, nil, nil,
                { 5, 4, 4, 5, 5, 5, 5, 5, 6, 19, 10, }, 14)
            AddDB("NAXX", mainFrameWidth, 900, 3, 17, { 0, 8, 15 }, nil, nil,
                { 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 8, 12, 9, })
        end
        if BG.IsForever then
            AddDB("UBRSforever", mainFrameWidth, 810, 3, 7, { 0, 5, 7 }, nil, nil,
                { 6, 6, 6, 6, 6, 27, 5, })
            AddDB("BDforever", mainFrameWidth, 810, 3, 11, { 0, 7, 11 }, nil, nil,
                { 3, 3, 4, 4, 4, 5, 5, 6, 6, 13, 5, })
            AddDB("HSforever", mainFrameWidth, 810, 3, 15, { 0, 7, 13 }, nil, nil,
                { 4, 4, 4, 4, 4, 4, 4, 5, 5, 4, 4, 5, 6, 11, 5, }, nil)
            AddDB("OLforever", mainFrameWidth, 810, 2, 3, { 0, 3, }, nil, nil,
                { 10, 10, 10, }, nil)
        end
        if BG.IsTBC then
            AddDB("KZ", mainFrameWidth, 830, 3, 13, { 0, 6, 12 }, nil, nil,
                { 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 12, 10, }, 6)
            AddDB("GL", mainFrameWidth, 830, 2, 5, { 0, 4, }, nil, nil,
                { 8, 8, 8, 7, 18 })
            AddDB("SSC", mainFrameWidth, 870, 3, 12, { 0, 7, 11 }, nil, nil,
                { 4, 4, 4, 4, 4, 7, 4, 4, 4, 6, 33, 5, }, 20)
            AddDB("BT", mainFrameWidth, 870, 3, 16, { 0, 8, 15 }, nil, nil,
                { 3, 3, 3, 4, 5, 4, 4, 4, 3, 3, 3, 5, 5, 6, 23, 5, }, 7, 5)
            AddDB("ZA", mainFrameWidth, 830, 3, 9, { 0, 6, 9 }, nil, nil,
                { 5, 5, 5, 5, 5, 5, 8, 12, 12, })
            AddDB("SW", mainFrameWidth, 830, 3, 8, { 0, 6, 8 }, nil, nil,
                { 4, 4, 4, 6, 5, 6, 22, 10, })
        end
        if BG.IsWLK_80 then
            local difTbl1 = {
                [3] = "N10",
                [175] = "N10",
                [4] = "N25",
                [176] = "N25",
                [5] = "N10",
                [193] = "N10",
                [6] = "N25",
                [194] = "N25",
            }
            local difTbl2 = {
                [3] = "N10",
                [175] = "N10",
                [4] = "N25",
                [176] = "N25",
                [5] = "H10",
                [193] = "H10",
                [6] = "H25",
                [194] = "H25",
            }
            local difTbl3 = {
                [3] = "N",
                [175] = "N",
                [4] = "N",
                [176] = "N",
                [5] = "N",
                [193] = "N",
                [6] = "N",
                [194] = "N",
            }
            AddDB("ICC", mainFrameWidth, 875, 3, 15, { 0, 7, 13 }, { "N10", "N25", "H10", "H25", }, difTbl2,
                { 3, 3, 3, 5, 3, 3, 5, 3, 5, 3, 5, 8, 3, 12, 6, }, nil, 5)
            AddDB("TOC", mainFrameWidth, 835, 3, 9, { 0, 5, 8 }, { "N10", "N25", "H10", "H25", }, difTbl2,
                { 5, 5, 5, 5, 5, 3, 8, 22, 5, }, 16)
            AddDB("ULD", mainFrameWidth, 875, 3, 16, { 0, 7, 13 }, { "N10", "N25" }, difTbl1,
                { 4, 3, 3, 4, 5, 3, 3, 4, 4, 4, 4, 4, 6, 4, 8, 5, }, nil, 5)
            AddDB("NAXX", mainFrameWidth2, 945, 4, 19, { 0, 6, 12, 16 }, { "N10", "N25" }, difTbl1,
                { 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 14, 6, 6, 5, })
            -- TBC
            AddDB("SW", mainFrameWidth, 835, 3, 8, { 0, 5, 8 }, nil, difTbl3,
                { 5, 5, 5, 6, 5, 6, 10, 11, })
            AddDB("BT", mainFrameWidth, 835, 3, 11, { 0, 5, 9 }, nil, difTbl3,
                { 5, 5, 5, 5, 5, 5, 5, 5, 10, 8, 5, })
            AddDB("HS", mainFrameWidth, 835, 2, 7, { 0, 5, }, nil, difTbl3,
                { 5, 5, 5, 5, 5, 7, 5 })
            AddDB("SSC", mainFrameWidth, 835, 3, 12, { 0, 6, 10 }, nil, difTbl3,
                { 4, 4, 4, 4, 4, 5, 5, 5, 5, 10, 8, 5, })
            AddDB("TAQ", mainFrameWidth, 810, 3, 11, { 0, 6, 10 }, nil, difTbl3,
                { 4, 4, 4, 4, 4, 4, 4, 4, 6, 19, 5, }, 13)
            AddDB("BWL", mainFrameWidth, 810, 3, 10, { 0, 5, 9 }, nil, difTbl3,
                { 5, 5, 5, 5, 5, 5, 5, 6, 9, 12, })
        end
        if BG.IsTitan then
            AddDB("Worldtitan", mainFrameWidth, 930, 3, 10, { 0, 4, 8 }, nil, nil,
                { 9, 9, 9, 9, 9, 9, 9, 9, 3, 4 }, nil, 5)
            AddDB("MCtitan", mainFrameWidth, 870, 3, 12, { 0, 6, 11 }, nil, nil,
                { 5, 5, 5, 5, 5, 6, 5, 5, 5, 6, 11, 20, })
            AddDB("SSCtitan", mainFrameWidth, 870, 3, 12, { 0, 6, 11 }, nil, nil,
                { 5, 5, 5, 5, 5, 6, 5, 5, 5, 7, 18, 11, }, 11)
            AddDB("NAXXtitan", mainFrameWidth2, 870, 4, 19, { 0, 6, 12, 16 }, nil, nil,
                { 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 6, 8, 12, 6, 7, 5, })
            AddDB("TOCtitan", mainFrameWidth, 980, 3, 17, { 0, 9, 16 }, nil, nil,
                { 4, 4, 4, 4, 5, 2, 4, 4, 4, 4, 5, 5, 5, 5, 6, 31, 4, }, 8, 5)
            AddDB("SWtitan", mainFrameWidth, 870, 3, 15, { 0, 7, 14 }, nil, nil,
                { 3, 3, 3, 4, 5, 5, 7, 4, 4, 4, 4, 4, 5, 18, 5, }, 6)
            AddDB("ULDtitan", mainFrameWidth, 980, 3, 16, { 0, 8, 15 }, nil, nil,
                { 5, 4, 4, 5, 5, 4, 4, 5, 5, 5, 5, 5, 6, 5, 25, 5, }, 6)
            AddDB("KZtitan", mainFrameWidth, 900, 3, 17, { 0, 10, 16 }, nil, nil,
                { 3, 3, 3, 3, 4, 2, 3, 3, 3, 3, 4, 3, 4, 4, 4, 30, 5, }, 15)
        end
        if BG.IsCTM then
            AddDB("BOT", mainFrameWidth2, 830, 4, 15, { 0, 5, 10, 14 }, { "N", "H" }, nil,
                { 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 8, 24, 4, }, 12)
            AddDB("FL", mainFrameWidth, 830, 3, 9, { 0, 5, 8 }, { "N", "H" }, nil,
                { 6, 6, 6, 6, 6, 8, 8, 15, 18, })
            AddDB("DS", mainFrameWidth, 830, 3, 10, { 0, 5, 9 }, { "N", "H" }, nil,
                { 6, 6, 6, 6, 6, 6, 6, 6, 13, 18, })
        end
        if BG.IsMOP then
            AddDB("MSV", mainFrameWidth2, 960, 4, 18, { 0, 6, 12, 17 }, { "N", "H" }, nil,
                { 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 27, 10, }, 14)
            AddDB("TOT", mainFrameWidth, 960, 3, 15, { 0, 6, 12, }, { "N", "H" }, nil,
                { 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 11, 6 })
            AddDB("SOO", mainFrameWidth, 960, 3, 16, { 0, 6, 12, }, { "N", "H" }, nil,
                { 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 9, 4, 6 }, nil, 5)
        end
        if BG.IsRetail then
            local n = 9
            AddDB("VS", mainFrameWidth, 920, 3, 12, { 0, 4, 8 }, { "N", "H", "M" }, nil,
                { n, n, n, n, n, n, n, n, 6, 6, 7, 5, }, nil, 5)

            local n = 7
            AddDB("VA", mainFrameWidth, 950, 3, 12, { 0, 5, 10 }, { "N", "H", "M" }, nil,
                { n, n, n, n + 1, n + 1, n, n, n + 2, n, n, 14, 10, }, nil, nil)
        end
    end

    -- 表格基础信息
    do
        local function AddDB(FB, instanceID, phase, maxplayers, lootQuality,
                             phaseTable, bossPositionTbl, shortName)
            local localName = GetRealZoneText(instanceID)
            if localName == "" then
                localName = shortName or UNKNOWN
            end
            if instanceID == 548 then
                localName = L["毒蛇神殿"]
            end
            tinsert(BG.FBtable, FB)
            tinsert(BG.FBtable2,
                {
                    FB = FB,
                    ID = instanceID,
                    localName = localName,
                    phase = phase,
                    maxplayers = maxplayers,
                    shortName = shortName,
                })
            BG.FBIDtable[instanceID] = FB
            BG.lootQuality[FB] = lootQuality or 4
            BG.phaseFBtable[FB] = phaseTable or { FB }
            BG.bossPositionStartEnd[instanceID] = bossPositionTbl or { 1, Maxb[FB] - 2 }
            BG.FBfromBossPosition[FB] = {}
            for i = 1, Maxb[FB] do
                BG.FBfromBossPosition[FB][i] = { name = FB, localName = localName }
            end
        end
        local function AddOneBoss(FB, instanceID, bossNum, name)
            BG.FBIDtable[instanceID] = FB
            BG.bossPositionStartEnd[instanceID] = { bossNum, bossNum }
            BG.FBfromBossPosition[FB][bossNum] = { name = name, localName = GetRealZoneText(instanceID) }
        end

        if BG.IsVanilla_Sod then
            BG.FB1 = "MCsod"
            BG.fullLevel = 60
            AddDB("BD", 48, "P1", 10, 3)
            AddDB("Gno", 90, "P2", 10, 3)
            AddDB("Temple", 109, "P3", 20, 3)
            AddDB("MCsod", 409, "P4", 20)
            AddDB("ZUGsod", 309, "P5", 10, 3)
            AddDB("BWLsod", 469, "P5", 20)
            AddDB("Worldsod", 249, "", 20, nil, nil, nil, { 1, 1 })
            BG.FBtable2[#BG.FBtable2].localName = L["世界Boss"]

            -- 风暴悬崖
            AddOneBoss("Worldsod", 2791, 2, "SC")
            -- 腐烂之痕
            AddOneBoss("Worldsod", 2789, 3, "TTS")
            -- 水晶谷
            AddOneBoss("Worldsod", 2804, 4, "TCV")
        end
        if BG.IsVanilla_60 then
            BG.FB1 = "MC"
            BG.fullLevel = 60
            AddDB("MC", 409, "P1-P2", 40, nil, nil, { 1, 10 })
            AddDB("BWL", 469, "P3", 40)
            AddDB("ZUG", 309, "P4", 20, 3)
            AddDB("AQL", 509, "P5", 20, 3)
            AddDB("TAQ", 531, "P5", 40)
            AddDB("NAXX", 533, "P6", 40)

            BG.FBIDtable[249] = "MC" -- 奥妮克希亚的巢穴
            BG.bossPositionStartEnd[249] = { 11, 11 }
            BG.FBfromBossPosition["MC"][11] = { name = "OL", localName = GetRealZoneText(249) }

            BG.spFB.NAXX = { 22726 }
        end
        if BG.IsForever then
            BG.FB1 = "BDforever"
            BG.fullLevel = 60
            local p1 = { "UBRSforever", "BDforever", "HSforever", "OLforever", }
            AddDB("UBRSforever", 229, "P1", 10, 3, p1, nil, L["黑石塔上层"])
            BG.FBtable2[#BG.FBtable2].localName = L["黑石塔上层"]
            for _, info in ipairs(BG.FBfromBossPosition.UBRSforever) do
                info.localName = L["黑石塔上层"]
            end
            AddDB("BDforever", 3052, "P1", 10, nil, p1, nil, L['深穴'])
            AddDB("HSforever", 2981, "P1", 20, nil, p1, nil, L['海加尔峰'])
            AddDB("OLforever", 249, "P1", 40, nil, p1, nil)
        end
        if BG.IsTBC then
            BG.FB1 = "KZ"
            BG.fullLevel = 70
            AddDB("KZ", 532, "P1", 10, nil, { "KZ", "GL" })

            AddDB("GL", 565, "P1", 25, nil, { "KZ", "GL" })
            BG.FBIDtable[544] = "GL" -- 玛瑟里顿
            BG.bossPositionStartEnd[544] = { 3, 3 }
            BG.FBfromBossPosition["GL"][3] = { name = "ML", localName = GetRealZoneText(544) }

            local FB = "SSC"
            local TKmapID = 550
            AddDB(FB, 548, "P2", 25, nil, nil, { 1, 6 }, L["毒蛇风暴"])
            BG.FBIDtable[TKmapID] = FB -- 风暴要塞
            BG.bossPositionStartEnd[TKmapID] = { 7, 10 }
            for i = 7, 10 do
                BG.FBfromBossPosition[FB][i] = { name = "TK", localName = GetRealZoneText(TKmapID) }
            end

            local FB = "BT"
            local BTmapID = 564
            AddDB(FB, 534, "P3", 25, nil, nil, { 1, 5 }, L["海山黑庙"])
            BG.FBIDtable[BTmapID] = FB -- 黑暗神殿
            BG.bossPositionStartEnd[BTmapID] = { 6, 14 }
            for i = 6, 14 do
                BG.FBfromBossPosition[FB][i] = { name = "BT", localName = GetRealZoneText(BTmapID) }
            end
            AddDB("ZA", 568, "P4", 10, nil, nil, { 1, 6 }, L["祖阿曼"])
            AddDB("SW", 580, "P5", 25, nil, nil, { 1, 6 }, L["太阳井"])
        end
        if BG.IsWLK_80 then
            BG.FB1 = "NAXX"
            BG.fullLevel = 80

            AddDB("NAXX", 533, "P1", nil, nil, nil, { 1, 15 })
            AddDB("ULD", 603, "P2")
            AddDB("TOC", 649, "P3", nil, nil, nil, { 1, 6 })
            AddDB("ICC", 631, "P4", nil, nil, nil, { 1, 12 })

            BG.FBIDtable[615] = "NAXX" -- 黑曜石圣殿
            BG.bossPositionStartEnd[615] = { 16, 16 }
            BG.FBfromBossPosition["NAXX"][16] = { name = "OS", localName = GetRealZoneText(615) }

            BG.FBIDtable[616] = "NAXX" -- 永恒之眼
            BG.bossPositionStartEnd[616] = { 17, 17 }
            BG.FBfromBossPosition["NAXX"][17] = { name = "EOE", localName = GetRealZoneText(616) }

            BG.FBIDtable[249] = "TOC" -- 奥妮克希亚的巢穴
            BG.bossPositionStartEnd[249] = { 7, 7 }
            BG.FBfromBossPosition["TOC"][7] = { name = "OL", localName = GetRealZoneText(249) }

            BG.FBIDtable[724] = "ICC" -- 红玉圣殿
            BG.bossPositionStartEnd[724] = { 13, 13 }
            BG.FBfromBossPosition["ICC"][13] = { name = "RS", localName = GetRealZoneText(724) }

            BG.spFB.ICC = { 50274 }
            BG.spFB.ULD = { 45038 }

            -- TBC
            do
                AddDB("BWL", 469, "", nil, nil, nil, nil, L["黑翼"])
                AddDB("TAQ", 531, "", nil, nil, nil, nil, L["安其拉"])
                AddDB("SSC", 548, "", nil, nil, nil, nil, L["毒蛇风暴"])
                AddDB("HS", 534, "", nil, nil, nil, nil, L["海加尔山"])
                AddDB("BT", 564, "", nil, nil, nil, nil, L["黑暗神殿"])
                AddDB("SW", 580, "", nil, nil, nil, nil, L["太阳井"])

                BG.FBIDtable[550] = "SSC" -- 风暴要塞
                BG.bossPositionStartEnd[550] = { 7, 10 }
                for i = 7, 10 do
                    BG.FBfromBossPosition["SSC"][i] = { name = "TK", localName = GetRealZoneText(550) }
                end
            end
        end
        if BG.IsTitan then
            BG.FB1 = "MCtitan"
            BG.fullLevel = 80

            AddDB("Worldtitan", -100, "", 40, nil, nil, nil, L["世界Boss"])
            BG.worldBossNpcID = {
                6109,  -- 蓝龙
                12397, -- 卡扎克
                17711, -- 末日行者
                18728, -- 末日领主卡扎克
            }

            AddDB("MCtitan", 409, "P1", 25)

            local FB = "SSCtitan"
            local TKmapID = 550
            AddDB(FB, 548, "P2", 25, nil, nil, { 1, 6 }, L["毒蛇风暴"])
            BG.FBIDtable[TKmapID] = FB -- 风暴要塞
            BG.bossPositionStartEnd[TKmapID] = { 7, 10 }
            for i = 7, 10 do
                BG.FBfromBossPosition[FB][i] = { name = "TK", localName = GetRealZoneText(TKmapID) }
            end

            local FB = "NAXXtitan"
            local OSmapID = 615
            local EOEmapID = 616
            AddDB(FB, 533, "P3", nil, nil, nil, { 1, 15 })
            BG.FBIDtable[OSmapID] = FB -- 黑曜石圣殿
            BG.bossPositionStartEnd[OSmapID] = { 16, 16 }
            BG.FBfromBossPosition[FB][16] = { name = "OS", localName = GetRealZoneText(OSmapID) }
            BG.FBIDtable[EOEmapID] = FB -- 永恒之眼
            BG.bossPositionStartEnd[EOEmapID] = { 17, 17 }
            BG.FBfromBossPosition[FB][17] = { name = "EOE", localName = GetRealZoneText(EOEmapID) }

            BG.spFB.NAXXtitan = { 22726 }

            local FB = "TOCtitan"
            local TOCmapID = 649
            AddDB(FB, 309, "P4", 25, nil, nil, { 1, 10 }, L["P4双本"])
            BG.FBIDtable[TOCmapID] = FB -- 十字军
            BG.bossPositionStartEnd[TOCmapID] = { 11, 15 }
            for i = 11, 16 do
                BG.FBfromBossPosition[FB][i] = { name = "TOC", localName = GetRealZoneText(TOCmapID) }
            end

            local FB = "SWtitan"
            local mapID = 580
            AddDB(FB, 568, "P5", 25, nil, nil, { 1, 7 }, L["P5双本"])
            BG.FBIDtable[mapID] = FB -- 太阳井
            BG.bossPositionStartEnd[mapID] = { 8, 13 }
            for i = 8, 13 do
                BG.FBfromBossPosition[FB][i] = { name = "SW", localName = GetRealZoneText(mapID) }
            end

            AddDB("ULDtitan", 603, "P6", 25)
            BG.spFB.ULDtitan = { 270187 }

            local FB = "KZtitan"
            AddDB(FB, 532, "P7", 25, nil, nil, { 1, 12 }, L["P7三本"])
            BG.FBIDtable[565] = FB -- 格鲁尔的巢穴
            BG.bossPositionStartEnd[565] = { 13, 14 }
            for i = 13, 14 do
                BG.FBfromBossPosition[FB][i] = { name = "GL", localName = GetRealZoneText(565) }
            end
            AddOneBoss(FB, 544, 15, "ML") -- 玛瑟里顿的巢穴
        end
        if BG.IsCTM then
            BG.FB1 = "DS"
            BG.fullLevel = 85
            AddDB("BOT", 671, "P1", nil, nil, nil, { 1, 5 }) -- 暮光堡垒
            BG.FBIDtable[669] = "BOT"                        -- 黑翼血环
            BG.bossPositionStartEnd[669] = { 6, 11 }
            for i = 6, 11 do
                BG.FBfromBossPosition["BOT"][i] = { name = "BWD", localName = GetRealZoneText(669) }
            end
            BG.FBIDtable[754] = "BOT" -- 风神王座
            BG.bossPositionStartEnd[754] = { 12, 13 }
            for i = 12, 13 do
                BG.FBfromBossPosition["BOT"][i] = { name = "TOF", localName = GetRealZoneText(754) }
            end

            AddDB("FL", 720, "P3") -- 火焰之地
            AddDB("DS", 967, "P4") -- 巨龙之魂

            BG.spFB.DS = { 77952 }
        end
        if BG.IsMOP then
            BG.FB1 = "MSV"
            BG.fullLevel = 90
            BG.worldBossID = { 32098, 32099, 32518, 32519, 33117, 33118, } -- 炮舰 怒之煞 暴风领主纳拉克 乌达斯塔 四天神 野牛人
            AddDB("MSV", 1008, "P1", nil, nil, nil, { 1, 6 }, L["P1三本"]) -- 魔古山
            -- 恐惧之心
            BG.FBIDtable[1009] = "MSV"
            BG.bossPositionStartEnd[1009] = { 7, 12 }
            for i = 7, 12 do
                BG.FBfromBossPosition["MSV"][i] = { name = "HOF", localName = GetRealZoneText(1009) }
            end
            -- 永春台
            BG.FBIDtable[996] = "MSV"
            BG.bossPositionStartEnd[996] = { 13, 16 }
            for i = 13, 16 do
                BG.FBfromBossPosition["MSV"][i] = { name = "TES", localName = GetRealZoneText(996) }
            end

            AddDB("TOT", 1098, "P3") -- 雷电王座
            AddDB("SOO", 1136, "P5") -- 奥格
        end
        if BG.IsRetail then
            BG.FB1 = "VS"
            BG.fullLevel = 90

            local FB = "VS"
            AddDB(FB, 2912, "S1", 20, nil, nil, { 1, 6 }, L["S1团本"])
            local mapID = 2939 -- 梦境裂隙
            BG.FBIDtable[mapID] = FB
            BG.bossPositionStartEnd[mapID] = { 7, 7 }
            BG.FBfromBossPosition[FB][7] = { name = "DR", localName = GetRealZoneText(mapID) }
            local mapID = 2913 -- 进军奎尔丹纳斯
            BG.FBIDtable[mapID] = FB
            BG.bossPositionStartEnd[mapID] = { 8, 9 }
            for i = 8, 9 do
                BG.FBfromBossPosition[FB][i] = { name = "MQD", localName = GetRealZoneText(mapID) }
            end
            local mapID = 1592 -- 孢陨幽境
            BG.FBIDtable[mapID] = FB
            BG.bossPositionStartEnd[mapID] = { 10, 10 }
            BG.FBfromBossPosition[FB][10] = { name = "Micosis", localName = GetRealZoneText(mapID) }

            local FB = "VA"
            AddDB(FB, 3004, "S2", 20, nil, nil, { 1, 8 }, L["S2团本"])
            local mapID = 2987 -- 潮缚石窟
            BG.FBIDtable[mapID] = FB
            BG.bossPositionStartEnd[mapID] = { 9, 9 }
            BG.FBfromBossPosition[FB][9] = { name = "TG", localName = GetRealZoneText(mapID) }
            AddOneBoss(FB, 3095, 10, "UOK") -- 基希克斯破封
        end
    end

    -- 装备库获取来源过滤
    do
        if BG.IsVanilla_Sod or BG.IsForever then
            BG.itemLibGetFiter = {
                { name = L["团本"], name2 = "raid", },
                { name = L["牌子/货币"], name2 = "currency", },
                { name = L["5人本"], name2 = "fb5", },
                { name = L["声望"], name2 = "faction", },
                { name = L["专业"], name2 = "profession", },
                { name = L["军衔"], name2 = "pvp", },
                { name = L["世界掉落"], name2 = "world", },
            }
            if BG.IsForever then
                tinsert(BG.itemLibGetFiter, 4, { name = QUESTS_LABEL, name2 = "quest" })
            end
        elseif BG.IsVanilla_60 then
            BG.itemLibGetFiter = {
                { name = L["团本"], name2 = "raid", },
                { name = L["声望"], name2 = "faction", },
                { name = L["专业"], name2 = "profession", },
                { name = L["世界掉落"], name2 = "world", },
                { name = L["军衔"], name2 = "pvp", },
                { name = L["世界BOSS"], name2 = "worldboss", },
            }
        elseif BG.IsTBC then
            BG.itemLibGetFiter = {
                { name = L["团本"], name2 = "raid", },
                -- { name = L["声望"], name2 = "faction", },
                -- { name = L["专业"], name2 = "profession", },
                -- { name = L["世界掉落"], name2 = "world", },
                -- { name = L["世界BOSS"], name2 = "worldboss", },
            }
        elseif BG.IsWLK_80 then
            BG.itemLibGetFiter = {
                { name = L["团本：25人"], name2 = "raid25", },
                { name = L["团本：10人"], name2 = "raid10", },
                { name = L["团本：英雄难度"], name2 = "raidhero", },
                { name = L["团本：普通难度"], name2 = "raidnormal", },
                { name = L["5人本"], name2 = "fb5", },
                { name = L["牌子/货币"], name2 = "currency", },
                { name = L["声望"], name2 = "faction", },
                { name = L["专业"], name2 = "profession", },
            }
        elseif BG.IsTitan then
            BG.itemLibGetFiter = {
                { name = L["团本"], name2 = "raid", },
                { name = L["世界BOSS"], name2 = "worldboss", },
                { name = L["5人本"], name2 = "fb5", },
                { name = L["牌子/货币"], name2 = "currency", },
                { name = L["声望"], name2 = "faction", },
                { name = L["专业"], name2 = "profession", },
                { name = L["世界掉落"], name2 = "world", },
            }
        elseif BG.IsCTM then
            BG.itemLibGetFiter = {
                { name = L["团本：英雄难度"], name2 = "raidhero", },
                { name = L["团本：普通难度"], name2 = "raidnormal", },
                { name = L["5人本"], name2 = "fb5", },
                { name = L["牌子/货币"], name2 = "currency", },
                { name = L["声望"], name2 = "faction", },
                { name = L["专业"], name2 = "profession", },
                { name = L["世界掉落"], name2 = "world", },
                -- { name = L["世界BOSS"], name2 = "worldboss", },
            }
        elseif BG.IsMOP then
            BG.itemLibGetFiter = {
                { name = L["团本：英雄难度"], name2 = "raidhero", },
                { name = L["团本：普通难度"], name2 = "raidnormal", },
                -- { name = L["5人本"], name2 = "fb5", },
                { name = L["牌子/货币"], name2 = "currency", },
                -- { name = L["声望"], name2 = "faction", },
                { name = L["专业"], name2 = "profession", },
                { name = L["世界掉落"], name2 = "world", },
                { name = L["世界BOSS"], name2 = "worldboss", },
            }
        elseif BG.IsRetail then
            BG.itemLibGetFiter = {
                { name = L["团本：史诗难度"], name2 = "raidmyth", },
                { name = L["团本：英雄难度"], name2 = "raidhero", },
                { name = L["团本：普通难度"], name2 = "raidnormal", },
                { name = L["大秘境"], name2 = "fb5", },
            }
        end
    end

    local HopeMaxi
    if BG.IsWLK_80 then
        HopeMaxi = 3
    else
        HopeMaxi = 7
    end
    do
        ns.Maxt     = Maxt
        ns.Maxb     = Maxb
        ns.Maxi     = Maxi
        ns.HopeMaxi = HopeMaxi
        ns.HopeMaxb = HopeMaxb
        ns.HopeMaxn = HopeMaxn
        BG.Maxb     = Maxb

        function BG.GetMaxi(FB, b, isScrollFrame)
            if not b then return BG.Maxi end
            FB = FB or BG.FB1
            if not isScrollFrame then
                if b == Maxb[FB] then
                    return BG.Maxi
                elseif b == Maxb[FB] + 1 then
                    return 20
                elseif b == Maxb[FB] + 2 then
                    return 5
                end
            end
            return Maxi[FB][b] or 0
        end
    end

    local UnitRealm = BG.IsForever and
        function()
            return BG.realmName
        end
        or
        function(unit)
            local realm = select(2, UnitName(unit))
            if not realm or realm == "" then
                realm = realmName
            end
            return realm
        end

    local function UnitColor(unit)
        local _, class = UnitClass(unit)
        if not class then
            class = select(2, UnitClass(unit))
        end
        local r, g, b = 1, 1, 1
        if class then
            r, g, b = GetClassColor(class)
        end
        return { r, g, b }
    end
    BG.playerClass = {
        class = { func = UnitClass, select = 2 }, -- 职业
        realm = { func = UnitRealm, select = 1 }, -- 服务器
        color = { func = UnitColor, select = 1 }, -- 颜色
    }

    -- 表格
    do
        -- 表格UI
        BG.Frame = {}
        for index, value in ipairs(BG.FBtable) do
            BG.Frame[value] = {}
            for b = 1, 22 do
                BG.Frame[value]["boss" .. b] = {}
            end
        end

        -- 底色
        BG.FrameDs = {}
        for index, value in ipairs(BG.FBtable) do
            for i = 1, 3, 1 do
                BG.FrameDs[value .. i] = {}
                for b = 1, 22 do
                    BG.FrameDs[value .. i]["boss" .. b] = {}
                end
            end
        end

        -- 心愿UI
        BG.HopeFrame = {}
        for _, FB in ipairs(BG.FBtable) do
            BG.HopeFrame[FB] = {}
            for n = 1, HopeMaxn[FB] do
                BG.HopeFrame[FB]["nandu" .. n] = {}
                for b = 1, 22 do
                    BG.HopeFrame[FB]["nandu" .. n]["boss" .. b] = {}
                end
            end
        end

        -- 心愿底色
        BG.HopeFrameDs = {}
        for index, value in ipairs(BG.FBtable) do
            for t = 1, 3, 1 do
                BG.HopeFrameDs[value .. t] = {}
                for n = 1, 4 do
                    BG.HopeFrameDs[value .. t]["nandu" .. n] = {}
                    for b = 1, 22 do
                        BG.HopeFrameDs[value .. t]["nandu" .. n]["boss" .. b] = {}
                    end
                end
            end
        end

        -- 历史UI
        BG.HistoryFrame = {}
        for index, value in ipairs(BG.FBtable) do
            BG.HistoryFrame[value] = {}
            for b = 1, 22 do
                BG.HistoryFrame[value]["boss" .. b] = {}
            end
        end

        -- 历史底色
        BG.HistoryFrameDs = {}
        for index, value in ipairs(BG.FBtable) do
            for i = 1, 3, 1 do
                BG.HistoryFrameDs[value .. i] = {}
                for b = 1, 22 do
                    BG.HistoryFrameDs[value .. i]["boss" .. b] = {}
                end
            end
        end

        -- 接收UI
        BG.ReceiveFrame = {}
        for index, value in ipairs(BG.FBtable) do
            BG.ReceiveFrame[value] = {}
            for b = 1, 22 do
                BG.ReceiveFrame[value]["boss" .. b] = {}
            end
        end

        -- 接收底色
        BG.ReceiveFrameDs = {}
        for index, value in ipairs(BG.FBtable) do
            for i = 1, 3, 1 do
                BG.ReceiveFrameDs[value .. i] = {}
                for b = 1, 22 do
                    BG.ReceiveFrameDs[value .. i]["boss" .. b] = {}
                end
            end
        end

        -- 对账UI
        BG.DuiZhangFrame = {}
        for index, value in ipairs(BG.FBtable) do
            BG.DuiZhangFrame[value] = {}
            for b = 1, 22 do
                BG.DuiZhangFrame[value]["boss" .. b] = {}
            end
        end

        -- 对账底色
        BG.DuiZhangFrameDs = {}
        for index, value in ipairs(BG.FBtable) do
            for i = 1, 3, 1 do
                BG.DuiZhangFrameDs[value .. i] = {}
                for b = 1, 22 do
                    BG.DuiZhangFrameDs[value .. i]["boss" .. b] = {}
                end
            end
        end
    end

    -- 掉落
    do
        BG.Loot = {}
        for _, FB in pairs(BG.FBtable) do
            BG.Loot[FB] = {
                N = { Quest = {}, },
                H = { Quest = {}, },
                M = { Quest = {}, },

                N10 = { Quest = {}, },
                N25 = { Quest = {}, },
                H10 = { Quest = {}, },
                H25 = { Quest = {}, },

                DEATHKNIGHT = {},
                PALADIN = {},
                WARRIOR = {},
                SHAMAN = {},
                HUNTER = {},
                DRUID = {},
                ROGUE = {},
                MAGE = {},
                WARLOCK = {},
                PRIEST = {},
                EVOKER = {},
                DEMONHUNTER = {},
                MONK = {},

                Team = {},         -- 5人本
                World = {},        -- 世界掉落
                WorldBoss = {},    -- 世界boss
                Currency = {},     -- 货币贷款（WLK）
                Faction = {},      -- 声望
                PVP = {},          -- PVP
                PVP_currency = {}, -- PVP货币
                Profession = {},   -- 专业制造
                Quest = {},        -- 任务
                Shop = {},         -- 商店直接售卖

                Holiday = {},      -- 节日

                Sod_PVP = {},      -- 赛季服PVP活动
                Sod_Currency = {},

                ExchangeItems = {},
            }
        end
    end

    -- 颜色
    do
        BG.b1 = "00BFFF"
        function BG.STC_b1(text)
            if text then
                local t
                t = "|cff" .. "00BFFF" .. text .. "|r"
                return t
            end
        end

        BG.r1 = "FF0000"
        function BG.STC_r1(text)
            if text then
                local t
                t = "|cff" .. "FF0000" .. text .. "|r"
                return t
            end
        end

        BG.r2 = "FF1493"
        function BG.STC_r2(text)
            if text then
                local t
                t = "|cff" .. "FF1493" .. text .. "|r"
                return t
            end
        end

        BG.r3 = "FF69B4"
        function BG.STC_r3(text)
            if text then
                local t
                t = "|cff" .. "FF69B4" .. text .. "|r"
                return t
            end
        end

        BG.g1 = "00FF00"
        function BG.STC_g1(text)
            if text then
                local t
                t = "|cff" .. "00FF00" .. text .. "|r"
                return t
            end
        end

        BG.g2 = "40c040"
        function BG.STC_g2(text)
            if text then
                local t
                t = "|cff" .. "40c040" .. text .. "|r"
                return t
            end
        end

        BG.y1 = "FFFF00"
        function BG.STC_y1(text) -- yellow
            if text then
                local t
                t = "|cff" .. "FFFF00" .. text .. "|r"
                return t
            end
        end

        BG.y2 = "FFD100"
        function BG.STC_y2(text) -- gold
            if text then
                local t
                t = "|cff" .. "FFD100" .. text .. "|r"
                return t
            end
        end

        BG.w1 = "FFFFFF"
        function BG.STC_w1(text) -- 白色
            if text then
                local t
                t = "|cff" .. "FFFFFF" .. text .. "|r"
                return t
            end
        end

        BG.dis = "808080"
        function BG.STC_dis(text) -- 灰色
            if text then
                local t
                t = "|cff" .. "808080" .. text .. "|r"
                return t
            end
        end
    end

    -- 声音
    do
        BG.sound1 = SOUNDKIT.GS_TITLE_OPTION_OK -- 按键音效
        BG.sound2 = 569593                      -- 升级音效
        BG.sound3 = SOUNDKIT.IG_MAINMENU_CLOSE  -- 菜单打开音效

        local Interface = ns.Interface .. "Media\\sound\\"
        BG.soundAuthor = {
            { ID = "AI", addonName = AddonName, isBiaoGe = true },
        }
        BG.soundTbl = BG.soundAuthor
        BG.soundTbl2 = {
            { ID = "paimai", name = "拍卖啦" },
            { ID = "hope", name = "心愿达成" },
            { ID = "qingkong", name = "已清空表格" },
            { ID = "cehuiqingkong", name = "已撤回清空" },
            { ID = "alchemyReady", name = "炼金转化已就绪" },
            { ID = "tailorReady", name = "裁缝洗布已就绪" },
            { ID = "leatherworkingReady", name = "制皮筛盐已就绪" },
            { ID = "pingjia", name = "给个评价吧" },
            { ID = "biaogefull", name = "表格满了" },
            { ID = "guoqi", name = "装备快过期了" },
            { ID = "uploading", name = "账单正在上传" },
            { ID = "uploaded", name = "账单上传成功" },
            { ID = "countDownStop", name = "倒数暂停" },
            { ID = "HusbandComeOn", name = "老公加油" },
            { ID = "qiankuan", name = "你有未收欠款" },
            { ID = "autoAuctionAutoEndTips", name = "自动出价结束" },
            { ID = "autoStartAuctionEnd", name = "自动拍卖结束" },
            { ID = "tradeSuccess", name = "交易成功" },
            { ID = "tradeFalse", name = "交易失败" },
            { ID = "tradeSaveBGFalse", name = "交易记账失败" },
            { ID = "fakuanFull", name = "罚款格子满了" },
            { ID = "auctionError", name = "拍卖出错了" },
            { ID = "currencyfull", name = "牌子满了" },
            { ID = "auctionTopPrice", name = "小心偷家" },
            { ID = "tooLate", name = "请不要卡秒出价" },
        }
        --[[
/run BG.PlaySound("paimai")
/run BG.PlaySound("hope")
]]
        local function DefaultSound()
            for i = 1, C_AddOns.GetNumAddOns() do
                local addonName = C_AddOns.GetAddOnInfo(i)
                local enabled = C_AddOns.GetAddOnEnableState(i, BG.myName)
                if C_AddOns.GetAddOnMetadata(i, "X-BiaoGe-Voice") and enabled ~= 0 then
                    local author = C_AddOns.GetAddOnMetadata(i, "Author")
                    tinsert(BG.soundAuthor, { ID = author, addonName = addonName })
                end
            end
            for _, value in ipairs(BG.soundAuthor) do
                local author = value.ID
                local addonName = value.addonName
                local isBiaoGe = value.isBiaoGe
                for _, v in ipairs(BG.soundTbl2) do
                    local soundID = v.ID
                    local soundName = v.name
                    if isBiaoGe then
                        BG["sound_" .. soundID .. author] = Interface .. author .. "\\" .. soundID
                    else
                        BG["sound_" .. soundID .. author] = format("Interface\\AddOns\\%s\\sound\\%s", addonName, soundName)
                    end
                end
            end

            local yes
            for i, v in ipairs(BG.soundAuthor) do
                if BiaoGe.options.Sound == v.ID then
                    yes = true
                end
            end
            if not yes then
                BiaoGe.options.Sound = "AI"
            end
        end

        BG.Init2(function()
            DefaultSound()
        end)
    end

    BG.classColorNames = {}
    for i = 1, GetNumClasses() do
        local className, classFilename = GetClassInfo(i)
        if className then
            local color = select(4, GetClassColor(classFilename))
            BG.classColorNames[className] = format("|c%s%s|r", color, className)
        end
    end
end

-- 本地配置数据库
BG.Init(function()
    if type(BiaoGe) ~= "table" then
        BiaoGe = {}
    end

    BiaoGe.battleNetRoles = nil
    BiaoGe.blacklist = nil
    BiaoGe.migrations = nil
    BiaoGe.historySummary = nil

    BiaoGe.disabledModules = BiaoGe.disabledModules or {}

    -- 副本选择初始化
    -- FB1 是UI当前选择的副本
    -- FB2 是玩家当前所处的副本
    if BiaoGe.FB then
        local yes
        for k, FB in pairs(BG.FBtable) do
            if BiaoGe.FB == FB then
                BG.FB1 = BiaoGe.FB
                yes = true
                break
            end
        end
        if not yes then
            BiaoGe.FB = BG.FB1
        end
    else
        BiaoGe.FB = BG.FB1
    end

    if not BiaoGe.point then
        BiaoGe.point = {}
    end
    if not BiaoGe.duizhang then
        BiaoGe.duizhang = {}
    end

    for _, FB in ipairs(BG.FBtable) do
        if not BiaoGe[FB] then
            BiaoGe[FB] = {}
        end
        BiaoGe[FB].tradeTbl = BiaoGe[FB].tradeTbl or {}
        for b = 1, 22 do
            if not BiaoGe[FB]["boss" .. b] then
                BiaoGe[FB]["boss" .. b] = {}
            end
        end
    end

    if not BiaoGe.HistoryList then
        BiaoGe.HistoryList = {}
    end
    for _, FB in ipairs(BG.FBtable) do
        if not BiaoGe.HistoryList[FB] then
            BiaoGe.HistoryList[FB] = {}
        end
    end

    if not BiaoGe.History then
        BiaoGe.History = {}
    end
    for _, FB in ipairs(BG.FBtable) do
        if not BiaoGe.History[FB] then
            BiaoGe.History[FB] = {}
        end
    end

    if not BG.verLess2 then
        if not BiaoGe.BossFrame then
            BiaoGe.BossFrame = {}
        end
        for _, FB in ipairs(BG.FBtable) do
            if not BiaoGe.BossFrame[FB] then
                BiaoGe.BossFrame[FB] = {}
            end
        end
    end

    if not BiaoGe.options then
        BiaoGe.options = {}
    end
    if not BiaoGe.options.SearchHistory then
        BiaoGe.options.SearchHistory = {}
    end
    local name = "moLing"
    BG.options[name .. "reset"] = 1
    BiaoGe.options[name] = BiaoGe.options[name] or BG.options[name .. "reset"]

    -- 高亮天赋装备
    if not BiaoGe.filterClassNum then
        BiaoGe.filterClassNum = {}
    end
    if not BiaoGe.filterClassNum[realmID] then
        BiaoGe.filterClassNum[realmID] = {}
    end
    if not BiaoGe.filterClassNum[realmID][BG.myName] then
        BiaoGe.filterClassNum[realmID][BG.myName] = 0
    end
    if BiaoGeA and BiaoGeA.filterClassNum then
        BiaoGe.filterClassNum[realmID][BG.myName] = BiaoGeA.filterClassNum
        BiaoGeA.filterClassNum = nil
    end

    -- 心愿清单
    if not BiaoGe.Hope then
        BiaoGe.Hope = {}
    end
    if not BiaoGe.Hope[realmID] then
        BiaoGe.Hope[realmID] = {}
    end
    if not BiaoGe.Hope[realmID][BG.myName] then
        BiaoGe.Hope[realmID][BG.myName] = {}
    end
    for index, FB in ipairs(BG.FBtable) do
        if not BiaoGe.Hope[realmID][BG.myName][FB] then
            BiaoGe.Hope[realmID][BG.myName][FB] = {}
        end
        for n = 1, 4 do
            if not BiaoGe.Hope[realmID][BG.myName][FB]["nandu" .. n] then
                BiaoGe.Hope[realmID][BG.myName][FB]["nandu" .. n] = {}
                for b = 1, 22 do
                    if not BiaoGe.Hope[realmID][BG.myName][FB]["nandu" .. n]["boss" .. b] then
                        BiaoGe.Hope[realmID][BG.myName][FB]["nandu" .. n]["boss" .. b] = {}
                    end
                end
            end
        end
    end

    -- 记录服务器名称
    do
        BiaoGe.realmName = BiaoGe.realmName or {}
        BiaoGe.realmName[realmID] = realmName
        if BG.IsForever then
            for realmID in pairs(BiaoGe.realmName) do
                if type(realmID) == "number" and realmID > 10 then
                    BiaoGe.realmName[realmID] = L['旧数据']
                end
            end
        end
    end
    -- 记录每个角色的职业、等级、天赋
    do
        BiaoGe.playerInfo = BiaoGe.playerInfo or {}
        BiaoGe.playerInfo[realmID] = BiaoGe.playerInfo[realmID] or {}
        BiaoGe.playerInfo[realmID][BG.myName] = BiaoGe.playerInfo[realmID][BG.myName] or {}
        BiaoGe.playerInfo[realmID][BG.myName].class = select(2, UnitClass("player"))
        BiaoGe.playerInfo[realmID][BG.myName].raceID = select(3, UnitRace("player"))
        BiaoGe.playerInfo[realmID][BG.myName].faction = UnitFactionGroup("player")
        BiaoGe.playerInfo[0] = nil -- 删除旧数据

        local function UpdateLevel(level)
            BiaoGe.playerInfo[realmID][BG.myName].level = level
            BG.isFullLevel = level >= BG.fullLevel
        end
        UpdateLevel(UnitLevel("player"))
        BG.RegisterEvent("PLAYER_LEVEL_UP", function(self, event, level)
            UpdateLevel(level)
            if BG.UpdateMeetingHornLevelButton then
                BG.UpdateMeetingHornLevelButton()
            end
        end)

        -- 天赋
        do
            BG.talentIcon = {
                DEATHKNIGHT = {
                    "Interface\\Icons\\Spell_Deathknight_BloodPresence", -- T
                    "Interface\\Icons\\Spell_Deathknight_FrostPresence",
                    "Interface\\Icons\\Spell_Deathknight_UnholyPresence",
                },
                PALADIN = {
                    "Interface\\Icons\\Spell_Holy_HolyBolt",     -- N
                    "Interface\\Icons\\Spell_Holy_DevotionAura", -- T
                    "Interface\\Icons\\Spell_Holy_AuraOfLight",
                },
                WARRIOR = {
                    "Interface\\Icons\\ability_warrior_savageblow",
                    "Interface\\Icons\\ability_warrior_innerrage",
                    "Interface\\Icons\\ability_warrior_defensivestance", -- T
                },
                EVOKER = {                                               -- 唤魔师
                    "Interface\\Icons\\ability_evoker_powerswell",
                    "Interface\\Icons\\ability_evoker_emeraldblossom",
                    "Interface\\Icons\\ability_evoker_reversion_green",
                },
                SHAMAN = {
                    "Interface\\Icons\\spell_nature_lightning",
                    "Interface\\Icons\\spell_nature_lightningshield",
                    "Interface\\Icons\\Spell_Nature_HealingWaveGreater", -- N
                },
                HUNTER = {
                    "Interface\\Icons\\Ability_Hunter_BeastTaming",
                    "Interface\\Icons\\Ability_Marksmanship",
                    "Interface\\Icons\\Ability_Hunter_SwiftStrike",
                },
                DEMONHUNTER = {
                    "Interface\\Icons\\ability_demonhunter_specdps",
                    "Interface\\Icons\\Ability_DemonHunter_SpecTank",
                    "Interface\\Icons\\classicon_demonhunter_void",
                },
                MONK = {
                    "Interface/Icons/spell_monk_brewmaster_spec", -- 酒仙
                    "Interface/Icons/spell_monk_mistweaver_spec", -- 织雾
                    "Interface/Icons/spell_monk_windwalker_spec", -- 踏风
                },
                ROGUE = {
                    "Interface\\Icons\\ability_rogue_eviscerate",
                    "Interface\\Icons\\ability_backstab",
                    "Interface\\Icons\\ability_stealth",
                },
                MAGE = {
                    "Interface\\Icons\\inv_misc_rune_03",
                    "Interface\\Icons\\spell_fire_firebolt02",
                    "Interface\\Icons\\spell_frost_frostbolt02",
                },
                WARLOCK = {
                    "Interface\\Icons\\spell_shadow_deathcoil",
                    "Interface\\Icons\\spell_shadow_metamorphosis",
                    "Interface\\Icons\\spell_shadow_rainoffire",
                },
                PRIEST = {
                    "Interface\\Icons\\spell_holy_wordfortitude",  -- N
                    "Interface\\Icons\\spell_holy_guardianspirit", -- N
                    "Interface\\Icons\\spell_shadow_shadowwordpain",
                },
            }
            if BG.verOver4 then
                BG.talentIcon.DRUID = {
                    "Interface\\Icons\\spell_nature_starfall",     -- 鸟
                    "Interface\\Icons\\ability_druid_catform",     -- 猫
                    "Interface\\Icons\\ability_racial_bearform",   -- 熊
                    "Interface\\Icons\\Spell_Nature_HealingTouch", -- N
                }
            else
                BG.talentIcon.DRUID = {
                    "Interface\\Icons\\spell_nature_starfall",
                    "Interface\\Icons\\ability_racial_bearform",
                    "Interface\\Icons\\Spell_Nature_HealingTouch", -- N
                }
            end
        end
    end

    -- 修正数据
    local function Fix(FB, insertAt, shiftTrades)
        local last = ns.Maxb[FB] + 2 -- 最后一格：总览

        local function Shift(record, lastBoss)
            for b = lastBoss or last, insertAt + 1, -1 do
                record["boss" .. b] = BG.Copy(record["boss" .. (b - 1)] or {})
            end
            record["boss" .. insertAt] = {}
            if shiftTrades and not lastBoss then
                for _, group in ipairs(record.tradeTbl or {}) do
                    for _, entry in ipairs(group) do
                        if entry.b and entry.b >= insertAt then entry.b = entry.b + 1 end
                    end
                end
            end
        end

        Shift(BiaoGe[FB])
        for _, history in pairs(BiaoGe.History[FB]) do
            Shift(history)
        end
        -- 心愿清单只移动到杂项，不包含罚款、支出和总览。
        for _, realm in pairs(BiaoGe.Hope) do
            for _, player in pairs(realm) do
                if player[FB] then
                    for n = 1, ns.HopeMaxn[FB] do
                        local wishes = player[FB]["nandu" .. n]
                        if wishes then
                            Shift(wishes, ns.Maxb[FB] - 1)
                        end
                    end
                end
            end
        end
    end

    -- 缩减格子时，在一次性迁移标记内调用。若新增了首领，先用 Fix 调整编号。
    -- oldRows 按调整后的编号填写旧行数，只需列出缩减的首领和杂项。
    local function MigrateRows(FB, oldRows)
        local misc = ns.Maxb[FB] - 1
        local function MoveOverflow(record)
            local occupied = {}
            for b = 1, misc do
                if oldRows[b] or b == misc then
                    occupied[b] = {}
                    for key, value in pairs(record["boss" .. b] or {}) do
                        local row = type(key) == "string" and key:match("(%d+)$")
                        if row and value ~= "" and value ~= false then
                            occupied[b][tonumber(row)] = true
                        end
                    end
                end
            end
            local function FindEmpty(b)
                for i = 1, BG.GetMaxi(FB, b) do
                    if not occupied[b][i] then return i end
                end
            end
            for b = 1, misc do
                local boss = record["boss" .. b]
                for i = BG.GetMaxi(FB, b) + 1, oldRows[b] or 0 do
                    if occupied[b][i] then
                        -- 优先补本首领的空行，再放杂项。都满时保留原行。
                        local target, dest = b, FindEmpty(b)
                        if not dest then target, dest = misc, FindEmpty(misc) end
                        if dest then
                            local to = record["boss" .. target] or {}
                            record["boss" .. target] = to
                            local fields = {}
                            for key, value in pairs(boss) do
                                if type(key) == "string" then
                                    local field, row = key:match("^(.-)(%d+)$")
                                    if tonumber(row) == i then
                                        fields[field] = value
                                        boss[key] = nil
                                    end
                                end
                            end
                            for field, value in pairs(fields) do to[field .. dest] = value end
                            occupied[target][dest] = true
                            for _, group in ipairs(record.tradeTbl or {}) do
                                for _, entry in ipairs(group) do
                                    if entry.b == b and entry.i == i then
                                        entry.b, entry.i = target, dest
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        MoveOverflow(BiaoGe[FB])
        for _, history in pairs(BiaoGe.History[FB]) do MoveOverflow(history) end
    end

    local flags = BiaoGe.options.SearchHistory
    if BG.IsRetail then
        if not flags['VS' .. 260619] then
            flags['VS' .. 260619] = true
            Fix("VS", 10)
        end
        if not flags['VA' .. 261001] then
            flags['VA' .. 261001] = true
            Fix("VA", 9)
        end
        if not flags['VA' .. 261015] then
            Fix("VA", 10)
            flags['VA' .. 261015] = true
        end
    elseif BG.IsForever then
        if not flags.BDforever261217 then
            Fix("BDforever", 9, true)
            flags.BDforever261217 = true
        end
        if not flags.ForeverOverflow261220 then
            MigrateRows("UBRSforever", { [6] = 33 })
            MigrateRows("BDforever", { 6, 6, 6, 6, 6, 6, 6 })
            MigrateRows("HSforever", { [5] = 5, [6] = 5, [7] = 5, [10] = 5, [11] = 5, [14] = 14 })
            flags.ForeverOverflow261220 = true
        end
    elseif BG.IsTitan then
        if not flags.KZtitan261210 then
            Fix("KZtitan", 2, not flags.KZtitanOverflow261210)
            flags.KZtitan261210 = true
        end
        if not flags.KZtitanOverflow261210 then
            -- 插入黯血王子后，新首领没有旧行。
            MigrateRows("KZtitan", { 4, 0, 4, 4, 4, 5, 4, 4, 4, 4, 5, 4, 4, 6, 6 })
            flags.KZtitanOverflow261210 = true
        end
    end


    -- 删除旧表格数据
    do
        if BG.IsMOP or BG.IsTitan then
            for i, FB in ipairs({
                "NAXX", "ULD", "TOC", "ICC",
                "BOT", "FL", "DS",
            }) do
                BiaoGe[FB] = nil
                BiaoGe.History[FB] = nil
                BiaoGe.HistoryList[FB] = nil
            end
        end
    end

    -- 默认字体
    do
        local l = GetLocale()
        local default, list
        if (l == "koKR") then
            default = "2002.TTF"
        elseif (l == "zhCN") then
            default = "ARKai_T.ttf"
            list = {
                "ARKai_T.ttf",
                "ARKai_C.ttf",
                "ARHei.ttf",
                -- "ARIALN.ttf",
                -- "FRIZQT__.ttf",
            }
        elseif (l == "zhTW") then
            default = "blei00d.TTF"
            list = {
                "bLEI00D.ttf",
                "bHEI00M.ttf",
                "bHEI01B.ttf",
                "bKAI00M.ttf",
            }
        elseif (l == "ruRU") then
            default = "FRIZQT___CYR.TTF"
        else
            default = "FRIZQT__.TTF"
            list = {
                "FRIZQT__.TTF",
                "2002.TTF",
                "2002B.TTF",
                "ARHei.TTF",
                "ARKai_C.TTF",
                "ARKai_T.TTF",
                "ARIALN.TTF",
                "K_Pagetext.TTF",
                "MORPHEUS_CYR.TTF",
                "NIM_____.ttf",
                "SKURRI_CYR.TTF",
            }
        end
        BiaoGe.font = BiaoGe.font or default

        local t = UIParent:CreateFontString()
        t:SetFont(format("Fonts\\%s", BiaoGe.font), 15, "OUTLINE")
        t:Hide()
        if not t:GetFont() then
            BiaoGe.font = default
        end
        BIAOGE_TEXT_FONT = format("Fonts\\%s", BiaoGe.font)

        if list then
            for i = #list, 1, -1 do
                local t = UIParent:CreateFontString()
                t:SetFont(format("Fonts\\%s", list[i]), 15, "OUTLINE")
                t:Hide()
                if not t:GetFont() then
                    tremove(list, i)
                end
            end
        end
        BG.fontList = list

        local name = "editFontSize"
        BiaoGe.options[name] = BiaoGe.options[name] or 14
        function BiaoGe_InputBoxTemplate_OnLoad(self)
            self:SetFont(BIAOGE_TEXT_FONT, BiaoGe.options[name], "OUTLINE")
        end
    end

    -- 自定义字体
    do
        local function CreateMyFont(color, size, H)
            local cff
            if color == "Blue" then
                cff = "00BFFF"
            elseif color == "Green" then
                cff = "00FF00"
            elseif color == "Green2" then
                cff = "40c040"
            elseif color == "Red" then
                cff = "FF0000"
            elseif color == "Fen" then
                cff = "FF69B4"
            elseif color == "Gold" then
                cff = "FFD100"
            elseif color == "Yellow" then
                cff = "FFFF00"
            elseif color == "White" then
                cff = "FFFFFF"
            elseif color == "Dis" then
                cff = "808080"
            end
            BG["Font" .. color .. size] = CreateFont("BG.Font" .. color .. size)
            BG["Font" .. color .. size]:SetTextColor(RGB(cff))
            BG["Font" .. color .. size]:SetFont(BIAOGE_TEXT_FONT, size, "OUTLINE")
        end

        CreateMyFont("Blue", 13)
        CreateMyFont("Blue", 15)

        CreateMyFont("Green", 13)
        CreateMyFont("Green", 15)
        CreateMyFont("Green", 25)

        CreateMyFont("Green2", 15)

        CreateMyFont("Gold", 13)
        CreateMyFont("Gold", 15)

        CreateMyFont("Yellow", 13)
        CreateMyFont("Yellow", 15)

        CreateMyFont("Red", 13)
        CreateMyFont("Red", 15)

        CreateMyFont("Fen", 15)

        CreateMyFont("White", 13)
        CreateMyFont("White", 14)
        CreateMyFont("White", 15)
        CreateMyFont("White", 18)
        CreateMyFont("White", 25)

        CreateMyFont("Dis", 13)
        CreateMyFont("Dis", 15)
    end
end)

BG.Init2(function()
    local BGLiteAddons = {}
    for i = 1, C_AddOns.GetNumAddOns() do
        local addonName = C_AddOns.GetAddOnInfo(i)
        if addonName and IsAddOnLoaded(addonName) and (addonName:find("BGLite", 1, true) or addonName:find("BGNext", 1, true)) then
            tinsert(BGLiteAddons, addonName)
        end
    end
    local function OnAccept()
        if IsAddOnLoaded("BiaoGe") then
            C_AddOns.DisableAddOn("BiaoGe")
        end
        for i, addonName in ipairs(BGLiteAddons) do
            C_AddOns.DisableAddOn(addonName)
        end
        ReloadUI()
    end
    if IsAddOnLoaded("BiaoGe") then
        StaticPopupDialogs["BiaoGeIsLoaded"] = {
            text = L["%s插件提醒：你已安装最新版BiaoGeX插件，需要禁用BiaoGe插件，否则会造成冲突！"]:format(AddonName),
            button1 = L["禁用"],
            OnAccept = OnAccept,
            whileDead = true,
            showAlert = true,
        }
        StaticPopup_Show("BiaoGeIsLoaded")
    elseif #BGLiteAddons ~= 0 then
        StaticPopupDialogs["BiaoGeBGLiteIsLoaded"] = {
            text = L["%s插件提醒：检测到已加载BGLite系列插件，需点击禁用按钮，否则会造成冲突！\n\n无需担心禁用后不能使用表格拍卖，因为使用的是同一套拍卖协议。"]:format(AddonName),
            button1 = L["禁用"],
            OnAccept = OnAccept,
            whileDead = true,
            showAlert = true,
        }
        StaticPopup_Show("BiaoGeBGLiteIsLoaded")
    end

    if BG.hasHolidayLoot then
        BG.After(1, function()
            ToggleCalendar()
            Calendar_Hide()
        end)
    end

    if BG.IsWLK_80 then
        if BG.IsTBCFB(BG.FB1) and not ns.canShowTBC then
            BG.ClickFBbutton("ICC")
        end
        if not ns.canShowTBC then
            BG.TabButtonsFB_TBC:Hide()
            BG.TabButtonsFB_TBC:SetParent(nil)
            BG.TabButtonsFB_TBC = nil
        end
    end
end)
