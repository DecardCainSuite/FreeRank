-- FreeRank - facts of the game: ranks, weekly caps, battlegrounds, weekly quests, map icons.
-- What the game can say itself (totals, this week's cap, the calendar) is read from it first; these are the fallbacks.

local ADDON, ns = ...

ns.FACTION = 2800          -- the "faction" that holds the PvP rank (Blizzard's PVPRankFrame.lua)
ns.HONOR = 1792            -- Honor, a currency
ns.DAY, ns.WEEK = 86400, 604800

-- Rank Points needed in total for each rank, and the highest rank each week of the season allows.
ns.TOTAL = { [0] = 0, 750, 1650, 2700, 3900, 5250, 6750, 8400, 10200, 12150, 14250, 16600, 19100, 21750, 24750 }
ns.CAP_RANK = { 3, 5, 6, 7, 8, 9, 11, 12, 13, 14 }

-- Points of a match until enough of them were measured: { win, loss }, with and without Call to Arms.
ns.PAY = { cta = { 150, 35 }, plain = { 100, 25 } }

-- key, instance, map, level, capture time in seconds, mark item, reputation-free short name
ns.MAPS = {
    d = { name = "Darkspear Islands", ui = 2524, level = 30, capture = 60, mark = 274895,
          iconH = "INV_Tabard_DarkspearC60", iconA = "INV_Tabard_TheramoreC60" },
    a = { name = "Arathi Basin", inst = 529, ui = 1461, level = 20, capture = 60, mark = 20559, icon = "Achievement_BG_winAB" },
    w = { name = "Warsong Gulch", inst = 489, ui = 1460, level = 10, mark = 20558, icon = "Achievement_BG_winWSG" },
    v = { name = "Alterac Valley", inst = 30, ui = 1459, level = 51, capture = 300, mark = 20560, icon = "Achievement_BG_winAV", noPoints = true },
}
ns.MAP_ORDER = { "w", "a", "d", "v" }
ns.MARK_ICONS = { d = "INV_Misc_Rune_14", a = "INV_Jewelry_Amulet_07", w = "INV_Misc_Rune_07", v = "INV_Jewelry_Necklace_21" }

-- Call to Arms: one battleground a week, from Tuesday 8:00 server time, in this order.
ns.CTA_ORDER = { "d", "a", "w" }
ns.CTA_START = { year = 2026, month = 4, day = 21, hour = 8 }

-- "Field of Honor: Week N", one per week of the season: quest, Rank Points, goal, icon (a map key or a file).
-- The points are measured at the hand-in and replace these.
ns.QUESTS = {
    { id = 96912, points = 500, goal = "Win 10 duels", icon = "Ability_DualWield" },
    { id = 96913, points = 500, goal = "Play 3 Warsong Gulch", map = "w" },
    { id = 96914, points = 500, goal = "25 kills in Warsong Gulch", map = "w" },
    { id = 96915, points = 750, goal = "Play 3 Arathi Basin", map = "a" },
    { id = 96916, points = 750, goal = "25 kills in Arathi Basin", map = "a" },
    { id = 96917, points = 750, goal = "Play 3 Darkspear Islands", map = "d" },
    { id = 96918, points = 750, goal = "25 kills in Darkspear Islands", map = "d" },
    { id = 96919, points = 1000, goal = "25 kills in Gurubashi Arena", icon = "INV_Misc_ArmorKit_04" },
    { id = 96920, points = 1000, goal = "200 kills in Alterac Valley", map = "v" },
    { id = 96921, icon = "INV_Misc_Note_01" },             -- nothing published yet: shown as unknown
}

-- The map's own icons (Interface\Minimap\POIIcons): who is taking a point while its icon is half coloured.
ns.TAKING = {}
for index, side in pairs({ [4] = "A", [14] = "H", [9] = "A", [12] = "H", [17] = "A", [19] = "H", [22] = "A", [24] = "H",
    [27] = "A", [29] = "H", [32] = "A", [34] = "H", [37] = "A", [39] = "H", [137] = "A", [139] = "H", [142] = "A", [144] = "H",
    [147] = "A", [149] = "H", [152] = "A", [154] = "H", [164 + 2] = "A", [164 + 1] = "H", [208] = "A", [209] = "H",
    [213] = "A", [214] = "H", [218] = "A", [219] = "H" }) do ns.TAKING[index] = side end
-- Who holds a base, once its icon has a full colour. A base being taken is nobody's.
ns.OWNER = {}
for _, i in ipairs({ 18, 23, 28, 33, 38, 136, 141, 146, 151, 162, 205, 210, 215 }) do ns.OWNER[i] = "A" end
for _, i in ipairs({ 20, 25, 30, 35, 40, 138, 143, 148, 153, 163, 206, 211, 216 }) do ns.OWNER[i] = "H" end
-- Points a second by number of bases held, the values of the game on Forever.
-- Arathi Basin: 10 points every 12, 9, 6 or 3 seconds, 30 every second with five bases.
-- Darkspear Islands: 2, 3, 4 or 50 points every two seconds, and 75, 85, 100 or 200 a flag (measured in real matches too).
ns.PACE = { a = { [0] = 0, 10 / 12, 10 / 9, 10 / 6, 10 / 3, 30 }, d = { [0] = 0, 1, 1.5, 2, 25 } }
ns.FLAG_PAY = { 75, 85, 100, 200 }
-- The widget that counts the bases of each side, for when the icons of the map cannot be read.
ns.BASES = { a = 1645, d = 7860 }
-- Every icon a capturable point can show: "tower", "gy" (two rows in Alterac Valley) or "base".
ns.POINT = {}
for _, i in ipairs({ 6, 9, 10, 11, 12, 50, 51, 52, 53, 54, 55 }) do ns.POINT[i] = "tower" end
for _, i in ipairs({ 4, 8, 13, 14, 15 }) do ns.POINT[i] = "gy" end
for a, b in pairs({ [16] = 40, [135] = 154, [162] = 166, [205] = 219 }) do for i = a, b do ns.POINT[i] = "base" end end

-- Names that fit under an icon and in a timer row. Another language keeps the game's own names.
ns.SHORT = {
    ["Abandoned Tower"] = "Tower", ["Shipwreck Cove"] = "Cove",
    ["Dun Baldar North Bunker"] = "Dun Baldar North", ["Dun Baldar South Bunker"] = "Dun Baldar South",
    ["East Frostwolf Tower"] = "East Frostwolf", ["West Frostwolf Tower"] = "West Frostwolf",
    ["Stormpike Aid Station"] = "Aid Station", ["Stormpike Graveyard"] = "Stormpike GY", ["Stonehearth Graveyard"] = "Stonehearth GY",
    ["Snowfall Graveyard"] = "Snowfall GY", ["Iceblood Graveyard"] = "Iceblood GY", ["Frostwolf Graveyard"] = "Frostwolf GY",
    ["Frostwolf Relief Hut"] = "Relief Hut",
}

ns.RECAP = 10              -- an assault is channelled this long: later than that before the end is too late
ns.WAVE = 31.6             -- a resurrection wave to the next one (corrected by what is measured in game)
ns.FLAG = { d = { 20, 25 }, w = { 12, 12 } }     -- a captured flag comes back after this many seconds (from, to)
