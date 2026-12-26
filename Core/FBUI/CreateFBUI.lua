local _, ns = ...
if BG.IsBlackListPlayer then return end

local Size = ns.Size
local RGB = ns.RGB
local GetClassRGB = ns.GetClassRGB
local SetClassCFF = ns.SetClassCFF
local Classpx = ns.Classpx
local Trade = ns.Trade
local Maxt = ns.Maxt
local Maxb = ns.Maxb
local BossNum = ns.BossNum

local pt = print

local function GetFrameName(type)
    if type == "FB" then
        return "Frame"
    elseif type == "History" then
        return "HistoryFrame"
    elseif type == "Receive" then
        return "ReceiveFrame"
    end
end

-- 滚动框
local function CreateTableScroll(parent, width, height)
    local scroll = CreateFrame("ScrollFrame", nil, parent, BG.scrollTemplate)
    scroll:SetSize(width, height)
    BG.CreateSrollBarBackdrop(scroll.ScrollBar)
    BG.HookScrollBarShowOrHide(scroll)

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(1, 1)
    child.owner = scroll
    scroll:SetScrollChild(child)
    return child
end

function BG.CreateFBScrollFrame(frameName, FB, bossNum)
    local _, b = BG.GetBossNumInfo(FB, bossNum)
    local pointFrame, pointX, pointY
    if b == 1 then
        if BG.zaxiang[FB] and bossNum == Maxb[FB] then
            pointFrame = BG[frameName][FB]["boss" .. bossNum - 1]["zhuangbei" .. BG.GetMaxi(FB, bossNum - 1, true)]
            pointX, pointY = -5, BG.GetFBHeightOffset(FB)
        else
            pointFrame = BG[frameName].p["preWidget" .. 0]
            pointX, pointY = -5, -3
        end
    elseif BG[frameName .. FB]["scrollFrame" .. bossNum - 1] then
        pointFrame = BG[frameName .. FB]["scrollFrame" .. bossNum - 1].owner
        pointX, pointY = 0, BG.GetFBHeightOffset(FB) + 2
    else
        pointFrame = BG[frameName][FB]["boss" .. bossNum - 1]["zhuangbei" .. BG.GetMaxi(FB, bossNum - 1, true)]
        pointX, pointY = -5, BG.GetFBHeightOffset(FB)
    end

    local parent = BG[frameName .. FB]
    local child = CreateTableScroll(parent, 350, BG.GetMaxi(FB, bossNum, true) * (20 + .1))
    child.owner:SetPoint("TOPLEFT", pointFrame, "BOTTOMLEFT", pointX, pointY)
    BG[frameName .. FB]["scrollFrame" .. bossNum] = child
    if bossNum == Maxb[FB] + 2 then
        child.owner.ScrollBar:Hide()
    end
end

local function CreateRow(type, FB, t, b, bb, i, ii, scroll)
    BG[type .. "ZhuangBeiUI"](FB, t, b, bb, i, ii, scroll)
    BG[type .. "MaiJiaUI"](FB, t, b, bb, i, ii)
    BG[type .. "JinEUI"](FB, t, b, bb, i, ii)
    BG[type .. "DiSeUI"](FB, t, b, bb, i, ii)
end

function BG.CreateFBUI(FB, type)
    if BG[FB .. type .. "IsRoadUI"] then return end
    BG[FB .. type .. "IsRoadUI"] = true

    -- 正常格子
    for t = 1, Maxt[FB] do
        BG[type .. "TitleUI"](FB, t)
        local _, bb = BossNum(FB, 0, t)
        for b = 1, bb do
            if BossNum(FB, b, t) > Maxb[FB] - 1 then
                break
            end
            local ii = BG.GetMaxi(FB, BossNum(FB, b, t))
            for i = 1, ii do
                CreateRow(type, FB, t, b, bb, i, ii)
            end
            BG.BossNameUI(FB, t, b, bb, nil, ii, GetFrameName(type))
        end
    end

    -- 滚动框
    for bossNum = Maxb[FB], Maxb[FB] + 2 do
        BG.CreateFBScrollFrame(GetFrameName(type), FB, bossNum)
        local t, b = BG.GetBossNumInfo(FB, bossNum)
        local ii = BG.GetMaxi(FB, bossNum)
        for i = 1, ii do
            CreateRow(type, FB, t, b, nil, i, ii, BG[GetFrameName(type) .. FB]["scrollFrame" .. bossNum])
        end
        BG.BossNameUI(FB, t, b, nil, nil, nil, GetFrameName(type))
    end

    BG[type .. "ZhiChuZongLanGongZiUI"](FB)
end

-- 对账格子首次使用时从当前账本初始化，之后由主表同步。
function BG.CreateDuiZhangFrame(FB)
    local key = "DuiZhangFrame" .. FB
    if BG[key] then return BG[key] end
    local panel = CreateFrame("Frame", "BG." .. key, BG.DuiZhangMainFrame)
    panel:Hide()
    BG[key] = panel
    local total = 0
    for t = 1, Maxt[FB] do
        local _, bb = BossNum(FB, 0, t)
        for b = 1, bb do
            local boss = BossNum(FB, b, t)
            if boss > Maxb[FB] + 1 then break end
            local ii = boss == Maxb[FB] + 1 and 2 or BG.GetMaxi(FB, boss)
            if boss == Maxb[FB] then
                -- 两侧分别留出装备图标和对账标记的位置。
                local inset = 22
                local width = inset + BG.zhuangbeiWidth + 2 * (5 + 85) + 16
                local child = CreateTableScroll(panel, width, BG.GetMaxi(FB, boss, true) * 20)
                child.leftInset = inset
                child:SetSize(width, ii * 20)
                panel["scrollFrame" .. boss] = child
            end
            for i = 1, ii do
                BG.DuiZhangBiaoTiUI(FB, t, b, bb, i, ii)
                BG.DuiZhangZhuangBeiUI(FB, t, b, bb, i, ii)
                BG.DuiZhangMyJinEUI(FB, t, b, bb, i, ii)
                BG.DuiZhangOtherJinEUI(FB, t, b, bb, i, ii)
                BG.DuiZhangDiSeUI(FB, t, b, bb, i, ii)
                if boss < Maxb[FB] then
                    total = total + (tonumber(BiaoGe[FB]["boss" .. boss]["jine" .. i]) or 0)
                end
            end
            BG.BossNameUI(FB, t, b, bb, nil, ii, "DuiZhangFrame")
        end
    end
    if total ~= 0 then
        BG.DuiZhangFrame[FB]["boss" .. Maxb[FB] + 1].myjine1:SetText(total)
    end
    return panel
end
