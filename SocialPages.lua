-- FreeRank - World: kills and deaths by zone, grudges.

local ADDON, ns = ...
local C = ns.C

local function Title(f, x, y, text) local t = ns.Text(f, 13, C.muted); t:SetPoint("LEFT", f, "TOPLEFT", x, -y); t:SetText(text); return t end
local function Line(f) local l = ns.Fill(f, C.line, 1, "BORDER"); l:SetPoint("TOPLEFT"); l:SetPoint("TOPRIGHT"); l:SetHeight(1) end

-- ------------------------------------------------------------ World
local w = { zones = {}, foes = {}, fights = {}, classes = {} }
local ZONES, FOES, FIGHTS = 3, 5, 6
local ROW = 27
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local FAIR = { even = "even", more = "outnumbered", less = "you were more", high = "higher level", low = "lower level" }

local function ListRow(f)
    local r = CreateFrame("Frame", nil, f)
    r:SetSize(958, ROW); Line(r)
    ns.HintOn(r, function(self) return self.tip end)
    return r
end
local function BuildWorld(f)
    w.f = f
    w.t1 = Title(f, 20, 20, "Kills and deaths by zone")
    for i = 1, ZONES do
        local r = ListRow(f)
        r.name = ns.Text(r, 14, C.ink); r.name:SetPoint("LEFT"); r.name:SetWidth(200)
        r.k = ns.Fill(r, C.steel, 1, "ARTWORK"); r.k:SetHeight(8); r.k:SetPoint("LEFT", 216, 0)
        r.d = ns.Fill(r, C.low, 1, "ARTWORK"); r.d:SetHeight(8)
        r.num = ns.Text(r, 14, C.dim); r.num:SetPoint("LEFT", r.d, "RIGHT", 12, 0)
        w.zones[i] = r
    end
    for i, class in ipairs(CLASSES) do
        local b = CreateFrame("Frame", nil, f)
        b:SetSize(100, 24)
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(20, 20); b.icon:SetPoint("LEFT")
        b.num = ns.Text(b, 14, C.dim); b.num:SetPoint("LEFT", 27, 0)
        ns.SetIcon(b.icon, ns.ClassIcon(class))
        ns.HintOn(b, function(self) return self.tip end)
        w.classes[i] = b
    end
    w.t3 = Title(f, 20, 0, "Latest fights")
    w.h3 = ns.Text(f, 12, C.muted); w.h3:SetText("You v them")
    for i = 1, FIGHTS do
        local r = ListRow(f)
        r.mark = ns.Fill(r, C.steel, 1, "ARTWORK"); r.mark:SetSize(3, 15); r.mark:SetPoint("LEFT")
        r.what = ns.Text(r, 14, C.dim); r.what:SetPoint("LEFT", 12, 0)
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 66, 0)
        r.name = ns.Text(r, 14, C.ink); r.name:SetPoint("LEFT", 94, 0); r.name:SetWidth(170)
        r.who = ns.Text(r, 14, C.dim); r.who:SetPoint("LEFT", 272, 0); r.who:SetWidth(190)
        r.count = ns.Text(r, 14, C.ink); r.count:SetPoint("LEFT", 476, 0)
        r.fair = ns.Text(r, 14, C.muted); r.fair:SetPoint("LEFT", 530, 0)
        r.where = ns.Text(r, 13, C.muted, "RIGHT"); r.where:SetPoint("RIGHT")
        w.fights[i] = r
    end
    w.t2 = Title(f, 20, 0, "Grudges")
    for i = 1, FOES do
        local r = ListRow(f)
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT")
        r.name = ns.Text(r, 14, C.ink); r.name:SetPoint("LEFT", 28, 0); r.name:SetWidth(170)
        r.who = ns.Text(r, 14, C.dim); r.who:SetPoint("LEFT", 206, 0); r.who:SetWidth(190)
        r.pips = {}
        for j = 1, 24 do r.pips[j] = ns.Fill(r, C.steel, 1, "ARTWORK"); r.pips[j]:SetSize(8, 12) end
        r.where = ns.Text(r, 13, C.muted, "RIGHT"); r.where:SetPoint("RIGHT")
        w.foes[i] = r
    end
    w.none = ns.Text(f, 16, C.dim, "CENTER"); w.none:SetPoint("CENTER", 0, 10); w.none:SetText("No fight in the open world yet")
end
local function Ago(sec) return sec < 90 and "just now" or ns.Span(sec):match("^%S+") .. " ago" end

local function DrawWorld(c)
    local log, zones, foes = ns.WorldLog(), {}, {}
    local y = 32
    local function Put(r) r:ClearAllPoints(); r:SetPoint("TOPLEFT", 20, -y); y = y + ROW end
    local function Head(t, on) t:SetShown(on); if on then y = y + 22; t:ClearAllPoints(); t:SetPoint("LEFT", w.f, "TOPLEFT", 20, -y); y = y + 12 end end

    local most = 1
    for name, z in pairs(log.zones) do zones[#zones + 1] = { name, z }; most = math.max(most, z.k + z.d) end
    table.sort(zones, function(a, b) local x, q = a[2].k + a[2].d, b[2].k + b[2].d; if x ~= q then return x > q end return a[1] < b[1] end)
    for i, r in ipairs(w.zones) do
        local z = zones[i]
        r:SetShown(z ~= nil)
        if z then
            Put(r)
            local k, d = z[2].k, z[2].d
            local kw, dw = k / most * 600, d / most * 600
            r.name:SetText(z[1])
            r.k:SetWidth(math.max(0.01, kw)); r.k:SetShown(k > 0)
            r.d:ClearAllPoints(); r.d:SetPoint("LEFT", 216 + (k > 0 and kw + 2 or 0), 0)
            r.d:SetWidth(math.max(0.01, dw)); r.d:SetAlpha(d > 0 and 1 or 0)
            r.num:SetText(k .. " / " .. d)
            r.tip = ("%s: %d kills, %d deaths"):format(z[1], k, d)
        end
    end
    -- your record against each class
    local known = next(log.classes) ~= nil
    if known then y = y + 8 end
    for i, b in ipairs(w.classes) do
        b:SetShown(known)
        if known then
            local v = log.classes[CLASSES[i]]
            b:ClearAllPoints(); b:SetPoint("TOPLEFT", 20 + (i - 1) * 107, -y)
            b.icon:SetAlpha(v and 1 or 0.3)
            b.num:SetText(v and v.k .. " / " .. v.d or ""); b.num:SetTextColor(unpack(v and v.d > v.k and C.accent or C.dim))
            b.tip = v and ("%s: you killed %d, they killed you %d"):format(ns.ClassName(CLASSES[i]), v.k, v.d) or ns.ClassName(CLASSES[i]) .. ": no fight yet"
        end
    end
    if known then y = y + 24 end

    local n = #log.fights
    Head(w.t3, n > 0)
    w.h3:SetShown(n > 0); w.h3:ClearAllPoints(); w.h3:SetPoint("LEFT", w.f, "TOPLEFT", 496, -(y - 12))
    for i, r in ipairs(w.fights) do
        local e = log.fights[n - i + 1]
        r:SetShown(e ~= nil)
        if e then
            Put(r)
            local kill, fair = e.kind == "k", ns.Fair(e)
            r.mark:SetVertexColor(unpack(kill and C.steel or C.low))
            r.what:SetText(kill and "Killed" or "Died"); r.what:SetTextColor(unpack(kill and C.ink or C.muted))
            ns.SetIcon(r.icon, ns.ClassIcon(e.class))
            r.name:SetText(e.name or "Unknown player"); r.who:SetText(ns.Who(e)); r.who:SetTextColor(unpack(ns.Who(e) == "unknown" and C.low or C.dim))
            r.count:SetText(e.a .. " v " .. e.n)
            r.fair:SetText(FAIR[fair] or ""); r.fair:SetTextColor(unpack((fair == "more" or fair == "high") and C.accent or C.muted))
            r.where:SetText((e.zone or "") .. ", " .. Ago(ns.Now() - e.t))
            r.tip = ("%s, %s%s. In the fight: %d of your group with you included, at least %d enem%s seen%s"):format(e.name or "Unknown player", ns.Who(e), e.guild and " <" .. e.guild .. ">" or "",
                e.a, e.n, e.n > 1 and "ies" or "y", kill and not e.blow and ". Not your killing blow" or "")
        end
    end

    -- those who are ahead of you first, then the latest
    for name, v in pairs(log.foes) do foes[#foes + 1] = { name, v } end
    table.sort(foes, function(a, b)
        local x, q = a[2].d - a[2].k, b[2].d - b[2].k
        if x ~= q then return x > q end
        if a[2].t ~= b[2].t then return a[2].t > b[2].t end
        return a[1] < b[1]
    end)
    Head(w.t2, #foes > 0)
    for i, r in ipairs(w.foes) do
        local e = foes[i]
        r:SetShown(e ~= nil)
        if e then
            Put(r)
            local v = e[2]
            local who = ns.Who(v)
            ns.SetIcon(r.icon, ns.ClassIcon(v.class))
            r.name:SetText(e[1]); r.name:SetTextColor(unpack(v.d > v.k and C.accent or C.ink))
            r.who:SetText(who); r.who:SetTextColor(unpack(who == "unknown" and C.low or C.dim))
            local d, k = math.min(v.d, 12), math.min(v.k, 12)
            for j, p in ipairs(r.pips) do
                p:SetShown(j <= d + k)
                p:ClearAllPoints(); p:SetPoint("LEFT", 410 + (j - 1) * 11 + (j > d and d > 0 and 10 or 0), 0)
                local color = j <= d and C.low or C.steel
                p:SetVertexColor(color[1], color[2], color[3], 1)
            end
            r.where:SetText((v.zone or "") .. ", " .. Ago(ns.Now() - v.t))
            r.tip = ("%s, %s%s: killed you %d, you killed them %d"):format(e[1], who, v.guild and " <" .. v.guild .. ">" or "", v.d, v.k)
        end
    end
    local any = #zones > 0 or #foes > 0
    w.none:SetShown(not any); w.t1:SetShown(any)
    local r = ns.Char().rank
    local week = r and log.weeks[r.season.week]
    ns.Foot(any and "Light: your kills. Dark: your deaths. There may have been more enemies than those seen" or "Kills and deaths out of battlegrounds are written here, on this computer only",
        week and ("%d kills, %d deaths this week"):format(week.k, week.d) or "")
end
ns.AddPage("world", "World", { build = BuildWorld, draw = DrawWorld, empty = true })
