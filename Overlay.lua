-- FreeRank - what shows out of the window: the compact bar, short alerts, the summary after a battleground,
-- and a button on the game's own PvP page.

local ADDON, ns = ...
local C = ns.C

-- a small dark panel that can be moved and remembers its place (the profile's pos[key])
function ns.Panel(name, key, w, h, point, x, y)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(w, h)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    ns.Fill(f, C.bg, 0.92):SetAllPoints()
    ns.Border(f, C.line)
    function f:Place()
        local pos = ns.P().pos[key]
        self:ClearAllPoints()
        if pos then self:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3]) else self:SetPoint(point, UIParent, point, x, y) end
    end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if not ns.P().locked then self.moved = true; self:StartMoving() end end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, _, px, py = self:GetPoint(1)
        ns.P().pos[key] = { p, px, py }
        C_Timer.After(0, function() self.moved = nil end)
    end)
    f:Place()
    f:Hide()
    return f
end

-- ------------------------------------------------------------ compact bar
local bar
local function BuildBar()
    bar = ns.Panel("FreeRankBar", "bar", 320, 34, "TOP", 0, -8)
    bar.now = ns.Badge(bar, 20, 14); bar.now:SetPoint("LEFT", 10, 0)
    bar.fill = ns.Bar(bar, 4); bar.fill:SetPoint("LEFT", 58, 0); bar.fill:SetWidth(70)
    bar.n = ns.Text(bar, 15, C.ink); bar.n:SetPoint("LEFT", bar.fill, "RIGHT", 12, 0)
    bar.to = ns.Text(bar, 13, C.muted); bar.to:SetPoint("LEFT", bar.n, "RIGHT", 5, 0); bar.to:SetText("to")
    bar.goal = ns.Badge(bar, 20, 14); bar.goal:SetPoint("LEFT", bar.to, "RIGHT", 6, 0)
    bar.left = ns.Text(bar, 13, C.muted, "RIGHT"); bar.left:SetPoint("RIGHT", -10, 0)
    bar.map = bar:CreateTexture(nil, "ARTWORK"); bar.map:SetSize(20, 20); bar.map:SetPoint("RIGHT", bar.left, "LEFT", -6, 0)
    bar:SetScript("OnMouseUp", function(self, button) if not self.moved and button == "LeftButton" then ns.Toggle() end end)
    bar:SetScript("OnEnter", function(self)
        local c = ns.Context()
        if not c then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(ns.RankTitle(c.rank), 1, 1, 1)
        GameTooltip:AddDoubleLine("Rank " .. math.min(14, c.rank + 1), ns.Num(c.pts) .. " / " .. ns.Num(c.need), 0.66, 0.68, 0.72, 1, 1, 1)
        GameTooltip:AddDoubleLine("Left this week", ns.Num(c.room), 0.66, 0.68, 0.72, 1, 1, 1)
        ns.SessionTip()
        if not c.plan.stuck and c.rank < 14 then GameTooltip:AddDoubleLine("Rank " .. c.target, ns.Day(c.plan.t), 0.66, 0.68, 0.72, 1, 1, 1) end
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
function ns.BarFrame() if not bar then BuildBar() end return bar end
local function DrawBar()
    local on = ns.P().bar and ns.ready and not (ns.CurrentMap() and ns.P().battle)
    local c = on and ns.Context()
    if not c then if bar then bar:Hide() end return end
    if not bar then BuildBar() end
    bar:Place()
    bar.now:Set(c.rank)
    bar.fill:Set(c.need > 0 and c.pts / c.need or 1)
    bar.n:SetText(c.rank >= 14 and "Rank 14" or c.plan.stuck and "?" or ns.Num(c.plan.n))
    bar.to:SetShown(c.rank < 14); bar.goal:SetShown(c.rank < 14)
    bar.goal:Set(c.target, C.accent)
    local key, ends = ns.Cta()
    ns.SetIcon(bar.map, ns.MapIcon(key))
    bar.left:SetText(ns.Span(ends - c.now))
    bar:SetWidth(math.max(240, 58 + 70 + 12 + bar.n:GetStringWidth() + 5 + 14 + 6 + bar.goal:GetWidth() + 24 + 20 + 6 + bar.left:GetStringWidth() + 10))
    bar:Show()
end
ns.OnChange(DrawBar)
C_Timer.NewTicker(60, function() if ns.ready then ns.Safe("bar", DrawBar) end end)

-- ------------------------------------------------------------ short alerts, one after the other
local toast, queue = nil, {}
local function NextToast()
    local t = table.remove(queue, 1)
    if not t then toast:Hide(); toast.busy = nil return end
    toast.busy = true
    ns.SetIcon(toast.icon, t[1])
    toast.title:SetText(t[2]); toast.text:SetText(t[3] or "")
    toast:SetWidth(math.max(240, 62 + math.max(toast.title:GetStringWidth(), toast.text:GetStringWidth()) + 18))
    local born, life = GetTime(), t[4] and 4 or 7
    toast:SetAlpha(0); toast:Show()
    toast:SetScript("OnUpdate", function(self)
        local e = GetTime() - born
        self:SetAlpha(ns.Clamp(math.min(e / 0.25, (life - e) / 0.6), 0, 1))
        if e >= life then self:SetScript("OnUpdate", nil); NextToast() end
    end)
end
function ns.Toast(icon, title, text, short)
    if not toast then
        toast = ns.Panel("FreeRankToast", "toast", 300, 54, "TOP", 0, -150)
        toast:SetFrameStrata("HIGH")
        toast.icon = toast:CreateTexture(nil, "ARTWORK"); toast.icon:SetSize(34, 34); toast.icon:SetPoint("LEFT", 12, 0)
        toast.title = ns.Text(toast, 16, C.ink); toast.title:SetPoint("LEFT", 58, 9)
        toast.text = ns.Text(toast, 13, C.muted); toast.text:SetPoint("LEFT", 58, -10)
        local mark = ns.Fill(toast, C.accent, 1, "OVERLAY"); mark:SetPoint("TOPLEFT"); mark:SetPoint("BOTTOMLEFT"); mark:SetWidth(2)
    end
    if #queue < 6 then queue[#queue + 1] = { icon, title, text, short } end
    if not toast.busy then NextToast() end
end

-- ------------------------------------------------------------ after a battleground
local card
local RESULT = { win = "Won", loss = "Lost", draw = "Draw" }
local function FillCard(m)
    local c = ns.Context()
    ns.SetIcon(card.map, ns.MapIcon(m.map))
    card.result:SetText(RESULT[m.res] or m.res)
    card.time:SetText(math.floor((m.dur or 0) / 60 + 0.5) .. " min")
    card.gain:SetText(m.rp and "+" .. ns.Num(m.rp) or "?")
    card.gain:SetTextColor(unpack((m.rp or 0) > 0 and C.ink or C.muted))
    card.honor:SetTexture(ns.HonorIcon()); card.honorN:SetText(ns.Num(m.honor or 0))
    ns.SetIcon(card.mark, "Interface\\Icons\\" .. ns.MARK_ICONS[m.map]); card.markN:SetText(m.marks or 0)
    card.kd:SetText(m.k and (m.k .. " kills, " .. (m.d or 0) .. " deaths") or "")
    if c then
        card.now:Set(c.rank); card.goal:Set(math.min(14, c.rank + 1), C.muted, 0.6)
        local gain = math.min(m.rp or 0, c.pts)
        card.bar:Set(c.need > 0 and (c.pts - gain) / c.need or 1, c.need > 0 and gain / c.need or 0)
        card.left:SetText(m.capped and "Weekly cap reached" or c.rank < 14 and not c.plan.stuck and (ns.Num(c.plan.n) .. " to Rank " .. c.target) or "")
    end
end
function ns.ShowCard(m)
    if not card then
        card = ns.Panel("FreeRankCard", "card", 380, 116, "TOP", 0, -220)
        card:SetFrameStrata("HIGH")
        card.map = card:CreateTexture(nil, "ARTWORK"); card.map:SetSize(26, 26); card.map:SetPoint("LEFT", card, "TOPLEFT", 16, -28)
        card.result = ns.Text(card, 18, C.ink); card.result:SetPoint("LEFT", card.map, "RIGHT", 10, 0)
        card.time = ns.Text(card, 13, C.muted); card.time:SetPoint("LEFT", card.result, "RIGHT", 10, 0)
        card.gain = ns.Text(card, 28, C.ink, "RIGHT"); card.gain:SetPoint("RIGHT", card, "TOPRIGHT", -16, -28)
        card.now = ns.Badge(card, 22, 15); card.now:SetPoint("LEFT", card, "TOPLEFT", 16, -62)
        card.goal = ns.Badge(card, 22, 15); card.goal:SetPoint("RIGHT", card, "TOPRIGHT", -16, -62)
        card.bar = ns.Bar(card, 8); card.bar:SetPoint("LEFT", card.now, "RIGHT", 12, 0); card.bar:SetPoint("RIGHT", card.goal, "LEFT", -12, 0)
        card.honor = card:CreateTexture(nil, "ARTWORK"); card.honor:SetSize(18, 18); card.honor:SetPoint("LEFT", card, "TOPLEFT", 16, -94)
        card.honorN = ns.Text(card, 14, C.dim); card.honorN:SetPoint("LEFT", card.honor, "RIGHT", 5, 0)
        card.mark = card:CreateTexture(nil, "ARTWORK"); card.mark:SetSize(18, 18); card.mark:SetPoint("LEFT", card.honorN, "RIGHT", 14, 0)
        card.markN = ns.Text(card, 14, C.dim); card.markN:SetPoint("LEFT", card.mark, "RIGHT", 5, 0)
        card.kd = ns.Text(card, 13, C.muted); card.kd:SetPoint("LEFT", card.markN, "RIGHT", 14, 0)
        card.left = ns.Text(card, 14, C.muted, "RIGHT"); card.left:SetPoint("RIGHT", card, "TOPRIGHT", -16, -94)
        card:SetScript("OnMouseUp", function(self) if not self.moved then self:Hide() end end)
    end
    ns.cardOf = m
    ns.context = nil
    FillCard(m)
    card:SetAlpha(1); card:Show()
    local gone = GetTime() + 14
    card:SetScript("OnUpdate", function(self)
        local left = gone - GetTime()
        if self:IsMouseOver() then gone = math.max(gone, GetTime() + 2) end
        self:SetAlpha(ns.Clamp(left / 0.8, 0, 1))
        if left <= 0 then self:Hide() end
    end)
end
function ns.CardChanged(m) if card and card:IsShown() and ns.cardOf == m then ns.context = nil; FillCard(m) end end

-- ------------------------------------------------------------ the game's PvP page (Blizzard's PVPRankFrame)
-- Your honorable kills under your rank points, laid out like the game's inspect page (Blizzard's InspectPVPFrame).
-- -> lifetime, today; nil for what the game does not answer. A ranked character with no kill at all is no answer either.
function ns.Kills()
    local life = ns.Call(GetPVPLifetimeStats)
    local today = ns.Call(GetPVPSessionStats)
    if type(life) ~= "number" then return nil end
    if type(today) ~= "number" or today > life then today = nil end
    if life == 0 then local r = ns.ReadRank(); if (today or 0) > 0 or not r or r.total > 0 then return nil end end
    return life, today
end
local kills
local function Kills()
    local host = _G.PVPRankFrame
    local above = host and host.MainInfoFrame and host.MainInfoFrame.CurrentRankProgressField
    if not above then return end
    if not kills then
        kills = CreateFrame("Frame", nil, host)
        kills:SetAllPoints(host)
        for i, key in ipairs({ "title", "life", "today" }) do
            local fs = kills:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            fs:SetJustifyH("CENTER")
            fs:SetPoint("TOP", above, "BOTTOM", 0, i == 1 and -8 or -6)
            kills[key], above = fs, fs
        end
        kills.title:SetText(HONORABLE_KILLS or "Honorable Kills")
        ns.killLines = kills
    end
    local life, today
    if ns.P().pvpButton then life, today = ns.Kills() end
    kills:SetShown(life ~= nil)
    if not life then return end
    kills.life:SetText(("%s: %d"):format(HONOR_LIFETIME or "Lifetime", life))
    kills.today:SetText(today and ("%s: %d"):format(HONOR_TODAY or "Today", today) or "")
end
local function KillsChanged() if ns.ready and _G.PVPRankFrame and PVPRankFrame:IsVisible() then Kills() end end
ns.On("PLAYER_PVP_KILLS_CHANGED", KillsChanged)
ns.On("CHAT_MSG_COMBAT_HONOR_GAIN", function() C_Timer.After(1, function() ns.Safe("kills", KillsChanged) end) end)

local link
local function Link()
    local host = _G.PVPRankFrame
    if not host then return end
    if not link then
        link = ns.kit:Button(host, "", 210, false, function() ns.Toggle("plan") end)
        link:SetPoint("BOTTOM", _G.CharacterFrameLeftPaneHost or host, "BOTTOM", 0, 14)
        host:HookScript("OnShow", function() ns.Changed() end)
    end
    link:SetShown(ns.P().pvpButton)
    local c = ns.Context()
    link.label:SetText(c and c.rank < 14 and not c.plan.stuck and (ns.Num(c.plan.n) .. " battlegrounds to Rank " .. c.target) or "FreeRank")
end
ns.OnChange(function() if ns.ready then Link(); Kills() end end)
