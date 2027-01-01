-- FreeRank: the game's API for this addon with a made-up character, then the scenes.
time = function() return 1798135200 + 86400 * 1.7 + math.floor(NOW) end          -- 26/12/2026 10:48
date = function(f, t) return os.date("!" .. (f or "%c"), t or time()) end
function GetServerTime() return time() end
function UnitClass(u) return "Rogue", "ROGUE" end
function UnitLevel() return 60 end
function UnitSex() return 2 end
function UnitFactionGroup() return SIDE or "Horde" end
function UnitIsDeadOrGhost() return DEAD or false end
function UnitIsGhost() return GHOST or false end
function UnitIsPlayer() return false end
function UnitCanAttack() return false end
function GetGuildInfo() return nil end
function GetText(k) return ({ PVP_RANK_12_0 = "Champion", PVP_RANK_13_0 = "Stone Guard" })[k] or "Blood Guard" end
Enum = { PvPRanks = { Rank_1 = 5 } }
function IsInInstance() return INSTANCE ~= nil, INSTANCE and "pvp" or "none" end
function GetInstanceInfo() if INSTANCE then return "", "pvp", 0, "", 0, 0, false, INSTANCE end return "Kalimdor", "none", 0, "", 0, 0, false, 1 end
function GetRealZoneText() return "Hillsbrad Foothills" end
function GetSubZoneText() return SUBZONE or "Southshore" end
function GetBattlefieldWinner() return nil end
function GetNumBattlefieldScores() return 0 end
function RequestBattlefieldScoreData() end
function RepopMe() RELEASED = true end
function GetAreaSpiritHealerTime() return HEALER or 0 end
SOUNDKIT = { RAID_WARNING = 1 }
RANK, PTS, WEEKNO, CAPRANK, HONOR = 8, 640, 8, 13, 11240
C_MajorFactions = { GetMajorFactionProgressionInfo = function() return { renownLevel = RANK, renownReputationEarned = PTS, renownLevelThreshold = 1950, weekNumber = WEEKNO, currentWeekProgressiveMaxLevel = CAPRANK, previousWeekProgressiveMaxLevel = 12, maxLevel = 14 } end }
local function vec(x, y) return { GetXY = function() return x, y end } end
C_DateAndTime = { GetSecondsUntilWeeklyReset = function() return 3 * 86400 + 17 * 3600 end,
    GetCurrentCalendarTime = function() local d = os.date("!*t", time() + 3600); return { year = d.year, month = d.month, monthDay = d.day, hour = d.hour, minute = d.min } end }
C_CurrencyInfo = { GetCurrencyInfo = function() return { quantity = HONOR, maxQuantity = 25000 } end }
C_SeasonInfo = { GetTimeUntilCurrentPVPSeasonEnd = function() return 0 end }
C_Map = { GetMapInfo = function() return nil end, GetBestMapForUnit = function() return nil end, GetPlayerMapPosition = function() return POS and vec(POS[1], POS[2]) end }
C_Item = { GetItemCount = function(id) return (ITEMS or {})[id] or 0 end, GetItemIconByID = function() return nil end }
ITEMS = { [274895] = 3, [20559] = 12, [20558] = 14, [20560] = 6, [272478] = 0, [272474] = 1 }
REPNAMES = { [889] = "Warsong Outriders", [510] = "The Defilers", [2798] = "Darkspear Islands", [729] = "Frostwolf Clan" }
C_Reputation = { GetFactionDataByID = function(id) local v = (REPS or { [889] = 33600, [510] = 12800, [2798] = 42600, [729] = 4200 })[id]; return v and { currentStanding = v, name = REPNAMES[id], reaction = v >= 42000 and 8 or v >= 21000 and 7 or v >= 9000 and 6 or v >= 3000 and 5 or 4 } end }
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return id <= (QDONE or 96916) end, IsOnQuest = function(id) return id == 96917 or id == 96918 end,
    ReadyForTurnIn = function(id) return id == 96917 end, GetQuestObjectives = function() return { { text = "18/25 kills" } } end, GetTitleForQuestID = function() return nil end }
C_Minimap = { GetPOITextureCoords = function(i) local x, y = i % 14 * 18, math.floor(i / 14) * 18; return x / 256, (x + 18) / 256, y / 512, (y + 18) / 512 end }
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end, SendAddonMessage = function(p, m, ch) SENT = SENT or {}; SENT[#SENT + 1] = { p, m, ch }; return 0 end, InChatMessagingLockdown = function() return false end }

-- queues { status, name, seconds waited or left, average, paused }, party { name, connected, map }
function GetMaxBattlefieldID() return 3 end
function GetBattlefieldStatus(i) local q = (QUEUES or {})[i]; if not q then return "none" end return q[1], q[2], 0, false, q[5] or false, "BATTLEGROUND", "", "DAMAGER" end
function GetBattlefieldTimeWaited(i) return QUEUES[i][3] * 1000 end
function GetBattlefieldEstimatedWaitTime(i) return (QUEUES[i][4] or 0) * 1000 end
function GetBattlefieldPortExpiration(i) return QUEUES[i][3] end
function GetNumGroupMembers() return PARTY and #PARTY + 1 or 0 end
function IsInRaid() return false end
function UnitIsConnected(u) local p = PARTY and PARTY[tonumber(u:match("%d+"))]; return not p or p[2] end
do local was = UnitName; UnitName = function(u) local p = PARTY and PARTY[tonumber(u:match("^party(%d)"))]; if p then return p[1] end return was(u) end
   local had = UnitExists; UnitExists = function(u) if u:find("^party") then return PARTY ~= nil and PARTY[tonumber(u:match("%d"))] ~= nil end return had and had(u) end end
C_LFGList = { HasActiveEntryInfo = function() return LISTED ~= nil end, GetNumApplicants = function() return LISTED, LISTED end }

-- 48 made-up matches, then other characters, guild mates and fights
function Fill()
    local char = ns.Char()
    for i = 0, 47 do
        local x = (i * 37 + 11) % 100
        local map = i % 12 == 7 and "v" or ({ "w", "w", "a", "d", "a", "w", "d", "a" })[i % 8 + 1]
        local won = (i * 7) % 13 < 7
        local t = time() - (47 - i) * 5.3 * 3600
        local cta = ns.Cta(t) == map
        char.matches[i + 1] = { t = t, map = map, cta = cta, res = won and "win" or "loss", dur = (12 + x % 17) * 60, rp = map == "v" and 0 or won and (cta and 150 or 100) or (cta and 35 or 25),
            honor = (won and 900 or 420) + x * 3, k = 9 + x % 26, d = 1 + x % 8, marks = won and 3 or 1, rep = map == "v" and (won and 1840 or 1090) + x * 3 or (won and 170 or 60) + x % 5 * 10, late = i % 17 == 4 or nil }
    end
    char.gear = { spec = 1, want = { [1] = 1, [3] = 1, [4] = 2, [6] = 2 }, acc = {}, wpn = {} }
    local db = ns.Store()
    db.chars["Player-1-2"] = { name = "Ashbringer", class = "MAGE", side = "H", matches = {}, weeks = {}, rank = { total = 4310, season = char.rank.season } }
    db.mates = { ["Guildmate A"] = { total = 17500, class = "WARRIOR", side = "H", t = time() }, ["Guildmate B"] = { total = 12650, class = "SHAMAN", side = "H", t = time() }, ["Guildmate C"] = { total = 7450, class = "PRIEST", side = "H", t = time() } }
    ns.P().guild = true
    char.world = { zones = { ["Hillsbrad Foothills"] = { k = 42, d = 11 }, ["Stranglethorn Vale"] = { k = 31, d = 14 }, ["Ashenvale"] = { k = 18, d = 3 } }, weeks = { [9] = { k = 31, d = 8 } },
        foes = { ["Example Rogue"] = { k = 1, d = 4, t = time() - 7200, zone = "Booty Bay", class = "ROGUE", race = "Night Elf", level = 60 }, ["Example Mage"] = { k = 2, d = 2, t = time() - 90000, zone = "Tarren Mill", class = "MAGE", race = "Gnome", level = 60 }, ["Example Warrior"] = { k = 3, d = 1, t = time() - 400000, zone = "Ashenvale", class = "WARRIOR", race = "Human", level = 52 },
            ["Example Unseen"] = { k = 0, d = 3, t = time() - 600000, zone = "Battle Ring" } },
        classes = { ROGUE = { k = 9, d = 12 }, MAGE = { k = 21, d = 6 }, WARRIOR = { k = 14, d = 5 }, PRIEST = { k = 11, d = 1 }, HUNTER = { k = 17, d = 2 } },
        fights = {
            { t = time() - 400000, kind = "k", name = "Example Warrior", class = "WARRIOR", race = "Human", level = 52, zone = "Ashenvale", n = 1, a = 1, mine = 60, blow = true },
            { t = time() - 90000, kind = "k", name = "Example Mage", class = "MAGE", race = "Gnome", level = 60, zone = "Tarren Mill", n = 1, a = 3, mine = 60 },
            { t = time() - 80000, kind = "d", name = "Example Unseen", zone = "Battle Ring", n = 1, a = 1, mine = 60 },
            { t = time() - 7300, kind = "k", name = "Example Priest", class = "PRIEST", race = "Dwarf", level = 60, zone = "Booty Bay", n = 1, a = 1, mine = 60, blow = true },
            { t = time() - 7200, kind = "d", name = "Example Rogue", class = "ROGUE", race = "Night Elf", level = 60, zone = "Booty Bay", n = 3, a = 1, mine = 60 },
            { t = time() - 700, kind = "d", name = "Example Hunter", class = "HUNTER", race = "Dwarf", level = -1, zone = "Southshore", n = 1, a = 1, mine = 50 } } }
    ns.context = nil
end
ns.IsMinimapShown = function() return true end          -- render.py leaves the minimap button out
-- Alterac Valley played by the addon itself: the map's icons change, the timers follow
local AV = { { "Dun Baldar North Bunker", 11 }, { "Dun Baldar South Bunker", 11 }, { "Icewing Bunker", 11 }, { "Stonehearth Bunker", 6 }, { "Iceblood Tower", 10 }, { "Tower Point", 10 },
    { "East Frostwolf Tower", 10 }, { "West Frostwolf Tower", 10 }, { "Stormpike Aid Station", 15 }, { "Stormpike Graveyard", 15 }, { "Stonehearth Graveyard", 15 }, { "Snowfall Graveyard", 13 },
    { "Iceblood Graveyard", 13 }, { "Frostwolf Graveyard", 13 }, { "Frostwolf Relief Hut", 13 } }
function Alterac()
    ns.demo = nil
    local wasPOI = C_AreaPoiInfo
    C_AreaPoiInfo = { GetAreaPOIForMap = function() local t = {}; for i in ipairs(AV) do t[i] = i end return t end,
        GetAreaPOIInfo = function(_, i) return { name = AV[i][1], textureIndex = AV[i][2], position = vec(0.4 + i * 0.01, i / 16) } end, GetAreaPOISecondsLeft = function() return nil end }
    INSTANCE = 30; Fire("PLAYER_ENTERING_WORLD"); Advance(3)
    local function take(i, icon, wait) AV[i][2] = icon; Fire("AREA_POIS_UPDATED"); Advance(wait) end
    take(3, 12, 96); take(8, 9, 71); take(10, 14, 48); take(13, 4, 22)
    ns.DrawBattle()
    return FreeRankBattleAnchor, FreeRankBattle
end
local filled
local function Open(key) if not filled then filled = true; Fill() end ns.demo = nil; if ns.WindowShown() then ns.Toggle(key) else ns.Toggle(key) end Advance(0.2); Settle(); ns.context = nil; ns.DrawWindow(); return ns.window end
-- twenty players, two of them kept, one removed, the mouse on a row
function LongLadder()
    Open("ladder")
    local db = ns.Store()
    MATES = db.mates
    db.mates, db.kept, db.removed = {}, { ["Brug Skullsplit"] = true, ["Drok Embermaw"] = true }, { ["Hesk Mudfist"] = true }
    local class = { "WARRIOR", "ROGUE", "WARLOCK", "SHAMAN", "HUNTER", "PRIEST", "MAGE", "DRUID" }
    for i, v in ipairs({ { "Musculada Raivamansa", 24750 }, { "Tarn Bloodeye", 23900, 1 }, { "Oska Redmane", 22300 }, { "Velka Duskwind", 21100 }, { "Brug Skullsplit", 19400, 1 }, { "Nira Ashfall", 18200 }, { "Zul Moonhide", 16900 }, { "Karn Steelgut", 15350, 1 },
        { "Ysa Thornveil", 14400 }, { "Drok Embermaw", 13100 }, { "Mila Frostbraid", 11300, 1 }, { "Gor Wolfbane", 11150 }, { "Sethi Blackroot", 9800 }, { "Lorn Greycloak", 8600, 1 }, { "Pash Quickfuse", 7300 }, { "Rok Dustwalker", 6100 }, { "Una Brightleaf", 4900 }, { "Hesk Mudfist", 3300 }, { "Ivo Saltmarsh", 2100 } }) do
        local t = time() - ({ 600, 7200, 200000, 800000, 90000, 430000 })[i % 6 + 1]
        db.mates[v[1]] = { total = v[2], class = class[i * 3 % 8 + 1], side = "H", t = t, guild = v[3] and t, group = not v[3] and t or nil }
    end
    ns.Toggle("ladder"); Advance(0.1); Settle()
    for _, r in ipairs(ns.ladder.rows) do if r.p and r.p.name == "Mila Frostbraid" then MOUSE = r; r.cross:GetScript("OnEnter")(r.cross) end end
    ns.DrawWindow()
    return ns.window
end
SCENES = {
    { "plan", function() return Open("plan") end },
    { "matches", function() return Open("matches") end },
    { "matches_honor", function() Open("matches"); ns.MatchesMode("honor"); ns.Hint("Darkspear Islands, won, +150 rank points, +1,240 reputation (a quest was handed in, not in the average), 1,008 Honor, 50 kills, 2 deaths, 18 min, 29 Dec 14:05"); return ns.window end },
    { "matches_rep", function() Open("matches"); ns.MatchesMode("rep"); return ns.window end },
    { "matches_few", function() local all = ns.Char().matches; ns.Char().matches = { { t = time() - 9000, map = "v", res = "loss", dur = 732, rp = 0, rep = 1231, honor = 260, k = 23, d = 2 }, { t = time() - 7800, map = "v", res = "loss", dur = 715, rp = 0, rep = 1092, honor = 228, k = 34, d = 0 } }
        ns.MatchesMode("rp"); ns.DrawWindow(); ns.Char().matches = all; return ns.window end },
    { "matches_click", function() local r = ns.repCells; REPS = { [889] = 33600, [510] = 12800, [2798] = 1200, [729] = 1200 }; ns.DrawWindow(); r.d:GetScript("OnClick")(r.d); r.v:GetScript("OnClick")(r.v); r.v:GetScript("OnClick")(r.v); r.a:GetScript("OnEnter")(r.a); REPS = nil; return ns.window end },
    { "gear", function() return Open("gear") end },
    { "gear_druid", function() local c = UnitClass; UnitClass = function() return "Druid", "DRUID" end; ns.Char().gear.spec = 2; ns.context = nil; ns.DrawWindow(); UnitClass = c; return ns.window end },
    { "gear_priest", function() local c = UnitClass; UnitClass = function() return "Priest", "PRIEST" end; ns.Char().gear.spec = 1; ns.context = nil; ns.DrawWindow(); UnitClass = c; return ns.window end },
    { "world", function() return Open("world") end },
    { "ladder", function() return Open("ladder") end },
    { "ladder_long", function() return LongLadder() end },
    { "ladder_removed", function() local l = ns.ladder; ns.ForgetChanges(); MOUSE = nil; l.tabs[5]:Click(); Advance(0.1); return ns.window end },
    { "ladder_clear", function() local l = ns.ladder; l.tabs[1]:Click(); Advance(0.1); l.clear:Click(); Advance(0.1); return ns.window end },
    { "ladder_off", function() ns.P().guild, ns.P().group = false, false; ns.Store().kept = {}; ns.Changed(); Advance(0.1); local all = ns.Store().chars; ns.Store().chars = { [UnitGUID("player")] = ns.Char() }; ns.DrawWindow(); ns.Store().chars = all; ns.P().guild, ns.P().group = true, true; ns.Store().mates, ns.Store().removed = MATES, nil; ns.ForgetChanges(); return ns.window end },
    { "plan_low", function() Open("plan"); RANK, PTS, CAPRANK = 0, 120, 3; ns.context = nil; ns.DrawWindow(); return ns.window end },
    { "plan_cap", function() RANK, PTS, CAPRANK = 8, 640, 8; PTS = 0; ns.context = nil; ns.DrawWindow(); RANK, PTS, CAPRANK = 8, 640, 13; return ns.window end },
    { "plan_r3", function() RANK, PTS, CAPRANK, HONOR = 3, 185, 13, 11240; WEEKNO = 8; QDONE = 96914; ns.P().target, ns.P().perDay = 4, 20; ns.Char().share = 0.5; ns.context = nil; ns.DrawWindow(); return ns.window end },
    { "plan_r3_quests", function() ns.CountQuests(true); ns.context = nil; ns.DrawWindow(); return ns.window end },
    { "plan_r3_one", function() ns.CountQuests(false); ns.CountQuest(96915); ns.context = nil; ns.DrawWindow(); return ns.window end },
    { "plan_r3_win", function() ns.CountQuests(false); PTS = 1100; ns.context = nil; ns.DrawWindow(); return ns.window end },
    { "plan_next", function() PTS = 185; ns.P().target, ns.P().perDay = 6, 20; ns.CountQuests(false); ns.CountQuest(96915); ns.context = nil; ns.DrawWindow(); return ns.window end },
    { "plan_r3_far", function() PTS = 185; ns.P().target = 14; ns.CountQuests(true); ns.context = nil; ns.DrawWindow(); RANK, PTS, QDONE = 8, 640, nil; ns.P().target, ns.P().perDay = 14, 12; ns.Char().share = nil; ns.CountQuests(false); return ns.window end },
    { "bar", function() ns.window:Hide(); ns.Changed(); Advance(0.2); return FreeRankBar end },
    { "queue", function() QUEUES = { { "queued", "Arathi Basin", 377, 2700 } }; ns.UpdateQueue(); return FreeRankBar, FreeRankQueue end, pad = 10 },
    { "queue_two", function() QUEUES[2] = { "confirm", "Warsong Gulch", 84 }; LISTED = 2; ns.UpdateQueue(); return FreeRankBar, FreeRankQueue end, pad = 10 },
    { "queue_paused", function() LISTED = nil; QUEUES = { { "queued", "Arathi Basin", 377, 2700, true } }; PARTY = { { "Rawg Ironfoot", false }, { "Ysa Thornveil", true } }; Fire("PLAYER_ENTERING_WORLD"); ns.UpdateQueue(); Advance(12); return FreeRankBar, FreeRankQueue end, pad = 10 },
    { "queue_toast", function() return FreeRankToast end },
    { "queue_unknown", function() PARTY = nil; ns.UpdateQueue(); return FreeRankBar, FreeRankQueue end, pad = 10 },
    { "invite", function() PVPReadyDialog = CreateFrame("Frame", nil, UIParent); PVPReadyDialog:SetSize(306, 60); PVPReadyDialog:SetPoint("TOP", 0, -135); PVPReadyDialog:Show(); QUEUES = { { "confirm", "Warsong Gulch", 84 } }; ns.UpdateQueue(); QUEUES[1][3] = 63; Advance(21); return FreeRankInvite end, pad = 10 },
    { "invite_hurry", function() QUEUES[1][3] = 16; Advance(2); return FreeRankInvite end, pad = 10 },
    { "invite_last", function() QUEUES[1][3] = 7; Advance(2); PVPReadyDialog:Hide(); PVPReadyDialog = nil; return FreeRankInvite end, pad = 10 },
    { "queue_end", function() QUEUES = nil; ns.UpdateQueue(); Advance(10); return FreeRankBar end },
    { "card", function() ns.ShowCard({ map = "w", res = "win", rp = 150, honor = 1104, marks = 3, k = 21, d = 4, dur = 1380 }); return FreeRankCard end },
    { "toast", function() ns.Toast(ns.RankIcon(9), "Rank 9", "Centurion"); Advance(1); return FreeRankToast end },
    { "battle", function() ns.BattleDemo("a"); Advance(24); return FreeRankBattleAnchor, FreeRankBattle, FreeRankBattleIcon end, pad = 10 },
    { "battle_islands", function() ns.BattleDemo("d"); Advance(8); return FreeRankBattleAnchor, FreeRankBattle, FreeRankBattleIcon end, pad = 10 },
    { "battle_dead", function() ns.BattleDemo("a", "dead"); Advance(15.5); return FreeRankBattleAnchor, FreeRankBattle end, pad = 10 },
    { "alterac", function() return Alterac() end, pad = 10 },
    { "alterac_late", function() Fire("PLAYER_LEAVING_WORLD"); INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(1); Advance(3000); INSTANCE = 30; Fire("PLAYER_ENTERING_WORLD"); Advance(125); ns.DrawBattle(); return FreeRankBattleAnchor, FreeRankBattle end, pad = 10 },
    { "options", function() INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(1); ns.demo = nil; ns.BattleChanged(); ns.BuildOptions(); ns.hub.frame:Show(); ns.hub:Refresh(); return ns.hub.frame end },
    { "options_bg", function() ns.hub:Select("battle"); return ns.hub.frame end },
    { "options_queue", function() ns.hub:Select("queue"); return ns.hub.frame end },
    { "options_calls", function() ns.hub:Select("calls"); return ns.hub.frame end },
    { "options_world", function() ns.hub:Select("world"); return ns.hub.frame end },
}
