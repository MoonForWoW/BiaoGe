if not BG.IsForever then return end

local _, ns = ...

local GetItemInfo = GetItemInfo or C_Item.GetItemInfo

local LibBG = ns.LibBG
local L = ns.L

local Size = ns.Size
local ClassQuest = ns.ClassQuest
local RR = ns.RR
local NN = ns.NN
local RN = ns.RN

local pt = print

local _, classFilename, classID = UnitClass("player")
--[[
1	Warrior	WARRIOR	
2	Paladin	PALADIN	
3	Hunter	HUNTER	
4	Rogue	ROGUE	
5	Priest	PRIEST	
6	Death Knight	DEATHKNIGHT
7	Shaman	SHAMAN	
8	Mage	MAGE	
9	Warlock	WARLOCK	
10	Monk	MONK
11	Druid	DRUID	
]]

-- 副本掉落
do
    -- P1
    do
        local FB = "UBRSforever"
        do
            BG.Loot[FB].N.boss1 = { 16672, 12929, 12927, 12905, 12926, 23320 }
            BG.Loot[FB].N.boss2 = { 12590, 16733, 12587, 12936, 18104, 12935, 18102, 22247, 18103, 12940, 12939, 12583, 12871, 16669, 22225, 12960, 12953, 12952, 13522, }
            BG.Loot[FB].N.boss3 = { 16729, 12967, 12968, 12966, 12965, 12963, 12964, 22311, 12709, 12969, 24101, 19227 }
            BG.Loot[FB].N.boss4 = { 12592, 22267, 13141, 22269, 13142, 13098, 22268, 22253, 12602, 15730, 13519, 16690, 16688, 16700, 16721, 16706, 16674, 16666, 16726, 16730 }
            BG.Loot[FB].N.boss5 = { 22302, 22340, 22337, 22343, 22342, 22339, 22336, 22335, }
            BG.Loot[FB].N.boss6 = {
                -- 小怪
                24102, 13260, 16696, 16683, 16703, 16713, 16681, 16680, 16673, 16735, 16247,
                -- 索拉卡・火冠
                16695, 12609, 12603, 12589, 12606, 18657,
                -- 杰德
                12604, 12930, 12605,
                -- 古拉鲁克
                13502, 13498, 18047, 18048, 12834, 12837, 18779, 12806, 12696,
            }
            for b = 1, 5 do
                BG.Loot[FB].N["boss" .. b .. "other"] = {}
            end
        end

        local FB = "BDforever"
        do
            BG.Loot[FB].N.boss1 = { 278615, 278666, 278616, 278611, 278657, 278555, 278656, 278607, 279493, 18204, }
            BG.Loot[FB].N.boss2 = { 278668, 278669, 278958, 278961, 278962, 278963, 278947, 278960, 279497, }
            BG.Loot[FB].N.boss3 = { 278664, 278659, 278934, 278938, 278939, 278660, 278935, 278942, 279496, }
            BG.Loot[FB].N.boss4 = { 278661, 278931, 278933, }
            BG.Loot[FB].N.boss5 = { 278662, 278614, 278658, 278919, 278921, }
            BG.Loot[FB].N.boss6 = {}
            BG.Loot[FB].N.boss7 = {}
            BG.Loot[FB].N.boss8 = {}
            BG.Loot[FB].N.boss9 = { 278992, 279295, 279303, 279304, 279305, 279311, 279314, 279318, 279319, 279511, 279512, }
        end

        local FB = "HSforever"
        do
            BG.Loot[FB].N.boss1 = { 278208, 278207, 278213, 278215, 278206, 278214, 278513, 278202, 278204, 278210, 278519, 278209, 278509, 278211, 278203, 278205, 278212, 278496, }
            BG.Loot[FB].N.boss2 = { 279484, 278237, 278250, 278270, 278511, 278236, 278238, 278240, 278248, 278251, 279485, 279486, 278217, 278253, 278239, 278247, 278271, 272403, }
            BG.Loot[FB].N.boss3 = { 278254, 278266, 278520, }
            BG.Loot[FB].N.boss4 = { 278275, 278280, 278546, 278220, 278272, 278273, 278278, 278294, 278219, }
            BG.Loot[FB].N.boss5 = { 278425, 278514, 278419, 278426, 278418, 278420, 278510, 278227, 278413, 278416, 278508, 278417, 278421, 278414, 278424, 278226, 278422, 278503, }
            BG.Loot[FB].N.boss6 = { 278431, 278442, 278428, 278434, 278435, 278439, 278504, 278545, 279491, 279492, 280206, 278228, 278432, 278436, }
            BG.Loot[FB].N.boss7 = { 279030, 279029, 279028, 278229, 278449, 278445, 278453, 278450, }
            BG.Loot[FB].N.boss8 = { 278300, 278305, 278221, 278301, 278302, 278303, 278304, 278306, 278307, 278309, 278310, 278299, 278311, 278524, }
            BG.Loot[FB].N.boss9 = { 278542, 278313, 278318, 278320, 278541, 278312, 278317, 278319, 278480, }
            BG.Loot[FB].N.boss10 = { 279040, 279042, 279041, 278389, 278390, 278412, }
            BG.Loot[FB].N.boss11 = { 278443, 278456, 278269, 278259, }
            BG.Loot[FB].N.boss12 = { 278394, 278405, 278429, 278464, 278473, 278475, }
            BG.Loot[FB].N.boss13 = { 278477, 280213, }
            BG.Loot[FB].N.boss14 = { 279318, 279513, 279516, 279517, 279518, }
            BG.InsertSetLoot(FB, {
                [7] = {
                    N = {
                        [279028] = { 280999, 280993, 280987, 280976, 280897, 280454, },
                        [279029] = { 280935, 280942, 280929, 280917, 280923, 280876, },
                        [279030] = { 280962, 280956, 280944, 280882, 280903, 280909, },
                    },
                },
                [10] = {
                    N = {
                        [279040] = { 281002, 280996, 280990, 280967, 280894, 280452, },
                        [279041] = { 280932, 280939, 280926, 280914, 280921, 280878, },
                        [279042] = { 280959, 280953, 280945, 280889, 280900, 280906, },
                    },
                },
            })
        end

        local FB = "OLforever"
        do
            BG.Loot[FB].N.boss1 = { 279033, 279032, 279031, 228162, 278550, 17067, 18205, 228165, 228166, 17078, 278549, 17064, 17068, 278548, 278551, 278552, 278553, 17075, 18813, 279047, }
            BG.InsertSetLoot(FB, {
                [1] = {
                    N = {
                        [279031] = { 280998, 280992, 280986, 280977, 280898, 280455, },
                        [279032] = { 280936, 280937, 280930, 280918, 280924, 280877, },
                        [279033] = { 280963, 280957, 280951, 280887, 280904, 280910, },
                    },
                },
            })
        end

    end
end

-- 声望装备
do
    -- P1
    do
        local FB = "BDforever"
    end
end

-- PVP
do
    -- P1
    do
        local FB = "BDforever"
    end
end

-- 专业制造
do
    -- P1
    local FB = "BDforever"
    BG.Loot[FB].Profession = {
        ["锻造"] = {},
        ["制皮"] = {},
        ["裁缝"] = {},
    }
end

-- 世界掉落
do
    -- P1
    local FB = "BDforever"
    BG.Loot[FB].World = {}
end

-- 货币
do
    -- 赛季服货币/牌子
    local function AddDB(FB, get, itemID, count, coin, color, type)
        if type then
            GetItemInfo(count)
        end

        get = get or ""
        count = count or ""
        coin = coin or ""
        type = type or ""

        tinsert(BG.Loot[FB].Sod_Currency, {
            [itemID] = get .. "-" .. count .. "-" .. coin .. "-" .. color .. "-" .. type
        })
    end
end

-- 模板
--[[
    local FB = "BWLsod"
    do
        BG.Loot[FB].N.boss1 = { }
        BG.Loot[FB].N.boss2 = { }
        BG.Loot[FB].N.boss3 = { }
        BG.Loot[FB].N.boss4 = { }
        BG.Loot[FB].N.boss5 = { }
        BG.Loot[FB].N.boss6 = { }
        BG.Loot[FB].N.boss7 = { }
        BG.Loot[FB].N.boss8 = { }
        BG.Loot[FB].N.boss9 = { }
        BG.Loot[FB].N.boss10 = { }
        BG.Loot[FB].N.boss1other = { }
        BG.Loot[FB].N.boss2other = { }
        BG.Loot[FB].N.boss3other = { }
        BG.Loot[FB].N.boss4other = { }
        BG.Loot[FB].N.boss5other = { }
        BG.Loot[FB].N.boss6other = { }
        BG.Loot[FB].N.boss7other = { }
        BG.Loot[FB].N.boss8other = { }
        BG.Loot[FB].N.boss9other = { }
        BG.Loot[FB].N.boss10other = { }
        -- 兑换物
        BG.Loot[FB].ExchangeItems = {
            -- [ ] = {  },
            -- [ ] = {  },
            -- [ ] = {  },
        }

    end
]]
