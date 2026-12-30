-- FreeRank - the match history. The points of a match are measured: the character's total before and after it.
-- The scoreboard is secret while the match runs and readable about a second after its end.

local ADDON, ns = ...
local KEPT = 1000

local cur                  -- the match being played, kept in the saved data so a /reload loses nothing

-- The battleground the player is in: a key of ns.MAPS, or nil.
function ns.CurrentMap()
    local name, kind, _, _, _, _, _, inst = ns.Call(GetInstanceInfo)
    if kind ~= "pvp" then return nil end
    local ui = ns.Call(C_Map and C_Map.GetBestMapForUnit, "player")
    for key, m in pairs(ns.MAPS) do
        if (inst and m.inst == inst) or (ui and m.ui == ui) or (name and name == m.name) then return key end
    end
    return nil
end
-- "A" or "H": the side played in this match.
function ns.MatchSide()
    local f = ns.Call(GetBattlefieldArenaFaction)
    if f == 0 and ns.CurrentMap() then return "H" elseif f == 1 then return "A" end
    return ns.Side()
end

local function Marks(key) return ns.Call(C_Item and C_Item.GetItemCount, ns.MAPS[key].mark, true) or 0 end

local function Open(key)
    local r = ns.ReadRank()
    cur = { t = ns.Now(), map = key, cta = ns.Cta() == key, side = ns.MatchSide(), total = r and r.total, honorAt = ns.Honor(),
            marksAt = Marks(key), repAt = ns.RepOf(key), capAt = r and ns.CapAt(r.season, ns.Now()) }
    ns.Char().active = cur
end

local function ReadBoard(m)
    if m.k then return true end
    local me = ns.Call(UnitGUID, "player")
    for i = 1, ns.Call(GetNumBattlefieldScores) or 0 do
        local s = ns.Call(C_PvP and C_PvP.GetScoreInfo, i)
        if s and me and ns.Field(s, "guid") == me then
            local k = ns.Field(s, "honorableKills")
            if type(k) == "number" then
                m.k, m.d, m.boardHonor = k, ns.Field(s, "deaths") or 0, ns.Field(s, "honorGained")
                return true
            end
        end
    end
    return false
end

local function Over(winner, duration)
    local m = cur
    if not m or m.res then return end
    winner = ns.Plain(winner)
    if winner == nil then winner = ns.Call(GetBattlefieldWinner) end
    if winner == nil then return end
    local mine = ns.MatchSide() == "H" and 0 or 1
    m.res = (winner == 0 or winner == 1) and (winner == mine and "win" or "loss") or "draw"
    duration = ns.Plain(duration) or ns.Call(C_PvP and C_PvP.GetActiveMatchDuration)
    if type(duration) == "number" and duration > 21600 then duration = duration / 1000 end
    local here = ns.Now() - m.t
    m.dur = type(duration) == "number" and duration > 0 and math.floor(duration + 0.5) or here
    m.spent = here                                        -- the wait at the gates included, a late entry not
    if m.dur - here > 180 then m.late = true end          -- joined while it was running: its reputation is only a part
    -- the board fills a moment later
    local function try(left)
        if cur ~= m or ReadBoard(m) or left == 0 then return end
        ns.Call(RequestBattlefieldScoreData)
        C_Timer.After(1.5, function() try(left - 1) end)
    end
    ns.Call(RequestBattlefieldScoreData)
    C_Timer.After(1, function() try(10) end)
end

-- What the match gave, read again when points arrive late.
local function Measure(m)
    local r = ns.ReadRank()
    if r and m.total then
        m.rp = math.max(0, r.total - m.total)
        m.capped = m.capAt and r.total >= m.capAt or nil
    end
    local honor = ns.Honor()
    if honor and m.honorAt then m.honor = math.max(0, honor - m.honorAt, m.boardHonor or 0) end
    m.marks = math.max(0, Marks(m.map) - (m.marksAt or 0))
    local rep = ns.RepOf(m.map)
    if rep and m.repAt then m.rep = math.max(0, rep - m.repAt) end
end

-- reputation from a quest or marks is not what the battleground gave
ns.On("QUEST_TURNED_IN", function() if cur then cur.quest = true end end)

local function Close(m)
    cur = nil
    ns.Char().active = nil
    m.res = m.res or "left"
    m.dur = m.dur or ns.Now() - m.t
    local closedAt = GetTime()
    local char = ns.Char()
    C_Timer.After(3, function()
        ns.Safe("match", function()
            if (ns.questAt or 0) >= closedAt then m.quest = true end
            Measure(m)
            table.insert(char.matches, m)
            while #char.matches > KEPT do table.remove(char.matches, 1) end
            local r = ns.ReadRank()
            if r and m.res ~= "left" then
                local w = char.weeks[r.season.week]
                if w then w.games, w.won = w.games + 1, (w.won or 0) + (m.res == "win" and 1 or 0) end
            end
            if m.res ~= "left" and ns.P().card then ns.ShowCard(m) end
            ns.Changed()
            -- points that come after the loading screen belong to this match, unless a quest was handed in meanwhile
            C_Timer.After(10, function()
                if (ns.questAt or 0) < closedAt and not cur then
                    local was, rep = m.rp, m.rep
                    Measure(m)
                    if m.rp ~= was or m.rep ~= rep then ns.CardChanged(m); ns.Changed() end
                end
                m.total, m.honorAt, m.marksAt, m.capAt, m.boardHonor, m.repAt = nil, nil, nil, nil, nil, nil
            end)
        end)
    end)
end

local function Check()
    local key, char = ns.CurrentMap(), ns.Char()
    cur = cur or char.active
    if cur and (cur.map ~= key or ns.Now() - cur.t > 3 * 3600) then Close(cur) end
    if key and not cur then
        if ns.Call(GetBattlefieldWinner) ~= nil then return end      -- the match just kept, still standing in it
        Open(key)
    end
end

ns.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, function() ns.Safe("match", Check) end) end)
ns.On("ZONE_CHANGED_NEW_AREA", Check)
ns.On("PVP_MATCH_ACTIVE", Check)
ns.On("PVP_MATCH_COMPLETE", Over)
ns.On("UPDATE_BATTLEFIELD_SCORE", function() if cur and not cur.res and ns.Call(GetBattlefieldWinner) ~= nil then Over() end end)

-- the history as text, to paste in a spreadsheet
function ns.ExportMatches()
    local lines = { "date,battleground,call to arms,result,minutes,rank points,honor,kills,deaths,reputation" }
    for _, m in ipairs(ns.Char().matches) do
        lines[#lines + 1] = table.concat({ date("%Y-%m-%d %H:%M", m.t), ns.MAPS[m.map].name, m.cta and "yes" or "no", m.res,
            math.floor((m.dur or 0) / 60 + 0.5), m.rp or "", m.honor or "", m.k or "", m.d or "", m.rep or "" }, ",")
    end
    return table.concat(lines, "\n")
end
