local n, bad = 0, 0
local function ok(v, what) n = n + 1; if not v then bad = bad + 1; io.write("FAILED  " .. what .. "\n") end end
local function eq(a, b, what) ok(a == b, what .. ": " .. tostring(a) .. " instead of " .. tostring(b)) end
local function near(a, b, tol, what) ok(type(a) == "number" and math.abs(a - b) <= tol, what .. ": " .. tostring(a) .. " instead of about " .. tostring(b)) end
local function NoErrors(what) local e = ns.Store().errors or {}; ok(#e == 0, what .. ": " .. (e[1] and e[1].where .. ": " .. e[1].msg or "")); ns.Store().errors = nil end

Login("FreeRank"); NoErrors("login")

-- ------------------------------------------------ calculations
local now = time()
local season = { week = 9, resetAt = now + 4 * 86400, capRank = 13, maxRank = 14 }
eq(ns.CapAt(season, now), 21750, "cap this week"); eq(ns.CapAt(season, now + 5 * 86400), 24750, "cap next week")
local c = { now = now, rank = 8, rp = 10840, goal = 24750, pool = 0, season = season, pay = function() return 150, 35 end }
eq(ns.Simulate(c, 1, 200).n, math.ceil((21750 - 10840) / 150) + 20, "all won, stopped once by the cap")
eq(ns.Simulate(c, 0, 12).n, math.ceil((24750 - 10840) / 35), "all lost")
eq(ns.Simulate({ now = now, rank = 0, rp = 0, goal = 750, pool = 0, season = { week = 1, resetAt = now + 1e5, capRank = 3, maxRank = 14 }, pay = function() return 100, 25 end }, 1, 5).n, 8, "rank 1 without Call to Arms")
local date1 = ns.Simulate(c, 0.5, 20).t
local want = ns.PerDayFor(c, 0.5, date1)
ok(ns.Simulate(c, 0.5, want).t <= date1 and (want == 1 or ns.Simulate(c, 0.5, want - 1).t > date1), "battlegrounds a day for a date")
eq(ns.CtaAt(1798135200, 3600, nil), "w", "rotation: Warsong Gulch on 24 December 2026")
eq(ns.CtaAt(1798135200 + 6 * 86400, 3600, nil), "d", "rotation: Darkspear Islands the week after")
eq(ns.ReadFormat("Bob dies, honorable kill Rank: Scout (Estimated Honor Points: 12)", "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)"), "Bob", "honor line")
eq(ns.ReadFormat("Rang Scout : Bob meurt (12)", "Rang %2$s : %1$s meurt (%3$d)"), "Bob", "honor line of another language")
eq(ns.ReadFormat("You have been awarded 12 honor points.", "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)"), nil, "another line")

local caps, calm, one = {}, {}, { { name = "X", side = "A" } }
ns.ScanCaptures(caps, calm, { { name = "X" } }, 60, 0); ns.ScanCaptures(caps, calm, one, 60, 10); eq(caps.X.ends, 70, "a capture seen from its start")
ns.ScanCaptures(caps, calm, one, 60, 200); eq(caps.X.ends, 70, "over, and not started again while the icon stays")
one[1].side = "H"; ns.ScanCaptures(caps, calm, one, 60, 210); eq(caps.X.ends, 270, "taken back: starts")
-- ------------------------------------------------ calendar
C_Calendar = { OpenCalendar = function() end, GetMonthInfo = function(o) return { month = 12 + o > 12 and 1 or 12, year = 2026, numDays = 31 } end,
    GetNumDayEvents = function(o, d) return o == 0 and d >= 26 and d <= 28 and 1 or 0 end,
    GetDayEvent = function() return { title = "Call to Arms: Arathi Basin", calendarType = "HOLIDAY", startTime = { year = 2026, month = 12, monthDay = 26, hour = 8, minute = 0 }, endTime = { year = 2026, month = 12, monthDay = 28, hour = 8, minute = 0 } } end }
Fire("CALENDAR_UPDATE_EVENT_LIST")
local key, _, sure = ns.Cta(); eq(key, "a", "the calendar wins over the rotation"); ok(sure, "said by the calendar")
ns.Store().cta = nil; NoErrors("calendar")

-- ------------------------------------------------ a battleground: Arathi Basin
local function vec(x, y) return { GetXY = function() return x, y end } end
local POIS = { { "Stables", 36, .3, .2 }, { "Lumber Mill", 21, .4, .5 }, { "Blacksmith", 26, .5, .5 }, { "Gold Mine", 16, .6, .5 }, { "Farm", 31, .5, .8 } }
C_AreaPoiInfo = { GetAreaPOIForMap = function() return { 1, 2, 3, 4, 5 } end, GetAreaPOIInfo = function(_, i) local p = POIS[i]; return { name = p[1], textureIndex = p[2], position = vec(p[3], p[4]) } end, GetAreaPOISecondsLeft = function() return nil end }
local A, H = 0, 0
C_UIWidgetManager = { GetIconAndTextWidgetVisualizationInfo = function(id) return { text = ("Bases: 2  Resources: %d/2000"):format(id == 1893 and A or H) } end }
C_PvP = { GetActiveMatchDuration = function() return 0 end, GetScoreInfo = function(i) return i == 1 and { guid = "Player-1-0001", honorableKills = 12, deaths = 3, honorGained = 800 } or nil end }
GetNumBattlefieldScores = function() return 1 end
GetBattlefieldArenaFaction = function() return 0 end
-- joined while points are being taken: the latest end only, and rows of the same time keep their order
POIS[1][2], POIS[2][2], POIS[4][2] = 37, 24, 17
INSTANCE = 529; Fire("PLAYER_ENTERING_WORLD"); Advance(3)
local late = ns.BattleModel(); eq(#late.rows, 3, "running captures"); ok(late.rows[1].unsure and late.rows[3].unsure, "their start is not known"); eq(late.rows[1].name .. late.rows[2].name .. late.rows[3].name, "Gold MineLumber MillStables", "steady order")
INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(1); POIS[1][2], POIS[2][2], POIS[4][2] = 36, 21, 16; ns.Char().matches = {}
INSTANCE = 529; Fire("PLAYER_ENTERING_WORLD"); Advance(3)
eq(ns.CurrentMap(), "a", "Arathi Basin")
local m = ns.BattleModel(); eq(#m.points, 5, "points read"); eq(#m.rows, 0, "no capture yet")
ok(FreeRankBattle:IsShown(), "the battleground window is there"); eq(m.wave.left, nil, "no wave before the first death")
eq(FreeRankCall1:GetAttribute("macrotext1"), "/i Inc Southshore", "the call says the place"); eq(FreeRankCall4:GetAttribute("macrotext1"), "/i Safe Southshore", "safe")
POIS[2][2] = 22; Fire("AREA_POIS_UPDATED")
m = ns.BattleModel(); eq(#m.rows, 1, "one capture"); near(m.rows[1].left, 60, 1.1, "a full minute"); ok(m.rows[1].theirs, "taken by the enemy"); ok(not m.rows[1].unsure, "its start was seen")
Advance(20); near(ns.BattleModel().rows[1].left, 40, 1.1, "counts down")
POIS[2][2] = 24; Fire("AREA_POIS_UPDATED"); m = ns.BattleModel(); near(m.rows[1].left, 60, 1.1, "taken back: starts again"); ok(not m.rows[1].theirs, "ours now")
POIS[2][2] = 25; Fire("AREA_POIS_UPDATED"); eq(#ns.BattleModel().rows, 0, "captured: the row leaves")
for _ = 1, 40 do A, H = A + 10, H + 20; Advance(1) end
m = ns.BattleModel(); near(m.score.ends, (2000 - H) / (10 / 12), 13, "end of the match from the bases held"); eq(m.score.who, "H", "and who wins")
-- death, release, wave
COMBAT = true
DEAD, POS = true, { .5, .52 }; Fire("PLAYER_DEAD"); Advance(1); ok(ns.BattleModel().dead, "dead")
Settle(); RELEASED = nil
for _, b in ipairs(FindAll(FreeRankBattle, function(f) return f._kind == "Button" and f:IsVisible() end)) do b:Click() end
ok(RELEASED, "the release button releases")
GHOST, HEALER = true, 12; Fire("PLAYER_ALIVE"); Fire("AREA_SPIRIT_HEALER_IN_RANGE")
m = ns.BattleModel(); near(m.wave.left, 12, 0.2, "the healer's countdown"); ok(m.wave.exact, "exact at the graveyard"); eq(m.wave.name, "Blacksmith", "name of the graveyard")
Advance(12); DEAD, GHOST, HEALER = false, false, 0; Fire("PLAYER_UNGHOST")
m = ns.BattleModel(); near(m.wave.left, 31.6, 0.5, "the next wave, alive"); ok(not m.wave.exact, "estimated")
C_DeathInfo = { GetDeathReleasePosition = function() return vec(.5, .52) end }
Advance(40); DEAD = true; Fire("PLAYER_DEAD"); m = ns.BattleModel(); near(m.wave.left, 2 * 31.6 - 40, 0.6, "waves go on"); eq(m.wave.name, "Blacksmith", "nearest graveyard")
C_DeathInfo.GetDeathReleasePosition = function() return vec(.1, .1) end
eq(ns.BattleModel().wave.left, nil, "a graveyard never used: unknown"); DEAD = false; Fire("PLAYER_ALIVE"); COMBAT = false
NoErrors("battle")
-- the end
PTS, HONOR = PTS + 150, HONOR + 1000; ITEMS[20559] = 15
Fire("PVP_MATCH_COMPLETE", 0, 1200); Advance(3)
INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(20)
local list = ns.Char().matches; eq(#list, 1, "one match written"); local w = list[1] or {}
eq(w.res, "win", "won"); eq(w.rp, 150, "points"); eq(w.honor, 1000, "honor"); eq(w.marks, 3, "marks"); eq(w.k, 12, "kills"); eq(w.dur, 1200, "length"); eq(w.total, nil, "tidied up")
ok(not FreeRankBattle:IsShown(), "the window leaves with the battleground"); ok(not FreeRankCall1:IsShown(), "and its calls"); ok(FreeRankCard, "the summary came")
NoErrors("match")
-- left early
INSTANCE = 489; Fire("PLAYER_ENTERING_WORLD"); Advance(3)
Fire("CHAT_MSG_BG_SYSTEM_HORDE", "Bob captured the Alliance flag!"); m = ns.BattleModel(); eq(m.rows[1] and m.rows[1].kind, "flag", "flag timer"); eq(m.score.h, 1, "flags counted")
INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(20); eq(ns.Char().matches[2].res, "left", "left early")

-- ------------------------------------------------ Shift-click on a timer
do
    local tower, base = 9, 17
    eq(ns.SayEnd({ ends = 150, who = "H", fa = 1563.4, fh = 2000 }), "Horde wins in about 2:30, around 2,000 to 1,560, if nothing changes", "the end")
    eq(ns.SayEnd({ ends = 150, who = "A" }), "Alliance wins in about 2:30, if nothing changes", "the end without final scores")
    eq(ns.SayEnd({ a = 1, h = 2 }), nil, "no estimate, nothing to say")
    local function cap(o) o.kind, o.name = "capture", "Gold Mine"; return ns.SayRow(o) end
    eq(cap({ texture = base, left = 40 }), "Gold Mine: ours in 0:40, hold it", "ours")
    eq(cap({ texture = tower, left = 40 }), "Gold Mine: burns in 0:40, hold it", "a tower")
    eq(cap({ texture = base, left = 23, theirs = true }), "Gold Mine: lost in 0:23, 0:13 left to recap", "theirs")
    eq(cap({ texture = base, left = 8, theirs = true }), "Gold Mine: lost in 0:08, too late to recap", "theirs, late")
    eq(cap({ texture = tower, left = 177, theirs = true, unsure = true }), "Gold Mine: burns in 2:57 or sooner, recap now", "latest end only")
    eq(cap({ texture = tower, left = 177, unsure = true }), "Gold Mine: burns in 2:57 or sooner, hold it", "latest end only, ours")
    eq(ns.SayRow({ kind = "flag", name = "Flag returns", left = 11, early = 5 }), "Flag returns in 0:06 to 0:11", "flag")
    eq(ns.SayRow({ kind = "flag", name = "Flag returns", left = 4, early = 5 }), "Flag returns any moment, 0:04 at most", "flag, any moment")
    eq(ns.SayRow({ kind = "flag", name = "Flags return", left = 8, early = 0 }), "Flags return in about 0:08", "flags")
    eq(ns.SayRow({ kind = "wave", name = "Farm", left = 12 }), "Next resurrection (Farm) in about 0:12", "wave"); eq(ns.SayRow({ kind = "wave", name = "Farm" }), nil, "wave not known")

    ns.demo = nil; COMBAT = false; ns.BattleDemo("a"); Advance(0.3); Settle()
    local say, sent = FreeRankSay, {}
    local function Zones() return FindAll(FreeRankBattle, function(o) return o.key and o.text and o ~= say and o:IsShown() end) end
    local function Click()          -- as the game does: before, the action out of combat only, after
        say:GetScript("PreClick")(say, "LeftButton")
        local text = say:GetAttribute("macrotext"); if text and not COMBAT then sent[#sent + 1] = text end
        say:GetScript("PostClick")(say, "LeftButton")
    end
    local function On(z) MOUSE, MOUSE_FOCUS = z, FreeRankBattle; Advance(0.2) end
    local z = Zones(); eq(#z, 4, "end, two captures, wave")
    ok(not say:IsShown(), "nothing over the window at rest")
    On(z[2]); ok(not say:IsShown(), "nor without Shift"); ok(GameTooltip:IsOwned(z[2]) and GameTooltip:IsShown(), "the tooltip")
    SHIFT = true; Advance(0.1); ok(say:IsShown(), "with Shift"); MOUSE_FOCUS = say; Advance(0.2); ok(say:IsShown(), "and it stays under the mouse")
    Click(); eq(#sent, 1, "one message"); eq(sent[1], "/s " .. z[2].text, "the text shown, out loud in the sample"); eq(say:GetAttribute("macrotext"), nil, "and nothing left in the button")
    MOUSE_FOCUS = FreeRankBattle; Advance(0.2); ok(not say:IsShown(), "said: waits"); Click(); eq(#sent, 1, "not twice")
    On(z[1]); ok(not say:IsShown(), "another one waits a little too"); Advance(3); ok(say:IsShown(), "then can be said"); Click(); eq(#sent, 2, "the end is said"); ok(sent[2] and sent[2]:find("wins in about", 1, true), "its text")
    Advance(4); On(z[2]); ok(not say:IsShown(), "the first one still waits"); Advance(6); ok(say:IsShown(), "ten seconds later")
    COMBAT = true; Click(); eq(#sent, 2, "in combat: nothing goes out"); Advance(0.2); ok(not say:IsShown(), "in combat: no button"); COMBAT = false; Advance(0.2); ok(say:IsShown(), "back after the fight, not marked as said")
    ns.P().say = false; Advance(0.2); ok(not say:IsShown() and not GameTooltip:IsShown(), "turned off"); ns.P().say = true; Advance(0.2)
    SHIFT = false; Click(); eq(#sent, 2, "Shift let go: nothing"); Advance(0.1); ok(not say:IsShown(), "and the button leaves")
    ns.demo = nil; ns.BattleChanged(); ok(not GameTooltip:IsShown(), "the tooltip leaves with the window"); MOUSE, MOUSE_FOCUS = nil, nil

    INSTANCE = 529; Fire("PLAYER_ENTERING_WORLD"); Advance(3); POIS[2][2] = 24; Fire("AREA_POIS_UPDATED"); Advance(11)
    SHIFT = true; local real; for _, o in ipairs(Zones()) do if o.key:find("capture", 1, true) then real = o end end
    ok(real ~= nil, "a capture in a battleground")
    if real then On(real); Click(); ok(sent[3] and sent[3]:find("^/i Lumber Mill: "), "goes to the battleground chat: " .. tostring(sent[3])) end
    SHIFT, MOUSE, MOUSE_FOCUS = false, nil, nil; INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(20)
    NoErrors("say")
end

-- ------------------------------------------------ hidden values: nothing breaks, nothing is invented
local SECRET = setmetatable({}, { __eq = function() error("compared a secret") end, __lt = function() error("compared a secret") end, __concat = function() error("joined a secret") end, __add = function() error("added a secret") end })
issecretvalue = function(v) return rawequal(v, SECRET) end
local progress, zone = C_MajorFactions.GetMajorFactionProgressionInfo, GetSubZoneText
C_MajorFactions.GetMajorFactionProgressionInfo = function() return SECRET end
GetSubZoneText = function() return SECRET end
C_AreaPoiInfo.GetAreaPOIInfo = function() return { name = SECRET, textureIndex = SECRET } end
C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo = function() return { text = SECRET } end
INSTANCE = 529; Fire("PLAYER_ENTERING_WORLD"); Advance(3); Fire("CHAT_MSG_BG_SYSTEM_HORDE", SECRET); Fire("CHAT_MSG_COMBAT_HONOR_GAIN", SECRET); Advance(3)
m = ns.BattleModel(); eq(m.score, nil, "hidden score"); eq(#m.points, 0, "hidden points"); eq(ns.Context().rank, 8, "the last known rank stays")
NoErrors("secret values")
C_MajorFactions.GetMajorFactionProgressionInfo, GetSubZoneText = progress, zone
INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(20)

-- ------------------------------------------------ zone-in during a fight: the secure buttons wait
-- ------------------------------------------------ open world
COMBATLOG_HONORGAIN = "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)"
Fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Bob dies, honorable kill Rank: Scout (Estimated Honor Points: 12)")
eq(ns.WorldLog().foes.Bob.k, 1, "a kill"); eq(ns.WorldLog().zones["Hillsbrad Foothills"].k, 1, "in its zone")
C_DeathRecap = { GetRecapEvents = function() return { { timestamp = time(), sourceGUID = "Player-2-0009", sourceName = "Eve-Realm", overkill = 50 } } end }
Fire("PLAYER_DEAD"); Advance(1); eq(ns.WorldLog().foes.Eve and ns.WorldLog().foes.Eve.d, 1, "a death, from the recap")
C_DeathRecap.GetRecapEvents = function() return { { timestamp = time(), sourceGUID = "Creature-0-1", sourceName = "Boar", overkill = 5 } } end
Fire("PLAYER_DEAD"); Advance(8); eq(ns.WorldLog().weeks[9].d, 1, "killed by a boar: not counted")
ns.P().enemies = true
UnitExists, UnitIsPlayer, UnitCanAttack = function(u) return u == "nameplate1" end, function() return true end, function() return true end
local unitName = UnitName; UnitName = function(u) return u == "nameplate1" and "Eve" or unitName(u) end
Fire("NAME_PLATE_UNIT_ADDED", "nameplate1"); Advance(0.5); ok(FreeRankToast and FreeRankToast:IsShown(), "an enemy comes near"); UnitName = unitName; NoErrors("world")
do
    local log, G = ns.WorldLog(), { ["Player-2-0010"] = { "Imake", "Toescurl", "ROGUE", "Undead" }, ["Player-2-0011"] = { "Vitus", "Apotek", "MAGE", "Gnome" } }
    GetPlayerInfoByGUID = function(g) local p = G[g]; if p then return p[3], p[3], p[4], p[4], 2, p[1], p[2] end end
    COMBATLOG_HONORGAIN_NO_RANK = nil
    -- the case of the arena: a killing blow that gives no honor line
    log.foes["Imake Toescurl"] = { k = 0, d = 3, t = 1, zone = "Battle Ring" }
    Fire("PARTY_KILL", "Player-1-0001", "Player-2-0010"); Advance(10)
    local f = log.fights[#log.fights]
    eq(log.foes["Imake Toescurl"].k, 1, "a killing blow counts without honor"); eq(log.foes["Imake Toescurl"].d, 3, "the old count stays"); eq(f.class, "ROGUE", "class"); eq(f.race, "Undead", "race"); eq(f.level, nil, "level not seen: unknown"); eq(ns.Fair(f), nil, "so no judgement")
    -- the same kill told twice, in both orders, then a kill one only helped with
    local n = #log.fights
    Fire("PARTY_KILL", "Player-1-0001", "Player-2-0010"); Fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Imake Toescurl dies, honorable kill Rank: Scout (Estimated Honor Points: 12)"); Advance(10); eq(#log.fights, n + 1, "event, then honor line: one kill")
    Fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Imake Toescurl dies, honorable kill Rank: Scout (Estimated Honor Points: 12)"); Fire("PARTY_KILL", "Player-1-0001", "Player-2-0010"); Advance(10); eq(#log.fights, n + 2, "the other way round"); ok(log.fights[#log.fights].blow, "and the blow is yours")
    Fire("PARTY_KILL", "Player-1-0777", "Player-2-0010"); Fire("PARTY_KILL", "Player-1-0001", "Creature-0-1"); Advance(3); eq(#log.fights, n + 2, "a group mate's kill and a boar are not yours")
    -- two on you, one of your group with you
    local plates = { nameplate1 = { "Imake", "Toescurl", 60 }, nameplate2 = { "Vitus", "Apotek", 57 } }
    local was = { UnitExists, UnitName, UnitLevel, UnitClass, UnitAffectingCombat, UnitIsUnit }
    UnitExists = function(u) return plates[u] ~= nil end
    UnitName = function(u) if plates[u] then return plates[u][1], plates[u][2] elseif u == "party1" then return "Ally", "One" end return was[2](u) end
    UnitLevel = function(u) return plates[u] and plates[u][3] or 60 end
    UnitClass = function(u) if u == "nameplate1" then return "Rogue", "ROGUE" end return "Mage", "MAGE" end
    UnitAffectingCombat = function() return true end; UnitIsVisible = UnitAffectingCombat
    UnitIsUnit = function(a, b) return a:find("target", 1, true) ~= nil and b == "player" end
    Advance(2)
    C_DeathRecap.GetRecapEvents = function() return { { timestamp = time(), sourceGUID = "Player-2-0010", sourceName = "Imake Toescurl", overkill = 50 } } end
    Fire("PLAYER_DEAD"); Advance(1); f = log.fights[#log.fights]
    eq(f.kind, "d", "a death"); eq(f.level, 60, "level, from the nameplate"); eq(f.n, 2, "two enemies seen"); eq(f.a, 1, "alone"); eq(ns.Fair(f), "more", "outnumbered")
    GetNumGroupMembers = function() return 2 end; Advance(2); Fire("PLAYER_DEAD"); Advance(1); f = log.fights[#log.fights]; eq(f.a, 2, "with a group mate"); eq(ns.Fair(f), "even", "even")
    eq(ns.Fair({ n = 1, a = 1, level = -1, mine = 60 }), "high", "skull"); eq(ns.Fair({ n = 1, a = 1, level = 48, mine = 60 }), "low", "much lower")
    eq(log.classes.ROGUE.k, 3, "record against rogues")
    UnitExists, UnitName, UnitLevel, UnitClass, UnitAffectingCombat, UnitIsUnit = unpack(was); GetNumGroupMembers = nil
    C_DeathRecap.GetRecapEvents = function() return { { timestamp = time(), sourceGUID = "Creature-0-1", sourceName = "Boar", overkill = 5 } } end
    NoErrors("fights")
end

-- ------------------------------------------------ sharing
ok(ns.P().guild and ns.P().group, "on by default"); ns.P().guild, ns.P().group = false, false
SENT = nil; ns.Changed(); Advance(400); ns.ShareRank(true); eq(SENT, nil, "turned off: nothing goes out")
Fire("CHAT_MSG_ADDON", "FreeRank", "R;5000;MAGE;H", "GUILD", "Zed-Realm"); eq(ns.Store().mates, nil, "and nothing is kept")
ns.P().guild = true; ns.ShareRank(true); eq(SENT and SENT[1][2], "R;10990;ROGUE;H", "on: points, class, side"); eq(SENT[1][3], "GUILD", "to the guild")
Fire("CHAT_MSG_ADDON", "FreeRank", "R;5000;MAGE;H", "GUILD", "Zed-Realm"); eq(ns.Store().mates.Zed.total, 5000, "a guild mate")
Fire("CHAT_MSG_ADDON", "FreeRank", "R;999999;MAGE;H", "GUILD", "Bad-Realm"); eq(ns.Store().mates.Bad, nil, "impossible points refused")
SENT = nil; INSTANCE = 489; Advance(400); ns.ShareRank(true); eq(SENT, nil, "nothing in a battleground"); INSTANCE = nil

-- ------------------------------------------------ the players of the Ladder
do
    local db = ns.Store()
    local chars, mates = db.chars, db.mates
    local function Say(name, pts, ch) Fire("CHAT_MSG_ADDON", "FreeRank", "R;" .. pts .. ";MAGE;H", ch or "PARTY", name .. "-Realm") end
    local function Names(list) local t = {}; for _, p in ipairs(list) do if p.me ~= "you" then t[#t + 1] = p.name end end return table.concat(t, ",") end
    local function On() return Names((ns.Ranking())) end
    local function Off() return Names((select(2, ns.Ranking()))) end
    local function Of(name) for _, p in ipairs((ns.Ranking())) do if p.name == name then return p end end end
    ns.P().guild, ns.P().group = true, true
    db.mates = {}; ns.ForgetChanges()
    Say("Ann", 9000, "GUILD"); Say("Ann", 9100, "PARTY"); Say("Bob", 8000); Say("Cid", 7000)
    eq(On(), "Ann,Bob,Cid", "three players"); eq(Of("Ann").from, "guild", "in both: guild"); eq(Of("Ann").total, 9100, "latest points"); eq(Of("Bob").from, "group", "group")
    ns.RemovePlayer("Bob"); eq(On(), "Ann,Cid", "removed"); Say("Bob", 8100); eq(On(), "Ann,Cid", "still out after sharing again"); eq(Off(), "Bob", "in the removed list")
    ns.RestorePlayers({ "Bob" }); eq(Of("Bob").total, 8100, "restored with today's points")
    ns.KeepPlayer("Cid", true); ns.ClearPlayers("group"); eq(On(), "Ann,Cid", "clear the group: guild and kept stay"); eq(ns.LastChange(), "1 player cleared", "what was done")
    ns.ClearPlayers("all"); eq(On(), "Cid", "clear all: the kept one stays")
    Say("Bob", 8200); eq(On(), "Bob,Cid", "cleared, then shared again: back")
    ns.UndoChange(); ns.UndoChange(); eq(On(), "Ann,Bob,Cid", "both undone"); eq(Of("Bob").total, 8200, "newer points survive undo")
    ns.UndoChange(); ok(not Of("Cid").kept, "pin undone"); ns.UndoChange(); eq(Off(), "Bob", "restore undone"); ns.UndoChange(); eq(Off(), "", "remove undone"); eq(ns.LastChange(), nil, "nothing left to undo"); ns.UndoChange()
    -- two weeks without news
    ns.KeepPlayer("Cid", true); ns.RemovePlayer("Bob")
    for _, m in pairs(db.mates) do m.t = m.t - 15 * 86400 end
    eq(On(), "Cid", "without news: only the kept one"); eq(db.mates.Ann, nil, "the others are forgotten"); eq(Off(), "Bob", "a removed one stays removed")
    ns.KeepPlayer("Cid", false); eq(On(), "Cid", "no longer kept: does not vanish at once"); ns.RestorePlayers({ "Bob" }); eq(On(), "Bob,Cid", "restored: does not vanish at once")
    -- sharing turned off, then a new season
    ns.KeepPlayer("Cid", true); ns.P().guild, ns.P().group = false, false; eq(On(), "Cid", "sharing off: only the kept one"); ns.P().guild, ns.P().group = true, true
    local r = ns.ReadRank(); ok(r.season.start and r.season.start < time() - 50 * 86400, "start of the season")
    local w, k = WEEKNO, CAPRANK; WEEKNO, CAPRANK = 0, 3; ns.ReadRank(); for _, m in pairs(db.mates) do m.t = time() - 8 * 86400 end
    eq(On(), "Cid", "new season: only the kept one"); eq(Of("Cid").total, nil, "without points"); ok(db.mates.Bob, "nothing is erased")
    ns.Toggle("ladder"); Advance(0.2); NoErrors("ladder, new season"); Say("Cid", 300); eq(Of("Cid").total, 300, "then with new ones")
    WEEKNO, CAPRANK = nil, nil; ns.ReadRank(); eq(ns.Char().rank.season.start, nil, "week not given: season unknown"); WEEKNO, CAPRANK = w, k; ns.ReadRank()
    -- another character of the account
    db.chars.Alt = { name = "Alto", class = "MAGE", matches = { 1 }, weeks = {}, rank = { total = 500, read = time() } }
    ns.ClearPlayers("all"); ok(Of("Alto"), "Clear leaves your characters"); ns.RemovePlayer("Alto"); ok(not Of("Alto") and #db.chars.Alt.matches == 1, "hidden, matches kept"); db.chars.Alt = nil
    -- the page: a long list, the mouse, the clicks
    db.mates, db.kept, db.removed = {}, {}, {}; ns.ForgetChanges()
    for i = 1, 20 do Say("P" .. string.char(64 + i), 24000 - i * 1100) end
    ns.Toggle("plan"); ns.Toggle("ladder"); Advance(0.2); Settle()
    local l = ns.ladder
    local seen; for _, row in ipairs(l.rows) do if row.p and row.p.me == "you" then seen = true end end
    ok(seen, "opens on your line"); eq(l.count, 21, "nobody is cut off"); ok(l.thumb:IsShown(), "scroll bar")
    for _ = 1, 30 do l.box:GetScript("OnMouseWheel")(l.box, -1) end; eq(l.rows[8].p.name, "PT", "scrolls to the last"); for _ = 1, 30 do l.box:GetScript("OnMouseWheel")(l.box, 1) end; eq(l.rows[1].p.name, "PA", "and back")
    local row = l.rows[2]; MOUSE = row; row.cross:GetScript("OnEnter")(row.cross); eq(l.hover, "PB", "row under the mouse"); row.cross:Click(); MOUSE = row; Advance(0.1); eq(row.p.name, "PC", "next one moves up"); eq(l.hover, "PC", "and is the one shown"); eq(l.tabs[5]:IsShown(), true, "Removed tab")
    MOUSE = l.box; Say("PD", 24000); Advance(0.1); eq(l.rows[1].p.name, "PA", "order held under the mouse"); ok(l.held, "waiting"); MOUSE = nil; ns.Changed(); Advance(0.1); eq(l.rows[1].p.name, "PD", "sorted once the mouse left")
    row = l.rows[1]; row.pin:Click(); Advance(0.1); ok(row.p.kept and not row.cross:IsShown(), "pinned: no cross"); l.tabs[4]:Click(); Advance(0.1); eq(l.count, 2, "Kept: you and the kept one"); ok(not l.clear:IsShown(), "nothing to clear there")
    l.tabs[1]:Click(); Advance(0.1); l.clear:Click(); Advance(0.1); eq(l.count, 2, "cleared"); l.undo:Click(); Advance(0.1); eq(l.count, 20, "undone")
    l.tabs[5]:Click(); Advance(0.1); eq(l.rows[1].p.name, "PB", "removed tab"); l.rows[1].restore:Click(); Advance(0.1); eq(l.filter, "all", "nobody removed: back to all"); eq(l.count, 21, "restored")
    -- names never touch
    local put = ns.PlaceNames((ns.Ranking()), 930); ok(#put > 3, "names placed")
    for i, a in ipairs(put) do for j, b in ipairs(put) do if i ~= j then
        ok(a.lane ~= b.lane or a.b <= b.a or a.a >= b.b, a.p.name .. " touches " .. b.p.name); ok(a.lane <= b.lane or not (a.x > b.a and a.x < b.b), "stem of " .. a.p.name .. " through " .. b.p.name)
    end end end
    ns.window:Hide(); eq(ns.LastChange(), nil, "undo ends with the window"); NoErrors("ladder players")
    db.chars, db.mates, db.kept, db.removed = chars, mates, nil, nil; ns.P().group = false; ns.context = nil
end

-- ------------------------------------------------ every page, every class, both sides, empty and full
for _, k in ipairs({ "plan", "matches", "gear", "world", "ladder" }) do ns.Toggle(k); Advance(0.2); NoErrors("page " .. k) end
local class = UnitClass
for c2 in pairs(ns.SETS) do for _, side in ipairs({ "Horde", "Alliance" }) do
    UnitClass = function() return c2, c2 end; SIDE = side; ns.Char().gear = { spec = 1, want = { 2, 2, 2, 2, 2, 2, 2, 2 }, acc = { true, true, true }, wpn = {} }
    ITEMS = {}; ns.Toggle("gear"); NoErrors("gear " .. c2 .. side)
    eq((ns.GearBill()), 59200 + 16650 + 17250, "bill of a full set, " .. c2 .. side)
end end
UnitClass, SIDE = class, nil
Fill(); for _, k in ipairs({ "plan", "matches", "gear", "world", "ladder" }) do ns.Toggle(k); Advance(0.2); NoErrors("full page " .. k) end
RANK, PTS = 14, 0; ns.context = nil; ns.Toggle("plan"); NoErrors("rank 14"); eq(ns.Context().plan.n, 0, "nothing left at rank 14"); RANK = 8
-- the slider and the end of the line
RANK, PTS = 8, 640; ns.Char().share = 0; ns.context = nil; ns.Toggle("plan"); NoErrors("0 % of wins"); ns.Char().share = 1; ns.context = nil; ns.DrawWindow(); NoErrors("100 % of wins"); ns.Char().share = nil
-- weekly quests: counted only when the player says so, and nothing is drawn outside the chart
local canvas = getmetatable(ns.Canvas(UIParent)).__index
local lineOf, worst = canvas.Line, 0
canvas.Line = function(self, x1, y1, x2, y2, ...)
    local w, h = self.f:GetWidth(), self.f:GetHeight()
    worst = math.max(worst, -math.min(x1, x2), -math.min(y1, y2), math.max(x1, x2) - w, math.max(y1, y2) - h)
    return lineOf(self, x1, y1, x2, y2, ...)
end
local function Redraw() ns.context = nil; ns.DrawWindow(); return ns.Context() end
QDONE = 96914; RANK, PTS, CAPRANK = 3, 185, 13; ns.P().target, ns.P().perDay = 4, 20; ns.Char().share = 0.5
local x = Redraw(); eq(x.pool, 0, "quests left out by default"); eq(x.plan.n, math.ceil(1015 / 92.5), "rank 3 to 4 in battlegrounds")
ns.CountQuest(96915); x = Redraw(); eq(x.pool, 750, "one quest counted"); eq(x.plan.n, 3, "three left with it")
ns.CountQuests(true); x = Redraw(); eq(x.pool, 5000, "all counted"); eq(x.plan.n, 0, "they are enough"); ok(ns.QuestsCounted(), "the option says so")
for r = 0, 13 do for _, p2 in ipairs({ 0, 185, 740 }) do for t2 = r + 1, 14 do for _, on in ipairs({ true, false }) do
    RANK, PTS = r, p2; ns.P().target = t2; ns.CountQuests(on); Redraw()
end end end end
NoErrors("every climb"); ok(worst <= 0, "a line leaves the chart by " .. worst)
canvas.Line = lineOf; QDONE = nil; RANK, PTS = 8, 640; ns.P().target, ns.P().perDay = 14, 12; ns.Char().share = nil; ns.CountQuests(false)
-- item tooltips: inside the screen, never on one another, beside the window when it fits
local function Spots(sw, sh, wl, n, tx, h)
    local win, tile, sizes = { l = wl, r = wl + 1000, t = 700 }, { l = wl + tx, r = wl + tx + 56, t = 600 }, {}
    for i = 1, n do sizes[i] = { w = i == 1 and 245 or 230, h = (h or 420) - i * 10 } end
    local out, side, col, beside, over = ns.TipSpots(sw, sh, win, tile, sizes)
    local name = ("tooltips %dx%d, window at %d, %d boxes, tile %d"):format(sw, sh, wl, n, tx)
    for i, a in ipairs(out) do
        ok(a.x >= 0 and a.x + sizes[i].w <= sw and a.y <= sh and a.y - sizes[i].h >= 0, name .. ": box " .. i .. " leaves the screen")
        ok(over or a.x + sizes[i].w <= tile.l or a.x >= tile.r, name .. ": over the item")
        if beside then ok(a.x + sizes[i].w <= win.l or a.x >= win.r, name .. ": over the window") end
        for j = 1, i - 1 do local b = out[j]
            ok(a.x + sizes[i].w <= b.x or b.x + sizes[j].w <= a.x or a.y <= b.y - sizes[j].h or b.y <= a.y - sizes[i].h, name .. ": boxes overlap")
        end
    end
    return side, col, beside
end
for _, s in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 1365, 768 }, { 3440, 1440 } }) do
    for _, wl in ipairs({ 0, (s[1] - 1000) / 2, s[1] - 1000 }) do for k = 1, 3 do for _, tx in ipairs({ 30, 470, 900 }) do Spots(s[1], s[2], wl, k, tx) end end end
end
local side, col, beside = Spots(1920, 1080, 460, 2, 30); eq(side, "left", "near the item"); ok(col and beside, "1920 wide, window in the middle: one above the other, beside the window")
side, col, beside = Spots(2560, 1440, 780, 3, 900); eq(side, "right", "the other side"); ok(beside and not col, "2560 wide: side by side")
-- the game's comparison is asked for, again when the item is filled again, and not when turned off
local asked, post = 0, nil
Enum.TooltipDataType = { Item = 0 }; TooltipDataProcessor = { AddTooltipPostCall = function(_, f) post = f end }
ShoppingTooltip1, ShoppingTooltip2 = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
for _, t in ipairs({ ShoppingTooltip1, ShoppingTooltip2 }) do t:SetSize(230, 300); t:Hide() end
GameTooltip.SetItemByID = function(s2) s2:SetSize(240, 380) end
GameTooltip.GetOwner = function(s2) return s2.who end; GameTooltip.SetOwner = function(s2, o) s2.who = o end
GameTooltip_ShowCompareItem = function() asked = asked + 1; ShoppingTooltip1:Show() end
GameTooltip_HideShoppingTooltips = function() ShoppingTooltip1:Hide(); ShoppingTooltip2:Hide() end
ns.Toggle("gear"); local tile = CreateFrame("Button", nil, ns.window); tile:SetSize(56, 56); tile:SetPoint("TOPLEFT", 40, -90)
ns.ItemTip(tile, 272474); Advance(0.2); NoErrors("item tooltip"); eq(asked, 1, "comparison asked for"); eq(ShoppingTooltip1:GetAlpha(), 1, "and visible once in place")
post(GameTooltip); eq(asked, 2, "asked again when the item is filled again"); ns.HideTip(tile); ok(not GameTooltip:IsShown() and not ShoppingTooltip1:IsShown(), "everything closes")
post(GameTooltip); eq(asked, 2, "the tooltips of others are left alone"); ns.P().compare = false; ns.ItemTip(tile, 272474); eq(asked, 2, "turned off"); ns.HideTip(tile); ns.P().compare = true; NoErrors("tooltips")
ns.Diagnose(function() end); ns.ToggleOptions(); NoErrors("options"); ok(#ns.ExportMatches() > 500, "export")
SlashCmdList.FREERANK("test"); Advance(1); ok(ns.demo, "sample"); SlashCmdList.FREERANK("test"); Advance(1); ok(ns.demo and ns.BattleModel().map == "d", "sample of the islands"); SlashCmdList.FREERANK("test"); ok(not ns.demo, "sample closed"); NoErrors("commands")
-- ------------------------------------------------ reputation: the average, what is set aside, the standings
do
    local function M(rep, res, more) local m = { map = "a", rep = rep, res = res or "win" }; for k, v in pairs(more or {}) do m[k] = v end return m end
    local s = ns.RepStats({ M(200), M(100, "loss") }, "a"); eq(s.avg, nil, "two are not enough"); eq(s.n, 2, "two known")
    s = ns.RepStats({ M(200), M(100, "loss"), M(0, "loss"), M(900, "left"), M(20, "win", { late = true }), M(700, "win", { quest = true }), M(nil), { map = "w", rep = 5, res = "win" } }, "a")
    eq(s.avg, 100, "average of whole matches, a zero included"); eq(s.aside, 3, "three set aside"); eq(s.win, 200, "won"); eq(s.loss, 50, "lost")
    local long = {}; for i = 1, 30 do long[i] = M(i <= 10 and 9999 or 100) end; eq(ns.RepStats(long, "a").avg, 100, "the last twenty only")
    eq(ns.RepLeft(100, 8950, 9000), 1, "rounded up"); eq(ns.RepLeft(nil, 0, 3000), nil, "nothing invented"); eq(ns.RepLeft(0, 0, 3000), nil, "no gain, no estimate"); eq(ns.RepLeft(nil, 42000, 42000), 0, "reached")
    for _, v in ipairs({ { 0, "Neutral", 3000 }, { 2999, "Neutral", 3000 }, { 3000, "Friendly", 9000 }, { 9000, "Honored", 21000 }, { 21000, "Revered", 42000 }, { 42000, "Exalted" } }) do
        REPS = { [510] = v[1] }; local i = ns.RepInfo("a"); eq(i.label, v[2], "standing " .. v[1]); eq(i.goals[1] and i.goals[1].at, v[3], "next of " .. v[1])
    end
    REPS = {}; eq(ns.RepInfo("a"), nil, "unknown faction"); ns.Toggle("matches"); if not ns.WindowShown() then ns.Toggle("matches") end; NoErrors("no reputation known")
    -- played by the addon: whole, joined late, quest handed in inside, marks handed in just after
    local function Play(wait, length, during, after)
        REPS = { [510] = 5000 }; INSTANCE = 529; Fire("PLAYER_ENTERING_WORLD"); Advance(3); Advance(wait)
        if during then during() end
        REPS[510] = REPS[510] + 150; Fire("PVP_MATCH_COMPLETE", 0, length); Advance(3)
        INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(1.5); if after then after() end
        Advance(20); local l = ns.Char().matches; return l[#l]
    end
    local won = GetBattlefieldWinner; GetBattlefieldWinner = function() return nil end
    local m = Play(600, 620); eq(m.rep, 150, "whole match"); ok(ns.RepCounts(m), "counted")
    m = Play(200, 900); eq(m.late, true, "joined late"); ok(not ns.RepCounts(m), "set aside")
    m = Play(600, 620, function() Fire("QUEST_TURNED_IN", 1) end); ok(not ns.RepCounts(m), "quest inside: set aside")
    m = Play(600, 620, nil, function() REPS[510] = REPS[510] + 50; Fire("QUEST_TURNED_IN", 1) end); ok(not ns.RepCounts(m), "marks just after: set aside")
    ok(ns.ExportMatches():find("deaths,reputation\n", 1, true), "export"); GetBattlefieldWinner = won; REPS = nil
    -- a click goes through the standings ahead and back
    do
        local was = ns.Char().matches; ns.Char().matches = { M(100), M(100), M(100) }; REPS = { [510] = 1000 }; ns.DrawWindow()
        local seen = {}
        for i = 1, 5 do seen[i] = ns.repCells.a.num:GetText(); ns.repCells.a:GetScript("OnClick")(ns.repCells.a) end
        eq(table.concat(seen, "|"), "20 to Friendly|80 to Honored|200 to Revered|410 to Exalted|20 to Friendly", "standings by click")
        REPS = { [510] = 9500 }; ns.DrawWindow(); eq(ns.repCells.a.num:GetText(), "115 to Revered", "a passed standing gives way to the next one")
        REPS = { [510] = 42500 }; ns.DrawWindow(); ns.repCells.a:GetScript("OnClick")(ns.repCells.a); eq(ns.repCells.a.num:GetText(), "done", "nothing to click once Exalted")
        ns.Char().matches = was; REPS = nil; NoErrors("clicks")
    end
    ns.MatchesMode("rep"); NoErrors("reputation bars"); ns.MatchesMode("rp"); NoErrors("reputation")
end
-- ------------------------------------------------ the end foreseen from the bases, speeds and flags measured
do
    local flat = function(_, n) return ({ [0] = 0, 1, 2, 4 })[n] end
    local t, who, fa, fh = ns.Project(1000, 1500, 2000, 2, 1, {}, flat); eq(t, 500, "both arrive together"); eq(who, "A", "tie")
    t, who, fa, fh = ns.Project(1000, 1000, 2000, 2, 1, {}, flat); eq(t, 500, "alone"); eq(who, "A", "the faster one"); eq(fh, 1500, "score of the other")
    t, who = ns.Project(1000, 1000, 2000, 1, 1, { { at = 60, side = "H" } }, flat); eq(t, 60 + 940 / 2, "a running capture is counted"); eq(who, "H", "and changes the winner")
    eq(ns.Project(0, 0, 2000, 0, 0, {}, flat), nil, "nobody scores: no guess")
    eq(ns.PaceOf("a", 2, { [2] = { 5, 5, 5, 5 } }), 10 / 9, "four samples do not replace a known value"); eq(ns.PaceOf("a", 2, { [2] = { 5, 5, 5.1, 5, 4.9 } }), 5, "five that agree do")
    eq(ns.PaceOf("a", 2, { [2] = { 5, 5, 90, 5, 5 } }), 10 / 9, "not when one of them disagrees"); eq(ns.PaceOf("d", 3, { [3] = { 1.98, 1.98, 1.97, 1.99, 2 } }), 2, "a measure close to the known value changes nothing")
    eq(table.concat({ ns.PaceOf("d", 1), ns.PaceOf("d", 2), ns.PaceOf("d", 3), (ns.PaceOf("d", 4)) }, "|"):gsub("true|?", ""), "1|1.5|2|25", "speeds of Darkspear Islands")
    do local g = ns.TrailGaps({ won = 400, { 100, 0, 0, 1, 1, 310, "A" }, { 215, 0, 0, 1, 1, false }, { 338, 0, 0, 1, 1, 60, "A" } }); eq(#g, 2, "the moments known"); eq(g[1].said - g[1].left, 10, "ten seconds too long"); eq(g[2].left, 62, "one minute before the end") end
    eq(ns.Usual({ 75, 85, 75 }), 75, "usual"); eq(ns.Usual({}), nil, "nothing measured")
    for i, o in pairs(ns.OWNER) do ok(ns.POINT[i] == "base" and not ns.TAKING[i], "icon " .. i .. " is a held base") end
    -- Darkspear Islands played: two bases to one, 3 and 2 points every two seconds, a flag of 80 for the Horde
    local was = { C_AreaPoiInfo, C_UIWidgetManager, INSTANCE, C_Map.GetBestMapForUnit }
    local P = { { "Shipwreck Cove", 148 }, { "Abandoned Tower", 153 }, { "Camp", 136 }, { "Ruins", 140 } }
    C_AreaPoiInfo = { GetAreaPOIForMap = function() return { 1, 2, 3, 4 } end, GetAreaPOIInfo = function(_, i) return { name = P[i][1], textureIndex = P[i][2], position = { GetXY = function() return .1 * i, .5 end } } end, GetAreaPOISecondsLeft = function() return nil end }
    local A, H, only = 100, 200, 7467
    C_UIWidgetManager = { GetDoubleStatusBarWidgetVisualizationInfo = function(id) if id == only then return { leftBarValue = A, rightBarValue = H, leftBarMax = 2000 } end end,
        GetTopCenterWidgetSetID = function() return 1 end, GetAllWidgetsBySetID = function() return { { widgetID = 9000, widgetType = 3 } } end }
    INSTANCE = 9999; C_Map.GetBestMapForUnit = function() return 2524 end
    ns.Store().pace, ns.Store().flagPay = nil, nil
    Fire("PLAYER_ENTERING_WORLD"); Advance(3); eq(ns.CurrentMap(), "d", "Darkspear Islands")
    local m = ns.BattleModel(); eq(m.score.held.H, 2, "bases of the Horde"); eq(m.score.held.A, 1, "of the Alliance"); eq(m.score.sure, true, "known from the start"); eq(m.score.pace.H, 1.5, "two bases"); eq(m.score.pace.A, 1, "one base"); eq(m.score.flag, 85, "the flag with two bases"); eq(m.score.who, "H", "who wins")
    local function Steps(n) for _ = 1, n * 5 / 2 do A, H = A + 2, H + 3; Advance(2) end end
    Steps(8); m = ns.BattleModel(); near(m.score.ends, (2000 - H) / 1.5, 2.1, "the end follows")
    H = H + 80; Fire("CHAT_MSG_BG_SYSTEM_HORDE", "Bob captured the flag!"); Advance(5); m = ns.BattleModel()
    eq(m.score.flag, 85, "seen once: the usual value stays"); eq(ns.FlagPay(2, { 87, 87 }), 85, "a step with the flag is no difference"); eq(ns.FlagPay(2, { 120, 85, 120 }), 85, "another value seen twice is not enough"); eq(ns.FlagPay(2, { 120, 85, 120, 120 }), 120, "three times is"); eq(ns.FlagPay(0), nil, "no base, no points"); near(ns.Store().pace and ns.Store().pace.d[2] and ns.Store().pace.d[2][1] or 1.5, 1.5, 0.06, "the flag does not change the speed kept"); eq(ns.Store().flagPay.d[2][1], 80, "kept for the next ones")
    -- a flag as the first rise of a new measure must not pass for speed
    do local old = P[1][2]; P[1][2] = 147; Fire("AREA_POIS_UPDATED"); Advance(1); P[1][2] = old; Fire("AREA_POIS_UPDATED")
        H = H + 3; Advance(1); H = H + 80; Fire("CHAT_MSG_BG_SYSTEM_HORDE", "Bob captured the flag!"); Advance(5); Steps(8); P[1][2] = 147; Fire("AREA_POIS_UPDATED"); P[1][2] = old; Fire("AREA_POIS_UPDATED"); for _, v in ipairs(ns.Store().pace.d[2]) do near(v, 1.5, 0.06, "flag at the start of a measure") end; end
    P[3][2] = 139; Fire("AREA_POIS_UPDATED"); m = ns.BattleModel(); eq(m.score.held.A, 0, "a base being taken is nobody's"); near(ns.Store().pace.d[1][1], 1, 0.2, "the speed with one base is kept"); eq(m.score.sure, true, "a capture seen from its start"); eq(m.score.who, "H", "still")
    NoErrors("islands"); FreeRankBattle:Hide(); ns.DrawBattle(); ns.Diagnose(function() end)
    -- the icons gone: the counters at the top of the screen, 2 = held
    do local api = C_AreaPoiInfo; C_AreaPoiInfo = nil
        local st = function(...) local t = {}; for i, v in ipairs({ ... }) do t[i] = { iconState = v } end return t end
        C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo = function(id) if id == 7860 then return { leftIcons = st(2, 1, 0, 2, 1), rightIcons = st(0, 0, 2, 0, 0) } end end
        INSTANCE = nil; C_Map.GetBestMapForUnit = was[4]; Fire("PLAYER_ENTERING_WORLD"); Advance(20)
        INSTANCE = 9999; C_Map.GetBestMapForUnit = function() return 2524 end; Fire("PLAYER_ENTERING_WORLD"); Advance(3)
        local s = ns.BattleModel().score; eq(s.held.A .. "-" .. s.held.H, "2-1", "bases from the counters"); eq(s.who, "A", "and who wins")
        -- to the end: what was foreseen is kept beside the real end
        for _ = 1, 40 do A, H = A + 3, H + 2; Advance(2) end; A = 2000; Advance(2)
        INSTANCE = nil; C_Map.GetBestMapForUnit = was[4]; Fire("PLAYER_ENTERING_WORLD"); Advance(20)
        local t = ns.Store().trail; eq(#t, 1, "one trail kept"); near(t[1].won, 82, 3, "its end"); ok(#t[1] >= 7, "a line every ten seconds"); ns.Diagnose(function() end); NoErrors("trail"); ns.Store().trail = nil
        A, H = 700, 800; C_AreaPoiInfo = api; INSTANCE = 9999; C_Map.GetBestMapForUnit = function() return 2524 end; Fire("PLAYER_ENTERING_WORLD"); Advance(3) end
    only = 9000; A, H = A + 3, H + 5; Advance(3); eq(ns.BattleModel().score.h, H, "the score is found when its number changed")
    ns.P().battle = false; ns.BattleChanged(); ok(FreeRankBattleIcon:IsShown() and not FreeRankBattle:IsShown(), "the button stays when the window is off"); ns.P().battle = true
    if ns.WindowShown() then ns.Toggle() end; COMBAT = true; FreeRankBattleIcon:Click(); ok(ns.WindowShown(), "it opens the plan, in a fight too"); COMBAT = false
    INSTANCE = nil; C_Map.GetBestMapForUnit = was[4]; Fire("PLAYER_ENTERING_WORLD"); Advance(20); ok(not FreeRankBattleIcon:IsShown(), "and leaves with the battleground")
    C_AreaPoiInfo, C_UIWidgetManager, INSTANCE = was[1], was[2], was[3]
    for key in pairs(ns.MAPS) do local mm = ns.MAPS[key]; if mm.inst then INSTANCE = mm.inst; Fire("PLAYER_ENTERING_WORLD"); Advance(3); ok(FreeRankBattleIcon:IsShown(), "button in " .. mm.name); INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(20) end end
    NoErrors("foresee")
    -- honorable kills on the game's PvP page
    do local main = CreateFrame("Frame", nil, UIParent); main:SetSize(398, 464); main:SetPoint("CENTER"); PVPRankFrame = main; main.MainInfoFrame = CreateFrame("Frame", nil, main)
        local above = main:CreateFontString(); above:SetPoint("TOP", main, "TOP", 0, -330); main.MainInfoFrame.CurrentRankProgressField = above
        local life, today = 3993, 4; GetPVPLifetimeStats = function() return life, 9 end; GetPVPSessionStats = function() return today, 0 end
        ns.Changed(); Advance(0.2); local k = ns.killLines; ok(k and k:IsShown(), "kills shown")
        eq(k.title:GetText(), "Honorable Kills", "title"); eq(k.life:GetText(), "Lifetime: 3993", "lifetime"); eq(k.today:GetText(), "Today: 4", "today")
        life, today = 3994, 5; Fire("PLAYER_PVP_KILLS_CHANGED", "player"); eq(k.life:GetText() .. k.today:GetText(), "Lifetime: 3994Today: 5", "they follow a kill")
        today = 0; Fire("PLAYER_PVP_KILLS_CHANGED", "player"); eq(k.today:GetText(), "Today: 0", "a real zero today")
        today = nil; Fire("PLAYER_PVP_KILLS_CHANGED", "player"); eq(k.today:GetText(), "", "no answer for today: no line"); ok(k:IsShown(), "lifetime stays")
        life = 0; Fire("PLAYER_PVP_KILLS_CHANGED", "player"); ok(not k:IsShown(), "no kill for a ranked character: nothing shown")
        life = nil; Fire("PLAYER_PVP_KILLS_CHANGED", "player"); ok(not k:IsShown(), "no answer: nothing shown")
        life, today = 10, 1; local was = issecretvalue; issecretvalue = function(v) return v == 10 end; Fire("PLAYER_PVP_KILLS_CHANGED", "player"); ok(not k:IsShown(), "a secret value: nothing shown"); issecretvalue = was
        ns.P().pvpButton = false; ns.Changed(); Advance(0.2); ok(not k:IsShown(), "turned off"); ns.P().pvpButton = true; ns.Changed(); Advance(0.2); ok(k:IsShown(), "and on again")
        ns.Diagnose(function() end); NoErrors("kills"); main:Hide(); PVPRankFrame = nil; ns.Changed(); Advance(0.2) end
    -- Honor of the session
    ns.Char().session = nil; HONOR = 5000; Fire("CURRENCY_DISPLAY_UPDATE"); HONOR = 5600; Fire("CURRENCY_DISPLAY_UPDATE"); HONOR = 100; Fire("CURRENCY_DISPLAY_UPDATE"); HONOR = 400; Fire("CURRENCY_DISPLAY_UPDATE")
    local got, hour = ns.SessionHonor(); eq(got, 900, "Honor of the session, a purchase aside"); eq(hour, nil, "no battleground yet: no hourly figure")
    do local was, t = ns.Char().matches, ns.Char().session.start + 10
        ns.Char().matches = { { t = t - 9000, map = "a", res = "win", dur = 600, honor = 9000 }, { t = t, map = "a", res = "win", dur = 600, spent = 720, rp = 100, honor = 500, rep = 60 }, { t = t + 900, map = "a", res = "loss", dur = 1080, rp = 50, honor = 250, rep = 900, quest = true } }
        Advance(7200); local _, r = ns.SessionHonor(); eq(r.sec, 1800, "the time in battlegrounds, gates included, not the time in town"); eq(r.rp, 300, "rank points an hour"); eq(r.honor, 1500, "Honor an hour"); eq(r.rep, 300, "reputation an hour, the quest aside")
        eq(ns.MapStats(ns.Char().matches, "honor").a.rate, 9750 / 2400 * 3600, "by battleground too")
        for _, k in ipairs({ "honor", "rep", "rp" }) do if not ns.WindowShown() then ns.Toggle("matches") end; ns.MatchesMode(k) end; ns.Char().matches = was end
    eq(ns.Paint("Rank 8, Blood Guard: 5,000 points. Click it"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), "Rank 8, Blood Guard: 5,000 points. Click it", "colours change no letter"); ok(ns.Paint("X, 1,008 Honor, won"):find("|cffe6c36b1,008 Honor|r", 1, true), "Honor in gold"); ok(ns.Paint("X, +150 rank points, won"):find("+150 rank points|r", 1, true), "rank points in one colour"); NoErrors("session")
end
-- the battleground queue under the bar
do
    local mates = { GetNumGroupMembers, UnitExists }
    GetNumGroupMembers = function() return PARTY and #PARTY + 1 or 0 end; UnitExists = function(u) return PARTY ~= nil and PARTY[tonumber(u:match("^party(%d)") or 0)] ~= nil end
    local toasts, sounds, flashes, toast, sound = {}, 0, 0, ns.Toast, PlaySound
    ns.Toast = function(_, title, text) toasts[#toasts + 1] = title .. " / " .. text end
    PlaySound = function() sounds = sounds + 1 end; FlashClientIcon = function() flashes = flashes + 1 end
    INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(12)
    ok(not (FreeRankQueue and FreeRankQueue:IsShown()), "no queue: nothing shown")
    QUEUES = { { "queued", "Arathi Basin", 377, 2700 } }; Fire("UPDATE_BATTLEFIELD_STATUS", 1)
    local s = FreeRankQueue; ok(s:IsShown(), "queued: shown"); eq(s.rows[1].time:GetText(), "6:17", "time in queue"); eq(s.rows[1].right:GetText(), "avg 45m", "average"); ok(not s.mark:IsShown() and not s.why:IsShown(), "nothing orange")
    PARTY = { { "Rawg Ironfoot", true }, { "Ysa Thornveil", true } }; QUEUES[1][5] = true; Advance(1); QUEUES[1][5] = false; Advance(5); eq(#toasts, 0, "a pause of a second is no alert")
    PARTY[1][2] = false; QUEUES[1][5] = true; Advance(5); eq(toasts[1], "Arathi Basin: queue paused / Rawg Ironfoot is offline", "alert"); eq(sounds, 1, "sound"); eq(flashes, 1, "task bar")
    Advance(30); eq(#toasts, 1, "once a pause"); ok(s.mark:IsShown() and s.why:GetText() == "Rawg Ironfoot is offline", "reason under it"); ok(s.rows[1].right:GetText():find("^Paused 0:3"), "since when"); s:GetScript("OnEnter")(s); s:GetScript("OnLeave")(s)
    eq(#ns.Store().pauses, 1, "kept for /frk diag"); ns.Diagnose(function() end)
    PARTY[1][2] = true; eq(ns.ReasonText(ns.PauseReasons()), nil, "nothing seen"); Advance(1); eq(s.why:GetText(), "The game gives no reason", "and said so"); s:GetScript("OnEnter")(s)
    local best, info = C_Map.GetBestMapForUnit, C_Map.GetMapInfo
    C_Map.GetBestMapForUnit = function(u) return u == "party2" and 1460 or u == "party1" and 99 or nil end; C_Map.GetMapInfo = function(i) return i == 99 and { name = "Scholomance", mapType = 4 } or { name = "Warsong Gulch", mapType = 3 } end
    eq(ns.ReasonText(ns.PauseReasons()), "Rawg Ironfoot is in Scholomance (+1)", "elsewhere"); PARTY[2][2] = false; eq(ns.ReasonText(ns.PauseReasons()), "Ysa Thornveil is offline (+1)", "offline first")
    C_Map.GetBestMapForUnit, C_Map.GetMapInfo = best, info
    eq(ns.ReasonText({ { who = "A", what = "offline" }, { who = "B", what = "offline" } }), "A and B are offline", "two"); eq(ns.ReasonText({ { who = "A", what = "offline" }, { who = "B", what = "offline" }, { who = "C", what = "offline" } }), "A, B and 1 more are offline", "three"); eq(ns.ReasonText({ { who = "You", what = "in X" } }), "You are in X", "you")
    QUEUES[1][5] = false; Advance(1); eq(toasts[2], "Arathi Basin: queue resumed / You kept your place", "resumed"); eq(sounds, 1, "without a sound")
    -- paused while in a battleground: no alert there, one after it when it lasts
    QUEUES = { { "active", "Warsong Gulch", 0 }, { "queued", "Arathi Basin", 400, 2700, true } }; INSTANCE = 489; Fire("PLAYER_ENTERING_WORLD"); Advance(30); eq(#toasts, 2, "quiet in a battleground"); ok(not s:IsShown(), "and hidden")
    INSTANCE = nil; QUEUES = { { "queued", "Arathi Basin", 400, 2700, true } }; Fire("PLAYER_ENTERING_WORLD"); Advance(5); eq(#toasts, 2, "time to settle"); Advance(8); eq(#toasts, 3, "still paused after it")
    QUEUES = nil; Advance(1); eq(#toasts, 3, "left the queue: nothing resumed"); ok(not s:IsShown(), "left: hidden")
    -- several, one ready; secret answers; switches
    QUEUES = { { "confirm", "Warsong Gulch", 84 }, { "queued", "Random Battleground", 30 } }; LISTED = 2; Advance(1); eq(s.rows[1].right:GetText(), "Ready 1:24", "ready"); eq(s.rows[2].right:GetText(), "", "no average yet"); eq(s.rows[3].right:GetText(), "2 applicants", "group listed"); LISTED = nil
    local was = issecretvalue; issecretvalue = function() return true end; Advance(2); issecretvalue = was; ok(not s:IsShown(), "secret answers: nothing shown")
    ns.P().bar = false; ns.Changed(); Advance(1); ok(s:IsShown() and not FreeRankBar:IsShown(), "without the bar"); ns.P().bar = true
    ns.P().queueBar = false; ns.Changed(); Advance(1); ok(not s:IsShown(), "turned off"); ns.P().queueBar = true
    -- the time left to enter, under the game's window
    do local w = CreateFrame("Frame", nil, UIParent); w:SetSize(306, 210); w:SetPoint("TOP", 0, -135); w:Hide(); PVPReadyDialog = w
        QUEUES = { { "confirm", "Warsong Gulch", 84 }, { "confirm", "Arathi Basin", 30 } }; w.activeIndex = 2; Fire("UPDATE_BATTLEFIELD_STATUS", 1); w:Show(); Advance(0.1)
        local f = FreeRankInvite; ok(f and f:IsShown(), "under the window, without waiting"); eq(f.time:GetText(), "0:30", "of the invitation of the window")
        for i = 29, 5, -1 do QUEUES[1][3], QUEUES[2][3] = i + 54, i; Advance(1) end; near(f.ends - GetTime(), 5, 1.3, "follows the game"); eq(f.total, 30, "the bar starts full"); ok(f.fill:GetWidth() < 80, "and empties")
        QUEUES[2] = nil; w.activeIndex = 1; Advance(1); near(f.ends - GetTime(), 59, 1.3, "the other invitation"); w:Hide(); Advance(0.2); ok(not f:IsShown(), "closed with the window"); ok(s:IsShown() and s.rows[1].right:GetText():find("^Ready"), "still in the strip")
        INSTANCE = 529; Fire("PLAYER_ENTERING_WORLD"); Advance(2); ok(s:IsShown(), "in a battleground too"); QUEUES = { { "active", "Arathi Basin", 0 }, { "queued", "Warsong Gulch", 50 } }; Advance(1); ok(not s:IsShown(), "but not a queue"); INSTANCE = nil; Fire("PLAYER_ENTERING_WORLD"); Advance(12)
        w:Show(); ns.P().inviteTimer = false; QUEUES = { { "confirm", "Warsong Gulch", 84 } }; Advance(1); ok(not f:IsShown(), "turned off"); ns.P().inviteTimer = true; QUEUES = nil; Advance(1); ok(not f:IsShown(), "no invitation"); PVPReadyDialog = nil; w:Hide() end
    QUEUES, PARTY = nil, nil; Advance(1); local before = #toasts; ns.QueueDemo(); Advance(3); ok(s:IsShown(), "sample"); Advance(10); eq(toasts[before + 1], "Arathi Basin: queue paused / Rawg is offline", "sample alert"); Advance(12); ok(FreeRankInvite:IsShown(), "sample invitation"); Advance(25); ok(not s:IsShown() and not FreeRankInvite:IsShown(), "sample over"); eq(#toasts, before + 2, "paused and resumed"); eq(#ns.Store().pauses, 2, "a sample is not kept")
    GetNumGroupMembers, UnitExists = mates[1], mates[2]; ns.Toast, PlaySound, FlashClientIcon = toast, sound, nil; NoErrors("queue")
end
-- profiles made before 0.2.0: sharing comes on once, and stays off for someone who had turned it off after using it
do
    local db = ns.Store()
    local function Old(before, guild, group) db.sharedBefore = before; local p = ns.PrepareProfile({ guild = guild, group = group }); return p.guild, p.group, p end
    local g, r, p = Old(false, false, false); ok(g and r, "an old profile gets it"); p.guild = false; ns.PrepareProfile(p); eq(p.guild, false, "turned off after that: stays off")
    g, r = Old(true, false, false); ok(not g and not r, "used before and off: a choice, kept")
    g, r = Old(true, true, false); ok(g and r, "one of the two was on")
end
io.write(("%d checks, %d failed\n"):format(n, bad))
if bad > 0 then error("tests failed") end
