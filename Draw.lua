-- FreeRank - drawing: the few colours of the addon, and a canvas that keeps its rectangles, lines and texts to use them again.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8x8"
ns.MEDIA = MEDIA

-- greys of the Free addons; one orange, kept for the chosen path and what asks for attention
local C = {
    bg = { 0.071, 0.075, 0.086 }, panel = { 0.098, 0.106, 0.118 }, control = { 0.145, 0.153, 0.169 }, line = { 0.169, 0.180, 0.204 },
    low = { 0.337, 0.357, 0.400 }, muted = { 0.530, 0.549, 0.596 }, dim = { 0.663, 0.678, 0.718 }, steel = { 0.765, 0.784, 0.824 },
    ink = { 0.902, 0.910, 0.925 }, accent = { 0.850, 0.550, 0.353 },
    H = { 0.710, 0.337, 0.290 }, A = { 0.322, 0.498, 0.741 }, rare = { 0.247, 0.455, 0.678 }, epic = { 0.541, 0.345, 0.710 },
    good = { 0.443, 0.745, 0.490 }, bad = { 0.835, 0.420, 0.380 }, gold = { 0.902, 0.765, 0.420 }, rep = { 0.480, 0.690, 0.900 },
}
ns.C = C
ns.kit = UI:New({ name = "FreeRankWindow", title = "FreeRank", addon = ADDON, circle = MEDIA .. "circle", w = 1000, h = 620 })

function ns.Fill(parent, color, alpha, layer, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    t:SetTexture(WHITE)
    t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
    return t
end
-- Colours in a line of explanation: what it is about in white, then the figures by what they count.
function ns.Ink(text, color) return ("|cff%02x%02x%02x%s|r"):format(color[1] * 255 + 0.5, color[2] * 255 + 0.5, color[3] * 255 + 0.5, text) end
local WORDS = { points = C.accent, ["rank\1points"] = C.accent, Honor = C.gold, reputation = C.rep, kills = C.good, deaths = C.bad }
function ns.Paint(text)
    if text:find("|c", 1, true) then return text end
    local cut = text:find("[,:%.] ") or text:find(" %(")
    local lead, rest, tail = "", text, ""
    if cut then lead, rest = text:sub(1, cut - 1), text:sub(cut) end
    rest = rest:gsub("rank points", "rank\1points")          -- one word for the figures
    local click = rest:find("[Cc]lick ")
    if click then rest, tail = rest:sub(1, click - 1), rest:sub(click) end
    rest = rest:gsub("(%+?%d[%d,%.:]*%%?)(%s?)([%a\1]*)", function(num, gap, word)
        local stop = num:match("[,%.:]+$") or ""
        num = num:sub(1, #num - #stop)
        local color = stop == "" and WORDS[word]
        if color then return ns.Ink(num .. gap .. word, color) end
        return ns.Ink(num, C.ink) .. stop .. gap .. word
    end)
    for word, color in pairs({ won = C.good, lost = C.bad, ["left early"] = C.accent, unknown = C.muted }) do
        rest = rest:gsub("%f[%a]" .. word .. "%f[%A]", function(w) return ns.Ink(w, color) end)
    end
    return (lead ~= "" and ns.Ink(lead, C.ink) or "") .. rest:gsub("\1", " ") .. (tail ~= "" and ns.Ink(tail, C.muted) or "")
end
function ns.Text(parent, size, color, justify)
    local fs = ns.kit:Text(parent, size, { color[1], color[2], color[3], 1 })
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    return fs
end
-- an icon of the game without its grey rim
function ns.SetIcon(t, path)
    t:SetTexture(path)
    if type(path) == "number" or path:lower():find("interface\\icons\\", 1, true) then t:SetTexCoord(0.07, 0.93, 0.07, 0.93) else t:SetTexCoord(0, 1, 0, 1) end
end
-- an icon of the battleground map, from its number
function ns.SetPoi(t, index)
    t:SetTexture("Interface\\Minimap\\POIIcons")
    local l, r, top, bottom = ns.Call(C_Minimap and C_Minimap.GetPOITextureCoords, index)
    if not l then                                        -- the sheet: 14 icons of 18 pixels a row, 256 x 512
        local x, y = index % 14 * 18, math.floor(index / 14) * 18
        l, r, top, bottom = x / 256, (x + 18) / 256, y / 512, (y + 18) / 512
    end
    t:SetTexCoord(l, r, top, bottom)
end
function ns.Border(f, color, alpha)
    ns.kit:Border(f, 1)
    ns.kit:BorderColor(f, color[1], color[2], color[3], alpha or 1)
end

-- ------------------------------------------------------------ canvas: x to the right, y down, from the top left corner
local Canvas = {}
Canvas.__index = Canvas
function ns.Canvas(parent)
    local f = CreateFrame("Frame", nil, parent)
    return setmetatable({ f = f, pool = { rect = {}, line = {}, text = {}, icon = {} }, n = {} }, Canvas)
end
function Canvas:Reset() for k in pairs(self.pool) do self.n[k] = 0 end end
function Canvas:Take(kind, make)
    local i = self.n[kind] + 1
    self.n[kind] = i
    local o = self.pool[kind][i]
    if not o then o = make(self.f); self.pool[kind][i] = o end
    o:Show()
    return o
end
function Canvas:Done() for k, list in pairs(self.pool) do for i = self.n[k] + 1, #list do list[i]:Hide() end end end

local function NewRect(f) local t = f:CreateTexture(nil, "ARTWORK"); t:SetTexture(WHITE); return t end
function Canvas:Rect(x, y, w, h, color, alpha, layer, sub)
    if w <= 0 or h <= 0 then return end
    local t = self:Take("rect", NewRect)
    t:SetDrawLayer(layer or "ARTWORK", sub or 0)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
    return t
end
local function NewLine(f) return f:CreateLine(nil, "ARTWORK") end
function Canvas:Line(x1, y1, x2, y2, color, alpha, thick, layer, sub)
    if x1 == x2 and y1 == y2 then return end
    local l = self:Take("line", NewLine)
    l:SetDrawLayer(layer or "ARTWORK", sub or 1)
    l:SetColorTexture(color[1], color[2], color[3], alpha or 1)
    l:SetThickness(thick or 1)
    l:SetStartPoint("TOPLEFT", self.f, x1, -y1)
    l:SetEndPoint("TOPLEFT", self.f, x2, -y2)
end
local function NewText(f) return ns.Text(f, 12, C.muted) end
-- at: "LEFT" (x is the left edge), "CENTER" or "RIGHT"; y is the middle of the text
function Canvas:Text(x, y, text, size, color, at)
    local t = self:Take("text", NewText)
    UI.SetFont(t, size or 12)
    t:SetTextColor(color[1], color[2], color[3], 1)
    t:ClearAllPoints()
    t:SetPoint(at or "LEFT", self.f, "TOPLEFT", x, -y)
    t:SetText(text)
    return t
end
local function NewIcon(f) return f:CreateTexture(nil, "OVERLAY") end
function Canvas:Icon(x, y, size, path, alpha)          -- x, y: the middle
    local t = self:Take("icon", NewIcon)
    t:SetDrawLayer("OVERLAY", 2)
    ns.SetIcon(t, path)
    t:SetVertexColor(1, 1, 1, alpha or 1)
    t:SetSize(size, size)
    t:ClearAllPoints()
    t:SetPoint("CENTER", self.f, "TOPLEFT", x, -y)
    return t
end

-- The few points that keep the shape of a line, within `tol` pixels. xs, ys in; the kept positions out, in order.
function ns.Thin(xs, ys, tol)
    local keep, n = { [1] = true, [#xs] = true }, #xs
    local stack = { { 1, n } }
    while #stack > 0 do
        local seg = table.remove(stack)
        local a, b = seg[1], seg[2]
        local ax, ay, dx, dy = xs[a], ys[a], xs[b] - xs[a], ys[b] - ys[a]
        local len = math.sqrt(dx * dx + dy * dy)
        local far, at = tol, nil
        for i = a + 1, b - 1 do
            local d = len < 1e-6 and math.sqrt((xs[i] - ax) ^ 2 + (ys[i] - ay) ^ 2) or math.abs(dx * (ys[i] - ay) - dy * (xs[i] - ax)) / len
            if d > far then far, at = d, i end
        end
        if at then keep[at] = true; stack[#stack + 1] = { a, at }; stack[#stack + 1] = { at, b } end
    end
    local out = {}
    for i = 1, n do if keep[i] then out[#out + 1] = i end end
    return out
end

-- ------------------------------------------------------------ small parts
-- the badge of a rank with its number: b:Set(rank, color)
function ns.Badge(parent, size, textSize)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(size + 26, size)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(size, size); b.icon:SetPoint("LEFT")
    b.num = ns.Text(b, textSize or 14, C.ink); b.num:SetPoint("LEFT", size + 5, 0)
    function b:Set(rank, color, alpha)
        self.icon:SetTexture(ns.RankIcon(rank)); self.icon:SetAlpha(alpha or 1)
        self.num:SetText(rank); self.num:SetTextColor(unpack(color or C.ink))
        self:SetWidth(size + 5 + self.num:GetStringWidth())
    end
    return b
end
-- a bar: b:Set(share) or b:Set(share, from, share2) for a second part in orange
function ns.Bar(parent, height)
    local b = CreateFrame("Frame", nil, parent)
    b:SetHeight(height)
    b.back = ns.Fill(b, C.control); b.back:SetAllPoints()
    b.fill = ns.Fill(b, C.steel, 1, "ARTWORK"); b.fill:SetPoint("TOPLEFT"); b.fill:SetPoint("BOTTOMLEFT")
    b.more = ns.Fill(b, C.accent, 1, "ARTWORK", 1); b.more:SetPoint("TOPLEFT", b.fill, "TOPRIGHT"); b.more:SetPoint("BOTTOMLEFT", b.fill, "BOTTOMRIGHT")
    local function paint(self)
        local w = self:GetWidth() or 0
        local a = ns.Clamp(self.a or 0, 0, 1) * w
        local m = math.min(w - a, (self.m or 0) * w)
        self.fill:SetWidth(math.max(0.01, a)); self.fill:SetShown(a >= 0.5)
        self.more:SetWidth(math.max(0.01, m)); self.more:SetShown(m >= 0.5)
    end
    function b:Set(share, more) self.a, self.m = share, more; paint(self) end
    b:SetScript("OnSizeChanged", paint)
    return b
end
-- a flat button: grey text, lighter under the mouse
function ns.Flat(parent, text, size, onClick)
    local b = CreateFrame("Button", nil, parent)
    b.label = ns.Text(b, size or 13, C.dim); b.label:SetPoint("CENTER")
    b.label:SetText(text or "")
    b:SetScript("OnEnter", function(self) self.label:SetTextColor(unpack(C.ink)); if self.hint then ns.Hint(self.hint) end end)
    b:SetScript("OnLeave", function(self) self.label:SetTextColor(unpack(self.on and C.ink or C.dim)); if self.hint then ns.Hint(nil) end end)
    b:SetScript("OnClick", onClick)
    return b
end
-- the sentence shown at the bottom of the window while the mouse is on something: text, or a function that returns it
function ns.HintOn(f, text)
    f:EnableMouse(true)
    f:HookScript("OnEnter", function(self) ns.Hint(type(text) == "function" and text(self) or text) end)
    f:HookScript("OnLeave", function() ns.Hint(nil) end)
end
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
function ns.Day(t) return tonumber(date("%d", t)) .. " " .. MONTHS[tonumber(date("%m", t))] end
