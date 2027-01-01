-- FreeRank - where the character stands: rank, points, weekly cap, weekly quests, and what the plan is made of.

local ADDON, ns = ...

-- The rank as the game gives it, or the last one known (a match can hide it). nil when never read.
function ns.ReadRank()
    local char = ns.Char()
    local info = ns.Call(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, ns.FACTION)
    local rank, pts = ns.Field(info, "renownLevel"), ns.Field(info, "renownReputationEarned")
    if type(rank) ~= "number" or type(pts) ~= "number" then return char.rank end
    local now = ns.Now()
    local reset = ns.Call(C_DateAndTime.GetSecondsUntilWeeklyReset)
    -- The rank allowed this week tells the week of the season; the game's own week number starts at 0.
    local capRank, week = ns.Field(info, "currentWeekProgressiveMaxLevel"), (ns.Field(info, "weekNumber") or 0) + 1
    for i, r in ipairs(ns.CAP_RANK) do if r == capRank then week = i end end
    -- the later of the two: once rank 14 is allowed, the allowed rank no longer counts the weeks
    local known = capRank or ns.Field(info, "weekNumber")
    local weeks = math.max(week, (ns.Field(info, "weekNumber") or 0) + 1)
    char.rank = {
        rank = rank, pts = pts, total = (ns.TOTAL[rank] or 0) + pts,
        season = { week = week, resetAt = now + (reset and reset > 0 and reset or ns.WEEK),
                   capRank = capRank, maxRank = math.min(14, ns.Field(info, "maxLevel") or 14),
                   start = known and reset and reset > 0 and now + reset - weeks * ns.WEEK or nil },
        read = now,
    }
    if char.rank.season.maxRank < 1 then char.rank.season.maxRank = 14 end
    return char.rank
end

function ns.Honor()
    local info = ns.Call(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo, ns.HONOR)
    return ns.Field(info, "quantity"), ns.Field(info, "maxQuantity")
end

function ns.RankIcon(rank)
    if not rank or rank < 1 then
        return "Interface\\PvPRankBadges\\PvPRank" .. (ns.Side() == "H" and "Horde" or "Alliance")
    end
    return ("Interface\\PvPRankBadges\\PvPRank%02d"):format(rank)
end
function ns.Side() return ns.Call(UnitFactionGroup, "player") == "Alliance" and "A" or "H" end
function ns.MapIcon(key)
    local m = ns.MAPS[key]
    return "Interface\\Icons\\" .. (m and (m.icon or (ns.Side() == "H" and m.iconH or m.iconA)) or "INV_Misc_QuestionMark")
end
-- "Stone Guard", written the way Blizzard's own page builds it
function ns.RankTitle(rank)
    if not rank or rank < 1 then return ns.Plain(PVP_RANK_0_NAME) or "Unranked" end
    local first = Enum and Enum.PvPRanks and Enum.PvPRanks.Rank_1 or 5
    local key = "PVP_RANK_" .. (first + rank - 1) .. "_" .. (ns.Side() == "A" and 1 or 0)
    local text = ns.Call(GetText, key, ns.Call(UnitSex, "player"))
    return type(text) == "string" and text ~= "" and text ~= key and text or ("Rank " .. rank)
end

-- ------------------------------------------------------------ weekly quests
-- One row per week of the season: { week, id, points, goal, icon, done, inLog, ready, open }
-- In Europe the weekly cap runs one step ahead of the quests: the cap of week 10 comes with the quest of week 9.
function ns.Quests(week)
    local paid, log, out = ns.Store().quests, C_QuestLog or {}, {}
    local last = week - (ns.Call(GetCurrentRegion) == 3 and 1 or 0)
    for i, q in ipairs(ns.QUESTS) do
        local done = ns.Call(log.IsQuestFlaggedCompleted, q.id) == true
        local inLog = not done and ns.Call(log.IsOnQuest, q.id) == true
        local text
        if inLog then
            local list = ns.Call(log.GetQuestObjectives, q.id)
            text = type(list) == "table" and list[1] and ns.Field(list[1], "text") or nil
        end
        out[i] = { week = i, id = q.id, points = paid[q.id] or q.points, goal = q.goal, progress = text,
                   title = ns.Call(log.GetTitleForQuestID, q.id) or ("Field of Honor: Week " .. i),
                   icon = q.map and ns.MapIcon(q.map) or "Interface\\Icons\\" .. q.icon,
                   done = done, inLog = inLog, ready = inLog and ns.Call(log.ReadyForTurnIn, q.id) == true, open = i <= last or done or inLog }
    end
    return out
end

-- What a hand-in pays is measured: rank points before and after.
local WEEKLY = {}
for _, q in ipairs(ns.QUESTS) do WEEKLY[q.id] = true end
local before
ns.On("QUEST_COMPLETE", function() local r = ns.ReadRank(); before = r and r.total end)
ns.On("QUEST_TURNED_IN", function(id)
    id = ns.Plain(id)
    ns.questAt = GetTime()
    if not WEEKLY[id] then return end
    local was = before
    C_Timer.After(2, function()
        local r = ns.ReadRank()
        local gain = r and was and r.total - was or 0
        -- under the weekly cap only: a cut gain is not what the quest pays
        if gain >= 100 and gain <= 5000 and r.total < ns.CapAt(r.season, ns.Now()) then ns.Store().quests[id] = gain end
        ns.Changed()
    end)
end)

-- ------------------------------------------------------------ the plan
local QUEUE = { "cta", "mix", "none" }
ns.QUEUE_NAMES = { cta = "Call to Arms", mix = "Usual mix", none = "Other maps" }
function ns.StepQueue(d)
    local p = ns.P()
    for i, k in ipairs(QUEUE) do if k == p.queue then p.queue = QUEUE[(i - 1 + d) % 3 + 1]; break end end
    ns.Changed()
end

-- Weekly quests counted in the plan, kept for each character: one quest, or all of them.
function ns.CountQuest(id)
    local char = ns.Char()
    char.count = char.count or {}
    char.count[id] = not char.count[id] or nil
    ns.Changed()
end
function ns.CountQuests(on)
    local all = {}
    if on then for _, q in ipairs(ns.QUESTS) do all[q.id] = true end end
    ns.Char().count = all
    ns.Changed()
end
function ns.QuestsCounted() return next(ns.Char().count or {}) ~= nil end

-- Everything the calculations need, read once per redraw.
function ns.Context()
    if ns.context then return ns.context end
    local r = ns.ReadRank()
    if not r then return nil end
    local char, p, now = ns.Char(), ns.P(), ns.Now()
    local level = ns.Call(UnitLevel, "player") or 60
    local c = { now = now, rank = r.rank, pts = r.pts, rp = r.total, season = r.season, level = level }
    c.need = (ns.TOTAL[r.rank + 1] or r.total) - ns.TOTAL[r.rank]
    c.target = ns.Clamp(math.max(p.target, r.rank + 1), 1, 14)
    c.goal = ns.TOTAL[c.target]
    -- weekly quests are left out of the plan until the player counts them: c.pool = what the counted ones pay
    c.quests, c.pool, c.counted, c.countable = ns.Quests(r.season.week), 0, 0, 0
    for _, q in ipairs(c.quests) do
        q.can = level >= 60 and q.open and not q.done and q.points ~= nil
        q.counted = q.can and char.count ~= nil and char.count[q.id] == true
        if q.can then c.countable = c.countable + 1 end
        if q.counted then c.counted, c.pool = c.counted + 1, c.pool + q.points end
    end
    c.measured, c.decided = ns.WinRate(char.matches)
    c.p = char.share or c.measured or 0.5
    c.perDay = p.perDay
    local cw, cl = ns.Pay(char.matches, true)
    local w, l = ns.Pay(char.matches, false)
    -- the usual mix: the share of Call to Arms matches of the last 50, 45 % until ten are known
    local mix, n = 0, 0
    for i = #char.matches, math.max(1, #char.matches - 49), -1 do n = n + 1; if char.matches[i].cta then mix = mix + 1 end end
    mix = n >= 10 and mix / n or 0.45
    local offset, schedule = ns.WallOffset(), ns.Store().cta
    c.pay = function(t)
        local key = ns.CtaAt(t, offset, schedule)
        local share = level < ns.MAPS[key].level and 0 or p.queue == "cta" and 1 or p.queue == "mix" and mix or 0
        return w + (cw - w) * share, l + (cl - l) * share
    end
    c.cap = ns.CapAt(r.season, now)
    c.room = math.max(0, c.cap - c.rp)
    c.plan = ns.Simulate(c, c.p, c.perDay)
    c.allWon, c.allLost = ns.Simulate(c, 1, c.perDay), ns.Simulate(c, 0, c.perDay)
    c.minutes = ns.Minutes(char.matches)
    local ends = ns.Call(C_SeasonInfo and C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd)
    c.seasonEnd = ends and ends > 0 and now + ends or nil
    ns.context = c
    return c
end

-- ------------------------------------------------------------ alerts, weeks
function ns.CheckRank()
    local char, was = ns.Char(), ns.Char().alert
    local r = ns.ReadRank()
    if not r then return end
    local week, cap = r.season.week, ns.CapAt(r.season, ns.Now())
    local a = was or { rank = r.rank, week = week, capped = r.total >= cap }
    char.alert = a
    local on = ns.P().alerts
    if r.rank > a.rank and on then ns.Toast(ns.RankIcon(r.rank), "Rank " .. r.rank, ns.RankTitle(r.rank)) end
    a.rank = r.rank
    if week ~= a.week then
        local last = char.weeks[a.week]
        if ns.P().recap and last and week == a.week + 1 and (last.games or 0) > 0 then
            ns.Toast(ns.RankIcon(r.rank), ("Week %d: +%s points"):format(a.week, ns.Num(last.finish - last.start)),
                ("%d battlegrounds, %d won"):format(last.games, last.won or 0))
        end
        a.week, a.capped, a.honor = week, false, nil
    end
    if r.total >= cap and cap < ns.TOTAL[14] and not a.capped then
        a.capped = true
        if on then ns.Toast(ns.RankIcon(ns.CapRankOf(r.season, week)), "Weekly cap reached", "Back in " .. ns.Span(r.season.resetAt - ns.Now())) end
    end
    local honor, most = ns.Honor()
    if honor and most and most > 0 then
        if honor >= most * 0.9 and not a.honor then
            a.honor = true
            if on then ns.Toast(ns.HonorIcon(), "Honor almost full", ns.Num(honor) .. " / " .. ns.Num(most)) end
        elseif honor < most * 0.8 then a.honor = nil end
    end
    -- points at the start and the end of each week
    local w = char.weeks[week]
    if not w then w = { start = r.total, games = 0, won = 0 }; char.weeks[week] = w end
    w.finish = math.max(w.finish or 0, r.total)
end
function ns.HonorIcon() return "Interface\\PVPFrame\\PVPCurrency-Honor-" .. (ns.Side() == "H" and "Horde" or "Alliance") end

local function Update()
    if not ns.ready then return end
    ns.CheckRank()
    ns.Changed()
end
for _, e in ipairs({ "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "PLAYER_LEVEL_UP", "CURRENCY_DISPLAY_UPDATE" }) do
    ns.On(e, function()
        if ns.waiting then return end        -- these come in bursts
        ns.waiting = true
        C_Timer.After(1, function() ns.waiting = false; ns.Safe("rank", Update) end)
    end)
end
ns.On("QUEST_LOG_UPDATE", function() if ns.WindowShown and ns.WindowShown() then ns.Changed() end end)
ns.On("PLAYER_ENTERING_WORLD", function()
    C_Timer.After(4, function() ns.Safe("rank", function() ns.CheckRank(); ns.CheckCta(); ns.Changed() end) end)
end)

-- the battleground factions: { map, id Horde, id Alliance, name on this client, standing (42,000 = Exalted) }
ns.REPS = { { "w", 889, 890 }, { "a", 510, 509 }, { "d", 2798, 2799 }, { "v", 729, 730 } }
local function Faction(key)
    for _, r in ipairs(ns.REPS) do
        if r[1] == key then return ns.Call(C_Reputation and C_Reputation.GetFactionDataByID, ns.Side() == "H" and r[2] or r[3]) end
    end
end
function ns.RepOf(key)
    local f = Faction(key)
    return ns.Field(f, "currentStanding"), ns.Field(f, "name")
end
-- The standing with a battleground's faction: { now, name, label, floor, goals }, goals = the standings
-- still ahead, { at, label } each, Exalted last and none left once there; nil when unknown.
local LABELS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
local STARTS = { [4] = 0, [5] = 3000, [6] = 9000, [7] = 21000, [8] = 42000 }
local function Label(reaction) return ns.Plain(_G["FACTION_STANDING_LABEL" .. reaction]) or LABELS[reaction] end
function ns.RepInfo(key)
    local f = Faction(key)
    local now, reaction = ns.Field(f, "currentStanding"), ns.Field(f, "reaction")
    if type(now) ~= "number" then return nil end
    if type(reaction) ~= "number" or not LABELS[reaction] then
        reaction = 4
        for i = 5, 8 do if now >= STARTS[i] then reaction = i end end
    end
    local out = { now = now, name = ns.Field(f, "name"), label = Label(reaction), goals = {} }
    if reaction < 8 then
        out.floor = ns.Field(f, "currentReactionThreshold") or STARTS[reaction] or now
        for i = reaction + 1, 8 do
            local at = i == reaction + 1 and ns.Field(f, "nextReactionThreshold") or STARTS[i]
            if at then out.goals[#out.goals + 1] = { at = at, label = Label(i) } end
        end
    end
    return out
end
