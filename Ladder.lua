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
    local db = ns.Store()
    db.mates = db.mates or {}
    db.mates[name] = { total = total, class = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] and class or nil, side = side, t = ns.Now() }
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
-- { { name, total, class, me = "you" | "alt" | nil }, ... }, the most advanced first
function ns.Ranking()
    local db, out, taken = ns.Store(), {}, {}
    local mine = ns.Char()
    for _, c in pairs(db.chars) do
        if c.rank and c.rank.total then
            local name = c == mine and "You" or tostring(c.name or "?"):match("^[^%-]+"):gsub("%s+$", "")
            taken[name] = true
            if c.name then taken[c.name] = true end
            out[#out + 1] = { name = name, total = c.rank.total, class = c.class, me = c == mine and "you" or "alt" }
        end
    end
    local p = ns.P()
    if p.guild or p.group then
        for name, m in pairs(db.mates or {}) do
            if ns.Now() - m.t > 14 * ns.DAY then db.mates[name] = nil
            elseif not taken[name] then out[#out + 1] = { name = name, total = m.total, class = m.class } end
        end
    end
    table.sort(out, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.name < b.name end)
    return out
end
