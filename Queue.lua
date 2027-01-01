-- FreeRank - the battleground queues, under the compact bar: what the game's eye says when you hover it
-- (Blizzard's QueueStatusFrame.lua), and an alert when a queue is paused.
-- The game says that a queue is paused, never why. Its own text only speaks of "another activity" of you or a party member,
-- so the reason shown here is what can be seen of the group: who is offline, who is in a dungeon or a battleground.

local ADDON, ns = ...
local C = ns.C
local SETTLE, ARRIVAL = 3, 10        -- seconds a pause lasts before the alert; longer after a loading screen

-- ------------------------------------------------------------ what the game answers
local function KeyOf(name)
    for key, m in pairs(ns.MAPS) do
        if name == m.name or name == ns.Field(ns.Call(C_Map and C_Map.GetMapInfo, m.ui), "name") then return key end
    end
end
local function InMatch()
    local _, kind = ns.Call(IsInInstance)
    return kind == "pvp" or kind == "arena" or ns.CurrentMap() ~= nil
end
local demo
-- -> { { name, key, state = "queued" | "paused" | "ready" | "active" | "locked" | "check", waited, wait, left, text } }
function ns.QueueRows()
    if demo then return demo.rows() end
    local rows = {}
    local checking, _, _, _, _, forBg = ns.Call(GetLFGRoleUpdate)
    if checking and forBg then rows[1] = { name = ns.Call(GetLFGRoleUpdateBattlegroundInfo), state = "check", text = "Role check" } end
    checking, forBg = ns.Call(GetLFGReadyCheckUpdate)
    if checking and forBg then rows[#rows + 1] = { name = ns.Call(GetLFGReadyCheckUpdateBattlegroundInfo), state = "check", text = "Ready check" } end
    for i = 1, ns.Call(GetMaxBattlefieldID) or 0 do
        local status, name, _, _, paused = ns.Call(GetBattlefieldStatus, i)
        if status == "queued" then
            local wait = ns.Call(GetBattlefieldEstimatedWaitTime, i) or 0
            rows[#rows + 1] = { name = name, state = paused and "paused" or "queued", waited = (ns.Call(GetBattlefieldTimeWaited, i) or 0) / 1000, wait = wait > 0 and wait / 1000 or nil }
        elseif status == "confirm" then
            rows[#rows + 1] = { name = name, state = "ready", left = ns.Call(GetBattlefieldPortExpiration, i), index = i }
        elseif status == "active" or status == "locked" then
            rows[#rows + 1] = { name = name, state = status }
        end
    end
    for _, r in ipairs(rows) do r.name = r.name or "Battleground"; r.key = KeyOf(r.name) end
    return rows
end

-- The dungeon or battleground a member of the group is in, as far as the map tells.
local function PlaceOf(unit, zone)
    local ui = ns.Call(C_Map and C_Map.GetBestMapForUnit, unit)
    local info = ui and ns.Call(C_Map.GetMapInfo, ui)
    local name = ns.Field(info, "name")
    for _, m in pairs(ns.MAPS) do if (ui and ui == m.ui) or (zone and zone == m.name) then return zone or name or m.name end end
    if ns.Field(info, "mapType") == (Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4) then return name end
end
-- -> { { who, what } }: what can pause a queue and can be seen now; the offline ones first
function ns.PauseReasons()
    if demo then return demo.reasons end
    local offline, away = {}, {}
    local _, kind = ns.Call(IsInInstance)
    if kind == "party" or kind == "raid" then away[1] = { who = "You", what = "in " .. (ns.Call(GetInstanceInfo) or "an instance") } end
    local raid, count = ns.Call(IsInRaid), ns.Call(GetNumGroupMembers) or 0
    for i = 1, raid and count or count - 1 do
        local unit = (raid and "raid" or "party") .. i
        if ns.Call(UnitExists, unit) and not ns.Call(UnitIsUnit, unit, "player") then
            local who = ns.UnitFull(unit) or "A group member"
            local zone = raid and select(7, ns.Call(GetRaidRosterInfo, i)) or nil
            if ns.Call(UnitIsConnected, unit) == false then offline[#offline + 1] = { who = who, what = "offline" }
            else
                local place = PlaceOf(unit, zone)
                if place then away[#away + 1] = { who = who, what = "in " .. place } end
            end
        end
    end
    for _, r in ipairs(away) do offline[#offline + 1] = r end
    return offline
end
-- "Rawg is offline", "Rawg and Bob are offline", "Rawg, Bob and 2 more are offline"; nil when nothing is seen
function ns.ReasonText(reasons)
    local first = reasons[1]
    if not first then return nil end
    local names = {}
    for _, r in ipairs(reasons) do if r.what == first.what then names[#names + 1] = r.who end end
    local n, rest = #names, #reasons - #names
    local who = n == 1 and names[1] or n == 2 and names[1] .. " and " .. names[2] or names[1] .. ", " .. names[2] .. " and " .. (n - 2) .. " more"
    return who .. ((n > 1 or first.who == "You") and " are " or " is ") .. first.what .. (rest > 0 and " (+" .. rest .. ")" or "")
end
local UNKNOWN = "The game gives no reason"

-- ------------------------------------------------------------ pauses, and their alert
local pauses, quietUntil, said = {}, 0, nil
ns.On("CHAT_MSG_SYSTEM", function(text) text = ns.Plain(text); if type(text) == "string" then said = { text = text, at = GetTime() } end end)
-- the last pauses, for /frk diag: what was seen of the group, and the line the game had just written
local function Keep(name, text)
    if demo then return end
    local db = ns.Store()
    db.pauses = db.pauses or {}
    table.insert(db.pauses, { t = ns.Now(), map = name, why = text, group = ns.Call(GetNumGroupMembers) or 0, line = said and GetTime() - said.at < 15 and said.text or nil })
    while #db.pauses > 10 do table.remove(db.pauses, 1) end
end
local function Track(rows)
    local now, seen, told, why = GetTime(), {}, {}, nil
    for _, r in ipairs(rows) do
        seen[r.name] = r.state
        if r.state == "paused" then
            local p = pauses[r.name]
            if not p then p = { since = now, key = r.key }; pauses[r.name] = p end
            r.since = p.since
            if not p.told and now >= math.max(p.since + SETTLE, quietUntil) then
                p.told = true
                told[#told + 1] = r
            end
        end
    end
    if told[1] then
        why = ns.ReasonText(ns.PauseReasons())
        for _, r in ipairs(told) do Keep(r.name, why) end
        if ns.P().pauseAlert then
            ns.Toast(ns.MapIcon(told[1].key), #told > 1 and #told .. " queues paused" or told[1].name .. ": queue paused", why or UNKNOWN)
            ns.Call(FlashClientIcon)
            if ns.P().pauseSound then ns.Call(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master") end
        end
    end
    for name, p in pairs(pauses) do
        if seen[name] ~= "paused" then
            pauses[name] = nil
            if p.told and seen[name] == "queued" and ns.P().pauseAlert then ns.Toast(ns.MapIcon(p.key), name .. ": queue resumed", "You kept your place", true) end
        end
    end
end

-- ------------------------------------------------------------ the strip under the bar
local strip
local ROW, WHY = 24, 20
local function Row(i)
    local r = strip.rows[i]
    if r then return r end
    r = CreateFrame("Frame", nil, strip)
    r:SetHeight(ROW)
    r:SetPoint("TOPLEFT", 0, -3 - (i - 1) * ROW); r:SetPoint("RIGHT")
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 12, 0)
    r.name = ns.Text(r, 13, C.dim); r.name:SetPoint("LEFT", 36, 0)
    r.right = ns.Text(r, 13, C.muted, "RIGHT"); r.right:SetPoint("RIGHT", -10, 0)
    r.time = ns.Text(r, 13, C.ink, "RIGHT"); r.time:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
    strip.rows[i] = r
    return r
end
local function Tip(self)
    local rows = self.list or {}
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    local function line(a, b) GameTooltip:AddDoubleLine(a, b, 0.66, 0.68, 0.72, 1, 1, 1) end
    local paused
    for _, r in ipairs(rows) do
        GameTooltip:AddLine(r.name, 1, 1, 1)
        if r.state == "paused" then paused = true; line("Paused for", ns.Clock(math.floor(GetTime() - (r.since or GetTime()))))
        elseif r.state == "queued" then
            line("Average wait", r.wait and (r.wait < 60 and "under 1 min" or math.floor(r.wait / 60 + 0.5) .. " min") or "unknown")
            line("Time in queue", ns.Clock(math.floor(r.waited)))
        elseif r.state == "ready" then line("Ready to enter", r.left and r.left > 0 and ns.Clock(r.left) .. " left" or "") end
    end
    if paused then
        local reasons = ns.PauseReasons()
        GameTooltip:AddLine("The game does not say why a queue is paused.", C.muted[1], C.muted[2], C.muted[3], true)
        if reasons[1] then
            GameTooltip:AddLine("Seen in your group:", C.muted[1], C.muted[2], C.muted[3])
            for i = 1, math.min(8, #reasons) do line(reasons[i].who, reasons[i].what) end
        else GameTooltip:AddLine("Nobody is seen offline, in a dungeon or in a battleground.", C.muted[1], C.muted[2], C.muted[3], true) end
    end
    GameTooltip:Show()
end
local function Build()
    local bar = ns.BarFrame()
    strip = CreateFrame("Frame", "FreeRankQueue", UIParent)
    strip:SetFrameStrata("MEDIUM"); strip:SetClampedToScreen(true); strip:EnableMouse(true)
    ns.Fill(strip, C.bg, 0.92):SetAllPoints()
    ns.Border(strip, C.line)
    strip.rows = {}
    strip.mark = ns.Fill(strip, C.accent, 1, "OVERLAY"); strip.mark:SetPoint("TOPLEFT"); strip.mark:SetPoint("BOTTOMLEFT"); strip.mark:SetWidth(2)
    strip.why = ns.Text(strip, 13, C.accent)
    -- it moves with the bar and opens the plan like it
    strip:RegisterForDrag("LeftButton")
    for _, s in ipairs({ "OnDragStart", "OnDragStop", "OnMouseUp" }) do strip:SetScript(s, function(_, button) bar:GetScript(s)(bar, button) end) end
    strip:SetScript("OnEnter", Tip)
    strip:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
local function Draw(rows, quiet)
    if not rows[1] or not ns.P().queueBar then if strip then strip:Hide() end return end
    if not strip then Build() end
    local bar = ns.BarFrame()
    local width, paused, urgent = bar:GetWidth(), false, false
    strip.list = rows
    -- the group is in the game's own group finder at the same time: its line in the eye
    local listed = not demo and not quiet and ns.Call(C_LFGList and C_LFGList.HasActiveEntryInfo)
    local shown = #rows + (listed and 1 or 0)
    for i = 1, shown do
        local q, r = rows[i], Row(i)
        local time, right, hot = "", "", false
        if not q then
            local _, n = ns.Call(C_LFGList.GetNumApplicants)
            r.icon:SetTexture(nil)
            r.name:SetText("Group listed"); right = (n or 0) .. (n == 1 and " applicant" or " applicants")
        else
            ns.SetIcon(r.icon, q.key and ns.MapIcon(q.key) or ns.HonorIcon())
            r.icon:SetAlpha(q.state == "paused" and 0.45 or 1)
            r.name:SetText(q.name)
            if q.state == "queued" then time = ns.Clock(math.floor(q.waited)); right = q.wait and "avg " .. (q.wait < 60 and "<1m" or ns.Span(q.wait + 30)) or ""
            elseif q.state == "paused" then hot, paused = true, true; right = "Paused " .. ns.Clock(math.floor(GetTime() - (q.since or GetTime())))
            elseif q.state == "ready" then hot = true; right = "Ready" .. (q.left and q.left > 0 and " " .. ns.Clock(q.left) or "")
            elseif q.state == "check" then hot = true; right = q.text
            else right = q.state == "locked" and "Locked" or "In progress" end
        end
        urgent = urgent or hot
        r.time:SetText(time); r.right:SetText(right)
        r.right:SetTextColor(unpack(hot and C.accent or C.muted))
        width = math.max(width, 36 + r.name:GetStringWidth() + 20 + r.time:GetStringWidth() + 8 + r.right:GetStringWidth() + 10)
        r:Show()
    end
    for i = shown + 1, #strip.rows do strip.rows[i]:Hide() end
    strip.why:SetShown(paused)
    if paused then
        local why = ns.ReasonText(ns.PauseReasons())
        strip.why:SetText(why or UNKNOWN); strip.why:SetTextColor(unpack(why and C.ink or C.muted))
        strip.why:ClearAllPoints(); strip.why:SetPoint("TOPLEFT", 36, -3 - shown * ROW - 1)
        width = math.max(width, 36 + strip.why:GetStringWidth() + 12)
    end
    strip.mark:SetShown(urgent)
    strip:SetSize(width, 6 + shown * ROW + (paused and WHY or 0))
    -- above the bar when there is no room below
    local low = (bar:GetBottom() or 999) < strip:GetHeight() + 4
    strip:ClearAllPoints()
    if not bar:IsShown() then strip:SetPoint(low and "BOTTOM" or "TOP", bar, low and "BOTTOM" or "TOP", 0, 0)
    elseif low then strip:SetPoint("BOTTOM", bar, "TOP", 0, 2)
    else strip:SetPoint("TOP", bar, "BOTTOM", 0, -2) end
    strip:Show()
end

-- ------------------------------------------------------------ time left to enter, under the game's invitation window
-- The game gives the seconds left (GetBattlefieldPortExpiration) but shows them nowhere. Its window is only read, never
-- changed: closed by hand, the time left stays in the strip, in a battleground too.
local invite
local HURRY, LAST = 20, 10
local function BuildInvite()
    invite = CreateFrame("Frame", "FreeRankInvite", UIParent)
    invite:SetSize(306, 44)
    invite:SetFrameStrata("DIALOG")
    ns.Fill(invite, C.bg, 0.94):SetAllPoints()
    ns.Border(invite, C.line)
    invite.label = ns.Text(invite, 14, C.dim); invite.label:SetPoint("LEFT", 14, 5); invite.label:SetText("Time left to enter")
    invite.time = ns.Text(invite, 20, C.ink, "RIGHT"); invite.time:SetPoint("RIGHT", -14, 5)
    invite.back = ns.Fill(invite, C.control, 1, "ARTWORK"); invite.back:SetPoint("BOTTOMLEFT", 1, 1); invite.back:SetPoint("BOTTOMRIGHT", -1, 1); invite.back:SetHeight(4)
    invite.fill = ns.Fill(invite, C.steel, 1, "ARTWORK", 1); invite.fill:SetPoint("BOTTOMLEFT", 1, 1); invite.fill:SetHeight(4)
    invite:SetScript("OnUpdate", function(self)
        local left = self.ends - GetTime()
        local window = _G.PVPReadyDialog
        if left <= 0 or not (self.sample or window and window:IsShown()) then self:Hide() return end
        local color = left <= LAST and C.bad or left <= HURRY and C.accent or C.steel
        self.time:SetText(ns.Clock(left)); self.time:SetTextColor(unpack(left <= HURRY and color or C.ink))
        self.fill:SetVertexColor(color[1], color[2], color[3], 1)
        self.fill:SetWidth(math.max(1, (self:GetWidth() - 2) * ns.Clamp(left / self.total, 0, 1)))
    end)
end
local function DrawInvite(rows)
    local window = _G.PVPReadyDialog
    local open = window and window:IsShown()
    local row
    for _, r in ipairs(rows) do
        if r.state == "ready" and (r.left or 0) > 0 and (not row or (open and r.index == ns.Field(window, "activeIndex"))) then row = r end
    end
    if not row or not ns.P().inviteTimer or not (open or demo) then if invite then invite:Hide() end return end
    if not invite then BuildInvite() end
    local ends = GetTime() + row.left
    -- whole seconds from the game: kept smooth, set right when it is off by more than that; another invitation starts over
    if not invite:IsShown() or invite.name ~= row.name or ends > invite.ends + 3 then invite.ends = ends
    elseif math.abs(ends - invite.ends) > 1.2 then invite.ends = ends end
    if invite.name ~= row.name or not invite.total or row.left > invite.total or ends > (invite.last or 0) + 3 then invite.total = row.left end
    invite.name, invite.last, invite.sample = row.name, ends, demo ~= nil and not open
    invite:ClearAllPoints()
    if open then invite:SetPoint("TOP", window, "BOTTOM", 0, -2) else invite:SetPoint("TOP", UIParent, "TOP", 0, -300) end
    invite:Show()
end

local function Update()
    if not ns.ready then return end
    if InMatch() then
        pauses, quietUntil = {}, GetTime() + ARRIVAL
        -- in a battleground only an invitation to another one is shown
        local ready = {}
        for _, r in ipairs(ns.QueueRows()) do if r.state == "ready" then ready[#ready + 1] = r end end
        Draw(ready, true)
        DrawInvite(ready)
        return
    end
    if demo and GetTime() >= demo.ends then demo = nil end
    local rows = ns.QueueRows()
    Track(rows)
    Draw(rows)
    DrawInvite(rows)
end
ns.UpdateQueue = Update
ns.On("PLAYER_ENTERING_WORLD", function() quietUntil = GetTime() + ARRIVAL end)
for _, e in ipairs({ "UPDATE_BATTLEFIELD_STATUS", "LFG_ROLE_CHECK_UPDATE", "LFG_READY_CHECK_UPDATE", "UNIT_CONNECTION" }) do ns.On(e, Update) end
ns.On("UPDATE_BATTLEFIELD_STATUS", function() C_Timer.After(0, function() ns.Safe("queue", Update) end) end)        -- once the game has opened its window
ns.OnChange(Update)
C_Timer.NewTicker(1, function() ns.Safe("queue", Update) end)

-- ------------------------------------------------------------ /frk queue: a sample, paused after a few seconds, resumed, then ready to enter
function ns.QueueDemo()
    local start = GetTime()
    quietUntil = 0
    demo = { ends = start + 47, reasons = { { who = "Rawg", what = "offline" } }, rows = function()
        local t = GetTime() - start
        if t >= 22 then return { { name = ns.MAPS.a.name, key = "a", state = "ready", left = 47 - t } } end
        return { { name = ns.MAPS.a.name, key = "a", state = t >= 5 and t < 18 and "paused" or "queued", waited = 377 + t, wait = 2700 } }
    end }
    Update()
end
function ns.DiagnoseQueue(say)
    for _, r in ipairs(ns.QueueRows()) do say(("queue: %s, %s, waited %s, average %s"):format(r.name, r.state, tostring(r.waited), tostring(r.wait))) end
    for _, p in ipairs(ns.Store().pauses or {}) do
        say(("paused %s: %s, group of %d, seen: %s%s"):format(date("%d/%m %H:%M", p.t), p.map, p.group, p.why or "nothing", p.line and ", chat: " .. p.line or ""))
    end
end
