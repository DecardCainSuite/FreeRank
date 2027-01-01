-- FreeRank - Ladder: your characters, your guild and your group. Pin a player to keep them, cross them out, or clear the list.

local ADDON, ns = ...
local C = ns.C
local ROWS, ROW, TOP = 8, 38, 206
local FILTERS = { { "all", "All" }, { "guild", "Guild" }, { "group", "Group" }, { "kept", "Kept" }, { "removed", "Removed" } }
local l = { rows = {}, tabs = {}, filter = "all", off = nil, hover = nil }
local Draw, DrawRail, Row

local function Ago(p)
    if p.me == "you" then return "" end
    if not p.total then return "No points yet" end
    if p.me then return "Your character" end
    local sec = ns.Now() - p.t
    local age = sec < 3600 and "now" or sec < ns.DAY and math.floor(sec / 3600) .. " h" or math.floor(sec / ns.DAY) .. " d"
    return (p.from == "guild" and "Guild, " or p.from == "group" and "Group, " or "") .. age
end

-- ------------------------------------------------------------ what the mouse is on
-- A click redraws the list under the mouse: the explanation is asked again each time, from the row as it is now.
local function Explain() ns.Hint(l.on and l.on:IsVisible() and l.on.hint and l.on.hint(l.on) or nil) end
local function Hover(name) if l.hover ~= name then l.hover = name; DrawRail() end end
local function Enter(r)
    r.back:Show(); r.pin:SetAlpha(1); r.cross:SetAlpha(1)
    Hover(r.p and r.p.name)
end
local function Leave(r)
    if r:IsMouseOver() then return end
    r.back:Hide(); r.cross:SetAlpha(0); r.pin:SetAlpha(r.p and r.p.kept and 1 or 0)
    Hover(nil)
    if l.held and not l.box:IsMouseOver() then ns.Changed() end      -- the order waited for the mouse to leave
end
local function On(b, r, shade)
    b:SetScript("OnEnter", function(self) l.on = self; if shade then shade(C.ink) end; if r then Enter(r) end; Explain() end)
    b:SetScript("OnLeave", function(self) if l.on == self then l.on = nil end; if shade then shade(nil) end; if r then Leave(r) end; Explain() end)
end
local function IconButton(r, x, size, hint, click)
    local b = CreateFrame("Button", nil, r)
    b:SetSize(30, ROW - 2); b:SetPoint("RIGHT", x, 0)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(size, size); b.icon:SetPoint("CENTER")
    b.tint = C.muted
    b.icon:SetVertexColor(unpack(C.muted))
    b.hint = function() return r.p and hint(r.p) end
    On(b, r, function(c) b.icon:SetVertexColor(unpack(c or b.tint)) end)
    b:SetScript("OnClick", function() if r.p then click(r.p) end end)
    return b
end
local function TextButton(f, size, hint, click, r)
    local b = ns.Flat(f, "", size, click)
    b.tint, b.hint = C.dim, hint
    On(b, r, function(c) b.label:SetTextColor(unpack(c or b.tint)) end)
    function b:Say(text) self.label:SetText(text); self:SetSize(self.label:GetStringWidth() + 4, 32) end
    return b
end

-- ------------------------------------------------------------ parts
local function BuildRow(f, i)
    local r = CreateFrame("Frame", nil, f)
    r:SetSize(958, ROW); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
    local line = ns.Fill(r, C.line, 1, "BORDER"); line:SetPoint("TOPLEFT"); line:SetPoint("TOPRIGHT"); line:SetHeight(1)
    r.back = ns.Fill(r, C.ink, 0.04); r.back:SetPoint("TOPLEFT", 0, -1); r.back:SetPoint("BOTTOMRIGHT"); r.back:Hide()
    r.rank = ns.Badge(r, 24, 15); r.rank:SetPoint("LEFT")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(24, 24); r.icon:SetPoint("LEFT", 66, 0)
    r.name = ns.Text(r, 15, C.ink); r.name:SetPoint("LEFT", 100, 0); r.name:SetWidth(190)
    r.bar = ns.Bar(r, 6); r.bar:SetPoint("LEFT", 300, 0); r.bar:SetWidth(400)
    r.ago = ns.Text(r, 14, C.muted); r.ago:SetPoint("LEFT", 722, 0)
    r.num = ns.Text(r, 14, C.dim, "RIGHT"); r.num:SetPoint("RIGHT", -78, 0)
    r.pin = IconButton(r, -30, 17, function(p)
        if p.kept then return p.name .. " stays here whatever happens. Click to stop keeping them" end
        return "Keep " .. p.name .. " here, whatever happens"
    end, function(p) ns.KeepPlayer(p.name, not p.kept) end)
    r.cross = IconButton(r, 0, 13, function(p)
        if p.me then return "Hide " .. p.name .. " from the Ladder. Their matches are kept" end
        return "Remove " .. p.name .. ". They stay out, even when they share again"
    end, function(p) ns.RemovePlayer(p.name) end)
    r.cross.icon:SetTexture(ns.MEDIA .. "close")
    r.restore = TextButton(r, 14, function() return r.p and "Put " .. r.p.name .. " back on the Ladder" end, function() if r.p then ns.RestorePlayers({ r.p.name }) end end, r)
    r.restore.tint = C.ink; r.restore.label:SetTextColor(unpack(C.ink)); r.restore:Say("Restore"); r.restore:SetPoint("RIGHT")
    r.pin:SetAlpha(0); r.cross:SetAlpha(0)
    r:EnableMouse(true)
    r:SetScript("OnEnter", Enter); r:SetScript("OnLeave", Leave)
    return r
end
local function Scroll(to)
    local off = ns.Clamp(to, 0, math.max(0, (l.count or 0) - ROWS))
    if off ~= l.off then l.off = off; Draw() end
end
local function BuildScroll(f)
    local t = CreateFrame("Button", nil, f)
    l.thumb = t
    t:SetWidth(12)
    t.fill = ns.Fill(t, C.low, 1, "ARTWORK"); t.fill:SetPoint("TOPRIGHT"); t.fill:SetPoint("BOTTOMRIGHT"); t.fill:SetWidth(4)
    local function stop(self) self:SetScript("OnUpdate", nil) end
    t:SetScript("OnMouseDown", function(self)
        local _, y0 = GetCursorPosition()
        local from = l.off or 0
        self:SetScript("OnUpdate", function()
            local _, y = GetCursorPosition()
            local moved = (y0 - y) / self:GetEffectiveScale()
            Scroll(from + math.floor(moved / (ROWS * ROW) * l.count + 0.5))
        end)
    end)
    t:SetScript("OnMouseUp", stop); t:SetScript("OnHide", stop)
end
local function Build(f)
    l.rail = ns.Canvas(f)
    l.rail.f:SetPoint("TOPLEFT", 34, -10); l.rail.f:SetPoint("TOPRIGHT", -34, -10); l.rail.f:SetHeight(156)
    l.ruler = ns.Text(f, 14, C.ink); l.ruler:SetPoint("TOPLEFT"); l.ruler:Hide()
    -- the name of the player under the mouse, when the line has no room for it
    l.tag = CreateFrame("Frame", nil, l.rail.f); l.tag:SetHeight(19); l.tag:Hide()
    ns.Fill(l.tag, C.control):SetAllPoints()
    l.tag.text = ns.Text(l.tag, 14, C.ink, "CENTER"); l.tag.text:SetPoint("CENTER")

    for i, o in ipairs(FILTERS) do
        local t = TextButton(f, 15, nil, function() l.filter, l.off, l.held = o[1], 0, nil; ns.Changed() end)
        t.label:ClearAllPoints(); t.label:SetPoint("LEFT")
        t.num = ns.Text(t, 13, C.muted); t.num:SetPoint("LEFT", t.label, "RIGHT", 5, 0)
        t.mark = ns.Fill(t, C.accent, 1, "OVERLAY"); t.mark:SetHeight(2); t.mark:SetPoint("BOTTOMLEFT"); t.mark:SetPoint("BOTTOMRIGHT")
        t.label:SetText(o[2])
        if i == 1 then t:SetPoint("TOPLEFT", 20, -170) else t:SetPoint("LEFT", l.tabs[i - 1], "RIGHT", 22, 0) end
        l.tabs[i] = t
    end
    l.clear = TextButton(f, 15, function()
        if l.filter == "removed" then return "Put every removed player back on the Ladder" end
        return "Kept players and your characters stay. The others come back when they share again"
    end, function()
        if l.filter ~= "removed" then ns.ClearPlayers(l.filter) return end
        local names = {}
        for _, p in ipairs(select(2, ns.Ranking())) do names[#names + 1] = p.name end
        ns.RestorePlayers(names)
    end)
    l.clear:SetPoint("TOPRIGHT", -20, -170)
    l.undo = TextButton(f, 15, function() return "Undo: " .. (ns.LastChange() or "") end, function() ns.UndoChange() end)
    l.undo.tint = C.accent; l.undo.label:SetTextColor(unpack(C.accent)); l.undo:Say("Undo")
    l.said = ns.Text(f, 15, C.dim, "RIGHT"); l.said:SetPoint("RIGHT", l.undo, "LEFT", -8, 0)

    l.box = CreateFrame("Frame", nil, f)
    l.box:SetPoint("TOPLEFT", 20, -TOP); l.box:SetSize(976, ROWS * ROW)
    l.box:EnableMouseWheel(true)
    l.box:SetScript("OnMouseWheel", function(_, d) Scroll((l.off or 0) - d) end)
    for i = 1, ROWS do l.rows[i] = BuildRow(l.box, i) end
    BuildScroll(l.box)

    l.none = ns.Text(f, 16, C.dim, "CENTER"); l.none:SetPoint("TOP", 0, -TOP - 110)
    l.why = ns.Text(f, 14, C.muted, "CENTER"); l.why:SetPoint("TOP", l.none, "BOTTOM", 0, -8)
    l.share = TextButton(f, 16, function() return "Your rank points, class and side go to your guild and group, never in a battleground" end, function()
        ns.P().guild, ns.P().group = true, true
        ns.ShareRank(true); ns.Changed()
        if ns.hub and ns.hub.frame then ns.hub:Refresh() end
    end)
    l.share.tint = C.accent; l.share.label:SetTextColor(unpack(C.accent)); l.share:Say("Turn on sharing"); l.share:SetPoint("TOP", l.why, "BOTTOM", 0, -12)
    ns.window:HookScript("OnHide", function() ns.ForgetChanges() end)
end

-- ------------------------------------------------------------ the line of the season, with the names above it
local BASE = 104
local function Width(text) l.ruler:SetText(text); return l.ruler:GetStringWidth() + 12 end
local function Weight(p) return p.me == "you" and 0 or p.me and 1 or p.kept and 2 or 3 end
-- Each name goes on the lowest of three heights where it touches no other name and no stem. You, your characters and the
-- kept players choose first; the others without room keep a small line.
local function Place(list, W)
    local put, rest, names = {}, {}, {}
    for _, p in ipairs(list) do if p.total then names[#names + 1] = p end end
    table.sort(names, function(a, b)
        local x, y = Weight(a), Weight(b)
        if x ~= y then return x < y end
        if a.total ~= b.total then return a.total > b.total end
        return a.name < b.name
    end)
    for _, p in ipairs(names) do
        local x, half = p.total / ns.TOTAL[14] * W, Width(p.name) / 2
        local mid = ns.Clamp(x, half, W + 14 - half)
        local a, b, lane = mid - half, mid + half, nil
        for k = 1, 3 do
            local free = true
            for _, q in ipairs(put) do
                if q.lane == k and a < q.b and b > q.a or q.lane < k and x > q.a and x < q.b or q.lane > k and q.x > a and q.x < b then free = false; break end
            end
            if free then lane = k; break end
        end
        local o = { p = p, x = x, mid = mid, a = a, b = b, lane = lane }
        if lane then put[#put + 1] = o else rest[#rest + 1] = o end
    end
    return put, rest
end
ns.PlaceNames = Place
function DrawRail()
    local c, g = ns.Context(), l.rail
    if not c then return end
    g:Reset()
    local W, max, base = g.f:GetWidth(), ns.TOTAL[14], BASE
    g:Rect(0, base, W, 1, C.low)
    g:Rect(0, base - 2, c.rp / max * W, 5, C.steel, 1, "ARTWORK", 1)
    for r = 1, 14 do
        local x = ns.TOTAL[r] / max * W
        g:Rect(x, base + 4, 1, 5, C.low)
        if r == 1 or r == 14 or r % 2 == 0 then g:Text(x, base + 20, tostring(r), 13, r <= c.rank and C.ink or C.muted, "CENTER") end
    end
    local cx = c.cap / max * W
    g:Rect(cx, base - 14, 1, 29, C.muted)
    g:Text(cx, base + 38, "Weekly cap", 13, C.muted, "CENTER")
    local put, rest = Place((ns.Ranking()), W)
    for _, o in ipairs(put) do
        local y, me, on = base - 22 - (o.lane - 1) * 26, o.p.me == "you", o.p.name == l.hover
        g:Text(o.mid, y - 10, o.p.name, 14, me and C.accent or (on or o.p.me or o.p.kept) and C.ink or C.muted, "CENTER")
        g:Rect(o.x, y, 1, base - y, me and C.accent or on and C.ink or C.low)
    end
    l.tag:Hide()
    for _, o in ipairs(rest) do
        local on = o.p.name == l.hover
        g:Rect(o.x, on and 11 or base - 9, 1, on and base - 11 or 9, on and C.ink or C.low)
        if on then
            l.tag.text:SetText(o.p.name)
            l.tag:SetWidth(o.b - o.a); l.tag:ClearAllPoints(); l.tag:SetPoint("TOP", g.f, "TOPLEFT", o.mid, 8); l.tag:Show()
        end
    end
    g:Done()
end

-- ------------------------------------------------------------ the list
-- While the mouse is on the list nobody changes place, so that a click never takes the wrong player; newcomers wait at the end.
local function Hold(list)
    l.held = nil
    if l.order and l.box:IsMouseOver() then
        local before = {}
        for i, p in ipairs(list) do before[p.name] = l.order[p.name] or 1e6 + i end
        local moved = false
        for i = 2, #list do if before[list[i].name] < before[list[i - 1].name] then moved = true end end
        if moved then table.sort(list, function(a, b) return before[a.name] < before[b.name] end); l.held = true end
    end
    l.order = {}
    for i, p in ipairs(list) do l.order[p.name] = i end
end
function Row(r, p)
    r.p = p
    r:SetShown(p ~= nil)
    if not p then return end
    local over, gone = r:IsMouseOver(), p.removed
    r.rank:SetShown(p.total ~= nil)
    if p.total then r.rank:Set(ns.RankOf(p.total), p.me and C.ink or C.dim) end
    ns.SetIcon(r.icon, ns.ClassIcon(p.class))
    r.name:SetText(p.name); r.name:SetTextColor(unpack(p.me == "you" and C.accent or C.ink))
    r.bar.fill:SetVertexColor(unpack(p.me and C.steel or C.low)); r.bar:Set((p.total or 0) / ns.TOTAL[14])
    r.bar.fill:SetAlpha(not p.me and ns.Now() - p.t > 7 * ns.DAY and 0.45 or 1)
    r.ago:SetText(Ago(p))
    r.num:SetText(p.total and ns.Num(p.total) or "")
    r.back:SetShown(over)
    r.restore:SetShown(gone)
    r.pin:SetShown(not gone and not p.me); r.pin:SetAlpha((over or p.kept) and 1 or 0)
    r.pin.icon:SetTexture(ns.MEDIA .. (p.kept and "pinned" or "pin"))
    r.pin.tint = p.kept and C.steel or C.muted
    r.pin.icon:SetVertexColor(unpack(l.on == r.pin and C.ink or r.pin.tint))
    r.cross:SetShown(not gone and p.me ~= "you" and not p.kept); r.cross:SetAlpha(over and 1 or 0)
    if over then l.hover = p.name end
end
function Draw()
    local c = ns.Context()
    if not c or not l.box then return end
    local o = ns.P()
    local sharing = o.guild or o.group
    local on, off = ns.Ranking()
    if l.filter == "removed" and #off == 0 then l.filter = "all" end
    local count = { all = 0, guild = 0, group = 0, kept = 0, removed = #off }
    local list = l.filter == "removed" and off or {}
    for _, p in ipairs(on) do
        local you = p.me == "you"
        for _, f in ipairs({ "all", "guild", "group", "kept" }) do if not you and ns.InFilter(p, f) then count[f] = count[f] + 1 end end
        if l.filter ~= "removed" and (you or ns.InFilter(p, l.filter)) then list[#list + 1] = p end
    end
    Hold(list)
    for i, t in ipairs(l.tabs) do
        local key = FILTERS[i][1]
        local this = key == l.filter
        t.tint = this and C.ink or C.dim
        t.label:SetTextColor(unpack((this or l.on == t) and C.ink or C.dim))
        t.num:SetText(count[key]); t.mark:SetShown(this)
        t:SetSize(t.label:GetStringWidth() + 5 + t.num:GetStringWidth(), 32)
        t:SetShown(key ~= "removed" or #off > 0)
    end
    local n = l.filter == "removed" and 0 or l.filter == "kept" and 0 or #ns.Clearable(l.filter)
    l.clear:Say(l.filter == "removed" and "Restore all" or n > 0 and "Clear " .. ns.Players(n) or "")
    l.clear:SetShown(l.filter == "removed" or n > 0)
    local last = ns.LastChange()
    l.undo:SetShown(last ~= nil); l.said:SetShown(last ~= nil); l.said:SetText(last or "")
    l.undo:ClearAllPoints()
    if l.clear:IsShown() then l.undo:SetPoint("RIGHT", l.clear, "LEFT", -20, 0) else l.undo:SetPoint("TOPRIGHT", -20, -170) end

    l.count = #list
    if not l.off then                                     -- just opened: on your own line
        l.off = 0
        for i, p in ipairs(list) do if p.me == "you" then l.off = i - ROWS / 2 end end
    end
    l.off = ns.Clamp(l.off, 0, math.max(0, #list - ROWS))
    l.hover = nil
    for i, r in ipairs(l.rows) do Row(r, list[l.off + i]) end
    l.thumb:SetShown(#list > ROWS)
    if #list > ROWS then
        local h = ROWS * ROW
        l.thumb:SetHeight(h * ROWS / #list)
        l.thumb:ClearAllPoints(); l.thumb:SetPoint("TOPRIGHT", 0, -h * l.off / #list)
    end
    local alone = l.filter ~= "removed" and #list < 2
    l.none:SetShown(alone); l.why:SetShown(alone); l.share:SetShown(alone and not sharing)
    if alone then
        l.none:SetText(not sharing and "Sharing with the guild and the group is turned off" or l.filter == "kept" and "Nobody kept yet"
            or l.filter == "all" and "Nobody here yet" or "Nobody from your " .. l.filter .. " yet")
        l.why:SetText(not sharing and "Turn it on to see who stands where" or l.filter == "kept" and "Pin a player to keep them whatever happens"
            or "Players who use FreeRank appear once they are in your guild or group")
    end
    DrawRail()
    ns.Foot(l.filter == "removed" and "Removed players stay out, even when they share again"
        or sharing and "Players of your " .. (o.guild and o.group and "guild and group" or o.guild and "guild" or "group") .. " who share with FreeRank"
        or "Sharing is turned off: only your characters and kept players", "Week " .. c.season.week .. " of the season")
    if l.on then
        if not l.on:IsVisible() then l.on = nil end
        Explain()
    end
end
ns.ladder = l                                            -- for the tests
ns.AddPage("ladder", "Ladder", { build = Build, draw = Draw, open = function()
    l.filter, l.off, l.order = "all", nil, nil
    Draw()
    ns.AskRanks()
end })
