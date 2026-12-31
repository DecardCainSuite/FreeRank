-- FreeRank - inside a battleground: captures, resurrection waves, flags and the score, as data (BattleFrame.lua draws it).
-- What the game hides (secret values) counts as unknown. Nothing here is protected, so it goes on during a fight.

local ADDON, ns = ...

local min, floor = math.min, math.floor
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
    if b.Held then b.Held() end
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
-- what the game shows at the top of the screen: { { id, type }, ... }
function ns.TopWidgets()
    local out = {}
    for _, w in ipairs(Widget("GetAllWidgetsBySetID", Widget("GetTopCenterWidgetSetID")) or {}) do
        local id, kind = ns.Field(w, "widgetID"), ns.Field(w, "widgetType")
        if id then out[#out + 1] = { id = id, kind = kind } end
    end
    table.sort(out, function(p, q) return p.id < q.id end)
    return out
end
local function Bars(id)
    local w = Widget("GetDoubleStatusBarWidgetVisualizationInfo", id)
    return ns.Field(w, "leftBarValue"), ns.Field(w, "rightBarValue"), ns.Field(w, "leftBarMax")
end
local function Counter(id)
    local text = ns.Field(Widget("GetIconAndTextWidgetVisualizationInfo", id), "text")
    if type(text) ~= "string" then return nil end
    local n, most = text:match("([%d,%.]+)%s*/%s*([%d,%.]+)")
    return tonumber(((n or ""):gsub("[^%d]", ""))), tonumber(((most or ""):gsub("[^%d]", "")))
end
-- the known widgets first; when they do not answer, those at the top of the screen that look like a score
local function Score()
    -- the same double bar in both battlegrounds on Forever
    if b.map == "a" or b.map == "d" then
        local a, h, top = Bars(7467)
        if a and h and top and top >= 500 then return a, h, top end
    end
    if b.map == "d" then
        local a, h, top
        for _, w in ipairs(ns.TopWidgets()) do
            if w.kind == 3 then a, h, top = Bars(w.id); if a and h and top and top >= 500 then return a, h, top end end
        end
    elseif b.map == "a" then
        local a, t1 = Counter(1893)
        local h, t2 = Counter(1894)
        if a and h then return a, h, t1 or t2 end
        local found = {}
        for _, w in ipairs(ns.TopWidgets()) do
            if w.kind == 0 then local n, most = Counter(w.id); if n and most and most >= 500 then found[#found + 1] = { n, most } end end
        end
        if #found == 2 then return found[1][1], found[2][1], found[1][2] end
    end
end

-- The speed of each side is measured between two rises of its score while it holds the same number of bases, and kept: a check
-- of the known values (ns.PaceOf), nothing more. A rise far above the others is a flag.
local function Learned(kind)
    local db = ns.Store()
    db[kind] = db[kind] or {}
    db[kind][b.map] = db[kind][b.map] or {}
    return db[kind][b.map]
end
local function Keep(kind, n, value)
    local t = Learned(kind)
    t[n] = t[n] or {}
    table.insert(t[n], value)
    while #t[n] > 9 do table.remove(t[n], 1) end
end
local function RunPace(run)
    if run and run.count >= 2 and run.t2 - run.t1 >= 20 then
        local v = (run.v2 - run.v1) / (run.t2 - run.t1)
        if v > 0 and v <= 60 then return v end
    end
end
local function EndRun(side)
    local run = b.runs[side]
    local v = RunPace(run)
    if v and run.n > 0 then Keep("pace", run.n, v) end
    b.runs[side] = nil
end
local function Rise(side, value, by, now)
    local up = b.ups[side]
    up[#up + 1] = { t = now, by = by }
    while now - up[1].t > 8 do table.remove(up, 1) end
    local n = b.held and b.held[side]
    if not n then return end
    local run = b.runs[side]
    if run and run.tick and by > run.tick * 2.5 then EndRun(side); return end          -- a flag: measured apart
    if not run then b.runs[side] = { n = n, t1 = now, v1 = value, t2 = now, v2 = value, count = 0 }
    else
        run.t2, run.v2, run.count = now, value, run.count + 1
        run.tick = run.tick and min(run.tick, by) or by
        b.ticks[side .. n] = run.tick
    end
end
local function Held()
    local held, any = { A = 0, H = 0 }, false
    for _, p in ipairs(b.points) do
        if p.kind == "base" then
            any = true
            local side = ns.OWNER[p.texture]
            if side then held[side] = held[side] + 1 end
        end
    end
    if not any then
        -- the icons of the map cannot be read: the counters at the top of the screen (2: held, 1: being taken)
        local w = Widget("GetDoubleStateIconRowVisualizationInfo", ns.BASES[b.map])
        local left, right = ns.Field(w, "leftIcons"), ns.Field(w, "rightIcons")
        if type(left) ~= "table" or type(right) ~= "table" then return end
        for side, icons in pairs({ A = left, H = right }) do
            for _, i in ipairs(icons) do if ns.Field(i, "iconState") == 2 then held[side] = held[side] + 1 end end
        end
    end
    b.turned = b.turned or {}
    for _, side in ipairs({ "A", "H" }) do if b.held and b.held[side] ~= held[side] then EndRun(side); b.turned[side] = GetTime() end end
    b.held = held
end

local function ReadScore()
    local a, h, top = Score()
    if not (a and h and top and top > 0) then return end
    local now, s = GetTime(), b.score
    if not s or a < s.a or h < s.h then s = { seen = {}, a = a, h = h, ta = now, th = now }; b.score, b.runs = s, {} end
    if a > s.a then s.ta = now; Rise("A", a, a - s.a, now) end
    if h > s.h then s.th = now; Rise("H", h, h - s.h, now) end
    s.a, s.h, s.top = a, h, top
    -- the speed of each side over the last half minute, for when the bases cannot be read
    local seen = s.seen
    if #seen == 0 or now - seen[#seen].t >= 2 then seen[#seen + 1] = { t = now, a = a, h = h } end
    while #seen > 2 and now - seen[1].t > 30 do table.remove(seen, 1) end
    local first = seen[1]
    local dt = now - first.t
    if dt >= 10 then s.ra, s.rh, s.at = (a - first.a) / dt, (h - first.h) / dt, now end
end
-- the end foreseen from the bases held: { ends, who, sure, held, pace = { A, H }, flag }, nil when the bases cannot be read
local function Foresee(s, now)
    local held = b.held
    if not (held and ns.PACE[b.map]) then return nil end
    local learned, sure, rough = Learned("pace"), true, false
    local function pace(_, n)
        local v, known = ns.PaceOf(b.map, n, learned)
        if not known then sure, rough = false, true end
        return v
    end
    local out = { held = held, pace = { A = pace("A", held.A), H = pace("H", held.H) } }
    if not (out.pace.A and out.pace.H) then return nil end
    local takes = {}
    for _, c in pairs(b.caps) do
        local left = (c.ends or c.latest) - now
        -- a capture that just ended counts at once: the map can be a moment late
        if left > 0 or c.ends and left > -3 then takes[#takes + 1] = { at = math.max(0, left), side = c.side } end
        if left > 0 and not c.ends then sure = false end
    end
    -- the score moves by steps: what ran since the last one is counted, never more than one step, for a clock that goes down evenly
    local function Now(side, score, last)
        local rate = out.pace[side]
        if b.map == "a" and b.turned and b.turned[side] then last = math.max(last, b.turned[side]) end
        return min(s.top, score + min(ns.StepOf(b.map, rate), now - last) * rate)
    end
    local a, h = Now("A", s.a, s.ta), Now("H", s.h, s.th)
    out.ends, out.who, out.fa, out.fh = ns.Project(a, h, s.top, held.A, held.H, takes, pace)
    out.sure, out.rough = sure, rough
    if b.map == "d" then out.flag = ns.FlagPay(held[b.side], Learned("flagPay")[held[b.side]]) end
    return out
end
-- what a captured flag gave: the rise of the score around the message, far above the usual step
local function MeasureFlag(side, at)
    if not (b and b.map == "d" and b.held) then return end
    local n = b.flagHeld
    -- a measure that holds the flag inside is dropped, not kept: it would look like a faster side
    for _, s in ipairs(side and { side } or { "A", "H" }) do local run = b.runs[s]; if run and run.t1 <= at + 3 then b.runs[s] = nil end end
    for _, s in ipairs(side and { side } or { "A", "H" }) do
        local best = 0
        for _, u in ipairs(b.ups[s]) do if math.abs(u.t - at) <= 3 and u.by > best then best = u.by end end
        local tick = n[s] == 0 and 0 or b.ticks[s .. n[s]]
        if tick and best > tick * 2.5 and best > 1 then Keep("flagPay", n[s], best); ns.Changed() return end
    end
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
        if b.map == "d" and b.held then
            local at, of = GetTime(), b
            b.flagHeld = { A = b.held.A, H = b.held.H }
            C_Timer.After(3.2, function() if b == of then ns.Safe("flag", MeasureFlag, side, at) end end)
        end
        if b.map == "w" and b.fresh and side then b.taken[side] = b.taken[side] + 1 end
    elseif low:find("flag", 1, true) and (low:find("reset", 1, true) or low:find("placed", 1, true)) then b.flag = nil end
end
ns.On("CHAT_MSG_BG_SYSTEM_HORDE", function(t) Flag("H", t) end)
ns.On("CHAT_MSG_BG_SYSTEM_ALLIANCE", function(t) Flag("A", t) end)
ns.On("CHAT_MSG_BG_SYSTEM_NEUTRAL", function(t) Flag(nil, t) end)

-- ------------------------------------------------------------ in and out
local ticker
-- What was foreseen along the way, to compare it with the real end (/frk diag): one line every ten seconds, three matches kept.
local function Trail()
    local s, now = b.score, GetTime()
    if not (s and b.held) or b.won then return end
    if s.a >= s.top or s.h >= s.top then b.won = now; return end
    if b.trail and now - b.trail[#b.trail][1] < 10 then return end
    local f = Foresee(s, now)
    b.trail = b.trail or {}
    b.trail[#b.trail + 1] = { now, s.a, s.h, b.held.A, b.held.H, f and f.ends, f and f.who }
end
local function KeepTrail()
    if not (b.trail and b.won) then return end
    local db, out = ns.Store(), { map = b.map }
    for i, e in ipairs(b.trail) do
        out[i] = { floor(e[1] - b.trail[1][1] + 0.5), e[2], e[3], e[4], e[5], e[6] and floor(e[6] + 0.5) or false, e[7] }
    end
    out.won = floor(b.won - b.trail[1][1] + 0.5)
    db.trail = db.trail or {}
    table.insert(db.trail, out)
    while #db.trail > 3 do table.remove(db.trail, 1) end
end
local function Tick()
    if not b then return end
    ReadPoints(); ReadScore(); Life()
    if ns.PACE[b.map] then
        if #b.points == 0 then Held() end
        Trail()
    end
end
local function Enter(key)
    local m = ns.MAPS[key]
    b = { map = key, ui = m.ui, capture = m.capture or 60, side = ns.MatchSide(), caps = {}, calm = {}, points = {}, yards = {},
          taken = { A = 0, H = 0 }, since = GetTime(), runs = {}, ticks = {}, ups = { A = {}, H = {} }, Held = Held }
    local run = ns.Call(C_PvP and C_PvP.GetActiveMatchDuration)
    b.fresh = not run or run < 60 or run > 21600          -- here since the start: the flags can be counted
    ticker = ticker or C_Timer.NewTicker(1, function() ns.Safe("battle", Tick) end)
    Tick()
    -- after a /reload among the dead no event comes
    if b.ghost then b.queued = true; ReadHealer(3) end
    ns.BattleChanged()
end
local function Leave()
    EndRun("A"); EndRun("H")
    ns.Safe("trail", KeepTrail)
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
ns.On("UPDATE_UI_WIDGET", function() if b and (b.map == "a" or b.map == "d") and GetTime() ~= b.readAt then b.readAt = GetTime(); ReadScore() end end)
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
            out.score = { a = s.a, h = s.h, top = s.top, ends = t, who = who, sure = false }
            local f = Foresee(s, now)
            if f then for _, k in ipairs({ "ends", "who", "sure", "rough", "held", "pace", "flag", "fa", "fh" }) do out.score[k] = f[k] end end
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

local ISLES = { { "Shipwreck Cove", 145 }, { "Abandoned Tower", 150 }, { "Camp", 135 }, { "Ruins", 140 } }
-- sample data, to place the window out of a battleground: /frk test
function ns.BattleDemo(key, life)
    if b then ns.Print("the sample is for out of a battleground") return end
    -- Arathi Basin, then Darkspear Islands, then nothing
    if ns.demo and not key then
        if ns.demoMap == "d" then ns.demo = nil; ns.BattleChanged(); return end
        key = "d"
        ns.Print("sample of Darkspear Islands. /frk test again to close")
    end
    key = key or "a"
    ns.demoMap = key
    local t0, me = GetTime(), ns.Side()
    local foe = me == "H" and "A" or "H"
    -- game icons: base + 0 neutral, 1 Alliance taking, 2 Alliance, 3 Horde taking, 4 Horde
    local function icon(base, side, take) return base + (side == "A" and (take and 1 or 2) or (take and 3 or 4)) end
    ns.demo = function()
        local e = (GetTime() - t0) % 58
        local mine, theirs = 1120, 980
        local takes = key == "d" and { { at = 75, side = me } } or { { at = 58, side = foe }, { at = 75, side = me } }
        local nm, nt = 2, 1
        local function pace(_, n) return (ns.PaceOf(key, n)) end
        local ends, who, fa, fh = ns.Project(me == "A" and mine or theirs, me == "H" and mine or theirs, 2000, me == "A" and nm or nt, me == "H" and nm or nt, takes, pace)
        local sample = {
            map = key, side = me, dead = life == "dead", ghost = life == "ghost", rows = {},
            score = { a = me == "A" and 1120 or 980, h = me == "H" and 1120 or 980, top = 2000, ends = ends - e, who = who, fa = fa, fh = fh, sure = true,
                held = { [me] = nm, [foe] = nt }, pace = { [me] = pace(me, nm), [foe] = pace(foe, nt) }, flag = key == "d" and ns.FlagPay(nm) or nil },
            points = {
                { label = "Stables", kind = "base", texture = icon(36, foe) },
                { label = "Lumber Mill", kind = "base", texture = icon(21, foe, true), name = "Lumber Mill" },
                { label = "Blacksmith", kind = "base", texture = icon(26, me) },
                { label = "Gold Mine", kind = "base", texture = icon(16, me, true), name = "Gold Mine" },
                { label = "Farm", kind = "base", texture = icon(31, me) },
            },
            caps = {},
        }
        local taking = { { "Lumber Mill", icon(21, foe, true), foe, 58 - e }, { "Gold Mine", icon(16, me, true), me, (75 - e) % 60 } }
        if key == "d" then
            -- these icons: base + 0 neutral, 1 Alliance, 2 Alliance taking, 3 Horde, 4 Horde taking
            local function isle(base, side, take) return base + (side == "A" and 1 or 3) + (take and 1 or 0) end
            sample.points = {}
            for i, p in ipairs(ISLES) do
                local side = i == 1 and foe or me
                sample.points[i] = { label = ns.SHORT[p[1]] or p[1], name = p[1], kind = "base", texture = isle(p[2], side, i == 4) }
            end
            taking = { { ISLES[4][1], isle(ISLES[4][2], me, true), me, (75 - e) % 60 } }
            sample.rows[1] = { kind = "flag", name = "Flag returns", left = 25 - e % 25, total = 25, early = 5 }
        end
        for _, r in ipairs(taking) do
            if r[4] > 0 then
                sample.rows[#sample.rows + 1] = { kind = "capture", name = r[1], texture = r[2], side = r[3], left = r[4], total = 60, theirs = r[3] == foe }
                sample.caps[r[1]] = { ends = GetTime() + r[4] }
            end
        end
        table.sort(sample.rows, function(x, y) return x.left < y.left end)
        sample.wave = { name = key == "d" and "Camp" or "Blacksmith", total = ns.WAVE, left = ns.NextWave(t0 + 22, GetTime(), ns.WAVE), exact = life == "ghost" }
        return sample
    end
    ns.BattleChanged()
end
