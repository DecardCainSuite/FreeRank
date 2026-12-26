-- FreeRank - world PvP: kills and deaths by zone and by player, and the alert when an enemy player comes near.
-- The combat log is closed to addons on this client. A kill is read in the game's honor line, a death in its death recap,
-- and who the others are on the target, the mouse and the nameplates. Everything stays on this computer.

local ADDON, ns = ...

local seen = {}            -- what is known of each enemy player met: [name] = { class, level, guild, onMe }

function ns.WorldLog()
    local c = ns.Char()
    c.world = c.world or { zones = {}, foes = {}, weeks = {} }
    return c.world
end
local function Outside() return ns.Call(IsInInstance) ~= true end

-- "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)" as a pattern; the values in the order of the format's numbers
function ns.ReadFormat(text, fmt)
    if type(text) ~= "string" or type(fmt) ~= "string" then return nil end
    local order, n = {}, 0
    local pattern = fmt:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", function(c) return "%" .. c end)
    -- the escape above also turned "%1$s" into "%1%$s"
    pattern = pattern:gsub("%%(%d*)(%%?%$?)([sd])", function(i, _, kind)
        n = n + 1
        order[n] = tonumber(i) or n
        return kind == "d" and "([%d%.,]+)" or "(.-)"
    end)
    local got = { text:match("^" .. pattern .. "$") }
    if #got == 0 then return nil end
    local out = {}
    for i, v in ipairs(got) do out[order[i]] = v end
    return out[1], out
end

-- ------------------------------------------------------------ who is around
local function Enemy(unit)
    return ns.Call(UnitExists, unit) == true and ns.Call(UnitIsPlayer, unit) == true and ns.Call(UnitCanAttack, "player", unit) == true
end
local function Look(unit)
    if not Enemy(unit) then return nil end
    local name = ns.Call(UnitName, unit)
    if type(name) ~= "string" or name == "" then return nil end
    local e = seen[name] or {}
    seen[name] = e
    local _, class = ns.Call(UnitClass, unit)
    e.class = class or e.class
    e.level = ns.Call(UnitLevel, unit) or e.level
    e.guild = ns.Call(GetGuildInfo, unit) or e.guild
    if ns.Call(UnitIsUnit, unit .. "target", "player") == true then e.onMe = GetTime() end
    return name, e
end

local told = {}
local function Near(unit)
    if not Outside() then return end
    local name, e = Look(unit)
    if not name or not ns.P().enemies then return end
    local now = GetTime()
    if told[name] and now - told[name] < 120 then return end
    told[name] = now
    local class = e.class and ns.Call(UnitClass, unit) or "Enemy player"
    local level = e.level and e.level > 0 and ("level " .. e.level .. " ") or ""
    local grudge = ns.WorldLog().foes[name]
    ns.Toast(ns.ClassIcon(e.class), name, level .. class .. (grudge and (", %d - %d"):format(grudge.k, grudge.d) or ""), true)
    if ns.P().enemySound then ns.Call(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master") end
end
function ns.ClassIcon(class)
    return "Interface\\Icons\\" .. (class and ("ClassIcon_" .. class:sub(1, 1) .. class:sub(2):lower()) or "INV_Misc_QuestionMark")
end
ns.On("NAME_PLATE_UNIT_ADDED", function(unit) Near(ns.Plain(unit) or "none") end)
ns.On("PLAYER_TARGET_CHANGED", function() if Outside() then Look("target") end end)
ns.On("UPDATE_MOUSEOVER_UNIT", function() if Outside() then Look("mouseover") end end)

-- ------------------------------------------------------------ kills and deaths
function ns.AddWorld(kind, name)                       -- kind: "k" (you killed them) or "d" (they killed you)
    local log = ns.WorldLog()
    local zone = ns.Call(GetRealZoneText) or "?"
    local sub = ns.Call(GetSubZoneText)
    local z = log.zones[zone] or { k = 0, d = 0 }
    log.zones[zone] = z
    z[kind] = z[kind] + 1
    local r = ns.ReadRank()
    local week = r and r.season.week or 0
    local w = log.weeks[week] or { k = 0, d = 0 }
    log.weeks[week] = w
    w[kind] = w[kind] + 1
    if name then
        local f, e = log.foes[name] or { k = 0, d = 0 }, seen[name] or {}
        log.foes[name] = f
        f[kind] = f[kind] + 1
        f.t, f.zone = ns.Now(), sub and sub ~= "" and sub or zone
        f.class, f.level, f.guild = e.class or f.class, e.level or f.level, e.guild or f.guild
        -- the oldest ones leave when the list gets long
        local n, old = 0, nil
        for key, v in pairs(log.foes) do n = n + 1; if not old or v.t < log.foes[old].t then old = key end end
        if n > 300 then log.foes[old] = nil end
    end
    ns.Changed()
end

ns.On("CHAT_MSG_COMBAT_HONOR_GAIN", function(text)
    text = ns.Plain(text)
    if not text or not Outside() or not ns.P().world then return end
    local name = ns.ReadFormat(text, ns.Plain(COMBATLOG_HONORGAIN)) or ns.ReadFormat(text, ns.Plain(COMBATLOG_HONORGAIN_NO_RANK))
    if name then ns.AddWorld("k", name) end
end)

local function Killer(diedAt, wall)
    local events = ns.Call(C_DeathRecap and C_DeathRecap.GetRecapEvents)
    if type(events) ~= "table" then return nil end
    local newest, blow
    for i = 1, 50 do
        local e = ns.Field(events, i)
        if type(e) ~= "table" then break end
        local t, over = ns.Field(e, "timestamp"), ns.Field(e, "overkill")
        if type(t) == "number" and (not newest or t > newest.t) then newest = { t = t, e = e } end
        if type(over) == "number" and over > 0 then blow = e end
    end
    -- an older death's recap can still be there
    if not newest or math.min(math.abs(newest.t - diedAt), math.abs(newest.t - wall)) > 20 then return nil end
    local e = blow or newest.e
    local guid, name = ns.Field(e, "sourceGUID"), ns.Field(e, "sourceName")
    if type(guid) == "string" and guid:sub(1, 7) == "Player-" and guid ~= ns.Call(UnitGUID, "player") and type(name) == "string" then
        return (name:match("^[^%-]+"))
    end
    return false                                      -- read: no player did it
end
ns.On("PLAYER_DEAD", function()
    if not Outside() or not ns.P().world then return end
    local at, wall, clock = ns.Now(), time(), GetTime()
    local waits = { 0.5, 1, 1.5, 3 }
    local function try(i)
        C_Timer.After(waits[i], function()
            ns.Safe("death", function()
                local name = Killer(at, wall)
                if name then ns.AddWorld("d", name) return end
                if name == nil and waits[i + 1] then try(i + 1) return end
                if name == nil then
                    -- no recap at all: the last enemy player who had you as a target
                    local best, last
                    for n, e in pairs(seen) do if e.onMe and clock - e.onMe < 15 and (not last or e.onMe > last) then best, last = n, e.onMe end end
                    if best then ns.AddWorld("d", best) end
                end
            end)
        end)
    end
    try(1)
end)
