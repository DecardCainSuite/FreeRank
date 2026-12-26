-- FreeRank - Plan: battlegrounds left on the left, the climb day by day under the weekly cap on the right, weekly quests below.

local ADDON, ns = ...
local C = ns.C
local SIDE, STRIP = 252, 46
local ui, drag, cx = {}, nil, nil          -- drag: the right end of the chart, kept while the end of the line is moved

local function CursorX(f) return ns.Call(GetCursorPosition) / f:GetEffectiveScale() - f:GetLeft() end

local function Stepper(f, y, label, step)
    local rule = ns.Fill(f, C.line, 1, "BORDER"); rule:SetPoint("TOPLEFT", 20, -y); rule:SetPoint("TOPRIGHT", -20, -y); rule:SetHeight(1)
    local l = ns.Text(f, 14, C.dim); l:SetPoint("LEFT", f, "TOPLEFT", 20, -y - 20); l:SetText(label)
    local function button(icon, x, d)
        local b = CreateFrame("Button", nil, f)
        b:SetSize(28, 30); b:SetPoint("CENTER", f, "TOPRIGHT", x, -y - 20)
        local t = b:CreateTexture(nil, "ARTWORK"); t:SetTexture(ns.MEDIA .. icon); t:SetSize(11, 11); t:SetPoint("CENTER"); t:SetVertexColor(unpack(C.muted))
        b:SetScript("OnEnter", function() t:SetVertexColor(unpack(C.ink)) end)
        b:SetScript("OnLeave", function() t:SetVertexColor(unpack(C.muted)) end)
        b:SetScript("OnClick", function() step(d) end)
        return b
    end
    button("plus", -30, 1)
    local v = ns.Text(f, 14, C.ink, "CENTER")
    local less = button("minus", -120, -1)
    v:SetPoint("CENTER", f, "TOPRIGHT", -75, -y - 20)
    return v, less
end

local function Build(f)
    -- ------------------------------------------------ left column
    local s = CreateFrame("Frame", nil, f)
    s:SetPoint("TOPLEFT"); s:SetPoint("BOTTOMLEFT", 0, STRIP); s:SetWidth(SIDE)
    local rule = ns.Fill(s, C.line, 1, "BORDER"); rule:SetPoint("TOPRIGHT"); rule:SetPoint("BOTTOMRIGHT"); rule:SetWidth(1)
    ui.rank = ns.Badge(s, 30, 17); ui.rank:SetPoint("LEFT", s, "TOPLEFT", 20, -38)
    ui.next = ns.Badge(s, 30, 17); ui.next:SetPoint("RIGHT", s, "TOPRIGHT", -20, -38)
    ui.bar = ns.Bar(s, 4); ui.bar:SetPoint("LEFT", ui.rank, "RIGHT", 12, 0); ui.bar:SetPoint("RIGHT", ui.next, "LEFT", -12, 0)
    local zone = CreateFrame("Frame", nil, s); zone:SetPoint("TOPLEFT", 14, -18); zone:SetPoint("TOPRIGHT", -14, -18); zone:SetHeight(40)
    ns.HintOn(zone, function() return cx and ("%s: %s / %s points to Rank %d"):format(ns.RankTitle(cx.rank), ns.Num(cx.pts), ns.Num(cx.need), cx.rank + 1) end)

    ui.big = ns.Text(s, 72, C.ink); ui.big:SetPoint("LEFT", s, "TOPLEFT", 17, -112)
    ui.sub = ns.Text(s, 14, C.muted); ui.sub:SetPoint("LEFT", s, "TOPLEFT", 20, -160)

    ui.wins = ns.Text(s, 15, C.ink); ui.wins:SetPoint("LEFT", s, "TOPLEFT", 20, -202)
    ui.losses = ns.Text(s, 15, C.muted, "RIGHT"); ui.losses:SetPoint("RIGHT", s, "TOPRIGHT", -20, -202)
    local sl = CreateFrame("Frame", nil, s)
    sl:SetPoint("TOPLEFT", 20, -214); sl:SetPoint("TOPRIGHT", -20, -214); sl:SetHeight(32)
    sl:EnableMouse(true)
    local track = ns.Fill(sl, C.low); track:SetHeight(6); track:SetPoint("LEFT"); track:SetPoint("RIGHT")
    ui.part = ns.Fill(sl, C.steel, 1, "ARTWORK"); ui.part:SetHeight(6); ui.part:SetPoint("LEFT")
    ui.me = ns.Fill(sl, C.accent, 1, "ARTWORK", 2); ui.me:SetSize(1, 20)
    ui.knob = ns.Fill(sl, C.ink, 1, "OVERLAY"); ui.knob:SetSize(8, 22)
    local function follow(self)
        local p = ns.Clamp(math.floor(CursorX(self) / self:GetWidth() * 100 + 0.5), 0, 100) / 100
        if p ~= ns.Char().share then ns.Char().share = p; ns.Changed() end
    end
    sl:SetScript("OnMouseDown", function(self) follow(self); self:SetScript("OnUpdate", follow) end)
    sl:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    ns.HintOn(sl, "Drag to try another share of wins")
    ui.slider = sl
    ui.none = ns.Text(s, 13, C.muted); ui.none:SetPoint("LEFT", s, "TOPLEFT", 20, -256)
    ui.all = ns.Text(s, 13, C.muted, "RIGHT"); ui.all:SetPoint("RIGHT", s, "TOPRIGHT", -20, -256)
    ui.back = ns.Flat(s, "", 13, function() ns.Char().share = nil; ns.Changed() end); ui.back:SetSize(90, 20); ui.back:SetPoint("CENTER", s, "TOPLEFT", SIDE / 2, -276)
    ui.back.hint = "Use the share of wins measured in your last battlegrounds"

    ui.target = Stepper(s, 306, "Target rank", function(d) ns.P().target = ns.Clamp((cx and cx.target or 14) + d, (cx and cx.rank or 0) + 1, 14); ns.Changed() end)
    ui.perDay = Stepper(s, 347, "Per day", function(d) ns.P().perDay = ns.Clamp(ns.P().perDay + d, 1, 60); ns.Changed() end)
    ui.queue = Stepper(s, 388, "Queue for", ns.StepQueue)
    ui.count = Stepper(s, 429, "Weekly quests", function(d) ns.CountQuests(d > 0) end)
    ui.count:SetFont("Fonts\\ARIALN.TTF", 12, "")
    ui.queue:SetFont("Fonts\\ARIALN.TTF", 12, "")

    -- ------------------------------------------------ chart
    local ch = ns.Canvas(f)
    ch.f:SetPoint("TOPLEFT", SIDE, 0); ch.f:SetPoint("BOTTOMRIGHT", 0, STRIP)
    ui.chart = ch
    local h = CreateFrame("Button", nil, ch.f)
    h:SetSize(44, 44); h:SetFrameLevel(ch.f:GetFrameLevel() + 5)
    h.dot = h:CreateTexture(nil, "OVERLAY"); h.dot:SetTexture(ns.MEDIA .. "circle"); h.dot:SetVertexColor(unpack(C.accent)); h.dot:SetSize(15, 15); h.dot:SetPoint("CENTER")
    h:SetScript("OnMouseDown", function(self)
        drag = ch.x1
        self:SetScript("OnUpdate", function()
            if not cx or cx.goal <= cx.rp then return end
            local t = cx.now + (CursorX(ch.f) - ch.L) / (ch.W - ch.L - ch.R) * (ch.x1 - cx.now)
            local n = ns.PerDayFor(cx, cx.p, t)
            if n ~= ns.P().perDay then ns.P().perDay = n; ns.Changed() end
        end)
    end)
    h:SetScript("OnMouseUp", function(self) drag = nil; self:SetScript("OnUpdate", nil); ns.Changed() end)
    h:SetScript("OnHide", function(self) drag = nil; self:SetScript("OnUpdate", nil) end)
    ns.HintOn(h, "Drag to choose your date: the battlegrounds a day follow")
    ui.handle = h
    ui.steps, ui.badges = {}, {}
    for r = 1, 14 do
        local z = CreateFrame("Frame", nil, ch.f); z:SetSize(40, 22)
        ns.HintOn(z, function()
            local a = cx and cx.plan.at[r]
            if not a then return end
            local best, worst = cx.allWon.at[r], cx.allLost.at[r]
            return ("Rank %d: %s battlegrounds, %s%s%s"):format(r, ns.Num(a.n), ns.Day(a.t),
                best and (". All won " .. ns.Num(best.n)) or "", worst and (", all lost " .. ns.Num(worst.n)) or "")
        end)
        ui.steps[r] = z
        local b = CreateFrame("Button", nil, ch.f); b:SetSize(56, 24)
        b:SetScript("OnClick", function() ns.P().target = r; ns.Changed() end)
        ns.HintOn(b, function() return ("Rank %d, %s: %s points. Click to aim for it"):format(r, ns.RankTitle(r), ns.Num(ns.TOTAL[r])) end)
        ui.badges[r] = b
    end

    -- ------------------------------------------------ weekly quests
    local strip = CreateFrame("Frame", nil, f)
    strip:SetPoint("BOTTOMLEFT"); strip:SetPoint("BOTTOMRIGHT"); strip:SetHeight(STRIP)
    local top = ns.Fill(strip, C.line, 1, "BORDER"); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(1)
    ui.quests = {}
    local n = #ns.QUESTS
    for i = 1, n do
        local q = CreateFrame("Button", nil, strip)
        q:SetScript("OnClick", function()
            local d = cx and cx.quests[i]
            if d and d.can then ns.CountQuest(d.id) end
        end)
        local w = 998 / n
        q:SetSize(w, STRIP); q:SetPoint("LEFT", (i - 1) * w, 0)
        if i > 1 then local v = ns.Fill(q, C.line, 1, "BORDER"); v:SetPoint("TOPLEFT"); v:SetPoint("BOTTOMLEFT"); v:SetWidth(1) end
        q.icon = q:CreateTexture(nil, "ARTWORK"); q.icon:SetSize(22, 22); q.icon:SetPoint("LEFT", 14, 0)
        q.text = ns.Text(q, 14, C.muted); q.text:SetPoint("LEFT", q.icon, "RIGHT", 8, 0)
        q.mark = ns.Fill(q, C.accent, 1, "OVERLAY"); q.mark:SetHeight(2); q.mark:SetPoint("BOTTOMLEFT", 1, 0); q.mark:SetPoint("BOTTOMRIGHT")
        ns.HintOn(q, function()
            local d = cx and cx.quests[i]
            if not d then return end
            local state = d.done and "done" or d.ready and "ready to turn in" or d.progress or d.open and "not taken yet" or "opens later"
            local what = d.can and (d.counted and ". Click to leave it out" or ". Click to count it in the plan") or not d.done and d.open and not d.points and ". Not counted: its points are unknown" or ""
            return ("%s: %s%s, %s%s"):format(d.title, d.goal or "unknown goal", d.points and (", +" .. ns.Num(d.points)) or "", state, what)
        end)
        ui.quests[i] = q
    end
end

-- ------------------------------------------------------------ the chart
local function Chart(c)
    local g = ui.chart
    local Wd, Ht = g.f:GetWidth(), g.f:GetHeight()
    if not Wd or Wd < 100 then return end
    local L, R, top, bot = 64, 26, 46, 30
    g.W, g.L, g.R = Wd, L, R
    local plan, A, Z = c.plan, c.allWon, c.allLost
    local x1 = drag or c.now + math.max(ns.DAY, (plan.t - c.now) * 1.28)
    g.x1 = x1
    local y0 = ns.TOTAL[c.rank]
    local y1 = c.goal + (c.goal - y0) * 0.05
    local function X(t) return L + (t - c.now) / (x1 - c.now) * (Wd - L - R) end
    -- never above the target: the last match, or the quests, can give more than what was missing
    local function Y(v) return Ht - bot - (ns.Clamp(v, y0, c.goal) - y0) / (y1 - y0) * (Ht - top - bot) end
    local right = Wd - R
    g:Reset()

    -- weeks of Call to Arms
    local t, i = c.now, 0
    while t < x1 and i < 40 do
        local key, ends = ns.Cta(t)
        local n = math.min(ends, x1)
        local a, w = X(t), X(n) - X(t)
        if i % 2 == 1 then g:Rect(a, 0, w, Ht - bot, C.panel, 0.75, "BACKGROUND", 1) end
        if w > 32 then g:Icon(a + 21, 23, 24, ns.MapIcon(key), i == 0 and 1 or 0.6) end
        if w > 145 then g:Text(a + 40, 23, ns.MAPS[key].name, 13, i == 0 and C.ink or C.muted) end
        if i > 0 and w > 36 and a > L + 70 and x1 - c.now >= 4 * ns.DAY then g:Text(a, Ht - 14, ns.Day(t), 13, C.muted, "CENTER") end
        t, i = n, i + 1
    end
    g:Text(L, Ht - 14, "Today", 13, C.muted)
    if x1 - c.now < 4 * ns.DAY then          -- a short climb: day by day
        for d = 1, 3 do
            local x = X(c.now + d * ns.DAY)
            if x <= right then g:Text(math.min(x, right - 14), Ht - 14, ns.Day(c.now + d * ns.DAY), 13, C.muted, "CENTER") end
        end
    end

    -- the cap, week by week
    local t2 = c.now
    while t2 < x1 and ns.CapAt(c.season, t2) < c.goal do
        local n = math.min(ns.NextReset(c.season, t2), x1)
        local a, b, y = X(t2), X(n), math.max(top, Y(ns.CapAt(c.season, t2)))
        if y > top + 1 then
            g:Rect(a, top, b - a, y - top, { 1, 1, 1 }, 0.035, "BACKGROUND", 3)
            g:Line(a, y, b, y, C.muted, 0.9)
            g:Line(b, y, b, math.max(top, Y(math.min(c.goal, ns.CapAt(c.season, n)))), C.muted, 0.9)
            if b - a > 110 and y - top > 24 then g:Text((a + b) / 2, y - 12, "Weekly cap", 12, C.dim, "CENTER") end
        end
        t2 = n
    end

    -- ranks
    local last = 1e9
    for r = 14, 1, -1 do ui.badges[r]:Hide() end
    for r = c.target, c.rank + 1, -1 do
        local y = Y(ns.TOTAL[r])
        g:Line(L, y, right, y, C.line, 1, 1, "ARTWORK", -2)
        if r == c.target or y - last > 25 then
            g:Icon(24, y, 22, ns.RankIcon(r))
            g:Text(41, y, tostring(r), 14, r == c.target and C.accent or C.ink)
            local b = ui.badges[r]
            b:ClearAllPoints(); b:SetPoint("LEFT", g.f, "TOPLEFT", 6, -y); b:Show()
            last = y
        end
    end

    -- all won to all lost: a faint band
    local ia, iz = 1, 1
    for x = L, right - 4, 4 do
        local at = c.now + (x + 2 - L) / (right - L) * (x1 - c.now)
        local hi, lo
        hi, ia = ns.PathAt(A.path, at, ia)
        lo, iz = ns.PathAt(Z.path, at, iz)
        g:Rect(x, Y(hi), 4, Y(lo) - Y(hi), C.steel, 0.07, "BACKGROUND", 4)
    end
    local function Path(path, color, alpha, thick, sub)
        local xs, ys = {}, {}
        for k = 1, #path, 2 do
            if path[k] > x1 then
                xs[#xs + 1], ys[#ys + 1] = right, Y((ns.PathAt(path, x1)))
                break
            end
            xs[#xs + 1], ys[#ys + 1] = X(path[k]), Y(path[k + 1])
        end
        if #xs < 2 then return end
        local keep = ns.Thin(xs, ys, thick > 1 and 0.4 or 0.8)
        for k = 2, #keep do
            local a, b = keep[k - 1], keep[k]
            g:Line(xs[a], ys[a], xs[b], ys[b], color, alpha, thick, "ARTWORK", sub)
        end
    end
    Path(A.path, C.muted, 0.45, 1.5, 2)
    Path(Z.path, C.muted, 0.45, 1.5, 2)
    Path(plan.path, C.accent, 1, 2.5, 3)

    -- the ranks on the way
    for r = 1, 14 do ui.steps[r]:Hide() end
    local lastY = 1e9
    for r = c.rank + 1, c.target - 1 do
        local a = plan.at[r]
        if a then
            local x, y = X(a.t), Y(ns.TOTAL[r])
            g:Rect(x - 3, y - 3, 6, 6, C.accent, 1, "OVERLAY", 3)
            local above = Y(ns.TOTAL[r + 1])
            if a.n > 0 and (r + 1 >= c.target or y - above > 18) and lastY - y > 15 then
                g:Text(x + 10, y + 11, ns.Num(a.n), 14, C.ink); lastY = y
            end
            local z = ui.steps[r]
            z:ClearAllPoints(); z:SetPoint("LEFT", g.f, "TOPLEFT", x - 10, -y - 4); z:Show()
        end
    end
    local ex, ey = math.min(X(plan.t), right), Y(c.goal)
    local shown = not plan.stuck and c.goal > c.rp
    ui.handle:SetShown(shown)
    if shown then
        local day = ns.Day(plan.t) == ns.Day(c.now) and "Today" or ns.Day(plan.t)
        ui.handle:ClearAllPoints(); ui.handle:SetPoint("CENTER", g.f, "TOPLEFT", ex, -ey)
        -- beside the line, not on it
        if ex < Wd - 80 then g:Text(ex + 13, ey + 20, day, 16, C.ink) else g:Text(ex - 16, ey - 14, day, 16, C.ink, "RIGHT") end
    end
    g:Done()
end

local function Draw(c)
    cx = c
    local n = c.plan.n
    ui.rank:Set(c.rank)
    ui.next:Set(math.min(14, c.rank + 1), C.muted, 0.6)
    ui.next:SetShown(c.rank < 14)
    ui.bar:Set(c.need > 0 and c.pts / c.need or 1)
    if c.rank >= 14 then
        ui.big:SetText("14"); ui.sub:SetText("You made it")
    else
        ui.big:SetText(c.plan.stuck and "?" or ns.Num(n))
        local hours = n * c.minutes / 60
        ui.sub:SetText(n == 0 and c.pool > 0 and ("the weekly quests give Rank %d"):format(c.target)
            or ("%s to Rank %d, %s"):format(n == 1 and "battleground" or "battlegrounds", c.target, hours < 1 and math.ceil(hours * 60) .. " min" or ns.Num(hours) .. " h"))
    end
    local wins = math.ceil(c.p * n - 1e-9)
    ui.wins:SetText(ns.Num(wins) .. (wins == 1 and " win" or " wins"))
    ui.losses:SetText(ns.Num(n - wins) .. (n - wins == 1 and " loss" or " losses"))
    local w = ui.slider:GetWidth()
    ui.part:SetWidth(math.max(0.01, c.p * w)); ui.part:SetShown(c.p > 0)
    ui.knob:ClearAllPoints(); ui.knob:SetPoint("CENTER", ui.slider, "LEFT", 4 + c.p * (w - 8), 0)
    ui.me:SetShown(c.measured ~= nil)
    ui.me:ClearAllPoints(); ui.me:SetPoint("CENTER", ui.slider, "LEFT", 4 + (c.measured or 0) * (w - 8), 0)
    ui.none:SetText("all lost " .. ns.Num(c.allLost.n))
    ui.all:SetText("all won " .. ns.Num(c.allWon.n))
    local share, back = ns.Char().share, ui.back
    local pct = c.measured and math.floor(c.measured * 100 + 0.5)
    back:SetEnabled(share ~= nil)
    back.label:SetText(share and (pct and ("back to " .. pct .. "%") or "back to 50%") or pct and (pct .. "% measured") or "50% until 5 matches")
    back.label:SetTextColor(unpack(c.measured and C.accent or C.muted))
    ui.target:SetText(c.target); ui.perDay:SetText(c.perDay); ui.queue:SetText(ns.QUEUE_NAMES[ns.P().queue])
    ui.count:SetText(c.counted == 0 and "not counted" or "+" .. ns.Num(c.pool))
    ui.count:SetTextColor(unpack(c.counted > 0 and C.accent or C.ink))

    for i, q in ipairs(ui.quests) do
        local d = c.quests[i]
        ns.SetIcon(q.icon, d.icon)
        q.icon:SetDesaturated(d.done or not d.open); q.icon:SetAlpha(d.done and 0.45 or d.open and 1 or 0.3)
        q.text:SetText(d.done and "done" or d.points and ("+" .. ns.Num(d.points)) or "?")
        q.text:SetTextColor(unpack(d.done and C.low or d.open and C.ink or C.low))
        q.mark:SetShown(d.counted == true)
    end
    Chart(c)

    local gate = c.level < 40 and { 3, 40 } or c.level < 50 and { 5, 50 } or c.level < 60 and { 7, 60 }
    ns.Foot(gate and c.target > gate[1] and ("Level %d: the rank stops at %d until level %d"):format(c.level, gate[1], gate[2])
        or c.counted > 0 and ("%d of %d weekly quests counted: +%s. Click one to change it"):format(c.counted, c.countable, ns.Num(c.pool))
        or c.countable > 0 and "Weekly quests are not counted. Click one to add its points to the plan"
        or c.room <= 0 and c.rp < ns.TOTAL[14] and ("Weekly cap reached, back in %s"):format(ns.Span(c.season.resetAt - c.now))
        or "Drag the end of the line to choose your date",
        ns.Num(c.room) .. " left under this week's cap")
end

ns.AddPage("plan", "Plan", { build = Build, draw = Draw })
