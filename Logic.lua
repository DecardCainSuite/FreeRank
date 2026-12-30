-- FreeRank - the calculations. No game call and no frame here, so the tests can run it as it is.

local ADDON, ns = ...
local floor, max, min = math.floor, math.max, math.min

function ns.Clamp(v, lo, hi) return max(lo, min(hi, v)) end

function ns.Num(n)
    local s = tostring(floor((tonumber(n) or 0) + 0.5))
    while true do
        local k
        s, k = s:gsub("^(%-?%d+)(%d%d%d)", "%1,%2")
        if k == 0 then return s end
    end
end
-- "3d 5h", "5h 12m", "9m"
function ns.Span(sec)
    sec = max(0, floor(sec or 0))
    local d, h, m = floor(sec / 86400), floor(sec % 86400 / 3600), floor(sec % 3600 / 60)
    if d > 0 then return d .. "d " .. h .. "h" elseif h > 0 then return h .. "h " .. m .. "m" end
    return m .. "m"
end
-- "0:42"; a countdown shows 0:01 until it is over
function ns.Clock(sec)
    sec = max(0, math.ceil((sec or 0) - 0.001))
    return ("%d:%02d"):format(floor(sec / 60), sec % 60)
end

-- days since 1/1/1970 of a calendar date, whatever the time zone of the computer
function ns.DayNumber(y, m, d)
    if m <= 2 then y, m = y - 1, m + 12 end
    return 365 * y + floor(y / 4) - floor(y / 100) + floor(y / 400) + floor((153 * (m - 3) + 2) / 5) + d - 719469
end
function ns.WallSeconds(c)   -- a calendar time ({ year, month, monthDay or day, hour, minute }) as seconds of a server clock
    return ns.DayNumber(c.year, c.month, c.monthDay or c.day) * 86400 + (c.hour or 0) * 3600 + (c.minute or 0) * 60
end

-- ------------------------------------------------------------ Call to Arms
-- schedule = { { from, to, key }, ... } read in the calendar; offset = server clock - epoch time.
-- Returns the map key, when it ends, and whether the calendar said it.
function ns.CtaAt(t, offset, schedule)
    for _, e in ipairs(schedule or {}) do
        if t >= e.from and t < e.to then return e.key, e.to, true end
    end
    local start = ns.WallSeconds(ns.CTA_START)
    local n = floor((t + offset - start) / ns.WEEK)
    return ns.CTA_ORDER[n % 3 + 1], start + (n + 1) * ns.WEEK - offset, false
end

-- ------------------------------------------------------------ the weekly cap
-- season = { week, resetAt, capRank (this week, from the game; nil or 0: from the table), maxRank }
function ns.WeekAt(season, t)
    if t < season.resetAt then return season.week end
    return season.week + 1 + floor((t - season.resetAt) / ns.WEEK)
end
function ns.CapRankOf(season, week)
    local top = season.maxRank or 14
    local now = season.capRank and season.capRank > 0 and season.capRank or ns.CAP_RANK[ns.Clamp(season.week, 1, #ns.CAP_RANK)]
    if week <= season.week then return min(top, now) end
    return min(top, max(now, ns.CAP_RANK[ns.Clamp(week, 1, #ns.CAP_RANK)]))
end
function ns.CapAt(season, t) return ns.TOTAL[ns.CapRankOf(season, ns.WeekAt(season, t))] end
function ns.NextReset(season, t)
    if t < season.resetAt then return season.resetAt end
    return season.resetAt + (floor((t - season.resetAt) / ns.WEEK) + 1) * ns.WEEK
end

-- ------------------------------------------------------------ the climb
-- c = { now, rank, rp, goal, pool (weekly quests to hand in), season, pay = function(t) -> win, loss }
-- p = share of wins, perDay = battlegrounds a day.
-- Returns { n = battlegrounds, t = date, at = { [rank] = { n, t } }, path = { t1, rp1, t2, rp2, ... }, stuck }
function ns.Simulate(c, p, perDay)
    local t, rp, pool, n, nextRank = c.now, c.rp, c.pool or 0, 0, c.rank + 1
    local at, path = {}, { t, rp }
    local step = ns.DAY / max(1, perDay)
    local function mark()
        path[#path + 1] = t; path[#path + 1] = rp
        while nextRank <= 14 and rp >= ns.TOTAL[nextRank] - 1e-6 do at[nextRank] = { n = n, t = t }; nextRank = nextRank + 1 end
        return rp >= c.goal - 1e-6
    end
    if mark() then return { n = 0, t = t, at = at, path = path } end
    for _ = 1, 5000 do
        local cap = ns.CapAt(c.season, t)
        local quest = min(pool, max(0, cap - rp))
        if quest > 0 then
            rp, pool = rp + quest, pool - quest
            if mark() then break end
        end
        if rp >= cap - 1e-6 then
            t = ns.NextReset(c.season, t)
            path[#path + 1] = t; path[#path + 1] = rp
        else
            local w, l = c.pay(t)
            local gain = p * w + (1 - p) * l
            if gain <= 0 then return { n = n, t = t, at = at, path = path, stuck = true } end
            rp, n, t = min(cap, rp + gain), n + 1, t + step
            if mark() then break end
        end
    end
    return { n = n, t = t, at = at, path = path, stuck = rp < c.goal - 1e-6 or nil }
end

-- Rank Points of a path at a date (linear between two of its points). from: where to start looking (dates only go up).
function ns.PathAt(path, t, from)
    local i = from or 1
    while path[i + 2] and path[i + 2] <= t do i = i + 2 end
    local t1, v1, t2, v2 = path[i], path[i + 1], path[i + 2], path[i + 3]
    if t <= t1 or not t2 then return v1, i end
    return v1 + (v2 - v1) * (t - t1) / max(1e-6, t2 - t1), i
end

-- Battlegrounds a day needed to end the climb at a date (whole numbers, 1 to 60).
function ns.PerDayFor(c, p, date)
    local lo, hi = 1, 60          -- more a day never ends later
    while lo < hi do
        local n = floor((lo + hi) / 2)
        if ns.Simulate(c, p, n).t <= date then hi = n else lo = n + 1 end
    end
    return lo
end

-- ------------------------------------------------------------ history
-- a match: { t, map, cta, res = "win" | "loss" | "draw" | "left", dur, rp, honor, k, d, marks, capped }
function ns.Median(list)
    if #list == 0 then return nil end
    table.sort(list)
    local m = floor(#list / 2)
    return #list % 2 == 1 and list[m + 1] or (list[m] + list[m + 1]) / 2
end
local function Decided(m) return m.res == "win" or m.res == "loss" end

-- share of wins over the last 50 decided matches that give points; nil under 5
function ns.WinRate(matches)
    local w, n = 0, 0
    for i = #matches, 1, -1 do
        local m = matches[i]
        if Decided(m) and not (ns.MAPS[m.map] and ns.MAPS[m.map].noPoints) then
            n = n + 1
            if m.res == "win" then w = w + 1 end
            if n == 50 then break end
        end
    end
    if n < 5 then return nil, n end
    return w / n, n
end

-- what a win and a loss gave, from the last measured matches (3 at least), else the known values
function ns.Pay(matches, cta)
    local got = { win = {}, loss = {} }
    for i = #matches, 1, -1 do
        local m = matches[i]
        if Decided(m) and m.rp and m.rp > 0 and not m.capped and (m.cta or false) == cta and #got[m.res] < 15 then
            table.insert(got[m.res], m.rp)
        end
    end
    local d = cta and ns.PAY.cta or ns.PAY.plain
    return #got.win >= 3 and ns.Median(got.win) or d[1], #got.loss >= 3 and ns.Median(got.loss) or d[2]
end

-- minutes a battleground lasts (the last 30), 22 until five are known
function ns.Minutes(matches)
    local sum, n = 0, 0
    for i = #matches, 1, -1 do
        local m = matches[i]
        if Decided(m) and (m.dur or 0) > 60 then sum, n = sum + m.dur, n + 1; if n == 30 then break end end
    end
    if n < 5 then return 22 end
    return sum / n / 60
end

-- What counts for an hourly figure: kind = "rp" (rank points), "honor" or "rep" (reputation). The time is the whole time spent
-- in the battleground, from the entry to the end; matches written before it was kept have the length the game gave.
function ns.Spent(m) return m.spent or m.dur or 0 end
local function Counts(m, kind)
    return Decided(m) and m[kind] ~= nil and ns.Spent(m) > 60 and not (kind == "rp" and m.capped) and not (kind == "rep" and m.quest)
end
-- one line per battleground: { won, lost, rate = gain an hour, kills, deaths }
function ns.MapStats(matches, kind)
    kind = kind or "rp"
    local out = {}
    for key in pairs(ns.MAPS) do out[key] = { won = 0, lost = 0, points = 0, sec = 0, k = 0, d = 0 } end
    for _, m in ipairs(matches) do
        local s = out[m.map]
        if s and Decided(m) then
            if m.res == "win" then s.won = s.won + 1 else s.lost = s.lost + 1 end
            s.k, s.d = s.k + (m.k or 0), s.d + (m.d or 0)
            if Counts(m, kind) then s.points, s.sec = s.points + m[kind], s.sec + ns.Spent(m) end
        end
    end
    for _, s in pairs(out) do s.rate = s.sec > 0 and s.points / s.sec * 3600 or 0 end
    return out
end
-- the three hourly figures of the battlegrounds entered since a date: { n, sec, rp, honor, rep }, a figure is nil when nothing counts
function ns.Rates(matches, since)
    local out = { n = 0, sec = 0 }
    for _, kind in ipairs({ "rp", "honor", "rep" }) do
        local got, sec = 0, 0
        for _, m in ipairs(matches) do if m.t >= since and Counts(m, kind) then got, sec = got + m[kind], sec + ns.Spent(m) end end
        out[kind] = sec > 0 and got / sec * 3600 or nil
    end
    for _, m in ipairs(matches) do if m.t >= since and Decided(m) then out.n, out.sec = out.n + 1, out.sec + ns.Spent(m) end end
    return out
end

-- gain an hour by week day (1 = Monday) and slot of four hours; dateOf(t) -> week day, hour
function ns.Heat(matches, dateOf, kind)
    kind = kind or "rp"
    local out, top = {}, 0
    for _, m in ipairs(matches) do
        if Counts(m, kind) then
            local day, hour = dateOf(m.t)
            local key = day * 10 + floor(hour / 4)
            local c = out[key] or { points = 0, sec = 0, n = 0 }
            c.points, c.sec, c.n = c.points + m[kind], c.sec + ns.Spent(m), c.n + 1
            out[key] = c
        end
    end
    for _, c in pairs(out) do c.rate = c.points / c.sec * 3600; top = max(top, c.rate) end
    return out, top
end

-- What a battleground gives in reputation: the average of the last 20 played from start to end on this map. Set aside:
-- left early, joined late (m.late), a quest or marks handed in meanwhile (m.quest). { n, avg, win, loss, aside };
-- avg stays nil until ns.REP_MIN are known.
ns.REP_MIN, ns.EXALTED = 3, 42000
function ns.RepCounts(m) return m.rep ~= nil and m.res ~= "left" and not m.late and not m.quest end
function ns.RepStats(matches, key)
    local s, sum, by = { n = 0, aside = 0 }, 0, { win = { 0, 0 }, loss = { 0, 0 } }
    for i = #matches, 1, -1 do
        local m = matches[i]
        if m.map == key and m.rep then
            if ns.RepCounts(m) then
                s.n, sum = s.n + 1, sum + m.rep
                local b = by[m.res]
                if b then b[1], b[2] = b[1] + 1, b[2] + m.rep end
                if s.n == 20 then break end
            else
                s.aside = s.aside + 1
            end
        end
    end
    if s.n >= ns.REP_MIN then s.avg = sum / s.n end
    s.win = by.win[1] > 0 and by.win[2] / by.win[1] or nil
    s.loss = by.loss[1] > 0 and by.loss[2] / by.loss[1] or nil
    return s
end
-- battlegrounds left to a standing at this average; nil when it is not known yet
function ns.RepLeft(avg, standing, goal)
    if not standing or not goal then return nil end
    if standing >= goal then return 0 end
    if not avg or avg <= 0 then return nil end
    return math.ceil((goal - standing) / avg)
end

-- ------------------------------------------------------------ timers
-- The next resurrection wave of a graveyard: anchor = the date of one of its waves.
function ns.NextWave(anchor, now, period)
    local left = (anchor - now) % period
    return left <= 0.001 and period or left
end
-- Two waves of the same graveyard seen k cycles apart give the length of one.
function ns.WavePeriod(first, last)
    local k = floor((last - first) / ns.WAVE + 0.5)
    if k < 3 or k > 12 then return nil end
    local p = (last - first) / k
    if p < 30 or p > 33 then return nil end
    return p
end

-- One reading of the map's points: { { name, side = "A" | "H" | nil, left = seconds the game gives } }.
-- caps = { [name] = { side, ends, latest, total } } is updated in place; calm = points seen at rest since the start.
-- A capture already running at the first reading has no known start: only the latest date it can end.
function ns.ScanCaptures(caps, calm, points, total, now)
    for _, p in ipairs(points) do
        if p.side then
            local c = caps[p.name]
            if not c or c.side ~= p.side then
                local known = p.left or ((calm[p.name] or c) and total)
                c = { name = p.name, side = p.side, total = total, texture = p.texture,
                      ends = known and now + known or nil, latest = not known and now + total or nil }
                caps[p.name] = c
            elseif p.left then
                c.ends, c.latest = now + p.left, nil
            end
        else
            calm[p.name] = true
            if p.read ~= false then caps[p.name] = nil end
        end
    end
    -- a capture whose time ran out while the map still says so stays known (and hidden): it must not start again
    return caps
end

-- ------------------------------------------------------------ the end of a battleground of resources
-- Points a second of a side that holds n bases: the known value. What was measured takes its place only when it is clearly
-- something else, again and again: five samples that agree with each other, more than a tenth away. Second: sure or not.
function ns.PaceOf(map, n, learned)
    if n == 0 then return 0, true end
    local known, list = ns.PACE[map] and ns.PACE[map][n], learned and learned[n] or {}
    if #list < (known and 5 or 2) then return known, known ~= nil end
    local copy = {}
    for i, v in ipairs(list) do copy[i] = v end
    local mid = ns.Median(copy)
    if not known then return mid, false end
    if math.abs(mid - known) <= known * 0.1 then return known, true end
    for _, v in ipairs(list) do if math.abs(v - mid) > mid * 0.05 then return known, true end end
    return mid, true
end
-- How long the game waits between two rises of the score.
function ns.StepOf(map, rate)
    if map == "d" then return 2 end
    return rate >= 30 and 1 or rate > 0 and 10 / rate or 0
end
-- How far the end foreseen was from the real one: trail = { won = date, { t, a, h, na, nh, ends, who }, ... }.
-- Returns { { left = real seconds left, said = seconds foreseen }, ... } at about 5, 3 and 1 minutes before the end.
function ns.TrailGaps(trail)
    local out = {}
    for _, want in ipairs({ 300, 180, 60 }) do
        local best
        for _, e in ipairs(trail) do
            local left = trail.won - e[1]
            if e[6] and math.abs(left - want) <= 10 and (not best or math.abs(left - want) < math.abs(best.left - want)) then best = { left = left, said = e[6] } end
        end
        out[#out + 1] = best
    end
    return out
end
-- When the first side reaches the top, counting the captures that are running: takes = { { at = seconds from now, side }, ... }.
-- pace(side, n) -> points a second. Returns seconds, side, final a, final h; nil when nobody gets there within an hour.
function ns.Project(a, h, top, na, nh, takes, pace)
    table.sort(takes, function(p, q) return p.at < q.at end)
    local t = 0
    for i = 1, #takes + 1 do
        local ra, rh = pace("A", na), pace("H", nh)
        if not (ra and rh) then return nil end
        local ta = ra > 0 and (top - a) / ra or math.huge
        local th = rh > 0 and (top - h) / rh or math.huge
        local e, take = min(ta, th), takes[i]
        if not take or t + e <= take.at then
            if t + e > 3600 then return nil end
            return t + e, ta <= th and "A" or "H", a + ra * e, h + rh * e
        end
        local dt = max(0, take.at - t)
        a, h, t = a + ra * dt, h + rh * dt, t + dt
        if take.side == "A" then na = na + 1 else nh = nh + 1 end
    end
end
-- the value met most often in a list, the smallest one when several are
function ns.Usual(list)
    local n, best = {}, nil
    for _, v in ipairs(list or {}) do n[v] = (n[v] or 0) + 1 end
    for v, k in pairs(n) do if not best or k > n[best] or k == n[best] and v < best then best = v end end
    return best
end

-- What a flag gives in Darkspear Islands with n bases: the usual value, or another one once it was seen three times (a step of the
-- bases can fall in the same second as the flag: up to ten points more are not a difference).
function ns.FlagPay(n, seen)
    local known, usual, times = ns.FLAG_PAY[n], ns.Usual(seen), 0
    for _, v in ipairs(seen or {}) do if v == usual then times = times + 1 end end
    if known and times >= 3 and (usual < known or usual > known + 10) then return usual end
    return known
end

-- ------------------------------------------------------------ tooltips
-- Where to put an item tooltip and its comparisons, in pixels from the bottom left corner of the screen (x: left edge, y: top edge).
-- window, tile = { l, r, t }; sizes = { { w, h }, ... }, the item first. Beside the window when there is room, on the side of the
-- tile first: in a row, else in a column; otherwise beside the tile, over the window.
local GAP, TAB, EDGE = 6, 24, 4               -- TAB: the "Currently equipped" label above a comparison
function ns.TipSpots(screenW, screenH, window, tile, sizes)
    local rowW, rowH, colW, colH = -GAP, 0, 0, -TAB
    for _, s in ipairs(sizes) do
        rowW, rowH = rowW + s.w + GAP, max(rowH, s.h)
        colW, colH = max(colW, s.w), colH + s.h + TAB
    end
    local toLeft = (tile.l + tile.r) < (window.l + window.r)
    local side, column, block
    for _, b in ipairs({ window, tile }) do
        local room = { left = b.l - GAP - EDGE, right = screenW - b.r - GAP - EDGE }
        -- over the window: away from the edge the tile is near
        local first = toLeft == (b == window) and "left" or "right"
        for _, col in ipairs({ false, true }) do
            if not side and (not col or colH <= screenH - 2 * EDGE) then
                local w = col and colW or rowW
                local s = room[first] >= w and first or room[first == "left" and "right" or "left"] >= w and (first == "left" and "right" or "left")
                if s then side, column, block = s, col, b end
            end
        end
    end
    local over = not side                      -- no room anywhere: kept inside the screen, even over the tile
    if over then side, column, block = tile.l > screenW - tile.r and "left" or "right", false, tile end
    local h = column and colH or rowH
    local top = min(screenH - (#sizes > 1 and TAB or EDGE), max(tile.t, h + EDGE))
    local out, x, y = {}, side == "left" and block.l - GAP or block.r + GAP, top
    for i, s in ipairs(sizes) do
        if column then
            out[i] = { x = side == "left" and x - s.w or x, y = y }
            y = y - s.h - TAB
        elseif side == "left" then
            out[i] = { x = x - s.w, y = y }; x = x - s.w - GAP
        else
            out[i] = { x = x, y = y }; x = x + s.w + GAP
        end
    end
    if over then
        local shift = side == "left" and max(0, EDGE - out[#out].x) or min(0, screenW - EDGE - out[#out].x - sizes[#sizes].w)
        for _, o in ipairs(out) do o.x = o.x + shift end
    end
    return out, side, column, block == window, over
end
