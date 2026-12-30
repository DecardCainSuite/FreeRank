-- FreeRank - the battleground window: quick calls, score, points of the map, captures, flag, resurrection wave.
-- The calls are the game's secure buttons (only a click can talk in a battleground), so they stand on an anchor that is moved,
-- scaled and shown out of combat only; the timers hang under that anchor and change freely.

local ADDON, ns = ...
local C = ns.C
local W, PAD, CALLH = 380, 12, 30
local root, f, icon, calls, ui = nil, nil, nil, {}, { points = {}, rows = {} }

ns.CALLS = { a = "Inc, Inc 3+, Help, Safe", v = "Inc, Help, Towers, Pull", d = "Inc, Help, Flag up, Hold 3", w = "EFC tunnel, EFC ramp, Inc, Flag up" }

-- ------------------------------------------------------------ quick calls
local PLACED = { inc = true, help = true, safe = true, clear = true }     -- calls that say where you are
local function Place()
    local sub = ns.Call(GetSubZoneText)
    return type(sub) == "string" and sub ~= "" and sub or nil
end
-- the text is written in the button out of combat; the place is the one where the fight started
local function SyncCalls()
    if not root or InCombatLockdown() then return end
    local key = ns.demo and "a" or ns.CurrentMap()
    local on = key and ns.P().battle and ns.P().calls
    local list = {}
    if on then
        for text in ((ns.P().callText[key] or "") ~= "" and ns.P().callText[key] or ns.CALLS[key]):gmatch("[^,]+") do
            text = text:gsub("^%s+", ""):gsub("%s+$", "")
            if text ~= "" and #list < 6 then list[#list + 1] = text end
        end
    end
    local place = Place()
    local w = (W - (math.max(1, #list) - 1) * 4) / math.max(1, #list)
    for i, b in ipairs(calls) do
        local text = list[i]
        b:SetShown(text ~= nil)
        if text then
            local word = text:lower():match("^%a+")
            local say = place and PLACED[word] and (text .. " " .. place) or text
            b.say = say
            b.label:SetText(text)
            b:SetSize(w, CALLH)
            b:ClearAllPoints(); b:SetPoint("TOPLEFT", root, "TOPLEFT", (i - 1) * (w + 4), 0)
            b:SetAttribute("type1", "macro")
            b:SetAttribute("macrotext1", (ns.demo and not ns.CurrentMap() and "/s " or "/i ") .. say:sub(1, 200))
        end
    end
    root.n = #list
    root:SetScale(ns.P().scale)
end

local function Build()
    root = CreateFrame("Frame", "FreeRankBattleAnchor", UIParent)
    root:SetSize(W, CALLH)
    root:SetMovable(true); root:SetClampedToScreen(true)
    root:SetFrameStrata("MEDIUM")
    local pos = ns.P().pos.battle
    if pos then root:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3]) else root:SetPoint("RIGHT", UIParent, "RIGHT", -60, 160) end
    for i = 1, 6 do
        local b = CreateFrame("Button", "FreeRankCall" .. i, root, "SecureActionButtonTemplate")
        b:RegisterForClicks("AnyUp", "AnyDown")
        b.back = ns.Fill(b, C.bg, 0.92); b.back:SetAllPoints()
        ns.Border(b, C.line)
        b.label = ns.Text(b, 14, C.dim); b.label:SetPoint("CENTER")
        b:HookScript("OnEnter", function(self)
            self.label:SetTextColor(unpack(C.ink))
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(self.say or "", 1, 1, 1); GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function(self) self.label:SetTextColor(unpack(C.dim)); GameTooltip:Hide() end)
        b:Hide()
        calls[i] = b
    end

    -- the way to the plan and the options from any battleground: an ordinary button beside the window, there even when the
    -- window is empty or turned off, and usable during a fight
    icon = CreateFrame("Button", "FreeRankBattleIcon", UIParent)
    icon:SetSize(CALLH, CALLH)
    icon:SetFrameStrata("MEDIUM")
    ns.Fill(icon, C.bg, 0.92):SetAllPoints()
    ns.Border(icon, C.line)
    icon.logo = icon:CreateTexture(nil, "ARTWORK"); icon.logo:SetTexture(ns.MEDIA .. "icon"); icon.logo:SetSize(20, 20); icon.logo:SetPoint("CENTER")
    icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    icon:SetScript("OnClick", function(_, button) GameTooltip:Hide(); if button == "RightButton" then ns.ToggleOptions() else ns.Toggle() end end)
    icon:SetScript("OnEnter", function(self)
        ns.kit:BorderColor(self, C.low[1], C.low[2], C.low[3], 1)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("FreeRank", 1, 1, 1)
        local got, hour = ns.SessionHonor()
        if got then GameTooltip:AddDoubleLine("Honor this session", ns.Num(got) .. (hour and ", " .. ns.Num(hour) .. " an hour" or ""), 0.66, 0.68, 0.72, 1, 1, 1) end
        GameTooltip:AddDoubleLine("Left-click", "plan", 0.66, 0.68, 0.72, 1, 1, 1)
        GameTooltip:AddDoubleLine("Right-click", "options", 0.66, 0.68, 0.72, 1, 1, 1)
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function(self) ns.kit:BorderColor(self, C.line[1], C.line[2], C.line[3], 1); GameTooltip:Hide() end)
    icon:RegisterForDrag("LeftButton")
    icon:Hide()

    f = CreateFrame("Frame", "FreeRankBattle", UIParent)
    f:SetWidth(W)
    f:SetFrameStrata("MEDIUM")
    ns.Fill(f, C.bg, 0.92):SetAllPoints()
    ns.Border(f, C.line)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    local function Start() if not ns.P().locked and not InCombatLockdown() then root:StartMoving(); f.moving = true end end
    local function Stop()
        if not f.moving then return end
        f.moving = nil
        root:StopMovingOrSizing()
        local p, _, _, x, y = root:GetPoint(1)
        ns.P().pos.battle = { p, x, y }
        ns.PlaceBattleIcon()
    end
    for _, o in ipairs({ f, icon }) do o:SetScript("OnDragStart", Start); o:SetScript("OnDragStop", Stop) end

    ui.mine = ns.Text(f, 22, C.ink); ui.theirs = ns.Text(f, 22, C.muted, "RIGHT")
    ui.note = ns.Text(f, 14, C.muted, "CENTER")
    ui.pm = ns.Text(f, 12, C.muted); ui.pt = ns.Text(f, 12, C.muted, "RIGHT"); ui.pf = ns.Text(f, 12, C.dim, "CENTER")
    ui.sa = ns.Fill(f, C.H, 1, "ARTWORK"); ui.sa:SetHeight(6)
    ui.sb = ns.Fill(f, C.A, 1, "ARTWORK"); ui.sb:SetHeight(6)
    ui.release = CreateFrame("Button", nil, f)
    ui.release:SetHeight(32)
    ui.release.back = ns.Fill(ui.release, C.control); ui.release.back:SetAllPoints()
    ui.release.label = ns.Text(ui.release, 15, C.ink); ui.release.label:SetPoint("CENTER")
    ui.release:SetScript("OnClick", function() RepopMe() end)       -- the click itself, nothing in between
    f:Hide()
    local wait = 0
    f:SetScript("OnUpdate", function(_, dt) wait = wait + dt; if wait >= 0.1 then wait = 0; ns.DrawBattle() end end)
end

local function Point(i)
    local p = ui.points[i]
    if not p then
        p = { icon = f:CreateTexture(nil, "ARTWORK"), text = ns.Text(f, 12, C.muted, "CENTER") }
        ui.points[i] = p
    end
    p.icon:Show(); p.text:Show()
    return p
end
local function Row(i)
    local r = ui.rows[i]
    if not r then
        r = { icon = f:CreateTexture(nil, "ARTWORK"), name = ns.Text(f, 14, C.dim), back = ns.Fill(f, C.control, 1, "ARTWORK", -1), fill = ns.Fill(f, C.steel, 1, "ARTWORK"),
              mark = ns.Fill(f, C.ink, 1, "OVERLAY"), time = ns.Text(f, 17, C.ink, "RIGHT"), note = ns.Text(f, 12, C.muted, "RIGHT"), line = ns.Fill(f, C.line, 1, "BORDER") }
        r.name:SetWidth(104)
        ui.rows[i] = r
    end
    for _, o in pairs(r) do o:Show() end
    return r
end
local BARX, BARW = PAD + 134, 92
-- o = { icon function, name, left, total, color, mark, note, hot, tilde, big }
local function DrawRow(i, y, o)
    local r, h = Row(i), o.big and 46 or 32
    local mid = -(y + h / 2)
    r.line:ClearAllPoints(); r.line:SetPoint("TOPLEFT", PAD, -y); r.line:SetPoint("TOPRIGHT", -PAD, -y); r.line:SetHeight(1)
    r.icon:SetSize(22, 22); r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", f, "TOPLEFT", PAD, mid)
    o.icon(r.icon)
    r.name:ClearAllPoints(); r.name:SetPoint("LEFT", f, "TOPLEFT", PAD + 28, mid); r.name:SetText(o.name)
    r.back:ClearAllPoints(); r.back:SetPoint("LEFT", f, "TOPLEFT", BARX, mid); r.back:SetSize(BARW, 8)
    local share = o.left and ns.Clamp(o.left / o.total, 0, 1) or 0
    r.fill:ClearAllPoints(); r.fill:SetPoint("LEFT", f, "TOPLEFT", BARX, mid); r.fill:SetSize(math.max(0.01, BARW * share), 8)
    r.fill:SetShown(share > 0)
    r.fill:SetVertexColor(o.color[1], o.color[2], o.color[3], o.tilde and 0.55 or 1)
    r.mark:SetShown(o.mark ~= nil)
    if o.mark then r.mark:ClearAllPoints(); r.mark:SetPoint("CENTER", f, "TOPLEFT", BARX + BARW * ns.Clamp(o.mark / o.total, 0, 1), mid); r.mark:SetSize(1, 16) end
    LibStub("LibFreeUI-1.0").SetFont(r.time, o.big and 24 or 17)
    r.time:ClearAllPoints(); r.time:SetPoint("RIGHT", f, "TOPLEFT", BARX + BARW + 58, mid)
    r.time:SetText(o.left and (o.tilde or "") .. ns.Clock(o.left) or "?")
    r.time:SetTextColor(unpack(o.left and C.ink or C.muted))
    r.note:ClearAllPoints(); r.note:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, mid)
    r.note:SetText(o.note or ""); r.note:SetTextColor(unpack(o.hot and C.accent or C.muted))
    return y + h
end
local function Rez(t) ns.SetIcon(t, "Interface\\Icons\\Spell_Holy_Resurrection") end

-- right of the window, or left of it when the screen ends there
function ns.PlaceBattleIcon()
    if not icon then return end
    icon:SetShown(ns.P().battleIcon and (ns.demo ~= nil or ns.CurrentMap() ~= nil))
    icon:SetScale(ns.P().scale)
    icon:ClearAllPoints()
    local right, scale = root:GetRight(), root:GetScale()
    if right and (right + 4 + CALLH) * scale > UIParent:GetWidth() then icon:SetPoint("TOPRIGHT", root, "TOPLEFT", -4, 0)
    else icon:SetPoint("TOPLEFT", root, "TOPRIGHT", 4, 0) end
end

function ns.DrawBattle()
    local m = ns.P().battle and ns.BattleModel()
    if not m then if f then f:Hide() end return end
    f:SetScale(ns.P().scale)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", root, "TOPLEFT", 0, (root.n or 0) > 0 and -(CALLH + 4) or 0)
    local y = PAD

    local s = m.score
    for _, o in ipairs({ ui.mine, ui.theirs, ui.note, ui.sa, ui.sb }) do o:SetShown(s ~= nil) end
    if s then
        local mine, theirs = m.side == "A" and s.a or s.h, m.side == "A" and s.h or s.a
        local foe = m.side == "A" and "H" or "A"
        ui.mine:ClearAllPoints(); ui.mine:SetPoint("LEFT", f, "TOPLEFT", PAD, -(y + 10)); ui.mine:SetText(ns.Num(mine))
        ui.theirs:ClearAllPoints(); ui.theirs:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, -(y + 10)); ui.theirs:SetText(ns.Num(theirs))
        ui.note:ClearAllPoints(); ui.note:SetPoint("CENTER", f, "TOP", 0, -(y + 10))
        local text = mine > theirs and "ahead" or mine < theirs and "behind" or "even"
        if m.map == "w" then text = "flags, first to 3"
        elseif s.ends then text = (s.who == m.side and "winning in " or "losing in ") .. (s.sure and "" or "~") .. ns.Clock(s.ends) end
        ui.note:SetText(text)
        local full, sum = W - 2 * PAD, mine + theirs
        local a = sum > 0 and mine / sum or 0.5
        ui.sa:ClearAllPoints(); ui.sa:SetPoint("TOPLEFT", PAD, -(y + 26)); ui.sa:SetWidth(math.max(0.01, a * full - 1)); ui.sa:SetVertexColor(unpack(C[m.side]))
        ui.sb:ClearAllPoints(); ui.sb:SetPoint("TOPRIGHT", -PAD, -(y + 26)); ui.sb:SetWidth(math.max(0.01, (1 - a) * full - 1)); ui.sb:SetVertexColor(unpack(C[foe]))
        y = y + 42
        -- bases held and points a minute of each side; what a flag gives with yours, once it was measured
        if s.held then
            local function say(side)
                local n = s.held[side]
                return n .. (n == 1 and " base" or " bases") .. (n > 0 and ", " .. (s.sure and "" or "~") .. ns.Num(s.pace[side] * 60) .. " a min" or "")
            end
            ui.pm:ClearAllPoints(); ui.pm:SetPoint("LEFT", f, "TOPLEFT", PAD, -(y - 2)); ui.pm:SetText(say(m.side))
            ui.pt:ClearAllPoints(); ui.pt:SetPoint("RIGHT", f, "TOPRIGHT", -PAD, -(y - 2)); ui.pt:SetText(say(foe))
            ui.pf:ClearAllPoints(); ui.pf:SetPoint("CENTER", f, "TOP", 0, -(y - 2)); ui.pf:SetText(s.flag and "flag +" .. ns.Num(s.flag) or "")
            y = y + 16
        end
    end
    for _, o in ipairs({ ui.pm, ui.pt, ui.pf }) do o:SetShown(s ~= nil and s.held ~= nil) end

    -- the points of the map; a countdown replaces the name while one is being taken
    local n = 0
    if ns.P().captures and #m.points > 0 then
        local groups, many = {}, #m.points > 7
        if many then
            local tw, gy = {}, {}
            for _, p in ipairs(m.points) do table.insert(p.kind == "tower" and tw or gy, p) end
            groups = { tw, gy }
        else groups = { m.points } end
        for _, list in ipairs(groups) do
            local cell, size = (W - 2 * PAD) / math.max(1, #list), many and 22 or 28
            local timed = false
            for i, p in ipairs(list) do
                n = n + 1
                local o, x = Point(n), PAD + (i - 0.5) * cell
                o.icon:SetSize(size, size); o.icon:ClearAllPoints(); o.icon:SetPoint("CENTER", f, "TOPLEFT", x, -(y + size / 2))
                ns.SetPoi(o.icon, p.texture)
                local c = p.name and m.caps[p.name]
                local left = c and (c.ends or c.latest) and (c.ends or c.latest) - GetTime()
                o.text:ClearAllPoints(); o.text:SetPoint("CENTER", f, "TOPLEFT", x, -(y + size + 9))
                o.text:SetText(left and left > 0 and (c.ends and "" or "<") .. ns.Clock(left) or many and "" or p.label)
                o.text:SetTextColor(unpack(left and left > 0 and C.ink or C.muted))
                timed = timed or (left and left > 0)
            end
            y = y + size + ((not many or timed) and 22 or 6)
        end
        y = y + 2
    end
    for i = n + 1, #ui.points do ui.points[i].icon:Hide(); ui.points[i].text:Hide() end

    local k = 0
    for _, r in ipairs(m.rows) do
        k = k + 1
        if r.kind == "capture" then
            local late = r.left <= ns.RECAP
            y = DrawRow(k, y, { icon = function(t) ns.SetPoi(t, r.texture) end, name = r.name, left = r.left, total = r.total, color = C[r.side],
                mark = r.theirs and not r.unsure and ns.RECAP or nil, tilde = r.unsure and "<" or nil,
                -- already running when you came in: the time shown is the latest it can end, no more is known
                note = r.unsure and "or sooner" or r.theirs and (late and "too late" or ns.Clock(r.left - ns.RECAP) .. " to recap") or "hold",
                hot = r.theirs and not r.unsure and not late and r.left < 25 })
        else
            y = DrawRow(k, y, { icon = function(t) ns.SetIcon(t, "Interface\\Icons\\INV_BannerPVP_0" .. (m.side == "H" and 1 or 2)) end, name = r.name, left = r.left, total = r.total,
                color = C.steel, mark = r.early > 0 and r.early or nil, tilde = "~", note = r.soon and "any moment" or "" })
        end
    end
    local w = m.wave
    local down = m.dead and not m.ghost
    if w then
        k = k + 1
        local now = down and w.left and w.left < 8
        y = DrawRow(k, y, { icon = Rez, name = w.name, left = w.left, total = w.total, color = C.steel, tilde = w.left and not w.exact and "~" or nil, big = m.dead,
            note = not w.left and "first death" or m.ghost and "you revive" or now and "release now" or "next wave", hot = now })
    end
    for i = k + 1, #ui.rows do for _, o in pairs(ui.rows[i]) do o:Hide() end end
    local ask = down and ns.P().release
    ui.release:SetShown(ask)
    if ask then
        local now = w and w.left and w.left < 8
        ui.release:ClearAllPoints(); ui.release:SetPoint("TOPLEFT", PAD, -(y + 4)); ui.release:SetPoint("TOPRIGHT", -PAD, -(y + 4))
        ui.release.label:SetText(now and "Release now" or "Release")
        ui.release.label:SetTextColor(unpack(now and C.accent or C.ink))
        y = y + 40
    end
    f:SetHeight(math.max(20, y + (ask and 4 or 2)))
    f:SetShown(y > PAD)
end

-- entering, leaving, demo, options
function ns.BattleChanged()
    if (ns.demo or ns.CurrentMap()) and not root then
        if InCombatLockdown() then ns.battleLate = true return end
        Build()
    end
    if not root then return end
    SyncCalls()
    ns.PlaceBattleIcon()
    ns.DrawBattle()
    ns.Changed()
end
ns.OnChange(function() if root and (ns.demo or ns.CurrentMap()) then SyncCalls(); ns.PlaceBattleIcon(); ns.DrawBattle() end end)
ns.On("PLAYER_REGEN_ENABLED", function()
    if ns.battleLate then ns.battleLate = nil; ns.BattleChanged() else SyncCalls() end
end)
ns.On("PLAYER_REGEN_DISABLED", SyncCalls)               -- just before the lock
ns.On("ZONE_CHANGED", SyncCalls)
ns.On("ZONE_CHANGED_INDOORS", SyncCalls)
function ns.ResetBattle()
    if root and not InCombatLockdown() then root:ClearAllPoints(); root:SetPoint("RIGHT", UIParent, "RIGHT", -60, 160) end
end
