-- FreeRank - Gear: the PvP items of the character's class by slot, what they still cost, and the battlegrounds it takes.
-- Click an item to add it to the list; items already owned are taken off the bill.

local ADDON, ns = ...
local C = ns.C
local ui = {}

-- { spec, want = { [slot] = 1 rare | 2 epic }, acc = { [i] = true }, wpn = { [item] = true } }
local function List()
    local c = ns.Char()
    c.gear = c.gear or { spec = 1, want = {}, acc = {}, wpn = {} }
    return c.gear
end
local function Class() local _, class = ns.Call(UnitClass, "player"); return ns.SETS[class] and class or "WARRIOR" end
local function SetsOf(class, side)
    local out = {}
    for _, s in ipairs(ns.SETS[class]) do if s[1] == side then out[#out + 1] = s end end
    return out
end
-- the icons kept in the addon are shown until the game knows the item
local function Icon(item, file)
    return item and ns.Call(C_Item and C_Item.GetItemIconByID, item) or "Interface\\Icons\\" .. file
end
local function SetIcons(set)
    if not set.list then
        set.list = {}
        for pair in set.icons:gmatch("%S+") do
            local a, b = pair:match("^(.-),(.+)$")
            set.list[#set.list + 1] = { "INV_" .. a, "INV_" .. b }
        end
    end
    return set.list
end
local function Owned(item) return (ns.Call(C_Item and C_Item.GetItemCount, item, true) or 0) > 0 end

-- What the list still costs: Honor, and marks by battleground.
function ns.GearBill()
    local g, side, class = List(), ns.Side(), Class()
    local sets = SetsOf(class, side)
    local set = sets[g.spec] or sets[1]
    local honor, marks = 0, {}
    local function add(h, map, n) honor = honor + h; if map and n > 0 then marks[map] = (marks[map] or 0) + n end end
    for i, s in ipairs(ns.SLOTS) do
        local want = g.want[i]
        if want then
            local rare, epic = Owned(set[2 + i * 2]), Owned(set[3 + i * 2])
            if not rare and not epic then add(s[2], s[3], s[4]) end
            if want > 1 and not epic then add(s[5]) end
        end
    end
    for i, a in ipairs(ns.ACCESSORIES) do
        if g.acc[i] and not Owned(a[side == "A" and 1 or 3]) then add(a[5], a[6], a[7]) end
    end
    for _, w in ipairs(ns.WEAPONS) do
        local item = w[side == "A" and 3 or 5]
        if g.wpn[item] and not Owned(item) then local p = ns.WEAPON_COST[w[2]]; add(p[1], p[2], p[3]) end
    end
    return honor, marks, set, sets
end

-- the usual Honor of a battleground, from the last ones measured
local function HonorAMatch()
    local got, all = {}, ns.Char().matches
    for i = #all, 1, -1 do if (all[i].honor or 0) > 0 and #got < 20 then got[#got + 1] = all[i].honor end end
    return #got >= 3 and ns.Median(got) or nil
end

-- ------------------------------------------------------------ tooltips
-- Item tooltips: the game's own, with the equipped piece beside it, placed next to the window instead of over it.
-- The comparison is the game's (GameTooltip_ShowCompareItem): "Currently equipped" and the stats won or lost. One box for
-- each piece it can replace, so two for rings, trinkets and one-hand weapons.
do
    local owner                                   -- the tile under the mouse while the tooltip is ours
    local driver = CreateFrame("Frame")
    driver:Hide()

    local function Mine() return owner ~= nil and GameTooltip:IsShown() and GameTooltip:GetOwner() == owner end
    local function Others() return ShoppingTooltip1, ShoppingTooltip2 end

    -- left, right, top, bottom in pixels; nil when the game hides one of them
    local function Box(f)
        local s, l, r, t, b = ns.Call(f.GetEffectiveScale, f), ns.Call(f.GetLeft, f), ns.Call(f.GetRight, f), ns.Call(f.GetTop, f), ns.Call(f.GetBottom, f)
        if s and l and r and t and b then return { l = l * s, r = r * s, t = t * s, b = b * s, w = (r - l) * s, h = (t - b) * s, s = s } end
    end

    local function Place()
        local screen, window, tile, main = Box(UIParent), Box(ns.window), Box(owner), Box(GameTooltip)
        -- the first box may have no place yet: its size is enough
        if not main then
            local s, w, h = ns.Call(GameTooltip.GetEffectiveScale, GameTooltip), ns.Call(GameTooltip.GetWidth, GameTooltip), ns.Call(GameTooltip.GetHeight, GameTooltip)
            if s and w and h then main = { s = s, w = w * s, h = h * s } end
        end
        if not (screen and window and tile and main) then return end
        local tips, sizes = { GameTooltip }, { main }
        for _, t in ipairs({ Others() }) do
            if t:IsShown() then
                local s, w, h = ns.Call(t.GetEffectiveScale, t), ns.Call(t.GetWidth, t), ns.Call(t.GetHeight, t)
                if s and w and h then tips[#tips + 1], sizes[#sizes + 1] = t, { s = s, w = w * s, h = h * s } end
            end
        end
        local spots = ns.TipSpots(screen.w, screen.h, window, tile, sizes)
        for i, t in ipairs(tips) do
            local x, y = spots[i].x / sizes[i].s, spots[i].y / sizes[i].s
            local point, rel, _, ox, oy = t:GetPoint(1)
            if point ~= "TOPLEFT" or rel ~= UIParent or math.abs((ox or 0) - x) > 0.5 or math.abs((oy or 0) - y) > 0.5 or t:GetNumPoints() ~= 1 then
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
            elseif t.frkHidden then
                -- the game puts a comparison at its own place first: shown once a frame finds it where it belongs
                t:SetAlpha(1); t.frkHidden = nil
            end
        end
    end

    local function Compare()
        if ns.P().compare and GameTooltip_ShowCompareItem then pcall(GameTooltip_ShowCompareItem, GameTooltip) end
    end

    local hooked
    local function Hook()
        if hooked then return end
        hooked = true
        for _, t in ipairs({ Others() }) do
            t:HookScript("OnShow", function(self) if Mine() then self:SetAlpha(0); self.frkHidden = true end end)
            t:HookScript("OnHide", function(self) if self.frkHidden then self:SetAlpha(1); self.frkHidden = nil end end)
        end
        -- the game fills the tooltip again when the item arrives from the server, and drops the comparison unless Shift is held
        if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip) if tip == GameTooltip and Mine() then Compare() end end)
        end
    end

    driver:SetScript("OnUpdate", function(self)
        if not Mine() then owner = nil; self:Hide() return end
        ns.Safe("tooltip", Place)
    end)

    function ns.ItemTip(tile, item)
        Hook()
        owner = nil
        GameTooltip:SetOwner(tile, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPLEFT", tile, "TOPRIGHT", 4, 0)          -- until its size is known
        if not pcall(GameTooltip.SetItemByID, GameTooltip, item) then GameTooltip:Hide() return end
        owner = tile
        GameTooltip:Show()
        Compare()
        ns.Safe("tooltip", Place)
        driver:Show()
    end
    function ns.HideTip(tile)
        if owner ~= tile then return end
        owner = nil
        driver:Hide()
        GameTooltip:Hide()
        if GameTooltip_HideShoppingTooltips then pcall(GameTooltip_HideShoppingTooltips, GameTooltip) end
    end
end

local function Tile(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.edge = ns.Fill(b, C.line); b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.got = b:CreateTexture(nil, "OVERLAY"); b.got:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready"); b.got:SetSize(size * 0.42, size * 0.42); b.got:SetPoint("BOTTOMRIGHT", 3, -3)
    b:SetScript("OnEnter", function(self)
        self.icon:SetAlpha(1)
        ns.Hint(self.hint)
        if self.item then
            ns.ItemTip(self, self.item)
        end
    end)
    b:SetScript("OnLeave", function(self) self.icon:SetAlpha(self.on and 1 or 0.55); ns.Hint(nil); ns.HideTip(self) end)
    -- quality: 3 rare, 4 epic
    function b:Set(item, icon, on, quality, hint)
        self.item, self.on, self.hint = item, on, hint
        ns.SetIcon(self.icon, icon)
        self.icon:SetDesaturated(not on); self.icon:SetAlpha(on and 1 or 0.55)
        local color = on and (quality == 4 and C.epic or C.rare) or C.line
        self.edge:SetVertexColor(color[1], color[2], color[3], 1)
        self.got:SetShown(Owned(item))
    end
    return b
end
local function Title(f, x, y, text) local t = ns.Text(f, 13, C.muted); t:SetPoint("LEFT", f, "TOPLEFT", x, -y); t:SetText(text); return t end

local function Build(f)
    ui.class = f:CreateTexture(nil, "ARTWORK"); ui.class:SetSize(24, 24); ui.class:SetPoint("LEFT", f, "TOPLEFT", 20, -30)
    ui.set = ns.Text(f, 16, C.ink); ui.set:SetPoint("LEFT", ui.class, "RIGHT", 10, 0)
    ui.specs = {}
    for i = 1, 3 do
        local b = ns.Flat(f, "", 14, function() List().spec = i; ns.DrawWindow() end)
        b:SetHeight(28); b.back = ns.Fill(b, C.control); b.back:SetAllPoints()
        ui.specs[i] = b
    end
    ui.slots = {}
    local w = 958 / 8
    for i, s in ipairs(ns.SLOTS) do
        local z = CreateFrame("Frame", nil, f)
        z:SetSize(w, 210); z:SetPoint("TOPLEFT", 20 + (i - 1) * w, -58)
        z.rank = ns.Badge(z, 20, 13); z.rank:SetPoint("TOP", -22, 0)
        z.when = ns.Text(z, 13, C.muted); z.when:SetPoint("LEFT", z.rank, "RIGHT", 7, 0)
        z.epic = Tile(z, 56); z.epic:SetPoint("TOP", 0, -28)
        local up = ns.Fill(z, C.low, 1, "ARTWORK"); up:SetSize(1, 10); up:SetPoint("TOP", 0, -88)
        z.rare = Tile(z, 56); z.rare:SetPoint("TOP", 0, -102)
        z.mark = z:CreateTexture(nil, "ARTWORK"); z.mark:SetSize(18, 18); z.mark:SetPoint("TOP", -12, -166)
        z.marks = ns.Text(z, 14, C.dim); z.marks:SetPoint("LEFT", z.mark, "RIGHT", 6, 0)
        z.honor = ns.Text(z, 14, C.muted, "CENTER"); z.honor:SetPoint("CENTER", z, "TOP", 0, -198)
        z.epic:SetScript("OnClick", function() local g = List(); g.want[i] = g.want[i] == 2 and 1 or 2; ns.DrawWindow() end)
        z.rare:SetScript("OnClick", function() local g = List(); g.want[i] = not g.want[i] and 1 or nil; ns.DrawWindow() end)
        ui.slots[i] = z
    end
    Title(f, 20, 290, "Accessories")
    ui.acc = {}
    for i in ipairs(ns.ACCESSORIES) do
        local t = Tile(f, 40); t:SetPoint("TOPLEFT", 20 + (i - 1) * 52, -304)
        t.rank = ns.Badge(f, 16, 12); t.rank:SetPoint("TOP", t, "BOTTOM", 0, -4)
        t:SetScript("OnClick", function() local g = List(); g.acc[i] = not g.acc[i] or nil; ns.DrawWindow() end)
        ui.acc[i] = t
    end
    local wt = Title(f, 220, 290, "Weapons")
    ui.wrank = ns.Badge(f, 16, 12); ui.wrank:SetPoint("LEFT", wt, "RIGHT", 10, 0)
    ui.wwhen = ns.Text(f, 13, C.muted); ui.wwhen:SetPoint("LEFT", ui.wrank, "RIGHT", 8, 0)
    ui.weapons = {}
    for i = 1, 15 do
        local t = Tile(f, 40); t:SetPoint("TOPLEFT", 220 + (i - 1) * 50, -304)
        t:SetScript("OnClick", function(self) local g = List(); g.wpn[self.item] = not g.wpn[self.item] or nil; ns.DrawWindow() end)
        ui.weapons[i] = t
    end

    Title(f, 20, 386, "Honor")
    ui.honorIcon = f:CreateTexture(nil, "ARTWORK"); ui.honorIcon:SetSize(22, 22); ui.honorIcon:SetPoint("LEFT", f, "TOPLEFT", 18, -410)
    ui.honor = ns.Text(f, 16, C.ink); ui.honor:SetPoint("LEFT", ui.honorIcon, "RIGHT", 7, 0)
    ui.bill = ns.Text(f, 14, C.muted, "RIGHT"); ui.bill:SetPoint("RIGHT", f, "TOPLEFT", 440, -410)
    ui.honorBar = ns.Bar(f, 8); ui.honorBar:SetPoint("TOPLEFT", 20, -428); ui.honorBar:SetWidth(420)
    ui.games = ns.Text(f, 13, C.muted, "RIGHT"); ui.games:SetPoint("RIGHT", f, "TOPLEFT", 440, -386)

    Title(f, 500, 386, "Marks")
    ui.marks = {}
    for i, key in ipairs(ns.MAP_ORDER) do
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        local r = CreateFrame("Frame", nil, f)
        r:SetSize(226, 24); r:SetPoint("TOPLEFT", 500 + col * 252, -(400 + row * 26))
        r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT")
        r.bar = ns.Bar(r, 8); r.bar:SetPoint("LEFT", 30, 0); r.bar:SetWidth(96)
        r.num = ns.Text(r, 14, C.dim); r.num:SetPoint("LEFT", 136, 0)
        r.play = ns.Text(r, 14, C.ink, "RIGHT"); r.play:SetPoint("RIGHT")
        r.map = r:CreateTexture(nil, "ARTWORK"); r.map:SetSize(18, 18); r.map:SetPoint("RIGHT", r.play, "LEFT", -5, 0)
        ns.HintOn(r, function(self) return self.tip end)
        ui.marks[key] = r
    end

    ui.rail = {}
    for i, u in ipairs(ns.REWARDS) do
        local z = CreateFrame("Frame", nil, f)
        z:SetSize(68, 60); z:SetPoint("TOPLEFT", 20 + (i - 1) * 68.4, -474)
        z.icon = z:CreateTexture(nil, "ARTWORK"); z.icon:SetSize(32, 32); z.icon:SetPoint("TOP")
        z.num = ns.Badge(z, 16, 13); z.num:SetPoint("TOP", 0, -38)
        ns.HintOn(z, function() return ("Rank %d: %s"):format(i, ns.Side() == "H" and u[4] or u[3]) end)
        ui.rail[i] = z
    end
    local line = ns.Fill(f, C.line, 1, "BORDER"); line:SetHeight(1); line:SetPoint("TOPLEFT", 20, -462); line:SetPoint("TOPRIGHT", -20, -462)
end

local function Draw(c)
    local g, side, class = List(), ns.Side(), Class()
    local honor, marks, set, sets = ns.GearBill()
    local icons = SetIcons(set)
    ns.SetIcon(ui.class, ns.ClassIcon(class))
    ui.set:SetText(set[3])
    -- a class with several sets: one button each, after the name of the one shown
    local x = 54 + ui.set:GetStringWidth() + 24
    for i, b in ipairs(ui.specs) do
        b:SetShown(#sets > 1 and sets[i] ~= nil)
        if sets[i] then
            b.label:SetText(sets[i][2] or ""); b.on = sets[i] == set
            b.back:SetShown(b.on); b.label:SetTextColor(unpack(b.on and C.ink or C.dim))
            b.hint = ("%s set for %s. Your choice is kept for this character"):format(sets[i][3], sets[i][2] or "")
            b:SetWidth(b.label:GetStringWidth() + 28)
            b:ClearAllPoints(); b:SetPoint("LEFT", ui.set:GetParent(), "TOPLEFT", x, -30)
            x = x + b:GetWidth() + 4
        end
    end
    local full = c.target == 14 and c.plan or ns.Simulate(setmetatable({ goal = ns.TOTAL[14], target = 14 }, { __index = c }), c.p, c.perDay)
    local function when(rank) return rank <= c.rank and "ready" or full.at[rank] and ns.Day(full.at[rank].t) or "" end
    for i, s in ipairs(ns.SLOTS) do
        local z, want = ui.slots[i], g.want[i]
        local rare, epic = set[2 + i * 2], set[3 + i * 2]
        local open = s[6] <= c.rank
        z.rank:Set(s[6], open and C.ink or C.muted, open and 1 or 0.6)
        z.when:SetText(when(s[6])); z.when:SetTextColor(unpack(open and C.steel or C.muted))
        z.rank:ClearAllPoints(); z.rank:SetPoint("TOPLEFT", z, "TOP", -(z.rank:GetWidth() + 7 + z.when:GetStringWidth()) / 2, 0)
        z.epic:Set(epic, Icon(epic, icons[i][2]), want == 2, 4, ("%s, epic: rank %d, %s Honor and the rare piece"):format(s[1], s[6], ns.Num(s[5])))
        z.rare:Set(rare, Icon(rare, icons[i][1]), want ~= nil, 3, ("%s, rare: %s Honor and %d marks of %s"):format(s[1], ns.Num(s[2]), s[4], ns.MAPS[s[3]].name))
        ns.SetIcon(z.mark, Icon(ns.MAPS[s[3]].mark, ns.MARK_ICONS[s[3]]))
        z.marks:SetText(s[4]); z.honor:SetText(ns.Num(s[2]))
    end
    for i, a in ipairs(ns.ACCESSORIES) do
        local item, icon = a[side == "A" and 1 or 3], a[side == "A" and 2 or 4]
        ui.acc[i]:Set(item, Icon(item, icon), g.acc[i], 3, ("Rank %d: %s Honor%s"):format(a[8], ns.Num(a[5]), a[6] and (" and %d marks of %s"):format(a[7], ns.MAPS[a[6]].name) or ""))
        ui.acc[i].rank:Set(a[8], C.muted, a[8] <= c.rank and 1 or 0.6)
    end
    ui.wrank:Set(14, C.muted, c.rank >= 14 and 1 or 0.6); ui.wwhen:SetText(when(14))
    local use, n = " " .. ns.USE[class] .. " ", 0
    for _, w in ipairs(ns.WEAPONS) do
        if use:find(" " .. w[1] .. " ", 1, true) and ui.weapons[n + 1] then
            n = n + 1
            local item, p = w[side == "A" and 3 or 5], ns.WEAPON_COST[w[2]]
            ui.weapons[n]:Set(item, Icon(item, w[side == "A" and 4 or 6]), g.wpn[item], 4, ("Rank 14: %s Honor and %d marks of %s"):format(ns.Num(p[1]), p[3], ns.MAPS[p[2]].name))
            ui.weapons[n]:Show()
        end
    end
    for i = n + 1, #ui.weapons do ui.weapons[i]:Hide() end

    local own, most = ns.Honor()
    ui.honorIcon:SetTexture(ns.HonorIcon())
    ui.honor:SetText(ns.Num(own or 0)); ui.bill:SetText(honor > 0 and "of " .. ns.Num(honor) or most and most > 0 and "of " .. ns.Num(most) .. " at most" or "")
    ui.honorBar:Set(honor > 0 and (own or 0) / honor or most and most > 0 and (own or 0) / most or 0)
    local each, left = HonorAMatch(), math.max(0, honor - (own or 0))
    ui.games:SetText(left > 0 and (each and ("about %s battlegrounds"):format(ns.Num(math.ceil(left / each))) or ns.Num(left) .. " left") or "")
    for key, r in pairs(ui.marks) do
        local need, have = marks[key] or 0, ns.Call(C_Item and C_Item.GetItemCount, ns.MAPS[key].mark, true) or 0
        ns.SetIcon(r.icon, Icon(ns.MAPS[key].mark, ns.MARK_ICONS[key]))
        r.bar:Set(need > 0 and have / need or have / 30)
        r.num:SetText(need > 0 and (math.min(have, need) .. " / " .. need) or tostring(have)); r.num:SetTextColor(unpack(need > 0 and C.ink or C.muted))
        local play = need > have and math.ceil((need - have) / (1 + 2 * c.p)) or 0
        r.play:SetText(play > 0 and play or ""); r.map:SetShown(play > 0); ns.SetIcon(r.map, ns.MapIcon(key))
        r.tip = ("%s: %d marks%s"):format(ns.MAPS[key].name, have, play > 0 and (", about %d battlegrounds for the %d missing (3 a win, 1 a loss)"):format(play, need - have) or "")
        r:SetAlpha(need > 0 and 1 or 0.55)
    end
    for i, z in ipairs(ui.rail) do
        ns.SetIcon(z.icon, "Interface\\Icons\\" .. ns.REWARDS[i][side == "H" and 2 or 1])
        z.icon:SetDesaturated(i > c.rank); z.icon:SetAlpha(i <= c.rank and 1 or 0.5)
        z.num:Set(i, i <= c.rank and C.ink or C.muted, i <= c.rank and 1 or 0.5)
    end
    ns.Foot("Click what you want. Blue: bought with Honor and marks. Purple: upgraded once you reach the rank", honor > 0 and left > 0 and ns.Num(left) .. " Honor left" or "")
end

ns.AddPage("gear", "Gear", { build = Build, draw = Draw })
ns.On("BAG_UPDATE_DELAYED", function() if ns.WindowShown() then ns.Changed() end end)
ns.On("GET_ITEM_INFO_RECEIVED", function() if ns.WindowShown() then ns.Changed() end end)
