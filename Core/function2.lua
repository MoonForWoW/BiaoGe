local _, ns = ...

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
local BossNum = ns.BossNum

local Maxb = ns.Maxb
local HopeMaxn = ns.HopeMaxn
local HopeMaxb = ns.HopeMaxb
local HopeMaxi = ns.HopeMaxi

local pt = print
local RealmID = BG.realmID

------------------过滤装备------------------
do
    local alpha_ban = 0.4
    local alpha_yes = 1
    local ITEM_SOCKET_BONUS = ITEM_SOCKET_BONUS:gsub("%%s", "(.+)")                     -- 镶孔奖励：%s
    local ITEM_MOD_FERAL_ATTACK_POWER = ITEM_MOD_FERAL_ATTACK_POWER:gsub("%%s", "(.+)") -- 在猎豹、熊等等攻击强度提高%s点
    local ITEM_LIMIT_CATEGORY_MULTIPLE = ITEM_LIMIT_CATEGORY_MULTIPLE:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    local attribute = {
        ITEM_MOD_STRENGTH_SHORT = "^%+%C-" .. ITEM_MOD_STRENGTH_SHORT,
        ITEM_MOD_AGILITY_SHORT = "^%+%C-" .. ITEM_MOD_AGILITY_SHORT,
        ITEM_MOD_INTELLECT_SHORT = "^%+%C-" .. ITEM_MOD_INTELLECT_SHORT,
    }
    local db
    BG.Init(function() db = BiaoGe.FilterClassItemDB[RealmID][BG.myName] end)
    function BG.Tooltip_SetItemByID(itemID)
        BiaoGeTooltip:SetOwner(UIParent, "ANCHOR_NONE")
        BiaoGeTooltip:ClearLines()
        if type(itemID) == "string" then
            BiaoGeTooltip:SetHyperlink(itemID)
        else
            BiaoGeTooltip:SetItemByID(itemID)
        end
    end

    local function ReadTooltip(itemID)
        BG.Tooltip_SetItemByID(itemID)
        local tbl = {}
        local stats = BG.IsRetail and {}
        for ii = 2, BiaoGeTooltip:NumLines() do
            local leftText = _G["BiaoGeTooltipTextLeft" .. ii]
            local text = leftText and leftText:GetText()
            if text and text ~= "" then
                if stats then
                    for name, ab in pairs(attribute) do
                        if text:find(ab) then
                            stats[name] = true
                        end
                    end
                end
                text = text:gsub("每5秒恢复%d+点法力值", "每5秒回复%d+点法力值")
                if not text:find(WARDROBE_SETS) and
                    not text:find(ITEM_SOCKET_BONUS) and
                    not text:find(ITEM_MOD_FERAL_ATTACK_POWER) and
                    not text:find(ITEM_LIMIT_CATEGORY_MULTIPLE)
                then
                    tinsert(tbl, text)
                end
            end
        end
        return table.concat(tbl, "\n"), stats
    end

    function BG.GetTooltipTextLeftAll(itemID)
        return (ReadTooltip(itemID))
    end

    local function FilterArmor(typeID, EquipLoc, subclassID)
        local num = db.chooseID
        if not num then return end
        if typeID == 4 and EquipLoc ~= "INVTYPE_CLOAK" then
            for id, v in pairs(db[num].Armor) do
                if subclassID == tonumber(id) then
                    if subclassID == 0 then
                        if EquipLoc == "INVTYPE_HOLDABLE" then
                            return true
                        end
                    else
                        return true
                    end
                end
            end
        end
    end
    local function FilterWeapon(typeID, EquipLoc, subclassID)
        local num = db.chooseID
        if not num then return end
        if typeID == 2 then
            for id, v in pairs(db[num].Weapon) do
                if subclassID == tonumber(id) then
                    return true
                end
            end
        end
    end
    local function GetDBShuXingInfo(name, text)
        local tbl = BG.FilterClassItemDB.ShuXing_filter[name]
        if tbl and (not tbl.precheck or tbl.precheck(text)) then
            return tbl.value, tbl.nothave
        end
    end
    local function MatchesAffix(text, patterns)
        for _, pattern in ipairs(patterns) do
            if strfind(text, pattern) then return true end
        end
        return false
    end
    local function FilterShuXing(TooltipText)
        local num = db.chooseID
        if not num then return end
        for name in pairs(db[num].ShuXing) do
            local localTextTbl, nothave = GetDBShuXingInfo(name, TooltipText)
            if localTextTbl and MatchesAffix(TooltipText, localTextTbl) then
                if not nothave or not MatchesAffix(TooltipText, nothave) then
                    return true
                end
                -- 例如精准描述中的“招架”只排除本行，其他词缀仍需判断。
                for line in TooltipText:gmatch("[^\n]+") do
                    if MatchesAffix(line, localTextTbl) and not MatchesAffix(line, nothave) then
                        return true
                    end
                end
            end
        end
    end
    local function FilterCLASS(TooltipText)
        local num = db.chooseID
        if not num then return end
        if strfind(TooltipText, CLASS) then
            for id, v in pairs(db[num].Class) do
                if id == "过滤职业限定" then
                    local c = UnitClass("player")
                    if not strfind(TooltipText, c) then
                        return true
                    end
                end
            end
        end
    end
    local function FilterBnetAccount(TooltipText)
        local num = db.chooseID
        if not num then return end
        for id in pairs(db[num].BnetAccount) do
            if id == "忽略战网绑定" then
                if strfind(TooltipText, ITEM_BIND_TO_BNETACCOUNT) then
                    return true
                end
            end
        end
    end
    local function FilterTANK(TooltipText, typeID, EquipLoc)
        if not BG.FilterClassItem_Default.TankKey then return end
        local num = db.chooseID
        if not num then return end
        if typeID == 4 and EquipLoc ~= "INVTYPE_TRINKET" and EquipLoc ~= "INVTYPE_RELIC" then
            for id, v in pairs(db[num].Tank) do
                if id == "过滤坦克" then
                    local tank
                    for key, value in pairs(BG.FilterClassItem_Default.TankKey) do
                        tank = strfind(TooltipText, value)
                        if tank then
                            break
                        end
                    end
                    if not tank then
                        return true
                    end
                end
            end
        end
    end
    local function FilterAttribute(stats)
        local num = db.chooseID
        if not num then return end
        if not next(db[num].MainAttribute) then
            return false
        end
        if stats and next(stats) then
            for id, v in pairs(db[num].MainAttribute) do
                if stats[BG.FilterClassItemDB.MainAttribute_filter[id]] then
                    return false
                end
            end
            return true
        end
    end
    -- ITEM_BIND_TO_BNETACCOUNT
    function BG.FilterAll(link, typeID, EquipLoc, subclassID, tooltipText, stats)
        if typeID == 9 then return false end
        local TooltipText = tooltipText
        if not TooltipText then TooltipText, stats = ReadTooltip(link) end
        if FilterBnetAccount(TooltipText) then return false end
        if FilterArmor(typeID, EquipLoc, subclassID) then
            return true
        end
        if FilterWeapon(typeID, EquipLoc, subclassID) then
            return true
        end
        if FilterShuXing(TooltipText) then
            return true
        end
        if FilterCLASS(TooltipText) then
            return true
        end
        if FilterTANK(TooltipText, typeID, EquipLoc) then
            return true
        end
        if BG.FilterClassItemDB.MainAttribute then
            if FilterAttribute(stats) then
                return true
            end
        end
    end

    -- 以完整链接共享提示文本。只淘汰已完成的记录，避免批量加载时丢失待刷新的格子。
    local filterCache, pageVersion, completed = {}, {}, {}
    local version, cursor = 1, 0
    local function GetEntry(link, item)
        local entry = filterCache[link]
        if not entry then
            entry = { link = link }
            filterCache[link] = entry
        end
        if item then
            entry.typeID, entry.equipLoc, entry.subclassID = item.typeID, item.EquipLoc, item.subclassID
        end
        return entry
    end

    local function GetFilterAlpha(entry)
        if not db.chooseID then return alpha_yes end
        if entry.version == version then return entry.alpha end
        local link = entry.link
        if not entry.typeID then
            local _, _, _, equipLoc, _, typeID, subclassID = GetItemInfoInstant(link)
            if not typeID then return alpha_yes end
            entry.typeID, entry.equipLoc, entry.subclassID = typeID, equipLoc, subclassID
        end
        local filtered = BG.FilterAll(link, entry.typeID, entry.equipLoc, entry.subclassID, entry.text, entry.stats)
        entry.alpha = filtered and alpha_ban or alpha_yes
        entry.version = version
        return entry.alpha
    end

    local function UpdateButtons(entry, done)
        if not entry.buttons then return end
        local alpha = GetFilterAlpha(entry)
        for button in pairs(entry.buttons) do
            if button.pendingFilter == entry then
                if done then button.pendingFilter = nil end
                if not button.filterLinkIdentity or button.filterLink == entry.link then
                    button:SetAlpha(alpha)
                end
            end
        end
        if done then entry.buttons = nil end
    end

    -- 不依赖特定版本的 Tooltip 事件。每种延迟独立排队，避免重试阻塞新任务。
    local worker = CreateFrame("Frame")
    worker:Hide()
    local warm, check, retry, timeout = { delay = 0 }, { delay = 0.5 }, { delay = 1 }, { delay = 3 }
    local function Enqueue(queue, entry)
        queue.last = (queue.last or 0) + 1
        queue[queue.last] = { entry = entry, due = GetTime() + queue.delay }
        worker:Show()
    end
    local function Pop(queue, now)
        local i = queue.first or 1
        local task = queue[i]
        if not task or task.due > now then return end
        queue[i] = nil
        if i == queue.last then
            queue.first, queue.last = nil, nil
        else
            queue.first = i + 1
        end
        return task.entry
    end

    local function ReadFirst(entry)
        if entry.text then return end
        entry.text, entry.stats = ReadTooltip(entry.link)
        Enqueue(check, entry)
        UpdateButtons(entry, false)
    end

    local function IsMissing(text)
        return text == "" or (RETRIEVING_ITEM_INFO and text:find(RETRIEVING_ITEM_INFO, 1, true))
    end

    local function Recheck(entry, final)
        local text, stats = ReadTooltip(entry.link)
        local missing, wasMissing = IsMissing(text), IsMissing(entry.text)
        if not missing and (text ~= entry.text or stats) then
            local oldAlpha = entry.alpha
            entry.text, entry.stats, entry.version = text, stats, nil
            if entry.onChange and oldAlpha ~= GetFilterAlpha(entry) then
                entry.onChange(entry.scan)
            end
        end
        if not final and (missing or wasMissing) then
            UpdateButtons(entry, false)
            Enqueue(retry, entry)
            return
        end
        if missing and entry.onChange then BG.itemLibNeedUpdate = true end
        entry.onChange, entry.scan = nil, nil
        -- 仍在等加载回调时保留失败格子的关联，页面重刷或格子复用会替换 pendingFilter。
        UpdateButtons(entry, not missing or not entry.loading)
        if missing then
            entry.failed = true
            filterCache[entry.link] = nil
            -- 下次打开页面时允许重试，不让整页版本号跳过本次失败的格子。
            pageVersion = {}
            return
        end
        entry.done = true
        cursor = cursor % 1024 + 1
        local old = completed[cursor]
        if old then filterCache[old.link] = nil end
        completed[cursor] = entry
    end

    -- 部分怀旧服加载失败时不会调用 ContinueOnItemLoad 的回调。
    -- 超时后主动读取，最终失败后迟到的回调使用当前缓存，避免覆盖新一轮读取。
    local function OnFilterItemLoaded(entry)
        if not entry.loading then return end
        entry.loading = nil
        if not entry.failed then return ReadFirst(entry) end
        for button in pairs(entry.buttons) do
            if button.pendingFilter == entry then
                button.pendingFilter = nil
                if not button.filterLinkIdentity or button.filterLink == entry.link then
                    ReadFirst(GetEntry(entry.link))
                    BG.UpdateFilter(button, entry.link)
                end
            end
        end
        entry.buttons = nil
    end

    warm.run, timeout.run = ReadFirst, ReadFirst
    check.run = Recheck
    retry.run = function(entry) Recheck(entry, true) end
    local queues = { retry, check, timeout, warm }
    worker:SetScript("OnUpdate", function(self)
        local deadline, now = debugprofilestop() + 1, GetTime()
        for i = 1, 10 do
            local found
            for _, queue in ipairs(queues) do
                local entry = Pop(queue, now)
                if entry then
                    queue.run(entry)
                    found = true
                    break
                end
            end
            if not found or debugprofilestop() >= deadline then break end
        end
        if not warm.last and not check.last and not retry.last and not timeout.last then self:Hide() end
    end)

    -- 装备库已等过物品加载。预读分帧执行，筛选先到时直接读取，不阻塞列表。
    function BG.PreloadFilterTooltip(item)
        if not db.chooseID or filterCache[item.link] then return end
        Enqueue(warm, GetEntry(item.link, item))
    end

    function BG.FilterLoadedItem(item, scan, onChange)
        local entry = GetEntry(item.link, item)
        ReadFirst(entry)
        if not entry.done then entry.scan, entry.onChange = scan, onChange end
        return GetFilterAlpha(entry) == alpha_ban
    end

    function BG.UpdateFilter(bt, link)
        link = link or bt:GetText()
        if bt.filterLinkIdentity and bt.filterLink ~= link then return end
        bt.pendingFilter = nil
        if not db.chooseID or not link or link == "" or not GetItemID(link) then
            if bt:GetAlpha() ~= alpha_yes then bt:SetAlpha(alpha_yes) end
            return
        end

        local entry = GetEntry(link)
        if not entry.done then
            entry.buttons = entry.buttons or setmetatable({}, { __mode = "k" })
            entry.buttons[bt] = true
            bt.pendingFilter = entry
        end
        if entry.text then
            bt:SetAlpha(GetFilterAlpha(entry))
        elseif entry.typeID then
            ReadFirst(entry)
        elseif not entry.loading then
            entry.loading = true
            BG.OnItemLoad(link):ContinueOnItemLoad(function()
                OnFilterItemLoaded(entry)
            end)
            if not entry.text then Enqueue(timeout, entry) end
        end
    end

    -- 单格内容变化时已有 UpdateFilter，整页仅在首次显示或方案变化后刷新。
    function BG.RefreshPageFilter(page)
        local FB = BG.FB1
        if not page or pageVersion[page] == version then return end
        if page == BG.HopeFrame[FB] then
            for n = 1, HopeMaxn[FB] do
                local difficulty = page["nandu" .. n]
                for b = 1, HopeMaxb[FB] do
                    local boss = difficulty["boss" .. b]
                    for i = 1, HopeMaxi do
                        local bt = boss["zhuangbei" .. i]
                        if bt then BG.UpdateFilter(bt) end
                    end
                end
            end
        elseif page == BG.ItemLibMainFrame.Hope then
            for _, bt in pairs(page) do
                if type(bt) == "table" and bt.EquipLoc then
                    BG.UpdateFilter(bt)
                end
            end
        else
            for b = 1, Maxb[FB] do
                local boss = page["boss" .. b]
                for i = 1, BG.GetMaxi(FB, b) do
                    local bt = boss["zhuangbei" .. i]
                    if bt then BG.UpdateFilter(bt) end
                end
            end
        end
        pageVersion[page] = version
    end

    function BG.UpdateAllFilter(settingsChanged)
        if settingsChanged then version = version + 1 end
        local FB = BG.FB1
        if BG.FBMainFrame:IsVisible() then BG.RefreshPageFilter(BG.Frame[FB]) end
        if BG.HistoryMainFrame:IsVisible() then BG.RefreshPageFilter(BG.HistoryFrame[FB]) end
        if BG.HopeMainFrame:IsVisible() then BG.RefreshPageFilter(BG.HopeFrame[FB]) end
        if BG.ItemLibMainFrame:IsVisible() then BG.RefreshPageFilter(BG.ItemLibMainFrame.Hope) end
        BG.FilterClassItemMainFrame.AddFrame:Hide()
        if not settingsChanged then return end
        if BG.ZhuangbeiList and BG.FrameZhuangbeiList:IsVisible() then
            local i = 1
            while BG.ZhuangbeiList["button" .. i] do
                local bt = BG.ZhuangbeiList["button" .. i]
                BG.UpdateFilter(bt)
                i = i + 1
            end
        end
        -- 装备过期列表
        if BG.itemGuoQiFrame:IsVisible() then
            for i, bt in ipairs(BG.itemGuoQiFrame.buttons) do
                BG.UpdateFilter(bt, bt.link)
            end
        end
        -- 自动拍卖记录
        if BG.auctionLogFrame:IsVisible() then
            for i, bt in ipairs(BG.auctionLogFrame.buttons) do
                BG.UpdateFilter(bt.frame, bt.link)
            end
        end

        if not BG.ItemLibMainFrame:IsVisible() then
            BG.itemLibNeedUpdate = true
        end

        if BGA.Frames then
            for _, f in ipairs(BGA.Frames) do
                f.filter = nil
                if f.player and (f.player == BG.myName or f.player == f.playerID) then
                    BGA.aura_env.SetFrameColor(f, 1)
                else
                    if db.chooseID then
                        local name, link, quality, level, _, _, _, _, EquipLoc, Texture, _, typeID, subclassID, bindType = GetItemInfo(f.itemID)
                        if BG.FilterAll(f.link or link or f.itemID, typeID, EquipLoc, subclassID) then
                            f.filter = true
                            BGA.aura_env.SetFrameColor(f, 2)
                        end
                    end
                    if not f.filter then
                        BGA.aura_env.SetFrameColor(f, 0)
                    end
                end
            end
        end
    end

    -- 拾取通知
    function BG.LootFilterClassItem(link)
        local num = db.chooseID
        if not num then return "" end

        local icon = AddTexture(db[num].Icon)
        local itemID, _, _, EquipLoc, _, typeID, subclassID = GetItemInfoInstant(link)

        if itemID then
            if BG.FilterAll(link, typeID, EquipLoc, subclassID) then
                return ""
            end
        end
        return icon
    end
end

------------------函数：按职业排序------------------
function BG.SortRaidRosterInfo(filter)
    local tbl = filter or {
        "DEATHKNIGHT", -- 死亡骑士,
        "PALADIN",     -- 圣骑士,
        "WARRIOR",     -- 战士,
        "EVOKER",      -- 唤魔师
        "SHAMAN",      -- 萨满祭司,
        "HUNTER",      -- 猎人,
        "DEMONHUNTER", -- 恶魔猎手
        "MONK",        -- 武僧
        "DRUID",       -- 德鲁伊,
        "ROGUE",       -- 潜行者,
        "MAGE",        -- 法师,
        "WARLOCK",     -- 术士,
        "PRIEST",      -- 牧师,
    }

    local newTbl = {}
    if type(BG.raidRosterInfo) == "table" then
        for _, vv in ipairs(tbl) do
            for _, v in ipairs(BG.raidRosterInfo) do
                if v.class == vv then
                    table.insert(newTbl, v)
                end
            end
        end
    end
    return newTbl
end

BG.PaiXuRaidRosterInfo = BG.SortRaidRosterInfo

------------------获取玩家所在的团队框体位置（例如5-2）------------------
function BG.GetRaidPoint()
    local team = {}
    for _, v in pairs(BG.raidRosterInfo) do
        if v.name then
            local name = v.name
            if not team[v.subgroup] then
                team[v.subgroup] = {}
            end
            tinsert(team[v.subgroup], name)
        end
    end

    local point = {}
    for subgroup in pairs(team) do
        for i, name in ipairs(team[subgroup]) do
            point[name] = subgroup .. "-" .. i
        end
    end
    return point
end

------------------函数：装备下拉列表------------------
do
    local renou = BG.LootRenou or {}
    local function CreateLootLog(self)
        if self.hopenandu then return end
        local FB = self.FB
        local b = self.bossnum
        local i = self.i
        local loot = BiaoGe[FB]["boss" .. b]["loot" .. i]
        if not loot then return end
        local isRenou = renou[loot[1] and loot[1].itemID]
        local f = CreateFrame("Frame", nil, BG.FrameZhuangbeiList, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
            edgeSize = 16,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        f:SetBackdropColor(0, 0, 0, .8)
        f:SetPoint("TOPRIGHT", BG.FrameZhuangbeiList, "TOPLEFT", 3, 0)
        f:SetSize(isRenou and 240 or 120, BG.FrameZhuangbeiList:GetHeight())
        f:EnableMouse(true)
        BG.FrameLootLog = f

        local text = f:CreateFontString()
        text:SetPoint("TOP", 0, -10)
        text:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
        text:SetText(L["拾取记录"])

        local w = f:GetWidth() - 15
        local h = f:GetHeight() - 37
        local frame, child = BG.CreateScrollFrame(f, w, h, nil, true)
        frame:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        frame:SetBackdropColor(0, 0, 0, 0)
        frame:SetBackdropBorderColor(.5, .5, .5, .5)
        frame:SetPoint("TOPLEFT", f, 8, -30)
        frame.scroll:SetWidth(frame:GetWidth() - 10)
        child:SetWidth(frame:GetWidth() - 10)
        BG.HookScrollBarShowOrHide(frame.scroll, true)

        local texts = {}
        for _i = #loot, 1, -1 do
            local v = loot[_i]
            local itemID = v.itemID
            local isRenou = renou[itemID]
            local t = child:CreateFontString()
            t:SetFont(BIAOGE_TEXT_FONT, 12, "OUTLINE")
            if #texts == 0 then
                t:SetPoint("TOPLEFT", 0, 0)
            else
                t:SetPoint("TOPLEFT", texts[#texts], "BOTTOMLEFT", 0, -3)
            end
            t:SetHeight(15)
            t:SetTextColor(1, 0.82, 0)
            t:SetText(date("%m-%d %H:%M", v.time))
            t:SetWidth(child:GetWidth())
            t:SetJustifyH("LEFT")
            t:SetWordWrap(false)
            tinsert(texts, t)

            local t = child:CreateFontString()
            t:SetFont(BIAOGE_TEXT_FONT, 12, "OUTLINE")
            t:SetPoint("TOPRIGHT", texts[#texts], "BOTTOMRIGHT", 0, 0)
            t:SetHeight(15)
            t:SetText("x" .. v.count)

            local t = child:CreateFontString()
            t:SetFont(BIAOGE_TEXT_FONT, 13, "OUTLINE")
            t:SetPoint("TOPLEFT", texts[#texts], "BOTTOMLEFT", 0, 0)
            t:SetHeight(15)
            t:SetFormattedText('|cff00ff00%s|r|c%s%s|r', (isRenou and (isRenou .. L['：']) or ''), select(4, GetClassColor(v.class)), v.player)
            tinsert(texts, t)

            local l = child:CreateLine()
            l:SetColorTexture(RGB("808080", 1))
            l:SetStartPoint("TOPLEFT", 0, -1 - #texts * 15 - (#texts / 2 - 1) * 3)
            l:SetEndPoint("TOPRIGHT", 0, -1 - #texts * 15 - (#texts / 2 - 1) * 3)
            l:SetThickness(1)
        end
    end
    local function SetButtonText(self)
        local itemID = self.itemID
        if type(itemID) == "string" then
            itemID = GetItemID(itemID)
        end
        local name, link, quality, level, _, _, _, _, _, Texture, _, typeID, _, bindType = GetItemInfo(self.itemID)
        self.link = link
        if not link then
            local text = name or format(L["%s（数据缺失）"], tostring(itemID or self.itemID))
            self:SetText("|cff808080" .. text .. "|r")
            self:SetCursorPosition(0)
            return
        end

        if not BG.AddHText(BG.FB1, link, itemID, self) then
            self:SetText(link)
        end
        self:SetCursorPosition(0)
        self:SetTextInsets(14, 0, 0, 0)
        -- 装备图标
        self.icon:SetTexture(Texture)
        -- 装绑图标
        BG.BindOnEquip(self, bindType)
        -- 装等
        BG.LevelText(self, level, typeID)
        -- 已拥有图标
        BG.IsHave(self, true)

        local num = BiaoGe.FilterClassItemDB[RealmID][BG.myName].chooseID -- 隐藏
        if num ~= 0 then
            local _, class = UnitClass("player")
            BG.UpdateFilter(self)
        end
    end
    function BG.SetListzhuangbei(self)
        local FB = self.FB
        local bossnum = self.bossnum
        local diffName = BG.diffIDTbl[FB][GetRaidDifficultyID()]
        if self.hopenandu then
            diffName = BG.difficultyTable[FB][self.hopenandu]
        end
        if not diffName then diffName = "N" end
        local loots = BG.Loot[FB][diffName] and BG.Loot[FB][diffName]["boss" .. bossnum]
        if bossnum > Maxb[FB] - 1 then return end
        local isHope = self.hopenandu

        -- 背景框
        local f = CreateFrame("Frame", nil, BG.MainFrame, "BackdropTemplate")
        f:SetFrameLevel(120)
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
            edgeSize = 16,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        f:SetBackdropColor(0, 0, 0, 0.9)
        f:SetPoint("TOPLEFT", self, "BOTTOMLEFT", -9, 2)
        f:EnableMouse(true)
        BG.FrameZhuangbeiList = f
        if not loots or #loots == 0 then
            f:SetWidth(300)
            local text = f:CreateFontString()
            text:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -10)
            text:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
            text:SetWidth(f:GetWidth() - 10)
            text:SetJustifyH("LEFT")
            text:SetText(BG.STC_w1(L["|cff00BFFF由于该BOSS未有具体掉落列表，如果你想手动添加装备，可以使用以下方法：|r\n\n第一种：从背包把装备拖进表格\n\n第二种：先点击一个表格格子，然后SHIFT+点击聊天框/背包装备"]))
            f:SetHeight(text:GetHeight() + 20)
            return
        end

        local MaxI = 10
        -- 根据掉落总数改变按钮数量
        if #loots > MaxI * 2 then
            local a = format("%d", #loots / 2)
            local b = #loots % 2
            MaxI = a + b
        end
        -- 提示文字
        local text = f:CreateFontString()
        text:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 3, 0)
        text:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
        text:SetJustifyH("LEFT")
        if self.hopenandu then
            text:SetText(BG.STC_w1(L["（SHIFT+点击发送装备，CTRL+点击查看该部位的其他可选装备）"]))
        else
            text:SetText(BG.STC_w1(L["（ALT+点击关注装备，SHIFT+点击发送装备，CTRL+点击查看该部位的其他可选装备）"]))
        end
        -- 下拉列表
        BG.ZhuangbeiList = {}
        local frameright
        local framedown
        local btwidth = 230
        local btheight = 20
        for t = 1, 2 do
            for i = 1, MaxI do
                local n = (t - 1) * MaxI + i

                local bt = CreateFrame("EditBox", nil, f, BG.editTemplate)
                bt:SetSize(btwidth, btheight)
                bt:SetFrameLevel(125)
                bt:SetTextInsets(14, 0, 0, 0)
                bt:SetAutoFocus(false)
                bt:Disable()
                bt.owner = self
                bt.itemID = loots[n]
                bt.icon = bt:CreateTexture(nil, 'ARTWORK')
                bt.icon:SetPoint('LEFT', -4, 0)
                bt.icon:SetSize(16, 16)
                if t == 1 and i == 1 then
                    bt:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -5)
                    frameright = bt
                elseif t >= 2 and i == 1 then
                    bt:SetPoint("TOPLEFT", frameright, "TOPRIGHT", 5, 0)
                    frameright = bt
                elseif i > 1 then
                    bt:SetPoint("TOPLEFT", framedown, "BOTTOMLEFT", 0, -2)
                end
                framedown = bt
                BG.ZhuangbeiList["button" .. n] = bt

                bt.ds = bt:CreateTexture()
                bt.ds:SetPoint("TOPLEFT", -4, -2)
                bt.ds:SetPoint("BOTTOMRIGHT", 0, 0)
                bt.ds:SetColorTexture(1, 1, 1, BG.onEnterAlpha)
                bt.ds:Hide()

                if bt.itemID then
                    BG.OnItemLoad(bt.itemID):ContinueOnItemLoad(function()
                        SetButtonText(bt)
                    end)

                    bt:SetScript("OnEnter", function(self)
                        if not self.link then SetButtonText(self) end
                        if self.link then
                            local point
                            if BG.ButtonIsInRight(self) then
                                GameTooltip:SetOwner(self, "ANCHOR_LEFT", 0, 0)
                                point = 'LEFT'
                            else
                                GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 0, 0)
                                point = 'RIGHT'
                            end
                            GameTooltip:ClearLines()
                            GameTooltip:SetHyperlink(self.link)
                            BG.SetZUGSetTooltip(itemID, point)
                            BG.SetHistoryMoney(self.itemID)
                            BG.DressUpLastButton = self
                            if IsControlKeyDown() then
                                SetCursor("Interface/Cursor/Inspect")
                                BG.DressUp()
                            end
                            BG.canShowTrunToItemLibCursor = true
                        end
                        self.ds:Show()
                    end)
                    bt:SetScript("OnLeave", function(self)
                        GameTooltip:Hide()
                        self.ds:Hide()
                        BG.HideHistoryMoney()
                        SetCursor(nil)
                        BG.canShowTrunToItemLibCursor = false
                        if BG.DressUpFrame then
                            BG.DressUpFrame:Hide()
                        end
                        BG.DressUpLastButton = nil
                    end)
                    bt:SetScript("OnMouseDown", function(self, button)
                        if self.link then
                            if BG.IsSetBestPriceKeyDown(button == "RightButton") then
                                BG.SetBestPrice(self.link, self)
                            elseif IsShiftKeyDown() then
                                BG.InsertLink(self.link, true)
                            elseif IsControlKeyDown() then
                                BG.GoToItemLib(self)
                            elseif IsAltKeyDown() then
                                if BG.IsML then -- 开始拍卖
                                    local link = self.link
                                    self.owner:ClearFocus()
                                    BG.StartAuction(link, self, nil, nil, button == "RightButton")
                                else
                                    if not self.owner.hopenandu then
                                        BiaoGe[FB]["boss" .. self.owner.bossnum]["guanzhu" .. self.owner.i] = true
                                        BG.Frame[FB]["boss" .. self.owner.bossnum]["guanzhu" .. self.owner.i]:Show()
                                    end
                                    self.owner:SetText(self.link)
                                    self.owner:ClearFocus()
                                    BG.FrameZhuangbeiList:Hide()
                                end
                            else
                                self.owner:SetText(self.link)
                                self.owner:SetCursorPosition(0)
                                self.owner:ClearFocus()
                                if isHope then
                                    BG.SetBiaoGeGuanZhu(itemID)
                                end
                                BG.FrameZhuangbeiList:Hide()
                            end
                        end
                    end)
                end
            end
        end
        f:SetSize(btwidth * 2 + 10 + 10, (btheight + 2) * MaxI + 5 + 3)
        text:SetWidth(f:GetWidth())

        CreateLootLog(self)
    end
end

------------------创建：装绑图标------------------
function BG.BindOnEquip(bt, bindType, height)
    if not bt.bindingTex then
        local f = CreateFrame("Frame", nil, bt)
        f:SetSize(20, height or 20)
        f:SetPoint("RIGHT", 3, 0)
        local tex = f:CreateTexture()
        tex:SetSize(13, 12)
        tex:SetPoint("CENTER")
        tex:SetTexture("Interface\\FriendsFrame\\StatusIcon-Online")
        bt.bindingTex = f
        f:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:AddLine(L["装绑"], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        BG.GameTooltip_Hide(f)
    end
    if bindType == 2 then
        if bt.GetText then
            if bt:GetText():find("item:") then
                bt.bindingTex:Show()
            else
                bt.bindingTex:Hide()
            end
        else
            bt.bindingTex:Show()
        end
    else
        bt.bindingTex:Hide()
    end
end

------------------创建：装等------------------
function BG.LevelText(bt, level, typeID)
    if not bt.levelText then
        local f = CreateFrame("Frame", nil, bt)
        f:SetPoint("RIGHT", 0, 0)
        f.text = f:CreateFontString()
        f.text:SetFont(BIAOGE_TEXT_FONT, 11, "OUTLINE")
        f.text:SetTextColor(RGB("A9A9A9", 0.8))
        f:SetSize(f.text:GetWidth(), 20)
        bt.levelText = f
    end
    if bt:GetText():find("item:") and (typeID == 2 or typeID == 4) and level then
        bt.levelText.text:ClearAllPoints()
        local x = -1
        if bt.bindingTex and bt.bindingTex:IsVisible() then
            x = -9
        end
        bt.levelText.text:SetPoint("RIGHT", x, 0)
        bt.levelText.text:SetText(level)
        bt.levelText:Show()
    else
        bt.levelText:Hide()
    end
end

------------------创建：已拥有（勾子）------------------
function BG.IsHave(bt, isZhuangbeiList)
    if not bt.isHaveTex then
        local tex = bt:CreateTexture(nil, 'OVERLAY')
        tex:SetSize(28, 28)
        if isZhuangbeiList then
            tex:SetPoint('LEFT', -10, 0)
        else
            tex:SetPoint('RIGHT', bt, 'LEFT', 0, 0)
        end
        tex:SetTexture("interface/raidframe/readycheck-ready")
        bt.isHaveTex = tex
    end

    local itemID = GetItemInfoInstant(bt:GetText())
    if bt:GetText():find("item:") and itemID and BG.GetItemCount(itemID) ~= 0 then
        bt.isHaveTex:Show()
    else
        bt.isHaveTex:Hide()
    end
end

-- 三种标记使用相同的固定字号和描边，只在首次创建或字体变更时测宽。
local markerWidths = {}
local markerFont
local function GetMarkerWidth(label, text, getWidth)
    if markerFont ~= BIAOGE_TEXT_FONT then
        markerFont = BIAOGE_TEXT_FONT
        wipe(markerWidths)
    end
    local width = markerWidths[label]
    if not width then
        width = getWidth(text)
        if width > 0 then markerWidths[label] = width end
    end
    return width
end

------------------创建：已掉落------------------
function BG.LootedText(bt)
    if bt.looted then
        return
    end
    local f = CreateFrame("Frame", nil, bt)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(f)
    bg:SetColorTexture(0, 0, 0, 0.5)
    f:SetPoint("RIGHT", 0, 0)
    f:SetFrameLevel(bt:GetFrameLevel() + 10)
    f:Hide()
    f.text = f:CreateFontString()
    f.text:SetPoint("RIGHT")
    f.text:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    f.text:SetTextColor(RGB(BG.dis))
    f.text:SetText(L["已掉落"])
    local width = GetMarkerWidth("looted", f.text, f.text.GetWidth)
    f:SetSize(width, 15)
    bt.looted = f
end

------------------创建：关注------------------
do
    function BG.CreateGuanZhuButton(bt, _type)
        local FB = bt.FB
        local bossnum = bt.bossnum
        local t = bt.t
        local b = bt.b
        local i = bt.i

        local f = CreateFrame("Frame", nil, bt)
        local bg = f:CreateTexture(nil, "BACKGROUND")
        bg:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -3)
        bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 2)
        bg:SetColorTexture(0, 0, 0, 0.5)
        f:SetSize(20, 20)
        f:SetPoint("RIGHT", bt, "RIGHT", 0, 0)
        f:SetFrameLevel(112)
        f:Hide()
        f.text = f:CreateFontString()
        f.text:SetPoint("CENTER")
        f.text:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        f.text:SetTextColor(RGB(BG.b1))
        f.text:SetText(L["关注"])
        f:SetWidth(GetMarkerWidth("follow", f.text, f.text.GetWrappedWidth))
        if _type == "biaoge" then
            if BiaoGe[FB]["boss" .. bossnum]["guanzhu" .. i] then
                f:Show()
            end
        end

        f:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            if _type == "biaoge" then
                GameTooltip:AddLine(BG.STC_b1(L["关注中，团长拍卖此装备会提醒"]))
                GameTooltip:AddLine(AddTexture("RIGHT") .. L["取消关注"], 1, 0.82, 0)
            elseif _type == "history" then
                GameTooltip:AddLine(BG.STC_b1(L["关注中"]))
            end
            GameTooltip:Show()
        end)
        BG.GameTooltip_Hide(f)

        f:SetScript("OnMouseDown", function(self, enter)
            if _type == "biaoge" and enter == "RightButton" then
                BG.SetGuanZhu(bt, 0)
            end
        end)

        return f
    end

    function BG.SetGuanZhu(bt, type)
        local FB = bt.FB
        local b = bt.bossnum
        local i = bt.i
        if type == 1 then
            BiaoGe[FB]["boss" .. b]["guanzhu" .. i] = true
            bt.guanzhu:Show()
        else
            BiaoGe[FB]["boss" .. b]["guanzhu" .. i] = nil
            bt.guanzhu:Hide()
        end
    end

    function BG.SetBiaoGeGuanZhu(itemID)
        BG.PairFBItem(function(item)
            if GetItemID(item:GetText()) == itemID then
                BG.SetGuanZhu(item, 1)
                return true
            end
        end)
    end
end

------------------创建：欠款------------------
function BG.CreateQiankuanButton(bt, _type)
    local FB = bt.FB
    local bossnum = bt.bossnum
    local t = bt.t
    local b = bt.b
    local i = bt.i

    local f = CreateFrame("Frame", nil, bt)
    f:SetSize(23, 23)
    f:SetPoint("LEFT", bt, "RIGHT", 0, 0)
    f:SetFrameLevel(115)
    f:Hide()
    f.text = f:CreateFontString()
    f.text:SetPoint("CENTER")
    f.text:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    f.text:SetTextColor(RGB(BG.r1))
    f.text:SetText(L["欠"])
    f:SetWidth(GetMarkerWidth("debt", f.text, f.text.GetWrappedWidth))
    if _type == "biaoge" then
        if BiaoGe[FB]["boss" .. bossnum]["qiankuan" .. i] == "" then
            BiaoGe[FB]["boss" .. bossnum]["qiankuan" .. i] = nil
        end
        if BiaoGe[FB]["boss" .. bossnum]["qiankuan" .. i] then
            f:Show()
        end
    end

    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
        GameTooltip:ClearLines()
        if _type == "biaoge" then
            GameTooltip:AddLine(L["欠款："] .. BiaoGe[FB]["boss" .. bossnum]["qiankuan" .. i], 1, 0, 0)
            GameTooltip:AddLine(AddTexture("RIGHT") .. L["清除欠款"], 1, 0.82, 0)
        else
            GameTooltip:AddLine(L["欠款："] .. self.qiankuan, 1, 0, 0)
        end
        GameTooltip:Show()
    end)
    BG.GameTooltip_Hide(f)

    f:SetScript("OnMouseDown", function(self, enter)
        if _type == "biaoge" then
            if enter == "RightButton" then
                BG.FrameHide(0)
                BiaoGe[FB]["boss" .. bossnum]["qiankuan" .. i] = nil
                self:Hide()
            end
        end
    end)

    return f
end

------------------创建：买家下拉列表------------------    -- focus：0就是要清空光标,zhiye："jianshang"就是只显示骑士、德鲁伊、牧师
function BG.SetListmaijia(maijia, clearFocus, filter, isAuctionLogFrame, onlyName)
    if BG.FrameMaijiaList then BG.FrameMaijiaList:Hide() end
    -- 背景框
    local f = CreateFrame("Frame", nil, BG.MainFrame, "BackdropTemplate")
    f:SetWidth(395)
    f:SetHeight(230)
    f:SetFrameLevel(120)
    f:SetBackdrop({
        bgFile = "Interface/ChatFrame/ChatFrameBackground",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    f:SetBackdropColor(0, 0, 0, 0.8)
    f:SetPoint("TOPLEFT", maijia, "BOTTOMLEFT", -9, 2)
    f:EnableMouse(true)
    BG.FrameMaijiaList = f

    -- 下拉列表
    local framedown
    local frameright = f
    local raid = BG.SortRaidRosterInfo(filter)
    for t = 1, 4 do
        for i = 1, 10 do
            local bt = CreateFrame("EditBox", nil, f, BG.editTemplate)
            bt:SetSize(BG.maijiaWidth, 20)
            bt:SetFrameLevel(125)
            bt:SetAutoFocus(false)
            if t >= 2 and i == 1 then
                bt:SetPoint("TOPLEFT", frameright, "TOPLEFT", 97, 0)
                frameright = bt
            end
            if t == 1 and i == 1 then
                bt:SetPoint("TOPLEFT", frameright, "TOPLEFT", 10, -5)
                frameright = bt
            end
            if i > 1 then
                bt:SetPoint("TOPLEFT", framedown, "BOTTOMLEFT", 0, -2)
            end
            if not filter and not IsInRaid(1) and t == 1 and i == 1 then -- 单人时
                bt:SetText(BG.myName)
                bt:SetCursorPosition(0)
                bt:SetTextColor(GetClassRGB(BG.myName))
                bt.hasName = true
                for k, v in pairs(BG.playerClass) do
                    bt[k] = select(v.select, v.func("player"))
                end
            end
            local num = (t - 1) * 10 + i
            if raid[num] and raid[num].name then
                if raid[num].role then
                    bt:SetText(AddTexture(raid[num].role) .. raid[num].name)
                else
                    bt:SetText(AddTexture(raid[num].combatRole) .. raid[num].name)
                end
                bt:SetCursorPosition(0)
                bt:SetTextColor(GetClassRGB(GetText_T(raid[num].name)))
                bt.hasName = true
            else
                bt:EnableMouse(false)
            end
            framedown = bt

            if bt.hasName then
                bt.ds = bt:CreateTexture()
                bt.ds:SetPoint("TOPLEFT", -4, -2)
                bt.ds:SetPoint("BOTTOMRIGHT", 0, 0)
                bt.ds:SetColorTexture(1, 1, 1, BG.onEnterAlpha)
                bt.ds:Hide()

                bt:SetScript("OnMouseDown", function(self, enter)
                    if onlyName then
                        maijia:SetText(GetText_T(self))
                    else
                        maijia:SetTextColor(bt:GetTextColor())
                        maijia:SetText(GetText_T(self))
                        maijia:SetCursorPosition(0)
                        if raid[num] or self.class then
                            for k, v in pairs(BG.playerClass) do
                                if isAuctionLogFrame then
                                    BG.auctionLogFrame.changeFrame.info[k]
                                    = raid[num] and raid[num][k] or self[k]
                                else
                                    BiaoGe[maijia.FB]["boss" .. maijia.bossnum][k .. maijia.i]
                                    = raid[num] and raid[num][k] or self[k]
                                end
                            end
                        end
                    end
                    f:Hide()
                    if clearFocus then
                        if BG.lastfocus then
                            BG.lastfocus:ClearFocus()
                        end
                    end
                end)
                bt:SetScript("OnEnter", function(self)
                    self.ds:Show()
                end)
                bt:SetScript("OnLeave", function(self)
                    GameTooltip:Hide()
                    self.ds:Hide()
                end)
            end
        end
    end
end

------------------创建：金额下拉列表------------------
do
    function BG.CreateNumFrame(self)
        if BiaoGe.options["NumFrame"] ~= 1 then return end
        if not BG.FrameNumFrame then
            local f = CreateFrame("Frame", nil, nil, "BackdropTemplate")
            f:SetSize(130, 230)
            f:SetBackdrop({
                bgFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
                edgeSize = 16,
                insets = { left = 3, right = 3, top = 3, bottom = 3 }
            })
            f:SetBackdropColor(0, 0, 0, 0.8)
            f:Hide()
            f:EnableMouse(true)
            BG.FrameNumFrame = f
            f:SetScript("OnHide", function(self)
                self:SetParent(nil)
                self:Hide()
            end)

            f.buttons = {}

            local function CreateButton(isYellow)
                local bt = CreateFrame("Button", nil, f, "BackdropTemplate")
                bt:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1.5,
                })
                bt:SetBackdropColor(0, 0, 0, 0.5)
                bt.color = isYellow and { RGB(BG.g2) } or { RGB(BG.y2) }

                bt:SetBackdropBorderColor(unpack(bt.color))
                bt:SetNormalFontObject(isYellow and BG.FontGreen215 or BG.FontGold15)
                bt:SetDisabledFontObject(BG.FontDis15)
                bt:SetHighlightFontObject(BG.FontWhite15)
                bt:HookScript("OnEnter", function(self)
                    bt:SetBackdropBorderColor(1, 1, 1, 1)
                end)
                bt:HookScript("OnLeave", function(self)
                    bt:SetBackdropBorderColor(unpack(bt.color))
                end)
                return bt
            end
            for i = 1, 9 do
                local bt = CreateButton()
                bt:SetSize(35, 35)
                bt:SetText(i)
                if i == 1 then
                    bt:SetPoint("BOTTOMLEFT", 8, 107)
                elseif (i - 1) % 3 == 0 then
                    bt:SetPoint("BOTTOMLEFT", f.buttons[i - 3], "TOPLEFT", 0, 5)
                else
                    bt:SetPoint("BOTTOMLEFT", f.buttons[i - 1], "BOTTOMRIGHT", 5, 0)
                end
                tinsert(f.buttons, bt)
                bt:SetScript("OnClick", function(self)
                    BG.PlaySound(1)
                    local edit = GetCurrentKeyBoardFocus()
                    if edit then
                        edit:Insert(self:GetText())
                    end
                end)
            end
            -- 0
            local bt = CreateButton()
            bt:SetSize(75, 30)
            bt:SetText(0)
            bt:SetPoint("TOPLEFT", f.buttons[1], "BOTTOMLEFT", 0, -5)
            f.button0 = bt
            bt:SetScript("OnClick", function(self)
                BG.PlaySound(1)
                local edit = GetCurrentKeyBoardFocus()
                if edit then
                    edit:Insert(self:GetText())
                end
            end)
            -- .
            local bt = CreateButton()
            bt:SetSize(35, f.button0:GetHeight())
            bt:SetText(".")
            bt:SetPoint("TOPLEFT", f.button0, "TOPRIGHT", 5, 0)
            bt:SetScript("OnClick", function(self)
                BG.PlaySound(1)
                local edit = GetCurrentKeyBoardFocus()
                if edit then
                    edit:Insert(self:GetText())
                end
            end)
            -- ←
            local bt = CreateButton(true)
            bt:SetSize(35, f.button0:GetHeight())
            bt:SetText("←")
            bt:SetPoint("TOPLEFT", f.button0, "BOTTOMLEFT", 0, -8)
            f.buttonJ = bt
            bt:SetScript("OnClick", function(self)
                BG.PlaySound(1)
                local edit = GetCurrentKeyBoardFocus()
                if edit then
                    local text = edit:GetText()
                    local p = edit:GetCursorPosition()
                    local t1, t2 = text:sub(1, p), text:sub(p + 1)
                    t1 = string.utf8sub(t1, 1, string.utf8len(t1) - 1)
                    edit:SetText(t1 .. t2)
                    edit:SetCursorPosition(#t1)
                end
            end)
            -- Delete
            local bt = CreateButton(true)
            bt:SetSize(f.button0:GetWidth(), f.button0:GetHeight())
            bt:SetText("Delete")
            bt:SetPoint("TOPLEFT", f.buttonJ, "TOPRIGHT", 5, 0)
            bt:SetAlpha(f.buttonJ:GetAlpha())
            bt:SetScript("OnClick", function(self)
                BG.PlaySound(1)
                local edit = GetCurrentKeyBoardFocus()
                if edit then
                    local text = edit:GetText()
                    local p = edit:GetCursorPosition()
                    local t1, t2 = text:sub(1, p), text:sub(p + 1)
                    t2 = string.utf8sub(t2, 2, string.utf8len(t2))
                    edit:SetText(t1 .. t2)
                    edit:SetCursorPosition(#t1)
                end
            end)

            -- 关闭
            local bt = CreateButton(true)
            bt:SetSize(f:GetWidth() - 15, 23)
            bt:SetText(CLOSE)
            bt:SetPoint("BOTTOM", 1, 6)
            bt:SetScript("OnClick", function(self)
                BG.PlaySound(1)
                local edit = GetCurrentKeyBoardFocus()
                if edit then
                    edit:ClearFocus()
                end
            end)

            local h = -4
            local l = f.button0:CreateLine()
            l:SetColorTexture(.5, .5, .5)
            l:SetStartPoint("BOTTOMLEFT", -5, h)
            l:SetEndPoint("BOTTOMLEFT", f:GetWidth() - 11, h)
            l:SetThickness(1)
        end
        local f = BG.FrameNumFrame
        f:SetParent(self)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", self, "TOPRIGHT", -2, 0)
        f:Show()
        return f
    end

    function BG.GetGeZiTardeInfo(FB, b, i, isHistory)
        local tbl
        if isHistory then
            local DT = BiaoGe.HistoryList[FB][BG.History.chooseNum][1]
            tbl = BiaoGe.History[FB][DT].tradeTbl
        else
            tbl = BiaoGe[FB].tradeTbl
        end
        if not tbl then return end
        for ii, _ in ipairs(tbl) do
            for _, v in ipairs(tbl[ii]) do
                if FB == v.FB and b == v.b and i == v.i then
                    return tbl[ii], ii
                end
            end
        end
    end

    function BG.SetListjine(jine, FB, b, i)
        -- 背景框
        local f = CreateFrame("Frame", nil, BG.MainFrame, "BackdropTemplate")
        f:SetWidth(100)
        f:SetHeight(230)
        f:SetFrameLevel(120)
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
            edgeSize = 16,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        f:SetBackdropColor(0, 0, 0, 0.8)
        f:SetPoint("TOPLEFT", jine, "BOTTOMLEFT", -9, 2)
        f:EnableMouse(true)
        f:SetHyperlinksEnabled(true)
        BG.FrameJineList = f
        f:SetScript("OnHyperlinkEnter", function(self, link, text, button)
            -- GameTooltip:SetOwner(self, "ANCHOR_CURSOR", 0, 0)
            GameTooltip:SetOwner(button, "ANCHOR_RIGHT", 0, 0)
            GameTooltip:ClearLines()
            local itemID = GetItemInfoInstant(link)
            if itemID then
                GameTooltip:SetHyperlink(BG.SetSpecIDToLink(link))
                BG.HighlightBiaoGe(link)
            end
        end)
        f:SetScript("OnHyperlinkLeave", function(self, link, text, button)
            GameTooltip:Hide()
            BG.Hide_AllHighlight()
        end)

        local t = f:CreateFontString()
        t:SetPoint("TOP", f, "TOP", 0, -10)
        t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        t:SetText(L["欠款金额"])
        t:SetTextColor(1, 0, 0)
        t:SetWidth(f:GetWidth() - 5)
        t:SetWordWrap(false)

        local edit = CreateFrame("EditBox", nil, f, BG.editTemplate)
        edit:SetSize(f:GetWidth() - 15, 20)
        edit:SetTextColor(1, 0, 0)
        edit:SetPoint("TOP", t, "BOTTOM", 2, -5)
        if BiaoGe[FB]["boss" .. b]["qiankuan" .. i] then
            edit:SetText(BiaoGe[FB]["boss" .. b]["qiankuan" .. i])
        end
        edit:SetNumeric(true)
        edit:SetAutoFocus(false)
        BG.FrameQianKuanEdit = edit
        edit:SetScript("OnTextChanged", function(self)
            BG.UpdateTwo0(self)
            if self:GetText() ~= "" then
                BiaoGe[FB]["boss" .. b]["qiankuan" .. i] = self:GetText()
                BG.Frame[FB]["boss" .. b]["qiankuan" .. i]:Show()
            else
                BiaoGe[FB]["boss" .. b]["qiankuan" .. i] = nil
                BG.Frame[FB]["boss" .. b]["qiankuan" .. i]:Hide()
            end
        end)
        edit:SetScript("OnEscapePressed", function(self)
            BG.FrameJineList:Hide()
        end)
        edit:SetScript("OnEnterPressed", function(self)
            BG.FrameJineList:Hide()
        end)
        edit:SetScript("OnEditFocusGained", function(self)
            self:HighlightText()
            BG.CreateNumFrame(BG.FrameJineList)
        end)
        edit:HookScript("OnEditFocusLost", function(self)
            if BG.FrameNumFrame then
                BG.FrameNumFrame:Hide()
            end
        end)
        edit:SetScript("OnMouseDown", function(self, enter)
            if enter == "RightButton" then
                self:SetEnabled(false)
                self:SetText("")
            end
        end)
        edit:SetScript("OnMouseUp", function(self, enter)
            if enter == "RightButton" then
                self:SetEnabled(true)
            end
        end)

        local tradeInfo, num = BG.GetGeZiTardeInfo(FB, b, i)
        if tradeInfo then
            local t = f:CreateFontString()
            t:SetPoint("TOP", edit, "BOTTOM", 0, -15)
            t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            t:SetText(L["打包交易"])
            t:SetTextColor(0, 1, 0)
            t:SetWidth(BG.FrameJineList:GetWidth() - 5)
            t:SetWordWrap(false)
            local tradeText = t

            local buttons = {}
            for i, v in ipairs(tradeInfo) do
                local f = CreateFrame("Frame", nil, BG.FrameJineList, "BackdropTemplate")
                f:SetBackdrop({
                    bgFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                    edgeSize = 1,
                })
                f:SetBackdropColor(0.5, 0.5, 0.5, 0)
                f:SetBackdropBorderColor(0, 0, 0, 0)
                if i == 1 then
                    f:SetPoint("TOP", tradeText, "BOTTOM", 0, -5)
                else
                    f:SetPoint("TOP", buttons[i - 1], "BOTTOM", 0, 0)
                end
                f:SetSize(BG.FrameJineList:GetWidth() - 10, 18)
                f:EnableMouse(true)
                tinsert(buttons, f)
                f:SetScript("OnEnter", function(self)
                    self:SetBackdropColor(0.5, 0.5, 0.5, 0.5)
                    GameTooltip:SetOwner(f, "ANCHOR_RIGHT", 0, 0)
                    GameTooltip:ClearLines()
                    GameTooltip:SetItemByID(v.itemID)
                    GameTooltip:Show()
                    if BG.Frame[v.FB]["boss" .. v.b] then
                        local zb = BG.Frame[v.FB]["boss" .. v.b]["zhuangbei" .. v.i]
                        local jine = BG.Frame[v.FB]["boss" .. v.b]["jine" .. v.i]
                        if zb then
                            local f = BG.CreateHighlightFrame(zb, nil, { 0, 1, 0, 0.5 }, 4)
                            f:ClearAllPoints()
                            f:SetPoint("TOPLEFT", zb, "TOPLEFT", 0, 0)
                            f:SetPoint("BOTTOMRIGHT", jine, "BOTTOMRIGHT", 0, 0)
                        end
                    end
                end)
                f:SetScript("OnLeave", function(self)
                    self:SetBackdropColor(0.5, 0.5, 0.5, 0)
                    GameTooltip:Hide()
                    BG.Hide_AllHighlight()
                end)

                local icon = f:CreateTexture()
                icon:SetPoint('LEFT', 0, 0)
                icon:SetSize(14, 14)
                icon:SetTexture(select(5, GetItemInfoInstant(v.itemID)))

                local t = f:CreateFontString()
                t:SetPoint("LEFT", icon, "RIGHT", 0, 0)
                t:SetWidth(f:GetWidth() - icon:GetWidth())
                t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
                t:SetText(v.link)
                t:SetJustifyH("LEFT")
                t:SetWordWrap(false)
            end

            local bt = BG.CreateButton(BG.FrameJineList)
            bt:SetSize(BG.FrameJineList:GetWidth() - 15, 20)
            bt:SetPoint("BOTTOM", 0, 5)
            bt:SetText(L["删除打包交易记录"])
            BG.ButtonTextSetWordWrap(bt)
            bt:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
                GameTooltip:ClearLines()
                GameTooltip:AddLine(self:GetText(), 1, 1, 1, true)
                GameTooltip:AddLine(L["删除后不再高亮绿色框。请放心，该按钮不会删除表格内容。"], 1, 0.82, 0, true)
                GameTooltip:Show()
            end)
            bt:SetScript("OnLeave", GameTooltip_Hide)
            bt:SetScript("OnClick", function(self)
                BG.PlaySound(1)
                for _, FB in ipairs(BG.FBtable) do
                    local tradeInfo, num = BG.GetGeZiTardeInfo(FB, b, i)
                    if num then
                        tremove(BiaoGe[FB].tradeTbl, num)
                    end
                end
                jine:ClearFocus()
                jine:SetFocus()
            end)
        end
    end
end

------------------函数：窗口切换动画------------------
function BG.FrameDongHua()
    -- 取消之前的动画
    if BG.FrameDongHuaFrame then
        BG.FrameDongHuaFrame:SetScript("OnUpdate", nil)
        BG.FrameDongHuaFrame = nil
    end

    local FB = BG.FB1
    local h1 = BG.MainFrame:GetHeight()
    local w1 = BG.MainFrame:GetWidth()
    local h2 = BG.FBHeight[FB]
    local w2 = BG.FBWidth[FB]
    local Time = 0.5
    local needWidth = w1 ~= w2
    local needHeight = h1 ~= h2
    if not needWidth and not needHeight then return end

    local elapsed = 0
    local f = CreateFrame("Frame")
    BG.FrameDongHuaFrame = f
    f:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        local progress = elapsed / Time
        if progress >= 1 then
            progress = 1
            if needWidth then BG.MainFrame:SetWidth(w2) end
            if needHeight then BG.MainFrame:SetHeight(h2) end
            self:SetScript("OnUpdate", nil)
            BG.FrameDongHuaFrame = nil
            return
        end
        if needWidth then
            BG.MainFrame:SetWidth(w1 + (w2 - w1) * progress)
        end
        if needHeight then
            BG.MainFrame:SetHeight(h1 + (h2 - h1) * progress)
        end
    end)
end

------------------单元格内容交换------------------
function BG.JiaoHuan(button, FB, b, i, t)
    if not BG.copy1 then
        BG.copy1 = {
            fb = FB,
            b = BossNum(FB, b, t),
            i = i,
            btzhuangbei = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["zhuangbei" .. i],
            btmaijia = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["maijia" .. i],
            btjine = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["jine" .. i],
            btqiankuan = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["qiankuan" .. i],
            btguanzhu = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["guanzhu" .. i],

            zhuangbei = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["zhuangbei" .. i],
            maijia = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["maijia" .. i],
            jine = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["jine" .. i],
            qiankuan = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["qiankuan" .. i],
            guanzhu = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["guanzhu" .. i],

            tradeInfo = BG.GetGeZiTardeInfo(FB, BossNum(FB, b, t), i),
            loot = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["loot" .. i],
        }
        for k, v in pairs(BG.playerClass) do
            BG.copy1[k] = BiaoGe[FB]["boss" .. BossNum(FB, b, t)][k .. i]
        end

        BG.PlaySound(1)

        local bt = BG.CreateButton(BG["Frame" .. FB])
        bt:SetSize(80, 20)
        bt:SetPoint("RIGHT", BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["zhuangbei" .. i], "LEFT", -5, 0)
        bt:SetFrameLevel(BG.MainFrame:GetFrameLevel() + 15)
        bt:SetText(L["取消交换"])
        BG.copyButton = bt
        bt:SetScript("OnHide", function(self)
            self:Hide()
        end)
        bt:SetScript("OnClick", function()
            if BG.copy1 then
                BG.copy1 = nil
            end
            BG.copyButton:Hide()
            BG.PlaySound(1)
        end)
        bt:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 0)
            GameTooltip:ClearLines()
            GameTooltip:SetText(BG.STC_b1(L["你正在交换该行全部内容"]) .. L["\n点击取消交换"])
        end)
        BG.GameTooltip_Hide(bt)
        BG.CreateHighLightAnim(bt)
        local f = BG.Create_BlinkHilight(bt, BG.MainFrame:GetFrameLevel() + 1)
        f:SetPoint("TOPLEFT", BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["zhuangbei" .. i], "TOPLEFT", -80, 5)
        f:SetPoint("BOTTOMRIGHT", BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["jine" .. i], "BOTTOMRIGHT", 90, -5)
    else
        BG.copy2 = {
            fb = FB,
            b = BossNum(FB, b, t),
            i = i,
            btzhuangbei = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["zhuangbei" .. i],
            btmaijia = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["maijia" .. i],
            btjine = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["jine" .. i],
            btqiankuan = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["qiankuan" .. i],
            btguanzhu = BG.Frame[FB]["boss" .. BossNum(FB, b, t)]["guanzhu" .. i],

            zhuangbei = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["zhuangbei" .. i],
            maijia = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["maijia" .. i],
            jine = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["jine" .. i],
            qiankuan = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["qiankuan" .. i],
            guanzhu = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["guanzhu" .. i],

            tradeInfo = BG.GetGeZiTardeInfo(FB, BossNum(FB, b, t), i),
            loot = BiaoGe[FB]["boss" .. BossNum(FB, b, t)]["loot" .. i],
        }
        for k, v in pairs(BG.playerClass) do
            BG.copy2[k] = BiaoGe[FB]["boss" .. BossNum(FB, b, t)][k .. i]
        end

        if BG.copy1.fb == BG.copy2.fb then -- 是同一个副本
            -- 打包交易
            if not (BG.copy1.tradeInfo and BG.copy2.tradeInfo and BG.copy1.tradeInfo == BG.copy2.tradeInfo) then
                if BG.copy1.tradeInfo then
                    -- 修改该打包交易中，格子1的b和i改为格子2的b和i
                    for i, v in ipairs(BG.copy1.tradeInfo) do
                        if BG.copy1.b == v.b and BG.copy1.i == v.i then
                            v.b = BG.copy2.b
                            v.i = BG.copy2.i
                        end
                    end
                end
                if BG.copy2.tradeInfo then
                    for i, v in ipairs(BG.copy2.tradeInfo) do
                        if BG.copy2.b == v.b and BG.copy2.i == v.i then
                            v.b = BG.copy1.b
                            v.i = BG.copy1.i
                        end
                    end
                end
            else
                local copy1_b = BG.copy1.b
                local copy1_i = BG.copy1.i
                local copy2_b = BG.copy2.b
                local copy2_i = BG.copy2.i
                for i, v in ipairs(BG.copy1.tradeInfo) do
                    if copy1_b == v.b and copy1_i == v.i then
                        v.b = copy2_b
                        v.i = copy2_i
                    elseif copy2_b == v.b and copy2_i == v.i then
                        v.b = copy1_b
                        v.i = copy1_i
                    end
                end
            end

            BG.copy1.btzhuangbei:SetText(BG.copy2.zhuangbei or "")
            BG.copy1.btzhuangbei:SetCursorPosition(0)
            BG.copy1.btmaijia:SetText(BG.copy2.maijia or "")
            BG.copy1.btmaijia:SetCursorPosition(0)
            BG.copy1.btmaijia:SetTextColor(unpack(BG.copy2.color or { 1, 1, 1 }))
            BG.copy1.btjine:SetText(BG.copy2.jine or "")

            BG.copy2.btzhuangbei:SetText(BG.copy1.zhuangbei or "")
            BG.copy2.btzhuangbei:SetCursorPosition(0)
            BG.copy2.btmaijia:SetText(BG.copy1.maijia or "")
            BG.copy2.btmaijia:SetCursorPosition(0)
            BG.copy2.btmaijia:SetTextColor(unpack(BG.copy1.color or { 1, 1, 1 }))
            BG.copy2.btjine:SetText(BG.copy1.jine or "")

            local FB = BG.copy1.fb
            local b1, i1 = BG.copy1.b, BG.copy1.i
            local b2, i2 = BG.copy2.b, BG.copy2.i

            for k, v in pairs(BG.playerClass) do
                BiaoGe[FB]["boss" .. b1][k .. i1] = BG.copy2[k]
                BiaoGe[FB]["boss" .. b2][k .. i2] = BG.copy1[k]
            end
            -- 拾取记录
            BiaoGe[FB]["boss" .. b1]["loot" .. i1], BiaoGe[FB]["boss" .. b2]["loot" .. i2] =
                BiaoGe[FB]["boss" .. b2]["loot" .. i2], BiaoGe[FB]["boss" .. b1]["loot" .. i1]
            -- 关注
            BiaoGe[FB]["boss" .. b1]["guanzhu" .. i1], BiaoGe[FB]["boss" .. b2]["guanzhu" .. i2] =
                BiaoGe[FB]["boss" .. b2]["guanzhu" .. i2], BiaoGe[FB]["boss" .. b1]["guanzhu" .. i1]
            if BiaoGe[FB]["boss" .. b1]["guanzhu" .. i1] then
                BG.Frame[FB]["boss" .. b1]["guanzhu" .. i1]:Show()
            else
                BG.Frame[FB]["boss" .. b1]["guanzhu" .. i1]:Hide()
            end
            if BiaoGe[FB]["boss" .. b2]["guanzhu" .. i2] then
                BG.Frame[FB]["boss" .. b2]["guanzhu" .. i2]:Show()
            else
                BG.Frame[FB]["boss" .. b2]["guanzhu" .. i2]:Hide()
            end
            -- 欠款
            BiaoGe[FB]["boss" .. b1]["qiankuan" .. i1], BiaoGe[FB]["boss" .. b2]["qiankuan" .. i2] =
                BiaoGe[FB]["boss" .. b2]["qiankuan" .. i2], BiaoGe[FB]["boss" .. b1]["qiankuan" .. i1]
            if BiaoGe[FB]["boss" .. b1]["qiankuan" .. i1] then
                BG.Frame[FB]["boss" .. b1]["qiankuan" .. i1]:Show()
            else
                BG.Frame[FB]["boss" .. b1]["qiankuan" .. i1]:Hide()
            end
            if BiaoGe[FB]["boss" .. b2]["qiankuan" .. i2] then
                BG.Frame[FB]["boss" .. b2]["qiankuan" .. i2]:Show()
            else
                BG.Frame[FB]["boss" .. b2]["qiankuan" .. i2]:Hide()
            end

            local text = BG.copy2.btzhuangbei:CreateFontString()
            text:SetPoint("RIGHT", BG.copy2.btzhuangbei, "LEFT", -5, 0)
            text:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
            text:SetText(BG.STC_b1(L["交换成功"]))
            C_Timer.After(1, function()
                BG.DongHuaAlpha(text)
            end)

            BG.copy1 = nil
            BG.copy2 = nil
            BG.copyButton:Hide()
        else -- 不是同一个副本
            BG.copy1 = nil
            BG.copy2 = nil
            BG.copyButton:Hide()
            BG.JiaoHuan(button, FB, b, i, t)
        end

        BG.PlaySound(1)
    end
end

------------------模板：创建蓝底高光材质------------------
function BG.Create_BlinkHilight(Parent, level)
    local f = CreateFrame("Frame", nil, Parent)
    f:SetFrameLevel(level or Parent:GetFrameLevel() - 1)
    local texture = f:CreateTexture(nil, "BACKGROUND") -- 高亮材质
    texture:SetAllPoints()
    texture:SetTexture("Interface/ChatFrame/UI-ChatIcon-BlinkHilight")
    return f
end

------------------动画：慢慢透明然后隐藏------------------
function BG.DongHuaAlpha(bt, time)
    if not time then
        time = 2
    end
    local T = 50 * time
    local t = time / T
    for i = T, 1, -1 do
        C_Timer.After(t, function()
            bt:SetAlpha(1 * ((i - 1) / T))
        end)
        t = t + time / T
    end
    C_Timer.After(time, function()
        bt:Hide()
    end)
end

------------------表格/背包高亮对应装备------------------
do
    -- 普通边框和闪烁边框分别复用，动画和文字只在首次需要时创建。
    local normalPool, flashPool = {}, {}
    local function ReleaseHighlight(f)
        if f.flashGroup then f.flashGroup:Stop() end
        if f.highlightText then
            f.highlightText:Hide()
            f.highlightText:ClearAllPoints()
            f.highlightText:SetText("")
        end
        f:Hide()
        f:ClearAllPoints()
        f:SetParent(nil)
        tinsert(f.flashGroup and flashPool or normalPool, f)
    end

    function BG.GetHighlightText(f)
        if not f.highlightText then f.highlightText = f:CreateFontString() end
        f.highlightText:Show()
        return f.highlightText
    end

    function BG.CreateHighlightFrame(parent, flash, color, level, size)
        local r, g, b, a
        if color then
            r, g, b, a = unpack(color)
        else
            r, g, b, a = 1, 0, 0, 1
        end
        parent = parent or UIParent
        local f = table.remove(flash and flashPool or normalPool)
        if f then
            f:SetParent(parent)
        else
            f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        end
        size = size or (flash and 4 or 2)
        if f.highlightSize ~= size then
            f:SetBackdrop({
                edgeFile = "Interface/ChatFrame/ChatFrameBackground",
                edgeSize = size,
            })
            f.highlightSize = size
        end
        f:SetBackdropBorderColor(r, g, b, a or 1)
        f:SetAlpha(1)
        f:SetAllPoints(parent)
        f:SetFrameLevel(parent:GetFrameLevel() + (level or 8))
        if flash and not f.flashGroup then
            local flashGroup = f:CreateAnimationGroup()
            f.flashGroup = flashGroup
            for i = 1, 3 do
                local fade = flashGroup:CreateAnimation('Alpha')
                fade:SetOrder(i * 2)
                fade:SetDuration(.4)
                fade:SetFromAlpha(.1)
                fade:SetToAlpha(1)

                local fade = flashGroup:CreateAnimation('Alpha')
                fade:SetOrder(i * 2 + 1)
                fade:SetDuration(.4)
                fade:SetFromAlpha(1)
                fade:SetToAlpha(.1)
            end
            flashGroup:SetLooping("REPEAT")
        end
        f:Show()
        if flash then
            f.flashGroup:Play()
        else
            tinsert(BG.LastBagItemFrame, f)
        end

        return f
    end

    -- 只缓存按钮，排序、切换角色和合并背包都会改变按钮对应的格子。
    local buttons, active = {}, {}
    local targetID
    local maxBag = BG.IsNewUI and NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS
    local getID = C_Container.GetContainerItemID or GetContainerItemID
    local getCount = GetItemCount or C_Item.GetItemCount
    local function IsItemButton(bt)
        if bt.IsForbidden and bt:IsForbidden() then return end
        if not (bt:IsObjectType("Button") or bt:GetObjectType() == "ItemButton") then return end
        -- 背包栏上的背包图标也有 GetBagID，但其 ID 不是物品格子。
        if bt.invID or bt.isBag or bt.isBankBag or bt.GetInventorySlotID or bt.HasBag or bt.IsBackpack then return end
        return true
    end

    local function IsBagButton(bt)
        if not IsItemButton(bt) then return end
        if bt.GetSlotAndBagID or bt.GetBagID or (bt.BagID and bt.SlotID)
            or (bt.bagId and bt.slotId) or (bt.bagID and bt.slotID)
            or (bt.GetBag and bt.bag) then return true end
        -- 旧版按钮可能只在父框体和自身的 ID 中保存位置。
        local name = bt:GetName()
        return (ContainerFrameItemButton_OnEnter and bt:GetScript("OnEnter") == ContainerFrameItemButton_OnEnter)
            or (name and (name:match("^ContainerFrame%d+Item%d+$") or name:match("^CombuctorItem%d+$")
                or name:match("^BagnonContainerItem%d+$")))
    end

    local function GetPosition(bt)
        if bt.BagID and bt.SlotID then return bt.BagID, bt.SlotID end
        if bt.bagId and bt.slotId then return bt.bagId, bt.slotId end
        if bt.bagID and bt.slotID then return bt.bagID, bt.slotID end
        if bt.GetBag and bt.bag then return bt:GetBag(), bt:GetID() end
        if bt.GetSlotAndBagID then
            local slot, bag = bt:GetSlotAndBagID()
            return bag, slot
        end
        if bt.GetBagID then
            if bt.GetSlotID then return bt:GetBagID(), bt:GetSlotID() end
            return bt:GetBagID(), bt:GetID()
        end
        if bt.GetBag or bt.GetSlotID then return end
        -- 位置字段不完整时，不能用父框体 ID 猜测背包编号。
        if bt.BagID ~= nil or bt.SlotID ~= nil or bt.bagId ~= nil or bt.slotId ~= nil
            or bt.bagID ~= nil or bt.slotID ~= nil then return end
        return bt:GetParent():GetID(), bt:GetID()
    end

    -- 特殊背包可注册自己的位置读取函数，返回当前角色的 bag, slot。
    function BG.RegisterBagButton(bt, getPosition)
        buttons[bt] = getPosition or GetPosition
    end

    -- Baganator 会通知新建的格子，切换布局时也无需扫描全局框体。
    local baganatorTracked
    BG.Init2(function()
        local skins = Baganator and Baganator.API and Baganator.API.Skins
        if not skins or not skins.GetAllFrames or not skins.RegisterListener then return end
        local function Register(details)
            if details.regionType == "ItemButton" and details.region.BGRisLive then
                BG.RegisterBagButton(details.region)
            end
        end
        for _, details in ipairs(skins.GetAllFrames()) do Register(details) end
        skins.RegisterListener(Register)
        baganatorTracked = true
    end)

    local function ReadButton(bt, nativeClick)
        if (bt.IsForbidden and bt:IsForbidden()) or not bt:IsVisible() then return end
        if bt.isDummy or (bt.BGR and not bt.BGRisLive) then return end
        if bt.IsCached and (type(bt.IsCached) ~= "function" or bt:IsCached()) then return end
        local position = buttons[bt]
        -- 原生点击可临时读取未识别的旧式按钮，已有读取器返回空值时不再猜测位置。
        if not position then
            if not nativeClick or not IsItemButton(bt) then return end
            position = GetPosition
        end
        local bag, slot = position(bt)
        if BG.IsSecret(bag) or BG.IsSecret(slot) or type(bag) ~= "number" or type(slot) ~= "number"
            or bag < 0 or bag > maxBag or slot < 1 or slot > C_Container.GetContainerNumSlots(bag) then return end
        local id
        if getID then
            id = getID(bag, slot)
        else
            local link = C_Container.GetContainerItemLink(bag, slot)
            if not BG.IsSecret(link) then id = GetItemID(link) end
        end
        if BG.IsSecret(id) then return end
        if bt.BGR and bt.BGR.itemID ~= id then return end
        return id, bag, slot
    end

    -- AdiBags 复用按钮时会重写 bag、slot，释放时会清空 container。
    local function GetAdiBagsPosition(bt)
        if bt.container then return bt.bag, bt.slot end
    end

    local function Discover(bt)
        if buttons[bt] then return end
        if bt.bag and bt.slot and (bt:GetName() or ""):match("^AdiBagsItemButton%d+$") then
            buttons[bt] = GetAdiBagsPosition
        elseif IsBagButton(bt) then
            buttons[bt] = GetPosition
        end
    end

    function BG.GetBagButtonItem(bt, nativeClick)
        if not bt then return end
        pcall(Discover, bt)
        if not buttons[bt] and not nativeClick then return end
        local ok, id, bag, slot = pcall(ReadButton, bt, nativeClick)
        if ok then return id, bag, slot end
    end

    local function Release(bt)
        ReleaseHighlight(active[bt])
        active[bt] = nil
    end

    local function RefreshButtons()
        local visible, tracked
        for bt in pairs(buttons) do
            local ok, id, bag = pcall(ReadButton, bt)
            if ok and bag then
                visible = true
                if baganatorTracked and bt.BGRisLive then tracked = true end
            end
            if ok and id == targetID then
                if not active[bt] then
                    active[bt] = BG.CreateHighlightFrame(bt, true)
                end
            elseif active[bt] then
                Release(bt)
            end
        end
        return visible, tracked
    end

    -- 原生背包可以直接枚举，未命中也不用扫描全局框体。
    local function AddNativeButtons()
        local visible
        if ContainerFrameUtil_EnumerateBagFrames then
            for _, frame in ContainerFrameUtil_EnumerateBagFrames() do
                if frame:IsVisible() and frame.EnumerateValidItems then
                    visible = true
                    for _, bt in frame:EnumerateValidItems() do
                        buttons[bt] = buttons[bt] or GetPosition
                    end
                end
            end
        end
        return visible
    end

    -- 缓存尚未建立时，部分整合背包不会改变暴雪的开包状态。
    local bagWindows = { "NDui_Backpack", "ElvUI_ContainerFrame", "EUI_MainBagFrame",
        "BagnonInventory1", "BagnonContainerItem1", "CombuctorItem1", "AdiBagsItemContainer0" }
    local function IsBagVisible()
        for _, name in ipairs(bagWindows) do
            local frame = _G[name]
            if frame and frame.IsVisible and frame:IsVisible() then return true end
        end
        if IsBagOpen then
            for bag = 0, maxBag do
                if IsBagOpen(bag) then return true end
            end
        end
    end

    local worker = CreateFrame("Frame")
    worker:Hide()
    local cursor, scanning, nextScan, elapsed = nil, false, 0, 0
    local function StartScan()
        if scanning or not EnumerateFrames or GetTime() < nextScan then return end
        scanning = true
    end
    worker:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if scanning then
            local start = debugprofilestop()
            repeat
                cursor = EnumerateFrames(cursor)
                if not cursor then
                    scanning = false
                    nextScan = GetTime() + 3
                    elapsed = 1
                    break
                end
                pcall(Discover, cursor)
            until debugprofilestop() - start >= 0.5
        end
        if targetID and elapsed >= .2 then
            elapsed = 0
            RefreshButtons()
        end
        if not scanning and not targetID then self:Hide() end
    end)

    function BG.HighlightBag(link)
        if BiaoGe.options.HighOnterItem ~= 1 then return end
        local id = GetItemID(link)
        if not id then return end
        local count = getCount(id)
        if not BG.IsSecret(count) and count == 0 then return end
        targetID = id
        local native = AddNativeButtons()
        local visible, tracked = RefreshButtons()
        if not native and not visible and not IsBagVisible() then
            targetID = nil
            return
        end
        if not native and not tracked and not next(active) then StartScan() end
        worker:Show()
    end

    function BG.HighlightBiaoGe(link)
        if BiaoGe.options["HighOnterItem"] ~= 1 then return end
        if not GetItemID(link) then return end
        local type
        if BG.FBMainFrame:IsVisible() then
            type = "FB"
        elseif BG.DuiZhangMainFrame:IsVisible() then
            type = "DuiZhang"
        end
        if not type then return end
        local FB = BG.FB1
        for b = 1, Maxb[FB] do
            for i = 1, BG.GetMaxi(FB, b) do
                local zb, jine
                if type == "FB" then
                    zb = BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]
                    jine = BG.Frame[FB]["boss" .. b]["jine" .. i]
                elseif type == "DuiZhang" then
                    zb = BG.DuiZhangFrame[FB]["boss" .. b]["zhuangbei" .. i]
                    jine = BG.DuiZhangFrame[FB]["boss" .. b]["otherjine" .. i]
                end
                if zb then
                    if GetItemID(link) == GetItemID(zb:GetText()) then
                        local f = BG.CreateHighlightFrame(zb)
                        f:ClearAllPoints()
                        f:SetPoint("TOPLEFT", zb, "TOPLEFT", 0, 0)
                        f:SetPoint("BOTTOMRIGHT", jine, "BOTTOMRIGHT", 0, 0)
                    end
                end
            end
        end
    end

    function BG.HighlightItemOutTime(link)
        if not BG.itemGuoQiFrame or not BG.itemGuoQiFrame:IsVisible() then return end
        if not link then return end
        local itemID = GetItemID(link)
        for i, bt in ipairs(BG.itemGuoQiFrame.buttons) do
            if bt.itemID == itemID then
                BG.CreateHighlightFrame(bt)
            end
        end
    end

    function BG.HighlightItemAuctionLog(link)
        if not BG.auctionLogFrame or not BG.auctionLogFrame:IsVisible() then return end
        if not link then return end
        local itemID = GetItemID(link)
        for i, bt in ipairs(BG.auctionLogFrame.buttons) do
            if bt.itemID == itemID then
                BG.CreateHighlightFrame(bt.frame)
            end
        end
    end

    BG.updateHighlightChatFrame = CreateFrame("Frame")
    BG.updateHighlightChatFrame.frames = {}

    function BG.Show_AllHighlight(link, btType)
        BG.Hide_AllHighlight()
        BG.highlightSource = btType
        if not btType or btType ~= "bag" then
            BG.HighlightBag(link)
        end
        if not btType or btType ~= "biaoge" then
            BG.HighlightBiaoGe(link)
        end
        if not btType or btType ~= "outtime" then
            BG.HighlightItemOutTime(link)
        end
        if not btType or btType ~= "auctionlog" then
            BG.HighlightItemAuctionLog(link)
        end
    end

    function BG.Hide_AllHighlight()
        BG.highlightSource = nil
        targetID = nil
        for bt in pairs(active) do Release(bt) end
        if not scanning then worker:Hide() end
        for _, f in pairs(BG.LastBagItemFrame) do
            ReleaseHighlight(f)
        end
        wipe(BG.LastBagItemFrame)
        BG.highlightChatFrameItemID = nil
    end
end

------------------创建按钮模板1------------------
function BG.Create_Button1(parent)
    local bt = CreateFrame("Button", nil, parent)
    bt:SetNormalFontObject(BG.FontBlue15)
    bt:SetDisabledFontObject(BG.FontBlue15)
    bt:SetHighlightFontObject(BG.FontBlue15)

    local texture2 = bt:CreateTexture(nil, "OVERLAY")
    texture2:SetBlendMode("ALPHAKEY")
    texture2:SetAllPoints()
    texture2:SetColorTexture(RGB("FFA500", 0.2))
    local texture3 = bt:CreateTexture(nil, "BACKGROUND")
    texture3:SetAllPoints()
    texture3:SetColorTexture(RGB("DCDCDC", 0.2))
    bt:SetDisabledTexture(texture2)
    bt:SetNormalTexture(texture3)

    bt:HookScript("OnEnter", function(self)
        texture3:SetColorTexture(RGB("FFA500", 0.5))
    end)
    bt:HookScript("OnLeave", function(self)
        texture3:SetColorTexture(RGB("DCDCDC", 0.2))
    end)
    -- bt:HookScript("OnClick", function(self)
    -- end)
    return bt
end

------------------返回表格页面------------------
function BG.BackBiaoGe(parent)
    local bt = BG.CreateButton(parent)
    bt:SetSize(150, 25)
    bt:SetPoint("BOTTOMRIGHT", BG.MainFrame, "BOTTOMRIGHT", -30, 38)
    bt:SetText(L["返回表格"])
    bt:SetScript("OnClick", function(self)
        BG.ClickTabButton(BG.FBMainFrameTabNum)
        BG.Backing = true
        C_Timer.After(1, function()
            BG.Backing = nil
        end)
        BG.PlaySound(1)
    end)
    parent.backBiaoGeButton = bt
end

function BG.CreateDisableButton(parent, key, defaultDisabled)
    if not parent.backBiaoGeButton then return end
    if defaultDisabled and BiaoGe.disabledModules[key] == nil then
        BiaoGe.disabledModules[key] = true
    end
    local bt = BG.CreateButton(parent)
    bt:SetSize(150, 25)
    bt:SetPoint("RIGHT", parent.backBiaoGeButton, "LEFT", -20, 0)
    local t = bt:CreateFontString()
    t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    t:SetPoint("BOTTOM", bt, "TOP", 0, 3)
    bt.text = t
    if BiaoGe.disabledModules[key] then
        local t = parent:CreateFontString()
        t:SetPoint("TOP", BG.MainFrame, "TOP", 0, -50)
        t:SetFont(BIAOGE_TEXT_FONT, 20, "OUTLINE")
        t:SetTextColor(1, 0, 0)
        t:SetText(L["该模块已被禁用，右下角可以启用模块"])
        bt.topText = t
    end
    bt:SetScript("OnClick", function(self)
        BG.PlaySound(1)
        self.clicked = true
        if BiaoGe.disabledModules[key] then
            BiaoGe.disabledModules[key] = false
        else
            BiaoGe.disabledModules[key] = true
        end
        bt:UpdateText()
    end)
    function bt:UpdateText()
        self:SetText(BiaoGe.disabledModules[key] and L["启用该模块"] or L["禁用该模块"])
        if self.clicked then
            if BiaoGe.disabledModules[key] then
                bt.text:SetText(L["该模块已禁用（重载后生效）"])
                bt.text:SetTextColor(1, 0, 0)
            else
                bt.text:SetText(L["该模块已启用（重载后生效）"])
                bt.text:SetTextColor(0, 1, 0)
            end
        end
    end

    bt:UpdateText()
    parent.disableButton = bt
end

------------------跳转装备库相同部位------------------
local function CheckItemEquipLoc(link)
    local itemID, _, _, itemEquipLoc = GetItemInfoInstant(link)
    for _, FB in pairs(BG.phaseFBtable[BG.FB1]) do
        if BG.Loot[FB].ExchangeItems[itemID] then
            local firstItem = BG.Loot[FB].ExchangeItems[itemID][1]
            if firstItem then
                local _, _, _, itemEquipLoc = GetItemInfoInstant(firstItem)
                if itemEquipLoc then
                    return BG.GetEquipLocName(itemEquipLoc)
                end
            end
        end
    end
    if itemEquipLoc then
        return BG.GetEquipLocName(itemEquipLoc)
    end
end
function BG.GoToItemLib(button)
    local link = button:GetText()
    local itemEquipLoc = CheckItemEquipLoc(link)
    if itemEquipLoc then
        for i, bt in ipairs(BG.itemLib_Inv_Buttons) do
            if bt.inv == itemEquipLoc then
                if BG.ItemLibMainFrame.first then
                    BG.InvOnClick(bt)
                    BG.ClickTabButton(BG.ItemLibMainFrameTabNum)
                else
                    BG.ClickTabButton(BG.ItemLibMainFrameTabNum)
                    BG.InvOnClick(bt)
                end
                return
            end
        end
    else
        UIErrorsFrame:AddMessage(L["这个物品不是装备"], RED_FONT_COLOR:GetRGB())
    end
end

------------------获取Auction插件里某个物品的历史价格------------------
local function GetRealmFactionKey()
    local realm = GetRealmName() or "Unknown"
    local _, faction = UnitFactionGroup("player")
    faction = faction or "Neutral"
    return realm .. "-" .. faction
end
function BG.GetAuctionPrice(itemID, mod)
    local m
    if Auctionator and Auctionator.Database and Auctionator.Database.GetPrice then
        itemID = tostring(itemID)
        m = Auctionator.Database:GetPrice(itemID)
    end
    if (not m or m == "") and BG.IsTitan and type(EasyAuction_ItemID_Index) == "table" then
        local EasyAuctionDB = EasyAuctionDB2 and EasyAuctionDB2[GetRealmFactionKey()]
        if EasyAuctionDB then
            itemID = tonumber(itemID)
            local idHistories = EasyAuction_ItemID_Index[itemID]
            if idHistories then
                local last = idHistories[#idHistories]
                if type(last) == "table" and last.minUnit then
                    m = last.minUnit
                end
                for i, entry in ipairs(idHistories) do
                    local history = EasyAuctionDB.PriceHistory and EasyAuctionDB.PriceHistory[entry.key]
                    if type(history) == "table" and #history > 0 then
                        local latestTime = nil
                        for _, v in ipairs(history) do
                            if v.unit and v.t then
                                if not latestTime then
                                    latestTime = v.t
                                    m = v.unit
                                end
                                if v.t > latestTime then
                                    latestTime = v.t
                                    m = v.unit
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if m and type(m) == "number" then
        if mod == "notsilver" and m >= 10000 then
            m = m - (m % 10000)
        elseif mod == "notcopper" or mod == "notsilver" then
            if m < 100 then return "<" .. GetMoneyString(100, true), m end
            m = m - (m % 100)
        end
        return GetMoneyString(m, true), m
    else
        return ""
    end
end

------------------复原一个设置------------------
function BG.Once(name, dt, func)
    if BiaoGe and BiaoGe.options and BiaoGe.options.SearchHistory then
        if not BiaoGe.options.SearchHistory[name .. dt] then
            func()
            BiaoGe.options.SearchHistory[name .. dt] = true
        end
    end
end

------------------创建滚动框------------------
do
    function BG.CreateScrollFrame(parent, w, h, isEdit, alwaysHide)
        local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
            edgeSize = 16,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        f:SetBackdropColor(0, 0, 0, 0.8)
        f:SetBackdropBorderColor(0, 0, 0, 0)
        if w and h then
            f:SetSize(w, h)
        end
        f:EnableMouse(true)

        local scroll = CreateFrame("ScrollFrame", nil, f, BG.scrollTemplate)
        scroll:SetWidth(f:GetWidth() - 31)
        scroll:SetHeight(f:GetHeight() - 9)
        scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -5)
        scroll.ScrollBar.scrollStep = BG.scrollStep
        f.scroll = scroll
        BG.CreateSrollBarBackdrop(scroll.ScrollBar)
        BG.HookScrollBarShowOrHide(scroll, alwaysHide)

        local child
        if isEdit then
            child = CreateFrame("EditBox", nil, scroll)
            child:SetWidth(scroll:GetWidth())
            child:SetHeight(scroll:GetHeight())
            child:SetAutoFocus(false)
            child:EnableMouse(false)
            child:SetMultiLine(true)
            child:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        else
            child = CreateFrame("Frame", nil, scroll)
            child:SetWidth(scroll:GetWidth())
            child:SetHeight(scroll:GetHeight())
        end
        scroll:SetScrollChild(child)

        return f, child
    end

    function BG.CreateSrollBarBackdrop(bar)
        if bar.ThumbButton then return end
        local tex = bar:CreateTexture()
        tex:SetPoint("TOPLEFT", bar.ScrollUpButton, -0, 0)
        tex:SetPoint("BOTTOMRIGHT", bar.ScrollDownButton, 0, -0)
        tex:SetColorTexture(0, 0, 0, 0.3)
    end

    function BG.HookScrollBarShowOrHide(scroll, alwaysHide)
        if scroll.ScrollBar.ThumbButton then
            scroll.alwaysHideScrollBar = alwaysHide
            if scroll.ScrollBar:GetOrientation() == "HORIZONTAL" then
                BiaoGe_ModernHorizontalScrollFrameTemplate_Update(scroll)
            else
                BiaoGe_ModernScrollFrameTemplate_Update(scroll)
            end
            return
        end
        scroll.ScrollBar:Hide()
        scroll:HookScript("OnScrollRangeChanged", function(self, xrange, yrange)
            if alwaysHide then
                scroll.ScrollBar:Hide()
            else
                if yrange == 0 then
                    self.ScrollBar:Hide()
                else
                    self.ScrollBar:Show()
                end
            end
        end)
    end
end

------------------现代滚动框模板------------------
do
    local c1 = { .4, .4, .4, .5 }
    local c2 = { .8, .8, .8, .5 }

    local function SetModernScrollThumbButtonColor(self, color)
        self.Top:SetColorTexture(unpack(color))
        self.Middle:SetColorTexture(unpack(color))
        self.Bottom:SetColorTexture(unpack(color))
    end

    function BiaoGe_ModernScrollThumbButton_UpdateShape(self)
        local textureWidth = self.textureWidth or 8
        local radius = math.min(textureWidth / 2, self:GetHeight() / 2)

        self.Top:ClearAllPoints()
        self.Top:SetSize(textureWidth, radius)
        self.Top:SetPoint("TOP")

        self.Middle:ClearAllPoints()
        self.Middle:SetWidth(textureWidth)
        self.Middle:SetPoint("TOP", 0, -radius)
        self.Middle:SetPoint("BOTTOM", 0, radius)

        self.Bottom:ClearAllPoints()
        self.Bottom:SetSize(textureWidth, radius)
        self.Bottom:SetPoint("BOTTOM")

        if self.TopMask then
            self.TopMask:ClearAllPoints()
            self.TopMask:SetSize(textureWidth, radius * 2)
            self.TopMask:SetPoint("CENTER", self.Top, "BOTTOM")

            self.BottomMask:ClearAllPoints()
            self.BottomMask:SetSize(textureWidth, radius * 2)
            self.BottomMask:SetPoint("CENTER", self.Bottom, "TOP")
        end
    end

    function BiaoGe_ModernScrollThumbButton_UpdatePosition(bar)
        local thumbButton = bar.ThumbButton
        if not thumbButton then return end

        local minValue, maxValue = bar:GetMinMaxValues()
        local valueRange = maxValue - minValue
        local ratio = 0
        if valueRange > 0 then
            ratio = (bar:GetValue() - minValue) / valueRange
        end

        local travel = math.max(0, bar:GetHeight() - 4 - thumbButton:GetHeight())
        thumbButton:ClearAllPoints()
        thumbButton:SetPoint("TOP", bar, "TOP", 0, -2 - travel * ratio)
    end

    function BiaoGe_ModernScrollFrameTemplate_Update(self)
        local bar = self.ScrollBar
        if not bar then return end

        local trackHeight = bar:GetHeight() - 4
        if trackHeight <= 0 then return end

        local visibleExtent
        local totalExtent
        if self.modernVisibleExtent ~= nil and self.modernTotalExtent ~= nil then
            visibleExtent = self.modernVisibleExtent
            totalExtent = self.modernTotalExtent
        else
            visibleExtent = self:GetHeight()
            totalExtent = visibleExtent + self:GetVerticalScrollRange()
        end

        local thumbHeight = trackHeight
        if totalExtent and totalExtent > 0 then
            thumbHeight = trackHeight * math.min(1, visibleExtent / totalExtent)
        end

        local minThumbHeight = self.minThumbHeight or 24
        thumbHeight = math.max(math.min(minThumbHeight, trackHeight), thumbHeight)
        thumbHeight = math.min(trackHeight, thumbHeight)
        bar:GetThumbTexture():SetHeight(thumbHeight)
        if bar.ThumbButton then
            bar.ThumbButton:SetWidth(bar:GetWidth())
            bar.ThumbButton:SetHeight(thumbHeight)
            BiaoGe_ModernScrollThumbButton_UpdateShape(bar.ThumbButton)
            BiaoGe_ModernScrollThumbButton_UpdatePosition(bar)
        end

        local _, maxValue = bar:GetMinMaxValues()
        local noOverflow
        if self.modernVisibleExtent ~= nil and self.modernTotalExtent ~= nil then
            noOverflow = self.modernTotalExtent <= self.modernVisibleExtent
        else
            noOverflow = maxValue <= 1
        end
        if self.alwaysHideScrollBar or noOverflow then
            bar:Hide()
        else
            bar:Show()
        end
    end

    function BiaoGe_ModernScrollFrameTemplate_SetScrollExtent(self, visibleExtent, totalExtent)
        self.modernVisibleExtent = visibleExtent
        self.modernTotalExtent = totalExtent
        BiaoGe_ModernScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernScrollFrameTemplate_ClearScrollExtent(self)
        self.modernVisibleExtent = nil
        self.modernTotalExtent = nil
        BiaoGe_ModernScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernScrollFrameTemplate_OnLoad(self)
        self:EnableMouse(true)
        self:EnableMouseWheel(true)
        self.SetScrollExtent = BiaoGe_ModernScrollFrameTemplate_SetScrollExtent
        self.ClearScrollExtent = BiaoGe_ModernScrollFrameTemplate_ClearScrollExtent
        self.ScrollBar.scrollStep = BG.scrollStep
        BiaoGe_ModernScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernScrollFrameTemplate_OnScrollRangeChanged(self, xRange, yRange)
        if self.modernVisibleExtent ~= nil then
            BiaoGe_ModernScrollFrameTemplate_Update(self)
            return
        end

        local bar = self.ScrollBar
        yRange = math.max(0, yRange or 0)

        self.modernScrollSyncing = true
        bar:SetMinMaxValues(0, yRange)
        local value = math.min(bar:GetValue(), yRange)
        bar:SetValue(value)
        self:SetVerticalScroll(value)
        self.modernScrollSyncing = nil

        BiaoGe_ModernScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernScrollFrameTemplate_OnVerticalScroll(self, offset)
        if self.modernVisibleExtent ~= nil then return end
        if self.modernScrollSyncing then return end
        self.modernScrollSyncing = true
        self.ScrollBar:SetValue(offset)
        self.modernScrollSyncing = nil
    end

    function BiaoGe_ModernScrollFrameTemplate_OnMouseWheel(self, delta)
        local bar = self.ScrollBar
        local minValue, maxValue = bar:GetMinMaxValues()
        local value = bar:GetValue() - delta * (bar.scrollStep or BG.scrollStep or 20)
        bar:SetValue(math.max(minValue, math.min(value, maxValue)))
    end

    function BiaoGe_ModernScrollBarTemplate_OnLoad(self)
        self:SetMinMaxValues(0, 0)
        self:SetValue(0)
        self:SetValueStep(1)
        self:EnableMouseWheel(true)
        self:Hide()
    end

    function BiaoGe_ModernScrollBarTemplate_OnValueChanged(self, value)
        local scroll = self:GetParent()
        BiaoGe_ModernScrollThumbButton_UpdatePosition(self)
        if scroll.modernVisibleExtent ~= nil then return end
        if scroll.modernScrollSyncing then return end
        scroll.modernScrollSyncing = true
        scroll:SetVerticalScroll(value)
        scroll.modernScrollSyncing = nil
    end

    function BiaoGe_ModernScrollBarTemplate_OnMouseWheel(self, delta)
        BiaoGe_ModernScrollFrameTemplate_OnMouseWheel(self:GetParent(), delta)
    end

    function BiaoGe_ModernScrollBarTemplate_OnEnter(self)
        -- self:GetThumbTexture():SetColorTexture(unpack(c2))
    end

    function BiaoGe_ModernScrollBarTemplate_OnLeave(self)
        -- self:GetThumbTexture():SetColorTexture(unpack(c1))
    end

    function BiaoGe_ModernScrollTrackButton_OnLoad(self)
        self:SetFrameLevel(self:GetParent():GetFrameLevel() + 1)
        self:EnableMouseWheel(true)
    end

    function BiaoGe_ModernScrollTrackButton_OnMouseDown(self, button)
        if button ~= "LeftButton" then return end

        local bar = self:GetParent()
        local thumbButton = bar.ThumbButton
        local minValue, maxValue = bar:GetMinMaxValues()
        local valueRange = maxValue - minValue
        local travel = bar:GetHeight() - 4 - thumbButton:GetHeight()
        local top = bar:GetTop()
        if travel <= 0 or valueRange <= 0 or not top then return end

        local _, cursorY = GetCursorPosition()
        cursorY = cursorY / bar:GetEffectiveScale()
        local ratio = (top - 2 - thumbButton:GetHeight() / 2 - cursorY) / travel
        ratio = math.max(0, math.min(ratio, 1))
        bar:SetValue(minValue + ratio * valueRange)
    end

    function BiaoGe_ModernScrollTrackButton_OnMouseWheel(self, delta)
        BiaoGe_ModernScrollBarTemplate_OnMouseWheel(self:GetParent(), delta)
    end

    local function ModernScrollThumbButton_StopDragging(self)
        self.modernDragging = nil
        self.modernStartCursorY = nil
        self.modernStartValue = nil
        self:SetScript("OnUpdate", nil)
        SetModernScrollThumbButtonColor(self, self:IsMouseOver() and c2 or c1)
    end

    local function ModernScrollThumbButton_OnUpdate(self)
        if not IsMouseButtonDown("LeftButton") then
            ModernScrollThumbButton_StopDragging(self)
            return
        end

        local bar = self:GetParent()
        local minValue, maxValue = bar:GetMinMaxValues()
        local valueRange = maxValue - minValue
        local travel = (bar:GetHeight() - 4 - self:GetHeight()) * bar:GetEffectiveScale()
        if travel <= 0 or valueRange <= 0 then return end

        local _, cursorY = GetCursorPosition()
        local deltaY = cursorY - self.modernStartCursorY
        local value = self.modernStartValue - deltaY / travel * valueRange
        bar:SetValue(math.max(minValue, math.min(value, maxValue)))
    end

    function BiaoGe_ModernScrollThumbButton_OnLoad(self)
        local bar = self:GetParent()
        self:SetFrameLevel(bar:GetFrameLevel() + 2)
        self:SetWidth(bar:GetWidth())

        self.TopMask = self:CreateMaskTexture()
        self.TopMask:SetTexture("Interface/CharacterFrame/TempPortraitAlphaMaskSmall")
        self.Top:AddMaskTexture(self.TopMask)

        self.BottomMask = self:CreateMaskTexture()
        self.BottomMask:SetTexture("Interface/CharacterFrame/TempPortraitAlphaMaskSmall")
        self.Bottom:AddMaskTexture(self.BottomMask)

        BiaoGe_ModernScrollThumbButton_UpdateShape(self)
        BiaoGe_ModernScrollThumbButton_UpdatePosition(bar)
        SetModernScrollThumbButtonColor(self, c1)
    end

    function BiaoGe_ModernScrollThumbButton_OnEnter(self)
        if not self.modernDragging then
            SetModernScrollThumbButtonColor(self, c2)
        end
    end

    function BiaoGe_ModernScrollThumbButton_OnLeave(self)
        if not self.modernDragging then
            SetModernScrollThumbButtonColor(self, c1)
        end
    end

    function BiaoGe_ModernScrollThumbButton_OnMouseDown(self, button)
        if button ~= "LeftButton" then return end

        local _, cursorY = GetCursorPosition()
        self.modernDragging = true
        self.modernStartCursorY = cursorY
        self.modernStartValue = self:GetParent():GetValue()
        self:SetScript("OnUpdate", ModernScrollThumbButton_OnUpdate)
    end

    function BiaoGe_ModernScrollThumbButton_OnMouseUp(self, button)
        if button == "LeftButton" and self.modernDragging then
            ModernScrollThumbButton_StopDragging(self)
        end
    end

    local function SetModernHorizontalScrollThumbButtonColor(self, color)
        self.Left:SetColorTexture(unpack(color))
        self.Middle:SetColorTexture(unpack(color))
        self.Right:SetColorTexture(unpack(color))
    end

    function BiaoGe_ModernHorizontalScrollThumbButton_UpdateShape(self)
        local textureHeight = self.textureHeight or 8
        local radius = math.min(textureHeight / 2, self:GetWidth() / 2)

        self.Left:ClearAllPoints()
        self.Left:SetSize(radius, textureHeight)
        self.Left:SetPoint("LEFT")

        self.Middle:ClearAllPoints()
        self.Middle:SetHeight(textureHeight)
        self.Middle:SetPoint("LEFT", radius, 0)
        self.Middle:SetPoint("RIGHT", -radius, 0)

        self.Right:ClearAllPoints()
        self.Right:SetSize(radius, textureHeight)
        self.Right:SetPoint("RIGHT")

        if self.LeftMask then
            self.LeftMask:ClearAllPoints()
            self.LeftMask:SetSize(radius * 2, textureHeight)
            self.LeftMask:SetPoint("CENTER", self.Left, "RIGHT")

            self.RightMask:ClearAllPoints()
            self.RightMask:SetSize(radius * 2, textureHeight)
            self.RightMask:SetPoint("CENTER", self.Right, "LEFT")
        end
    end

    function BiaoGe_ModernHorizontalScrollThumbButton_UpdatePosition(bar)
        local thumbButton = bar.ThumbButton
        if not thumbButton then return end

        local minValue, maxValue = bar:GetMinMaxValues()
        local valueRange = maxValue - minValue
        local ratio = 0
        if valueRange > 0 then
            ratio = (bar:GetValue() - minValue) / valueRange
        end

        local travel = math.max(0, bar:GetWidth() - 4 - thumbButton:GetWidth())
        thumbButton:ClearAllPoints()
        thumbButton:SetPoint("LEFT", bar, "LEFT", 2 + travel * ratio, 0)
    end

    function BiaoGe_ModernHorizontalScrollFrameTemplate_Update(self)
        local bar = self.ScrollBar
        if not bar then return end

        local trackWidth = bar:GetWidth() - 4
        if trackWidth <= 0 then return end

        local visibleExtent
        local totalExtent
        if self.modernVisibleExtent ~= nil and self.modernTotalExtent ~= nil then
            visibleExtent = self.modernVisibleExtent
            totalExtent = self.modernTotalExtent
        else
            visibleExtent = self:GetWidth()
            totalExtent = visibleExtent + self:GetHorizontalScrollRange()
        end

        local thumbWidth = trackWidth
        if totalExtent and totalExtent > 0 then
            thumbWidth = trackWidth * math.min(1, visibleExtent / totalExtent)
        end

        local minThumbWidth = self.minThumbWidth or 24
        thumbWidth = math.max(math.min(minThumbWidth, trackWidth), thumbWidth)
        thumbWidth = math.min(trackWidth, thumbWidth)
        bar:GetThumbTexture():SetWidth(thumbWidth)
        if bar.ThumbButton then
            bar.ThumbButton:SetWidth(thumbWidth)
            bar.ThumbButton:SetHeight(bar:GetHeight())
            BiaoGe_ModernHorizontalScrollThumbButton_UpdateShape(bar.ThumbButton)
            BiaoGe_ModernHorizontalScrollThumbButton_UpdatePosition(bar)
        end

        local _, maxValue = bar:GetMinMaxValues()
        local noOverflow
        if self.modernVisibleExtent ~= nil and self.modernTotalExtent ~= nil then
            noOverflow = self.modernTotalExtent <= self.modernVisibleExtent
        else
            noOverflow = maxValue <= 1
        end
        if self.alwaysHideScrollBar or noOverflow then
            bar:Hide()
        else
            bar:Show()
        end
    end

    function BiaoGe_ModernHorizontalScrollFrameTemplate_SetScrollExtent(self, visibleExtent, totalExtent)
        self.modernVisibleExtent = visibleExtent
        self.modernTotalExtent = totalExtent
        BiaoGe_ModernHorizontalScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernHorizontalScrollFrameTemplate_ClearScrollExtent(self)
        self.modernVisibleExtent = nil
        self.modernTotalExtent = nil
        BiaoGe_ModernHorizontalScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernHorizontalScrollFrameTemplate_OnLoad(self)
        self:EnableMouse(true)
        self:EnableMouseWheel(true)
        self.SetScrollExtent = BiaoGe_ModernHorizontalScrollFrameTemplate_SetScrollExtent
        self.ClearScrollExtent = BiaoGe_ModernHorizontalScrollFrameTemplate_ClearScrollExtent
        self.ScrollBar.scrollStep = BG.scrollStep
        BiaoGe_ModernHorizontalScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernHorizontalScrollFrameTemplate_OnScrollRangeChanged(self, xRange, yRange)
        if self.modernVisibleExtent ~= nil then
            BiaoGe_ModernHorizontalScrollFrameTemplate_Update(self)
            return
        end

        local bar = self.ScrollBar
        xRange = math.max(0, xRange or 0)

        self.modernScrollSyncing = true
        bar:SetMinMaxValues(0, xRange)
        local value = math.min(bar:GetValue(), xRange)
        bar:SetValue(value)
        self:SetHorizontalScroll(value)
        self.modernScrollSyncing = nil

        BiaoGe_ModernHorizontalScrollFrameTemplate_Update(self)
    end

    function BiaoGe_ModernHorizontalScrollFrameTemplate_OnHorizontalScroll(self, offset)
        if self.modernVisibleExtent ~= nil then return end
        if self.modernScrollSyncing then return end
        self.modernScrollSyncing = true
        self.ScrollBar:SetValue(offset)
        self.modernScrollSyncing = nil
    end

    function BiaoGe_ModernHorizontalScrollFrameTemplate_OnMouseWheel(self, delta)
        local bar = self.ScrollBar
        local minValue, maxValue = bar:GetMinMaxValues()
        local value = bar:GetValue() - delta * (bar.scrollStep or BG.scrollStep or 20)
        bar:SetValue(math.max(minValue, math.min(value, maxValue)))
    end

    function BiaoGe_ModernHorizontalScrollBarTemplate_OnLoad(self)
        self:SetMinMaxValues(0, 0)
        self:SetValue(0)
        self:SetValueStep(1)
        self:EnableMouseWheel(true)
        self:Hide()
    end

    function BiaoGe_ModernHorizontalScrollBarTemplate_OnValueChanged(self, value)
        local scroll = self:GetParent()
        BiaoGe_ModernHorizontalScrollThumbButton_UpdatePosition(self)
        if scroll.modernVisibleExtent ~= nil then return end
        if scroll.modernScrollSyncing then return end
        scroll.modernScrollSyncing = true
        scroll:SetHorizontalScroll(value)
        scroll.modernScrollSyncing = nil
    end

    function BiaoGe_ModernHorizontalScrollBarTemplate_OnMouseWheel(self, delta)
        BiaoGe_ModernHorizontalScrollFrameTemplate_OnMouseWheel(self:GetParent(), delta)
    end

    function BiaoGe_ModernHorizontalScrollTrackButton_OnLoad(self)
        self:SetFrameLevel(self:GetParent():GetFrameLevel() + 1)
        self:EnableMouseWheel(true)
    end

    function BiaoGe_ModernHorizontalScrollTrackButton_OnMouseDown(self, button)
        if button ~= "LeftButton" then return end

        local bar = self:GetParent()
        local thumbButton = bar.ThumbButton
        local minValue, maxValue = bar:GetMinMaxValues()
        local valueRange = maxValue - minValue
        local travel = bar:GetWidth() - 4 - thumbButton:GetWidth()
        local left = bar:GetLeft()
        if travel <= 0 or valueRange <= 0 or not left then return end

        local cursorX = GetCursorPosition()
        cursorX = cursorX / bar:GetEffectiveScale()
        local ratio = (cursorX - left - 2 - thumbButton:GetWidth() / 2) / travel
        ratio = math.max(0, math.min(ratio, 1))
        bar:SetValue(minValue + ratio * valueRange)
    end

    function BiaoGe_ModernHorizontalScrollTrackButton_OnMouseWheel(self, delta)
        BiaoGe_ModernHorizontalScrollBarTemplate_OnMouseWheel(self:GetParent(), delta)
    end

    function BiaoGe_ModernHorizontalScrollBarTemplate_OnSizeChanged(self)
        BiaoGe_ModernHorizontalScrollFrameTemplate_Update(self:GetParent())
    end

    local function ModernHorizontalScrollThumbButton_StopDragging(self)
        self.modernDragging = nil
        self.modernStartCursorX = nil
        self.modernStartValue = nil
        self:SetScript("OnUpdate", nil)
        SetModernHorizontalScrollThumbButtonColor(self, self:IsMouseOver() and c2 or c1)
    end

    local function ModernHorizontalScrollThumbButton_OnUpdate(self)
        if not IsMouseButtonDown("LeftButton") then
            ModernHorizontalScrollThumbButton_StopDragging(self)
            return
        end

        local bar = self:GetParent()
        local minValue, maxValue = bar:GetMinMaxValues()
        local valueRange = maxValue - minValue
        local travel = (bar:GetWidth() - 4 - self:GetWidth()) * bar:GetEffectiveScale()
        if travel <= 0 or valueRange <= 0 then return end

        local cursorX = GetCursorPosition()
        local deltaX = cursorX - self.modernStartCursorX
        local value = self.modernStartValue + deltaX / travel * valueRange
        bar:SetValue(math.max(minValue, math.min(value, maxValue)))
    end

    function BiaoGe_ModernHorizontalScrollThumbButton_OnLoad(self)
        local bar = self:GetParent()
        self:SetFrameLevel(bar:GetFrameLevel() + 2)
        self:SetHeight(bar:GetHeight())

        self.LeftMask = self:CreateMaskTexture()
        self.LeftMask:SetTexture("Interface/CharacterFrame/TempPortraitAlphaMaskSmall")
        self.Left:AddMaskTexture(self.LeftMask)

        self.RightMask = self:CreateMaskTexture()
        self.RightMask:SetTexture("Interface/CharacterFrame/TempPortraitAlphaMaskSmall")
        self.Right:AddMaskTexture(self.RightMask)

        BiaoGe_ModernHorizontalScrollThumbButton_UpdateShape(self)
        BiaoGe_ModernHorizontalScrollThumbButton_UpdatePosition(bar)
        SetModernHorizontalScrollThumbButtonColor(self, c1)
    end

    function BiaoGe_ModernHorizontalScrollThumbButton_OnEnter(self)
        if not self.modernDragging then
            SetModernHorizontalScrollThumbButtonColor(self, c2)
        end
    end

    function BiaoGe_ModernHorizontalScrollThumbButton_OnLeave(self)
        if not self.modernDragging then
            SetModernHorizontalScrollThumbButtonColor(self, c1)
        end
    end

    function BiaoGe_ModernHorizontalScrollThumbButton_OnMouseDown(self, button)
        if button ~= "LeftButton" then return end

        local cursorX = GetCursorPosition()
        self.modernDragging = true
        self.modernStartCursorX = cursorX
        self.modernStartValue = self:GetParent():GetValue()
        self:SetScript("OnUpdate", ModernHorizontalScrollThumbButton_OnUpdate)
    end

    function BiaoGe_ModernHorizontalScrollThumbButton_OnMouseUp(self, button)
        if button == "LeftButton" and self.modernDragging then
            ModernHorizontalScrollThumbButton_StopDragging(self)
        end
    end
end

------------------右键通知框清除关注------------------
function BG.CancelGuanZhu(link)
    local name, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(link)
    local yes
    for _, FB in pairs(BG.FBtable) do
        for b = 1, Maxb[FB] do
            for i = 1, BG.GetMaxi(FB, b) do
                local bt = BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]
                if bt then
                    if GetItemID(link) == GetItemID(bt:GetText()) then
                        BiaoGe[FB]["boss" .. b]["guanzhu" .. i] = nil
                        BG.Frame[FB]["boss" .. b]["guanzhu" .. i]:Hide()
                        yes = true
                    end
                end
            end
        end
    end
    if yes then
        BG.FrameLootMsg:AddMessage(BG.STC_r1(format("已取消关注装备：%s",
            AddTexture(Texture) .. link)))
    end
end

------------------通知框关注装备------------------
function BG.AddGuanZhu(link)
    local name, link, quality, level, _, _, _, _, _, Texture, _, typeID = GetItemInfo(link)
    local yes
    for _, FB in pairs(BG.FBtable) do
        for b = 1, Maxb[FB] do
            for i = 1, BG.GetMaxi(FB, b) do
                local bt = BG.Frame[FB]["boss" .. b]["zhuangbei" .. i]
                if bt then
                    if GetItemID(link) == GetItemID(bt:GetText()) then
                        BiaoGe[FB]["boss" .. b]["guanzhu" .. i] = true
                        BG.Frame[FB]["boss" .. b]["guanzhu" .. i]:Show()
                        yes = true
                    end
                end
            end
        end
    end
    if yes then
        BG.FrameLootMsg:AddMessage(BG.STC_g2(format(L["已成功关注装备：%s。团长拍卖此装备时会提醒"],
            AddTexture(Texture) .. link)))
    end
end

------------------金额自动加零------------------
function BG.UpdateTwo0(bt)
    if BiaoGe.options["autoAdd0"] == 1 and bt:HasFocus() and not IsModifierKeyDown() then
        local text = bt:GetText()
        local numtext = tonumber(text)
        local len = strlen(text)
        if numtext then
            if numtext == 0 and len == 2 then
                bt:SetText("")
                return
            end

            if numtext ~= 0 and len == 1 then
                bt:Insert("00")
                bt:SetCursorPosition(1)
            end
        end
    end
end

function BG.auctionLogFrame_InsertLink(text)
    if BG.auctionLogFrame.changeFrame.zhuangbei:HasFocus() then
        BG.auctionLogFrame.changeFrame.zhuangbei:SetText(text:gsub("(|h|r)H", "%1"))
        BG.auctionLogFrame.changeFrame.zhuangbei:SetCursorPosition(0)
        BG.auctionLogFrame.changeFrame.zhuangbei:ClearFocus()
        return true
    elseif BG.auctionLogFrame.serachEdit:HasFocus() then
        BG.auctionLogFrame.serachEdit:SetText(text:match("%[(.+)%]"))
        BG.auctionLogFrame.serachEdit:SetCursorPosition(0)
        return true
    end
end

function BG.InsertLink(text, isZhuangbeiList)
    if BG.auctionLogFrame_InsertLink(text) then
        return
    end

    if AuctionatorShoppingFrame and AuctionatorShoppingFrame:IsVisible() then
        -- 与 Auctionator 监听的接口保持一致，旧别名不会触发新接口的钩子。
        if ChatFrameUtil and ChatFrameUtil.InsertLink then
            ChatFrameUtil.InsertLink(text)
        else
            ChatEdit_InsertLink(text)
        end
        return
    end

    if AuctionHouseFrame and AuctionHouseFrame.SearchBar and AuctionHouseFrame.SearchBar:IsVisible() then
        ChatEdit_InsertLink(text)
        return
    end

    if AuctionFrameBrowse and AuctionFrameBrowse:IsVisible() then
        if BG.IsTitan then
            BG.EditCopyLink(text)
        else
            ChatEdit_InsertLink(text)
        end
        return
    end

    local isMyEdit = GetCurrentKeyBoardFocus()
    if (not isMyEdit or isZhuangbeiList) and (not AuctionHouseFrame or not AuctionHouseFrame:IsVisible()) then
        ChatEdit_ActivateChat(ChatEdit_ChooseBoxForSend())
    end
    ChatEdit_InsertLink(text)
end

local function CreateCopyDialog(prompt)
    return {
        text = prompt,
        button1 = OKAY,
        hasEditBox = 1,
        maxLetters = 0,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        OnShow = function(self, text)
            local edit = self.EditBox or self.editBox
            self.BGPreviousFocusLost = edit:GetScript("OnEditFocusLost")
            edit:SetScript("OnEditFocusLost", function() self:Hide() end)
            edit:SetText(text)
            edit:SetFocus()
            edit:HighlightText()
        end,
        OnHide = function(self)
            local edit = self.EditBox or self.editBox
            edit:SetScript("OnEditFocusLost", self.BGPreviousFocusLost)
            self.BGPreviousFocusLost = nil
        end,
        EditBoxOnTextChanged = function(edit)
            if edit:GetText() == "" and edit:HasFocus() then
                edit:GetParent():Hide()
            end
        end,
        EditBoxOnEscapePressed = function(edit)
            edit:GetParent():Hide()
        end,
    }
end

StaticPopupDialogs["BiaoGe_Copy_Text"] = CreateCopyDialog(L["按下 Ctrl+X 复制文本"])
StaticPopupDialogs["BiaoGe_Copy_Money"] = CreateCopyDialog(L["按下 Ctrl+X 复制金额"])

local copyTextMeasure = UIParent:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
copyTextMeasure:Hide()

function BG.ShowCopyText(text, dialogName)
    if text == nil or text == "" then return end
    text = tostring(text)
    dialogName = dialogName or "BiaoGe_Copy_Text"
    copyTextMeasure:SetText(text)
    local textWidth = math.ceil(copyTextMeasure:GetStringWidth()) + 50
    local dialog = StaticPopupDialogs[dialogName]
    -- 怀旧服会把超过 260 的部分反复加到旧弹窗宽度上，长文本改用原生宽版布局。
    dialog.wide = textWidth > 260
    dialog.editBoxWidth = math.max(200, math.min(textWidth, 500))
    return StaticPopup_Show(dialogName, nil, nil, text)
end

function BG.EditCopyLink(link)
    if link then
        BG.ShowCopyText(format('"%s"', link:match("%[(.-)%]") or link))
    end
end

function BG.FindDropdownItem(dropdown, text)
    local name = dropdown:GetName()
    for i = 1, UIDROPDOWNMENU_MAXBUTTONS do
        local dropdownItem = _G[name .. 'Button' .. i]
        if dropdownItem:IsShown() and dropdownItem:GetText() == text then
            return i, dropdownItem
        end
    end
end

local r, g, b = GetClassColor(select(2, UnitClass("player")))
local borderAlpha = 1
function BG.CreateButton(parent, dark)
    local alpha = dark and 1 or .7
    local alpha2 = dark and .5 or .1
    local alpha3 = dark and 1 or .3
    local blackup = CreateColor(.3, .3, .3, alpha)
    local blackdown = CreateColor(0, 0, 0, alpha)
    local classColorup = CreateColor(r, g, b, alpha)
    local classColordown = CreateColor(r, g, b, alpha2)
    local disColorup = CreateColor(.5, .5, .5, alpha)
    local disColordown = CreateColor(0, 0, 0, alpha3)
    local bt = CreateFrame("Button", nil, parent, "BackdropTemplate")
    bt:SetBackdrop({
        edgeFile = "Interface/ChatFrame/ChatFrameBackground",
        edgeSize = 1,
    })
    bt:SetBackdropBorderColor(0, 0, 0, borderAlpha)
    bt.bg = bt:CreateTexture(nil, "BACKGROUND")
    bt.bg:SetAllPoints()
    bt.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
    bt.bg:SetGradient("VERTICAL", blackdown, blackup)
    local t = bt:CreateFontString()
    t:SetAllPoints()
    t:SetTextColor(1, .82, 0)
    t:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    bt:SetFontString(t)

    hooksecurefunc(bt, "SetScript", function(arg1, arg2, ...)
        if arg2 == "OnEnter" then
            bt:HookScript("OnEnter", function()
                bt.bg:SetGradient("VERTICAL", classColordown, classColorup)
                bt:SetBackdropBorderColor(r, g, b, borderAlpha)
                bt:GetFontString():SetTextColor(1, 1, 1)
            end)
        elseif arg2 == "OnLeave" then
            bt:HookScript("OnLeave", function()
                GameTooltip:Hide()
                bt.bg:SetGradient("VERTICAL", blackdown, blackup)
                bt:SetBackdropBorderColor(0, 0, 0, borderAlpha)
                bt:GetFontString():SetTextColor(1, .82, 0)
            end)
        end
    end)
    hooksecurefunc(bt, "SetEnabled", function(arg1, arg2, ...)
        if arg2 == true then
            bt.bg:SetGradient("VERTICAL", blackdown, blackup)
            bt:GetFontString():SetTextColor(1, .82, 0)
        elseif arg2 == false then
            bt.bg:SetGradient("VERTICAL", disColordown, disColorup)
            bt:GetFontString():SetTextColor(.5, .5, .5)
        end
    end)
    function bt:Disable()
        self:SetEnabled(false)
    end

    function bt:Enable()
        self:SetEnabled(true)
    end

    bt:SetScript("OnEnter", nil)
    bt:SetScript("OnLeave", nil)
    return bt
end

function BG.CreateHighLightAnim(self, w, h)
    local f = CreateFrame("Frame", nil, self)
    f:SetPoint("CENTER")
    f:SetSize(self:GetSize())
    local tex = f:CreateTexture()
    tex:SetSize(f:GetWidth() + (w or 0), f:GetHeight() + (h or 0))
    tex:SetPoint("CENTER", 0, -1)
    tex:SetAtlas("ShipMission_FollowerListButton-Select")
    local tex = f:CreateTexture()
    tex:SetSize(f:GetWidth(), f:GetHeight())
    tex:SetPoint("CENTER", 0, -1)
    tex:SetAtlas("GarrMission_ListGlow-Select")

    f.flashGroup = f:CreateAnimationGroup()
    for i = 1, 3 do
        local fade = f.flashGroup:CreateAnimation('Alpha')
        fade:SetChildKey('flash')
        fade:SetOrder(i * 2)
        fade:SetDuration(.4)
        fade:SetFromAlpha(.1)
        fade:SetToAlpha(1)

        local fade = f.flashGroup:CreateAnimation('Alpha')
        fade:SetChildKey('flash')
        fade:SetOrder(i * 2 + 1)
        fade:SetDuration(.4)
        fade:SetFromAlpha(1)
        fade:SetToAlpha(.1)
    end
    f.flashGroup:Play()
    f.flashGroup:SetLooping("REPEAT")
    return f
end

function BG.GetAllFB(firstFB)
    local firstFB = firstFB or BG.FB1
    local FBtable = { firstFB }
    for i, FB in ipairs(BG.FBtable) do
        if FB ~= firstFB then
            tinsert(FBtable, FB)
        end
    end
    return FBtable
end

function BG.CreateMainFrame()
    local r, g, b = GetClassRGB(nil, "player")
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    f:SetBackdrop({
        edgeFile = "Interface/ChatFrame/ChatFrameBackground",
        edgeSize = 1,
    })
    f:SetBackdropBorderColor(r, g, b, BG.borderAlpha)
    f:SetPoint("CENTER")
    f:SetMovable(true)
    f:SetToplevel(true)
    f:SetScript("OnMouseUp", function(self)
        self:StopMovingOrSizing()
    end)
    f:SetScript("OnMouseDown", function(self)
        self:StartMoving()
    end)

    local l = f:CreateLine()
    l:SetColorTexture(r, g, b, BG.borderAlpha)
    l:SetStartPoint("TOPLEFT", 1, -21)
    l:SetEndPoint("TOPRIGHT", -1, -21)
    l:SetThickness(1)

    f.titleBg = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    f.titleBg:SetPoint("TOPLEFT")
    f.titleBg:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, -22)
    f.titleBg:SetTexture("Interface\\Buttons\\WHITE8x8")
    f.titleBg:SetGradient("VERTICAL", CreateColor(r, g, b, .2), CreateColor(r, g, b, .0))

    f.Bg = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    f.Bg:SetAllPoints()
    f.Bg:SetColorTexture(.01, .01, .01, .8)

    BG.CreateCloseButton(f)

    f.titleText = f:CreateFontString()
    f.titleText:SetPoint("TOP", 0, -4)
    f.titleText:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
    f.titleText:SetTextColor(RGB("00BFFF"))
    return f
end

local editMixin = {}
function editMixin:HasStickyFocus()
    return true
end

function BG.SetEditStickyFocus(edit)
    edit.HasStickyFocus = editMixin.HasStickyFocus
end

function BG.SetEditBaseClass(edit, notClearOnRightButton)
    edit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    edit:HookScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    edit:HookScript("OnEditFocusGained", function(self)
        BG.lastfocus = self
    end)
    if not notClearOnRightButton then
        edit:HookScript("OnMouseDown", function(self, button)
            if button == "RightButton" then
                self:SetEnabled(false)
                self:SetText("")
            end
        end)
        edit:HookScript("OnMouseUp", function(self, enter)
            if enter == "RightButton" then
                self:SetEnabled(true)
            end
        end)
    end
    BG.SetEditStickyFocus(edit)
end

function BG.PairFBItem(func, bossNum, all, FB)
    local FB = FB or BG.FB1
    local startB, endB
    if all then
        startB, endB = 1, Maxb[FB] + 2
    elseif bossNum then
        startB, endB = bossNum, bossNum
    else
        startB, endB = 1, Maxb[FB]
    end
    for b = startB, endB, 1 do
        local bossTbl = BG.Frame[FB]["boss" .. b]
        for i = 1, BG.GetMaxi(FB, b) do
            local item = bossTbl["zhuangbei" .. i]
            local buyer = bossTbl["maijia" .. i]
            local money = bossTbl["jine" .. i]
            if func(item, buyer, money, b, i) then return true end
        end
    end
end

function BG.CreateExportFrame(title, text)
    if BG.freeClearBiaoGeFrame then
        BG.freeClearBiaoGeFrame:Hide()
    end
    if BG.exportFrame then
        BG.exportFrame:SetShown(not BG.exportFrame:IsVisible())
    else
        local f = CreateFrame("Frame", nil, BG.MainFrame, "BackdropTemplate")
        f:SetBackdrop({
            bgFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeFile = "Interface/ChatFrame/ChatFrameBackground",
            edgeSize = 1,
        })
        f:SetBackdropColor(0, 0, 0, 0.9)
        f:SetBackdropBorderColor(1, 1, 1, BG.borderAlpha)
        f:SetPoint("CENTER")
        f:SetSize(350, 450)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:SetFrameStrata("HIGH")
        f:SetScript("OnHide", function(self)
            self:Hide()
        end)
        f:SetScript("OnMouseUp", function(self)
            self:StopMovingOrSizing()
        end)
        f:SetScript("OnMouseDown", function(self)
            self:StartMoving()
        end)
        BG.exportFrame = f

        BG.CreateCloseButton(f)

        local l = f:CreateLine()
        l:SetColorTexture(1, 1, 1, BG.borderAlpha)
        l:SetStartPoint("TOPLEFT", 1, -21)
        l:SetEndPoint("TOPRIGHT", -1, -21)
        l:SetThickness(1)

        f.titleText = f:CreateFontString()
        f.titleText:SetPoint("TOP", 0, -2)
        f.titleText:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")

        local scroll = CreateFrame("ScrollFrame", nil, f, BG.scrollTemplate) -- 滚动
        scroll:SetWidth(f:GetWidth() - 30)
        scroll:SetHeight(f:GetHeight() - 29)
        scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 5, -25)
        scroll.ScrollBar.scrollStep = BG.scrollStep
        f.scroll = scroll
        BG.CreateSrollBarBackdrop(scroll.ScrollBar)

        local edit = CreateFrame("EditBox", nil, f) -- 子框架
        edit:SetFont(BIAOGE_TEXT_FONT, 15, "OUTLINE")
        edit:SetWidth(scroll:GetWidth())
        edit:SetHeight(scroll:GetHeight())
        edit:SetMultiLine(true)
        scroll:SetScrollChild(edit)
        f.edit = edit
        edit:SetScript("OnEscapePressed", function(self)
            f:Hide()
        end)
    end
    BG.exportFrame.titleText:SetText(title)
    BG.exportFrame.edit:SetText(text)
    BG.exportFrame.edit:SetFocus()
    BG.exportFrame.edit:HighlightText()
    BG.After(0, function()
        BG.SetScrollBottom(BG.exportFrame.scroll, BG.exportFrame.edit)
    end)
end

function BG.GetFBHeightOffset(FB)
    return FB == 'ULDtitan' and -15 or -15
end

function BG.SetEditBg(edit)
    edit.Left = edit:CreateTexture()
    edit.Left:SetPoint("LEFT", -5, 0)
    edit.Left:SetSize(8, 20)
    edit.Left:SetTexture("interface/common/commonsearch")
    edit.Left:SetTexCoord(.88, .95, .01, .31)

    edit.Right = edit:CreateTexture()
    edit.Right:SetPoint("RIGHT", 0, 0)
    edit.Right:SetSize(8, 20)
    edit.Right:SetTexture("interface/common/commonsearch")
    edit.Right:SetTexCoord(0, .07, .338, .638)

    edit.Middle = edit:CreateTexture()
    edit.Middle:SetSize(10, 20)
    edit.Middle:SetPoint("LEFT", edit.Left, "RIGHT", 0, 0)
    edit.Middle:SetPoint("RIGHT", edit.Right, "LEFT", 0, 0)
    edit.Middle:SetTexture("interface/common/commonsearch")
    edit.Middle:SetTexCoord(0, .8, .01, .31)

    edit:SetFont(BIAOGE_TEXT_FONT, 14, "OUTLINE")
    edit:SetScript("OnTabPressed", EditBox_OnTabPressed)
    edit:SetScript("OnEscapePressed", EditBox_ClearFocus)
    edit:SetScript("OnEditFocusLost", EditBox_ClearHighlight)
    edit:SetScript("OnEditFocusGained", EditBox_HighlightText)
end

function BG.GetBossIndexByBossID(bossID, FB)
    FB = FB or BG.FB2
    if bossID and BG.Loot.encounterID[FB] then
        for numb, bossIDs in ipairs(BG.Loot.encounterID[FB]) do
            for _, _bossID in ipairs(bossIDs) do
                if bossID and (bossID == _bossID) then
                    return numb
                end
            end
        end
    end
end

function BG.GetLeiTingItem(itemID, FB)
    FB = FB or BG.FB1
    return BG.Loot.LeiTing and BG.Loot.LeiTing[FB] and BG.Loot.LeiTing[FB][itemID] or itemID
end
