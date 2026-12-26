-- FreeRank - inside a battleground: captures, resurrection waves, flags and the score, as data (BattleFrame.lua draws it).
-- What the game hides (secret values) counts as unknown. Nothing here is protected, so it goes on during a fight.

local ADDON, ns = ...

local b                    -- the battleground being played, nil outside

local function Dist(x1, y1, x2, y2) local dx, dy = (x1 - x2) * 1.5, y1 - y2; return math.sqrt(dx * dx + dy * dy) end
local function XY(pos)
    if type(pos) ~= "table" or not pos.GetXY then return nil end
    local x, y = ns.Call(pos.GetXY, pos)
    if type(x) == "number" and type(y) == "number" and (x > 0 or y > 0) then return x, y end
end
local function Me() return XY(ns.Call(C_Map and C_Map.GetPlayerMapPosition, b.ui, "player")) end

-- ------------------------------------------------------------ points and captures
local function ReadPoints()
    local api, out = C_AreaPoiInfo, {}
    if not (api and api.GetAreaPOIForMap) then return end
    for _, id in ipairs(ns.Call(api.GetAreaPOIForMap, b.ui) or {}) do
        local info = ns.Call(api.GetAreaPOIInfo, b.ui, id)
        local name, texture = ns.Field(info, "name"), ns.Field(info, "textureIndex")
        if type(name) == "string" and name ~= "" and ns.POINT[texture] then
            local x, y = XY(ns.Field(info, "position"))
            local side = ns.TAKING[texture]
            local left = side and ns.Call(api.GetAreaPOISecondsLeft, id) or nil
            out[#out + 1] = { name = name, label = ns.SHORT[name] or name, kind = ns.POINT[texture], texture = texture, side = side,
                              left = type(left) == "number" and left > 0 and left <= b.capture + 5 and left or nil, x = x, y = y }
        end
    end
    if #out == 0 then return end           -- not sent yet: what is known stays
    table.sort(out, function(p, q)
        if p.kind ~= q.kind then return p.kind > q.kind end
        if (p.y or 0) ~= (q.y or 0) then return (p.y or 0) < (q.y or 0) end
        return p.name < q.name
    end)
    b.points = out
    ns.ScanCaptures(b.caps, b.calm, out, b.capture, GetTime())
end

-- ------------------------------------------------------------ resurrection
local function PlaceName(x, y)
    local best, at
    for _, p in ipairs(b.points) do
        if p.x and p.kind ~= "tower" then
            local d = Dist(x, y, p.x, p.y)
            if d < 0.10 and (not at or d < at) then best, at = p.label, d end
        end
    end
    if best then return best end
    local sub = ns.Call(GetSubZoneText)
    return type(sub) == "string" and sub ~= "" and sub or "Graveyard"
end
local function Yard(x, y, make)
    local best, at
    for _, g in ipairs(b.yards) do
        local d = Dist(x, y, g.x, g.y)
        if d < 0.05 and (not at or d < at) then best, at = g, d end
    end
    if best or not make then return best end
    best = { x = x, y = y, name = PlaceName(x, y), period = ns.WAVE }
    b.yards[#b.yards + 1] = best
    return best
end

local function ReadHealer(left)
    if not b or not b.queued then return end
    local sec = ns.Call(GetAreaSpiritHealerTime)
    if type(sec) == "number" and sec > 0 and sec <= 60 then
        local x, y = Me()
        local g = Yard(x or 0, y or 0, true)
        local wave = GetTime() + sec
        g.period = g.anchor and ns.WavePeriod(g.anchor, wave) or g.period
        g.anchor, b.yard = wave, g
    elseif left > 0 then C_Timer.After(0.5, function() ns.Safe("wave", ReadHealer, left - 1) end) end
end

-- The graveyard the player is sent to: the game's answer while dead, else the last one used.
local function NextYard()
    if b.dead and not b.ghost then
        local x, y = XY(ns.Call(C_DeathInfo and C_DeathInfo.GetDeathReleasePosition, b.ui))
        if x then return Yard(x, y) or { x = x, y = y, name = PlaceName(x, y) } end
    end
    return b.yard
end

local function Life()
    if not b then return end
    local wasGhost = b.ghost
    b.dead = ns.Call(UnitIsDeadOrGhost, "player") == true
    b.ghost = ns.Call(UnitIsGhost, "player") == true
    if wasGhost and not b.dead then
        -- alive again at the graveyard: a wave just passed
        b.queued = false
        local g, now = b.yard, GetTime()
        if g and g.anchor then
            local left = ns.NextWave(g.anchor, now, g.period)
            if left < 3 or left > g.period - 3 then g.anchor = now end
        end
    end
end

-- ------------------------------------------------------------ score
local function Widget(fn, id) return ns.Call(C_UIWidgetManager and C_UIWidgetManager[fn], id) end
local function ReadScore()
    local a, h, top
    if b.map == "d" then
        local w = Widget("GetDoubleStatusBarWidgetVisualizationInfo", 7467)
        a, h, top = ns.Field(w, "leftBarValue"), ns.Field(w, "rightBarValue"), ns.Field(w, "leftBarMax")
    elseif b.map == "a" then
        local function of(id)
            local text = ns.Field(Widget("GetIconAndTextWidgetVisualizationInfo", id), "text")
            if type(text) ~= "string" then return nil end
            local n, most = text:match("([%d,%.]+)%s*/%s*([%d,%.]+)")
            return tonumber(((n or ""):gsub("[^%d]", ""))), tonumber(((most or ""):gsub("[^%d]", "")))
        end
        local t1, t2
        a, t1 = of(1893); h, t2 = of(1894)
        top = t1 or t2
    end
    if not (a and h and top and top > 0) then return end
    local now, s = GetTime(), b.score
    if not s or a < s.a or h < s.h then s = { seen = {} }; b.score = s end
    s.a, s.h, s.top = a, h, top
    -- the speed of each side over the last half minute
    local seen = s.seen
    if #seen == 0 or now - seen[#seen].t >= 2 then seen[#seen + 1] = { t = now, a = a, h = h } end
    while #seen > 2 and now - seen[1].t > 30 do table.remove(seen, 1) end
    local first = seen[1]
    local dt = now - first.t
    if dt >= 10 then s.ra, s.rh, s.at = (a - first.a) / dt, (h - first.h) / dt, now end
end
-- seconds until one side reaches the top at the present speed, and who
function ns.ScoreEnd(s)
    if not (s and s.ra) then return nil end
    local ta = s.ra > 0 and (s.top - s.a) / s.ra or math.huge
    local th = s.rh > 0 and (s.top - s.h) / s.rh or math.huge
    local t = math.min(ta, th)
    if t == math.huge or t > 3600 then return nil end
    return t, ta < th and "A" or "H"
end

-- ------------------------------------------------------------ flags (English messages only)
local function Flag(side, text)
    text = ns.Plain(text)
    if not b or type(text) ~= "string" then return end
    local low = text:lower()
    if low:find("captured", 1, true) and low:find("flag", 1, true) then
        local w = ns.FLAG[b.map]
        if w then b.flag = { from = GetTime() + w[1], to = GetTime() + w[2] } end
        if b.map == "w" and b.fresh and side then b.taken[side] = b.taken[side] + 1 end
    elseif low:find("flag", 1, true) and (low:find("reset", 1, true) or low:find("placed", 1, true)) then b.flag = nil end
end
ns.On("CHAT_MSG_BG_SYSTEM_HORDE", function(t) Flag("H", t) end)
ns.On("CHAT_MSG_BG_SYSTEM_ALLIANCE", function(t) Flag("A", t) end)
ns.On("CHAT_MSG_BG_SYSTEM_NEUTRAL", function(t) Flag(nil, t) end)

-- ------------------------------------------------------------ in and out
local ticker
local function Tick()
    if not b then return end
    ReadPoints(); ReadScore(); Life()
end
local function Enter(key)
    local m = ns.MAPS[key]
    b = { map = key, ui = m.ui, capture = m.capture or 60, side = ns.MatchSide(), caps = {}, calm = {}, points = {}, yards = {},
          taken = { A = 0, H = 0 }, since = GetTime() }
    local run = ns.Call(C_PvP and C_PvP.GetActiveMatchDuration)
    b.fresh = not run or run < 60 or run > 21600          -- here since the start: the flags can be counted
    ticker = ticker or C_Timer.NewTicker(1, function() ns.Safe("battle", Tick) end)
    Tick()
    -- after a /reload among the dead no event comes
    if b.ghost then b.queued = true; ReadHealer(3) end
    ns.BattleChanged()
end
local function Leave()
    b = nil
    if ticker then ticker:Cancel(); ticker = nil end
    ns.BattleChanged()
end
local function Check()
    local key = ns.CurrentMap()
    if key and not b then Enter(key) elseif b and key ~= b.map then Leave(); if key then Enter(key) end end
end
ns.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1.5, function() ns.Safe("battle", Check) end) end)
ns.On("ZONE_CHANGED_NEW_AREA", Check)
ns.On("AREA_POIS_UPDATED", function() if b then ReadPoints() end end)
ns.On("PLAYER_DEAD", Life)
ns.On("PLAYER_ALIVE", Life)
ns.On("PLAYER_UNGHOST", Life)
ns.On("AREA_SPIRIT_HEALER_IN_RANGE", function() if b then b.queued = true; Life(); ReadHealer(5) end end)
ns.On("AREA_SPIRIT_HEALER_OUT_OF_RANGE", function() if b then b.queued = false end end)

-- ------------------------------------------------------------ what is shown
-- { map, side, score = { mine, theirs, top, note }, points, rows = { ... }, wave = { ... }, dead, ghost }
function ns.BattleModel()
    if ns.demo then return ns.demo() end
    if not b then return nil end
    local p, now = ns.P(), GetTime()
    local out = { map = b.map, side = b.side, points = b.points, rows = {}, dead = b.dead, ghost = b.ghost, caps = b.caps }
    if p.score then
        local s = b.score
        if s then
            local t, who = ns.ScoreEnd(s)
            if t then t = math.max(0, t - (now - (s.at or now))) end
            out.score = { a = s.a, h = s.h, top = s.top, ends = t, who = who }
        elseif b.map == "w" and b.fresh then out.score = { a = b.taken.A, h = b.taken.H, top = 3 } end
    end
    if p.captures then
        for _, c in pairs(b.caps) do
            local left = (c.ends or c.latest) - now
            if left > 0 then
                out.rows[#out.rows + 1] = { kind = "capture", name = ns.SHORT[c.name] or c.name, texture = c.texture, side = c.side, left = left,
                                            total = c.total, unsure = not c.ends, theirs = c.side ~= b.side }
            end
        end
        -- by name when the time is the same, so that rows never swap places
        table.sort(out.rows, function(x, y) if x.left ~= y.left then return x.left < y.left end return x.name < y.name end)
    end
    if p.flags and b.flag then
        local left = b.flag.to - now
        if left > 0 then
            local w = ns.FLAG[b.map]
            out.rows[#out.rows + 1] = { kind = "flag", name = b.map == "w" and "Flags return" or "Flag returns", left = left, total = w[2],
                                        early = w[2] - w[1], soon = b.flag.from <= now and w[2] > w[1] }
        end
    end
    if p.wave then
        local g = NextYard()
        local w = { name = g and g.name or "Resurrection", total = ns.WAVE }
        if g and g.anchor then
            w.total = g.period or ns.WAVE
            w.left = ns.NextWave(g.anchor, now, w.total)
            w.exact = b.queued and b.ghost or false
            w.age = now - g.anchor
        end
        out.wave = w
    end
    return out
end

-- sample data, to place the window out of a battleground: /frk test
function ns.BattleDemo(key, life)
    if b then ns.Print("the sample is for out of a battleground") return end
    if ns.demo and not key then ns.demo = nil; ns.BattleChanged(); return end
    key = key or "a"
    local t0, me = GetTime(), ns.Side()
    local foe = me == "H" and "A" or "H"
    -- game icons: base + 0 neutral, 1 Alliance taking, 2 Alliance, 3 Horde taking, 4 Horde
    local function icon(base, side, take) return base + (side == "A" and (take and 1 or 2) or (take and 3 or 4)) end
    ns.demo = function()
        local e = (GetTime() - t0) % 58
        local sample = {
            map = key, side = me, dead = life == "dead", ghost = life == "ghost", rows = {},
            score = { a = me == "A" and 1120 or 980, h = me == "H" and 1120 or 980, top = 2000, ends = 400 - e, who = me },
            points = {
                { label = "Stables", kind = "base", texture = icon(36, foe) },
                { label = "Lumber Mill", kind = "base", texture = icon(21, foe, true), name = "Lumber Mill" },
                { label = "Blacksmith", kind = "base", texture = icon(26, me) },
                { label = "Gold Mine", kind = "base", texture = icon(16, me, true), name = "Gold Mine" },
                { label = "Farm", kind = "base", texture = icon(31, me) },
            },
            caps = {},
        }
        for _, r in ipairs({ { "Lumber Mill", icon(21, foe, true), foe, 58 - e }, { "Gold Mine", icon(16, me, true), me, (75 - e) % 60 } }) do
            if r[4] > 0 then
                sample.rows[#sample.rows + 1] = { kind = "capture", name = r[1], texture = r[2], side = r[3], left = r[4], total = 60, theirs = r[3] == foe }
                sample.caps[r[1]] = { ends = GetTime() + r[4] }
            end
        end
        table.sort(sample.rows, function(x, y) return x.left < y.left end)
        sample.wave = { name = "Blacksmith", total = ns.WAVE, left = ns.NextWave(t0 + 22, GetTime(), ns.WAVE), exact = life == "ghost" }
        return sample
    end
    ns.BattleChanged()
end
