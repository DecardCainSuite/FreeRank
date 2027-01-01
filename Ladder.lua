-- FreeRank - who stands where: your characters, and your guild or group while sharing is on (the default).
-- What is sent, to the guild or the group only: rank points, class and side. Nothing goes out during a battleground.

local ADDON, ns = ...
local PREFIX = "FreeRank"
local lastSent, lastAsked = -1000, -1000

local function Channels()
    local p, out = ns.P(), {}
    if ns.Call(IsInInstance) == true or ns.Call(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown) == true then return out end
    if p.guild and ns.Call(IsInGuild) == true then out[#out + 1] = "GUILD" end
    if p.group then
        if ns.Call(IsInRaid) == true then out[#out + 1] = "RAID" elseif ns.Call(IsInGroup) == true then out[#out + 1] = "PARTY" end
    end
    return out
end
local function Send(text)
    for _, ch in ipairs(Channels()) do ns.Call(C_ChatInfo and C_ChatInfo.SendAddonMessage, PREFIX, text, ch) end
end
function ns.ShareRank(force)
    local c = ns.Char()
    if not c.rank or #Channels() == 0 or GetTime() - lastSent < (force and 20 or 300) then return end
    lastSent = GetTime()
    Send(("R;%d;%s;%s"):format(c.rank.total, c.class or "?", c.side or "H"))
end
-- asks the others for their points, when the page opens
function ns.AskRanks()
    if #Channels() == 0 or GetTime() - lastAsked < 120 then return end
    lastAsked = GetTime()
    Send("Q")
    ns.ShareRank(true)
end

ns.On("CHAT_MSG_ADDON", function(prefix, text, channel, sender)
    if ns.Plain(prefix) ~= PREFIX then return end
    text, channel, sender = ns.Plain(text), ns.Plain(channel), ns.Plain(sender)
    if type(text) ~= "string" or type(sender) ~= "string" then return end
    local name = sender:match("^[^%-]+")
    if name == ns.UnitFull("player") or name == ns.Call(UnitName, "player") then return end
    local p = ns.P()
    if not (channel == "GUILD" and p.guild or channel ~= "GUILD" and p.group) then return end
    if text == "Q" then
        C_Timer.After(1 + math.random() * 6, function() ns.Safe("share", ns.ShareRank, true) end)   -- not everyone at once
        return
    end
    local total, class, side = text:match("^R;(%d+);(%u+);([AH])$")
    total = tonumber(total)
    if not total or total > ns.TOTAL[14] then return end
    local db, now = ns.Store(), ns.Now()
    db.mates = db.mates or {}
    local was = db.mates[name] or {}
    -- guild, group: when they last shared there. Someone removed is still written down, so that Restore shows today's points.
    db.mates[name] = { total = total, class = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] and class or nil, side = side, t = now,
        guild = channel == "GUILD" and now or was.guild, group = channel ~= "GUILD" and now or was.group }
    ns.Changed()
end)
ns.On("PLAYER_LOGIN", function()
    ns.Call(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
    C_Timer.After(20, function() ns.Safe("share", ns.ShareRank) end)
end)
ns.On("MAJOR_FACTION_RENOWN_LEVEL_CHANGED", function() C_Timer.After(5, function() ns.Safe("share", ns.ShareRank) end) end)

function ns.RankOf(total)
    local r = 0
    for i = 1, 14 do if total >= ns.TOTAL[i] then r = i end end
    return r
end

-- ------------------------------------------------------------ the list
-- db.mates = what the others shared; db.kept and db.removed = { [name] = true }, for the whole account.
-- A player without news leaves after 14 days, unless kept. Someone removed stays out until restored, even when they share again.
local KEEP = 14 * ns.DAY

-- when the season of this character started; nil when the game has not told the week
local function SeasonStart()
    local s = (ns.Char().rank or {}).season
    return s and s.start
end
local function Source(m, now)
    if m.guild and now - m.guild <= KEEP then return "guild" end
    return m.group and "group" or m.guild and "guild" or nil
end
-- Every player known: { { name, total, class, me = "you" | "alt" | nil, from = "guild" | "group" | nil, t, kept, removed }, ... },
-- the most advanced first. total is nil when the points known are those of an earlier season.
local function Everyone()
    local db, out, taken = ns.Store(), {}, {}
    local mates, kept, removed = db.mates or {}, db.kept or {}, db.removed or {}
    local mine, now, start = ns.Char(), ns.Now(), SeasonStart()
    for _, c in pairs(db.chars) do
        if c.rank and c.rank.total then
            local own = tostring(c.name or "?"):match("^[^%-]+"):gsub("%s+$", "")
            local name = c == mine and "You" or own
            taken[own] = true
            if c.name then taken[c.name] = true end
            local old = c ~= mine and start and c.rank.read and c.rank.read < start
            out[#out + 1] = { name = name, total = not old and c.rank.total or nil, class = c.class, me = c == mine and "you" or "alt", removed = c ~= mine and removed[name] or nil }
        end
    end
    local p = ns.P()
    local sharing = p.guild or p.group
    for name, m in pairs(mates) do
        if not (kept[name] or removed[name]) and now - math.max(m.t, m.back or 0) > KEEP then mates[name] = nil
        elseif not taken[name] then
            local old = start and m.t < start
            if kept[name] or removed[name] or sharing and not old then
                out[#out + 1] = { name = name, total = not old and m.total or nil, class = m.class, from = Source(m, now), t = m.t, kept = kept[name], removed = removed[name] }
            end
        end
    end
    table.sort(out, function(a, b)
        local x, y = a.total or -1, b.total or -1
        if x ~= y then return x > y end
        return a.name < b.name
    end)
    return out
end
-- who is on the Ladder, and who was removed from it
function ns.Ranking()
    local on, off = {}, {}
    for _, p in ipairs(Everyone()) do local to = p.removed and off or on; to[#to + 1] = p end
    return on, off
end
-- a filter: "all", "guild", "group" or "kept"
function ns.InFilter(p, filter) return filter == "all" or filter == "kept" and p.kept or filter == p.from end
-- the names that Clear takes away: not the kept ones, not your characters
function ns.Clearable(filter)
    local out = {}
    for _, p in ipairs((ns.Ranking())) do if not p.me and not p.kept and ns.InFilter(p, filter) then out[#out + 1] = p.name end end
    return out
end

-- Every change can be undone, the last one first, until the window closes.
local undo = {}
local function Change(said, names, fn)
    local db = ns.Store()
    db.mates, db.kept, db.removed = db.mates or {}, db.kept or {}, db.removed or {}
    local step = { said = said }
    for _, name in ipairs(names) do
        step[#step + 1] = { name = name, mate = db.mates[name], kept = db.kept[name], removed = db.removed[name] }
        fn(db, name)
    end
    undo[#undo + 1] = step
    ns.Changed()
end
-- someone let go, or put back, after a long silence does not vanish at once
local function Stay(db, name) if db.mates[name] then db.mates[name].back = ns.Now() end end
local function Players(n) return n .. (n == 1 and " player" or " players") end
ns.Players = Players
function ns.KeepPlayer(name, keep)
    Change(name .. (keep and " kept" or " no longer kept"), { name }, function(db) db.kept[name] = keep or nil; if not keep then Stay(db, name) end end)
end
function ns.RemovePlayer(name) Change(name .. " removed", { name }, function(db) db.removed[name] = true; db.kept[name] = nil end) end
function ns.RestorePlayers(names)
    Change(#names == 1 and names[1] .. " restored" or Players(#names) .. " restored", names, function(db, name) db.removed[name] = nil; Stay(db, name) end)
end
function ns.ClearPlayers(filter)
    local names = ns.Clearable(filter)
    if #names > 0 then Change(Players(#names) .. " cleared", names, function(db, name) db.mates[name] = nil end) end
end
function ns.LastChange() return undo[#undo] and undo[#undo].said end
function ns.UndoChange()
    local step = table.remove(undo)
    if not step then return end
    local db = ns.Store()
    for _, o in ipairs(step) do
        db.mates[o.name] = db.mates[o.name] or o.mate          -- points received since then are newer
        db.kept[o.name], db.removed[o.name] = o.kept, o.removed
    end
    ns.Changed()
end
function ns.ForgetChanges() undo = {} end
