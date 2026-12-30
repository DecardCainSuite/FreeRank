-- FreeRank - Matches: the last results as bars, each battleground's record and points an hour, the best hours, and the reputation.

local ADDON, ns = ...
local C = ns.C
local ui, only, shown = {}, nil, {}        -- only: the battleground picked in the table
local aim = {}                             -- the standing each battleground counts to, by its name; the next one by default
local mode = "rp"                          -- what the page shows: rank points, Honor or reputation
local KINDS = { { "rp", "Rank points" }, { "honor", "Honor" }, { "rep", "Reputation" } }
local UNIT = { rp = "points", honor = "Honor", rep = "reputation" }
local SHOWN = 30                           -- battlegrounds in the chart
local DAYS = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
local SLOTS = { 2, 3, 4, 5, 0, 1 }         -- four hours each: 8, 12, 16, 20, 0, 4

local function DateOf(t)
    local day = tonumber(date("%w", t))
    return day == 0 and 7 or day, tonumber(date("%H", t))
end
local WORD = { win = "won", loss = "lost", draw = "draw", left = "left early" }
local function Describe(m)
    local parts = { ns.MAPS[m.map].name .. ", " .. (WORD[m.res] or m.res) }
    if ns.MAPS[m.map].noPoints then parts[#parts + 1] = "no rank points here" elseif m.rp then parts[#parts + 1] = "+" .. m.rp .. " rank points" .. (m.capped and " (cap reached)" or "") end
    if m.rep then parts[#parts + 1] = "+" .. ns.Num(m.rep) .. " reputation" .. (ns.RepCounts(m) and "" or m.res == "left" and "" or m.late and " (joined late, not in the average)" or " (a quest was handed in, not in the average)") end
    if m.honor and m.honor > 0 then parts[#parts + 1] = ns.Num(m.honor) .. " Honor" end
    if m.k then parts[#parts + 1] = m.k .. " kills, " .. (m.d or 0) .. " deaths" end
    parts[#parts + 1] = math.floor(ns.Spent(m) / 60 + 0.5) .. " min"
    parts[#parts + 1] = ns.Day(m.t) .. " " .. date("%H:%M", m.t)
    return table.concat(parts, ", ")
end

local function Title(f, x, y, text) local t = ns.Text(f, 13, C.muted); t:SetPoint("LEFT", f, "TOPLEFT", x, -y); t:SetText(text); return t end

local function Build(f)
    local g = ns.Canvas(f)
    g.f:SetPoint("TOPLEFT", 20, -10); g.f:SetPoint("TOPRIGHT", -20, -10); g.f:SetHeight(182)
    ui.bars, ui.hits = g, {}
    for i = 1, SHOWN do
        local h = CreateFrame("Frame", nil, g.f); h:SetHeight(130)
        h.over = ns.Fill(h, { 1, 1, 1 }, 0.05); h.over:SetAllPoints(); h.over:Hide()
        h:EnableMouse(true)
        h:SetScript("OnEnter", function(self) self.over:Show(); local m = shown[i]; if m then ns.Hint(Describe(m)) end end)
        h:SetScript("OnLeave", function(self) self.over:Hide(); ns.Hint(nil) end)
        ui.hits[i] = h
    end

    ui.modes = {}
    local before
    for _, v in ipairs(KINDS) do
        local b = ns.Flat(f, v[2], 15, function() ns.MatchesMode(v[1]) end)
        b:SetSize(b.label:GetStringWidth() + 4, 24); b.hint = v[2] .. ": what each battleground gave, and how much that makes an hour"
        if before then b:SetPoint("LEFT", before, "RIGHT", 18, 0) else b:SetPoint("LEFT", f, "TOPLEFT", 18, -22) end
        b.line = ns.Fill(b, C.accent, 1, "ARTWORK"); b.line:SetHeight(2); b.line:SetPoint("BOTTOMLEFT", 2, 0); b.line:SetPoint("BOTTOMRIGHT", -2, 0)
        ui.modes[v[1]], before = b, b
    end
    Title(f, 20, 214, "Battleground")
    Title(f, 260, 214, "Won / lost"); ui.perHour = Title(f, 424, 214, "")
    ui.rows = {}
    for i, key in ipairs(ns.MAP_ORDER) do
        local r = CreateFrame("Button", nil, f)
        r:SetSize(556, 40); r:SetPoint("TOPLEFT", 20, -(228 + (i - 1) * 40))
        local line = ns.Fill(r, C.line, 1, "BORDER"); line:SetPoint("TOPLEFT"); line:SetPoint("TOPRIGHT"); line:SetHeight(1)
        r.over = ns.Fill(r, { 1, 1, 1 }, 0.03); r.over:SetAllPoints(); r.over:Hide()
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(24, 24); r.icon:SetPoint("LEFT")
        r.name = ns.Text(r, 15, C.ink); r.name:SetPoint("LEFT", 34, 0); r.name:SetText(ns.MAPS[key].name)
        r.won = ns.Fill(r, C.good, 1, "ARTWORK"); r.won:SetHeight(8); r.won:SetPoint("LEFT", 240, 0)
        r.lost = ns.Fill(r, C.bad, 1, "ARTWORK"); r.lost:SetHeight(8)
        r.wl = ns.Text(r, 14, C.dim, "RIGHT"); r.wl:SetPoint("RIGHT", r, "LEFT", 390, 0)
        r.bar = ns.Bar(r, 8); r.bar:SetPoint("LEFT", 404, 0); r.bar:SetWidth(106)
        r.rate = ns.Text(r, 14, C.ink, "RIGHT"); r.rate:SetPoint("RIGHT")
        r:SetScript("OnEnter", function(self) self.over:Show(); if self.tip then ns.Hint(self.tip) end end)
        r:SetScript("OnLeave", function(self) self.over:Hide(); ns.Hint(nil) end)
        r:SetScript("OnClick", function() only = only ~= key and key or nil; ns.DrawWindow() end)
        ui.rows[key] = r
    end

    ui.best = Title(f, 624, 214, "")
    ui.heat = ns.Canvas(f)
    ui.heat.f:SetPoint("TOPLEFT", 624, -228); ui.heat.f:SetPoint("TOPRIGHT", -20, -228); ui.heat.f:SetHeight(180)
    ui.cells = {}

    Title(f, 20, 420, "Reputation, battlegrounds left")
    ui.reps = {}; ns.repCells = ui.reps
    for i, key in ipairs(ns.MAP_ORDER) do
        local r = CreateFrame("Button", nil, f)
        r:SetSize(218, 66); r:SetPoint("TOPLEFT", 20 + (i - 1) * 247, -436)
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(24, 24); r.icon:SetPoint("TOPLEFT")
        r.label = ns.Text(r, 15, C.ink); r.label:SetPoint("LEFT", r, "TOPLEFT", 34, -12)
        r.num = ns.Text(r, 15, C.ink, "RIGHT"); r.num:SetPoint("RIGHT", r, "TOPRIGHT", 0, -12)
        r.bar = ns.Bar(r, 4); r.bar:SetPoint("TOPLEFT", 0, -34); r.bar:SetPoint("TOPRIGHT", 0, -34)
        r.avg = ns.Text(r, 13, C.muted); r.avg:SetPoint("LEFT", r, "TOPLEFT", 0, -52)
        r.far = ns.Text(r, 13, C.dim, "RIGHT"); r.far:SetPoint("RIGHT", r, "TOPRIGHT", 0, -52)
        r.over = ns.Fill(r, { 1, 1, 1 }, 0.03); r.over:SetPoint("TOPLEFT", -8, 6); r.over:SetPoint("BOTTOMRIGHT", 8, -2); r.over:Hide()
        ns.HintOn(r, function(self) return self.tip end)
        r:HookScript("OnEnter", function(self) self.over:SetShown(#(self.goals or {}) > 1) end)
        r:HookScript("OnLeave", function(self) self.over:Hide() end)
        -- a click counts to the standing after, then back to the first
        r:SetScript("OnClick", function(self)
            local goals = self.goals or {}
            if #goals < 2 then return end
            aim[key] = goals[self.at % #goals + 1].label
            ns.DrawWindow(); ns.Hint(self.tip)
        end)
        ui.reps[key] = r
    end
    ui.none = ns.Text(f, 15, C.dim, "CENTER"); ui.none:SetPoint("CENTER", g.f, "CENTER")
    ui.export = ns.Flat(f, "Export", 13, function()
        local LFP = LibStub("LibFreeProfiles-1.0", true)
        if LFP then LFP:ShowExport("FreeRank matches", ns.ExportMatches()) end
    end)
    ui.export:SetSize(60, 24); ui.export:SetPoint("BOTTOMRIGHT", -12, 8)
    ui.export.hint = "Your matches as text, to copy into a spreadsheet"
end

local function Draw(c)
    local all = ns.Char().matches
    shown = {}
    for i = #all, 1, -1 do
        if not only or all[i].map == only then table.insert(shown, 1, all[i]); if #shown == SHOWN then break end end
    end
    local g = ui.bars
    g:Reset()
    -- one column a battleground, the latest on the right: what it gave above the bar, green when won, red when lost, then which one and the day
    local w, zero, tallest = g.f:GetWidth(), 126, 76
    local step = w / SHOWN
    local top = 1
    for _, m in ipairs(shown) do top = math.max(top, m[mode] or 0) end
    for k, b in pairs(ui.modes) do b.on = k == mode; b.line:SetShown(b.on); b.label:SetTextColor(unpack(b.on and C.ink or C.dim)) end
    if #shown > 0 then
        g:Rect(w - 188, 8, 10, 10, C.good); g:Text(w - 173, 13, "Won", 13, C.dim)
        g:Rect(w - 132, 8, 10, 10, C.bad); g:Text(w - 117, 13, "Lost", 13, C.dim)
        g:Rect(w - 76, 12, 10, 2, C.accent); g:Text(w - 61, 13, "Call to Arms", 13, C.dim)
    end
    g:Rect(0, zero, w, 1, C.low)
    local day, free, today, yesterday = nil, 0, date("%Y%m%d", ns.Now()), date("%Y%m%d", ns.Now() - 86400)
    for i, h in ipairs(ui.hits) do
        local m = shown[i]
        h:SetShown(m ~= nil)
        if m then
            local x = (i - 1) * step
            h:ClearAllPoints(); h:SetPoint("TOPLEFT", x, -28); h:SetWidth(step)
            local gain = m[mode]
            local tall = math.max(2, (gain or 0) / top * tallest)
            g:Rect(x + 4, zero - tall, step - 8, tall, m.res == "win" and C.good or m.res == "loss" and C.bad or C.low, gain and gain > 0 and 0.9 or 0.45)
            g:Text(x + step / 2, zero - tall - 8, not gain and "?" or gain >= 10000 and ("%.1fk"):format(gain / 1000) or ns.Num(gain), 13, gain and gain > 0 and C.ink or C.muted, "CENTER")
            g:Icon(x + step / 2, zero + 14, 20, ns.MapIcon(m.map))
            if m.cta then g:Rect(x + step / 2 - 10, zero + 26, 20, 2, C.accent) end
            local d = date("%Y%m%d", m.t)
            if d ~= day then
                day = d
                if i > 1 then g:Rect(x, 34, 1, 146, C.line) end
                local label = d == today and "Today" or d == yesterday and "Yesterday" or ns.Day(m.t)
                if x >= free then local t = g:Text(x + 4, zero + 43, label, 13, C.dim); free = x + 4 + t:GetStringWidth() + 6 end
            end
        end
    end
    g:Done()
    ui.none:SetText(#shown == 0 and (only and "No match on this battleground yet" or "Your battlegrounds will be written here, one bar each") or "")

    ui.perHour:SetText(ui.modes[mode].label:GetText() .. " / hour"); ui.best:SetText("Best hours, " .. ui.modes[mode].label:GetText():lower():gsub("honor", "Honor") .. " an hour")
    local stats, top = ns.MapStats(all, mode), 1
    for _, s in pairs(stats) do top = math.max(top, s.rate) end
    local cta, won, lost = ns.Cta(), 0, 0
    for key, r in pairs(ui.rows) do
        local s = stats[key]
        won, lost = won + s.won, lost + s.lost
        ns.SetIcon(r.icon, ns.MapIcon(key))
        r:SetAlpha(only and only ~= key and 0.4 or 1)
        local n = s.won + s.lost
        local full = 96
        r.won:SetWidth(math.max(0.01, n > 0 and s.won / n * (full - 2) or 0)); r.won:SetShown(s.won > 0)
        r.lost:ClearAllPoints(); r.lost:SetPoint("LEFT", 240 + (n > 0 and s.won / n * (full - 2) + (s.won > 0 and 2 or 0) or 0), 0)
        r.lost:SetWidth(math.max(0.01, n > 0 and s.lost / n * (full - 2) or 0)); r.lost:SetShown(s.lost > 0)
        r.wl:SetText(n > 0 and (s.won .. " / " .. s.lost) or "-")
        local color = key == cta and C.accent or C.steel
        r.bar.fill:SetVertexColor(unpack(color)); r.bar:Set(s.rate / top)
        r.rate:SetText(s.rate > 0 and ns.Num(s.rate) or "-")
        r.tip = n > 0 and ("%s: %d%% won%s%s%s. Click to see only this one"):format(ns.MAPS[key].name, math.floor(s.won / n * 100 + 0.5),
            s.rate > 0 and (", %s %s an hour over %s"):format(ns.Num(s.rate), UNIT[mode], ns.Span(s.sec)) or "",
            s.d > 0 and (", %.1f kills a death"):format(s.k / s.d) or "", key == cta and ", Call to Arms this week" or "") or ns.MAPS[key].name .. ": not played yet"
    end

    local h = ui.heat
    h:Reset()
    local hw = h.f:GetWidth()
    local cw = (hw - 34) / 7
    local rates, best = ns.Heat(all, DateOf, mode)
    for d = 1, 7 do h:Text(34 + (d - 0.5) * cw, 12, DAYS[d], 13, C.muted, "CENTER") end
    for y, slot in ipairs(SLOTS) do
        h:Text(0, 26 + (y - 0.5) * 23, ("%02dh"):format(slot * 4), 13, C.muted)
        for d = 1, 7 do
            local cell = rates[d * 10 + slot]
            h:Rect(34 + (d - 1) * cw + 1, 26 + (y - 1) * 23 + 1, cw - 2, 21, C.steel, cell and best > 0 and 0.15 + 0.85 * cell.rate / best or 0.05)
            local id = d * 10 + slot
            local hit = ui.cells[id]
            if not hit then
                hit = CreateFrame("Frame", nil, h.f)
                hit:SetSize(cw, 23); hit:SetPoint("TOPLEFT", 34 + (d - 1) * cw, -(26 + (y - 1) * 23))
                ns.HintOn(hit, function(self)
                    local v = self.cell
                    return ("%s, %d to %dh: %s"):format(DAYS[d], slot * 4, slot * 4 + 4, v and (ns.Num(v.rate) .. " " .. UNIT[mode] .. " an hour over " .. v.n .. (v.n == 1 and " battleground" or " battlegrounds")) or "nothing yet")
                end)
                ui.cells[id] = hit
            end
            hit.cell = cell
        end
    end
    h:Done()

    for key, r in pairs(ui.reps) do
        ns.SetIcon(r.icon, ns.MapIcon(key))
        local info, s = ns.RepInfo(key), ns.RepStats(all, key)
        local tip = { (info and info.name) or ns.MAPS[key].name }
        local label, num, far, avg, bar = "-", "", "", "", 0
        r.goals, r.at = nil, 1
        if info then
            label = info.label
            r.goals, r.at = info.goals, 1
            for i, g in ipairs(info.goals) do if g.label == aim[key] then r.at = i end end
            local goal, last = info.goals[r.at], info.goals[#info.goals]
            if not goal then
                num, bar, tip[2] = "done", 1, "Exalted"
            else
                local n = ns.RepLeft(s.avg, info.now, goal.at)
                bar = goal.at > info.floor and ns.Clamp((info.now - info.floor) / (goal.at - info.floor), 0, 1) or 0
                num = (n and ns.Num(n) or ns.Num(goal.at - info.now) .. " rep") .. " to " .. goal.label
                if n and goal ~= last then far = ns.Num(ns.RepLeft(s.avg, info.now, last.at)) .. " to " .. last.label end
                tip[2] = ("%s / %s %s"):format(ns.Num(info.now - info.floor), ns.Num(info.goals[1].at - info.floor), label)
                if s.avg then
                    avg = "+" .. ns.Num(s.avg) .. " each"
                    tip[3] = ("+%s on average over your last %d here"):format(ns.Num(s.avg), s.n)
                    if s.win and s.loss then tip[3] = tip[3] .. (" (won %s, lost %s)"):format(ns.Num(s.win), ns.Num(s.loss)) end
                else
                    local more = ns.REP_MIN - s.n
                    avg = more .. " more to estimate"
                    tip[3] = ("play %d more from start to end for an estimate"):format(more)
                end
                if #info.goals > 1 then tip[#tip + 1] = "click for the next standing" end
                if s.aside > 0 then tip[#tip + 1] = s.aside .. " set aside (left, joined late or quest)" end
            end
        else
            tip[2] = "reputation unknown"
        end
        r.label:SetText(label); r.num:SetText(num); r.avg:SetText(avg); r.far:SetText(far)
        r.label:SetTextColor(unpack(info and info.goals[1] and C.ink or C.muted)); r.num:SetTextColor(unpack(s.avg and info and info.goals[1] and C.ink or C.muted))
        r.bar:Set(bar)
        r.tip = table.concat(tip, ", ")
    end
    ns.Foot(#all == 0 and "Points, Honor, marks and reputation are measured before and after each battleground" or mode == "rp" and "Rank points each battleground gave, from the oldest to the latest" or mode == "honor" and "Honor each battleground gave, from the oldest to the latest" or "Reputation each battleground gave, from the oldest to the latest",
        #all > 0 and ns.Ink(won .. " won", C.good) .. ", " .. ns.Ink(lost .. " lost", C.bad) or "")
end

function ns.MatchesMode(m) mode = m; ns.DrawWindow() end
ns.AddPage("matches", "Matches", { build = Build, draw = Draw, empty = true })
