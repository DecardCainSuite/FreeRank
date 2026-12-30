-- FreeRank - the window: tabs, Call to Arms of the week, one page, and a line at the bottom that explains what the mouse is on.

local ADDON, ns = ...
local C = ns.C
local W, H, HEAD, FOOT = 1000, 628, 46, 40
local frame, pages, order, tabs, now = nil, {}, {}, {}, {}
local current, foot, note, hinted = "plan", nil, nil, nil

-- page = { build = function(frame), draw = function(context, frame), empty = true when it can be drawn before the rank is known }
function ns.AddPage(key, label, page) page.label = label; pages[key] = page; order[#order + 1] = key end

-- the bottom line: ns.Foot(text, right) says what the page has to say, ns.Hint(text) covers it while the mouse is on something
local said = ""
-- large, and one size smaller at a time when a line is too long; an explanation takes the whole width
local function Say()
    if not foot then return end
    note:SetShown(not hinted)
    foot:SetText(hinted and ns.Paint(hinted) or said)
    local room = W - 38 - (hinted and 0 or note:GetStringWidth() > 0 and note:GetStringWidth() + 20 or 0)
    foot:SetWidth(0)
    for size = 17, 13, -1 do
        LibStub("LibFreeUI-1.0").SetFont(foot, size)
        if foot:GetStringWidth() <= room then break end
    end
    foot:SetWidth(room)
end
function ns.Foot(text, right)
    said = text or ""
    note:SetText(right and right ~= "" and ns.Paint(right) or "")
    Say()
end
function ns.Hint(text) hinted = text; Say() end

local function Select(key)
    current = key
    hinted = nil
    for k, p in pairs(pages) do if p.frame then p.frame:SetShown(k == key) end end
    ns.DrawWindow()
    if pages[key].open then pages[key].open() end
end

local function Build()
    frame = CreateFrame("Frame", "FreeRankWindow", UIParent)
    ns.window = frame
    frame:SetSize(W, H)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    local pos = ns.P().pos.window
    if pos then frame:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3]) else frame:SetPoint("CENTER") end
    frame:Hide()
    tinsert(UISpecialFrames, "FreeRankWindow")
    ns.Fill(frame, C.bg):SetAllPoints()
    ns.Border(frame, C.line)

    local head = CreateFrame("Frame", nil, frame)
    head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(HEAD)
    ns.Fill(head, C.panel):SetAllPoints()
    local rule = ns.Fill(head, C.line, 1, "BORDER"); rule:SetPoint("BOTTOMLEFT"); rule:SetPoint("BOTTOMRIGHT"); rule:SetHeight(1)
    head:EnableMouse(true)
    head:RegisterForDrag("LeftButton")
    head:SetScript("OnDragStart", function() frame:StartMoving() end)
    head:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, _, x, y = frame:GetPoint(1)
        ns.P().pos.window = { point, x, y }
    end)
    local logo = head:CreateTexture(nil, "ARTWORK"); logo:SetTexture(ns.MEDIA .. "icon"); logo:SetSize(24, 24); logo:SetPoint("LEFT", 16, 0)
    local name = ns.Text(head, 17, C.ink); name:SetPoint("LEFT", logo, "RIGHT", 9, 0); name:SetText("FreeRank")

    local x = 150
    for _, key in ipairs(order) do
        local t = ns.Flat(head, pages[key].label, 15, function() Select(key) end)
        t:SetSize(t.label:GetStringWidth() + 26, HEAD)
        t:SetPoint("LEFT", x, 0)
        t.mark = ns.Fill(t, C.accent, 1, "OVERLAY"); t.mark:SetHeight(2); t.mark:SetPoint("BOTTOMLEFT", 6, 0); t.mark:SetPoint("BOTTOMRIGHT", -6, 0)
        tabs[key] = t
        x = x + t:GetWidth()
    end

    local close = CreateFrame("Button", nil, head)
    close:SetSize(30, 30); close:SetPoint("RIGHT", -8, 0)
    local cross = close:CreateTexture(nil, "ARTWORK"); cross:SetTexture(ns.MEDIA .. "close"); cross:SetSize(14, 14); cross:SetPoint("CENTER"); cross:SetVertexColor(unpack(C.muted))
    close:SetScript("OnEnter", function() cross:SetVertexColor(unpack(C.ink)) end)
    close:SetScript("OnLeave", function() cross:SetVertexColor(unpack(C.muted)) end)
    close:SetScript("OnClick", function() frame:Hide() end)

    local options = ns.Flat(head, "Options", 15, function() ns.ToggleOptions() end)
    options:SetSize(options.label:GetStringWidth() + 20, HEAD); options:SetPoint("RIGHT", close, "LEFT", -2, 0)
    options.hint = "Settings and profiles of FreeRank, in Free Hub when it is installed"

    local cta = CreateFrame("Frame", nil, head)
    cta:SetPoint("RIGHT", options, "LEFT", -12, 0); cta:SetHeight(HEAD)
    now.left = ns.Text(cta, 13, C.muted, "RIGHT"); now.left:SetPoint("RIGHT")
    now.pay = ns.Text(cta, 13, C.dim); now.pay:SetPoint("RIGHT", now.left, "LEFT", -10, 0)
    now.name = ns.Text(cta, 14, C.ink); now.name:SetPoint("RIGHT", now.pay, "LEFT", -10, 0)
    now.icon = cta:CreateTexture(nil, "ARTWORK"); now.icon:SetSize(22, 22); now.icon:SetPoint("RIGHT", now.name, "LEFT", -8, 0)
    now.frame = cta
    ns.HintOn(cta, function() return "Call to Arms, " .. (now.sure and "from the game calendar" or "from the usual rotation") .. ". Points of a win / a loss" end)

    local bottom = CreateFrame("Frame", nil, frame)
    bottom:SetPoint("BOTTOMLEFT", 1, 1); bottom:SetPoint("BOTTOMRIGHT", -1, 1); bottom:SetHeight(FOOT)
    ns.Fill(bottom, C.panel):SetAllPoints()
    local rule2 = ns.Fill(bottom, C.line, 1, "BORDER"); rule2:SetPoint("TOPLEFT"); rule2:SetPoint("TOPRIGHT"); rule2:SetHeight(1)
    foot = ns.Text(bottom, 17, C.dim); foot:SetPoint("LEFT", 18, 0)
    note = ns.Text(bottom, 15, C.dim, "RIGHT"); note:SetPoint("RIGHT", -18, 0)

    local empty = CreateFrame("Frame", nil, frame)
    empty:SetPoint("TOPLEFT", 1, -HEAD - 1); empty:SetPoint("BOTTOMRIGHT", -1, FOOT + 1)
    local line = ns.Text(empty, 16, C.dim, "CENTER"); line:SetPoint("CENTER", 0, 10); line:SetText("Waiting for the game to give your PvP rank")
    local sub = ns.Text(empty, 13, C.muted, "CENTER"); sub:SetPoint("TOP", line, "BOTTOM", 0, -8); sub:SetText("Open the PvP tab of your character once if this stays")
    frame.empty = empty
    -- the time left moves on its own
    local wait = 0
    frame:SetScript("OnUpdate", function(_, dt) wait = wait + dt; if wait > 30 then wait = 0; ns.Changed() end end)
    frame:SetScript("OnHide", function() hinted = nil; Say() end)
end

function ns.DrawWindow()
    if not frame or not frame:IsShown() then return end
    local c = ns.Context()
    for key, t in pairs(tabs) do t.on = key == current; t.mark:SetShown(t.on); t.label:SetTextColor(unpack(t.on and C.ink or C.dim)) end
    local key, ends, sure = ns.Cta()
    local win, loss = ns.Pay(ns.Char().matches, true)
    now.sure = sure
    ns.SetIcon(now.icon, ns.MapIcon(key))
    now.name:SetText(ns.MAPS[key].name)
    now.pay:SetText(("+%d / +%d"):format(win, loss))
    now.left:SetText(ns.Span(ends - ns.Now()))
    now.frame:SetWidth(now.name:GetStringWidth() + now.pay:GetStringWidth() + now.left:GetStringWidth() + 60)

    local page = pages[current]
    local ready = c or page.empty
    frame.empty:SetShown(not ready)
    if not ready then ns.Foot(""); if page.frame then page.frame:Hide() end return end
    if not page.frame then
        page.frame = CreateFrame("Frame", nil, frame)
        page.frame:SetPoint("TOPLEFT", 1, -HEAD - 1); page.frame:SetPoint("BOTTOMRIGHT", -1, FOOT + 1)
        page.ok = ns.Safe("build " .. current, page.build, page.frame)
    end
    page.frame:Show()
    if page.ok then ns.Safe("draw " .. current, page.draw, c, page.frame) end
end

function ns.WindowShown() return frame and frame:IsShown() or false end
function ns.Toggle(key)
    if not frame then Build() end
    if frame:IsShown() and not key then frame:Hide() return end
    frame:Show()
    Select(key or current)
end
ns.OnChange(ns.DrawWindow)
