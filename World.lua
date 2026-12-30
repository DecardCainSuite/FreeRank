-- FreeRank - world PvP: kills and deaths by zone and by player, and the alert when an enemy player comes near.
-- The combat log is closed to addons on this client. A kill is read in the game's "party kill" event (your killing blows, honor
-- or not) and in its honor line (the kills you helped with), a death in its death recap; who the others are, on their identifier,
-- the target, the mouse and the nameplates. What was not seen stays unknown. Everything stays on this computer.

local ADDON, ns = ...

local seen = {}            -- what is known of each enemy player met: [name] = { class, race, level, guild, fight = last time in a fight with you }
local allies = {}          -- [name] = last time a member of the group was fighting near you
local FIGHT = 12           -- seconds: who was in the fight that just ended
local KEPT = 200           -- fights kept

function ns.WorldLog()
    local c = ns.Char()
    c.world = c.world or { zones = {}, foes = {}, weeks = {} }
    c.world.fights, c.world.classes = c.world.fights or {}, c.world.classes or {}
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
    local name = ns.UnitFull(unit)
    if not name then return nil end
    local e = seen[name] or {}
    seen[name] = e
    local _, class = ns.Call(UnitClass, unit)
    e.class = class or e.class
    e.race = ns.Call(UnitRace, unit) or e.race
    e.level = ns.Call(UnitLevel, unit) or e.level
    e.guild = ns.Call(GetGuildInfo, unit) or e.guild
    local at = unit .. "target"
    if ns.Call(UnitIsUnit, at, "player") == true or ns.Call(UnitPlayerOrPetInParty, at) == true or ns.Call(UnitPlayerOrPetInRaid, at) == true
        or unit == "target" and ns.Call(UnitAffectingCombat, unit) == true and ns.Call(UnitAffectingCombat, "player") == true then e.fight = GetTime() end
    -- someone written down before, met again: what was missing is filled in
    local f = ns.WorldLog().foes[name]
    if f then f.class, f.race, f.level, f.guild = e.class or f.class, e.race or f.race, e.level or f.level, e.guild or f.guild end
    return name, e
end
-- Class, race and name from a player's identifier: the game knows them even when the player was never targeted.
local function FromGuid(guid)
    local _, class, race, _, _, first, surname = ns.Call(GetPlayerInfoByGUID, guid)
    local name = ns.JoinName(first, surname)
    if not name then return nil end
    local e = seen[name] or {}
    seen[name] = e
    e.class, e.race = class ~= "" and class or e.class, race ~= "" and race or e.race
    return name
end
local function IsPlayerGuid(guid) return type(guid) == "string" and guid:sub(1, 7) == "Player-" end

-- while you fight, once a second: who has you or your group as a target, and who of the group fights near you
local function Watch()
    if ns.Call(UnitAffectingCombat, "player") ~= true or not Outside() then return end
    Look("target")
    for i = 1, 40 do Look("nameplate" .. i) end
    local raid, n = ns.Call(IsInRaid) == true, ns.Call(GetNumGroupMembers) or 0
    for i = 1, raid and n or math.min(4, n) do
        local unit = (raid and "raid" or "party") .. i
        if ns.Call(UnitIsUnit, unit, "player") ~= true and ns.Call(UnitIsVisible, unit) == true and ns.Call(UnitAffectingCombat, unit) == true then
            local name = ns.UnitFull(unit)
            if name then allies[name] = GetTime() end
        end
    end
end
C_Timer.NewTicker(1, function() ns.Safe("watch", Watch) end)
local function Count(list, at, also)
    local n, now = 0, GetTime()
    for name, e in pairs(list) do
        local t = at(e)
        if t and now - t <= FIGHT or also and also[name] then n = n + 1 end
    end
    return n
end

local told, met = {}, {}
local function Met(unit, plate)
    if not Outside() then return end
    local name, e = Look(unit)
    if not name then return end
    local p, now, foe = ns.P(), GetTime(), ns.WorldLog().foes[name]
    local grudge = p.grudge and foe and foe.d > 0 and not (met[name] and now - met[name] < 300)
    local near = plate and p.enemies and not (told[name] and now - told[name] < 120)
    if not (grudge or near) then return end
    told[name], met[name] = now, now
    ns.Toast(ns.ClassIcon(e.class), name, ns.Who(e) .. (foe and (", killed you %d, you %d"):format(foe.d, foe.k) or ""), true)
    if near and p.enemySound then ns.Call(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master") end
end
function ns.ClassIcon(class)
    return "Interface\\Icons\\" .. (class and ("ClassIcon_" .. class:sub(1, 1) .. class:sub(2):lower()) or "INV_Misc_QuestionMark")
end
function ns.ClassName(class) return class and (type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE[class] or class:sub(1, 1) .. class:sub(2):lower()) end
-- "60 Undead Rogue"; a part that was not seen is left out, and "unknown" when nothing was
function ns.Who(e)
    local out = {}
    if e.level and e.level ~= 0 then out[1] = e.level > 0 and tostring(e.level) or "??" end
    if e.race then out[#out + 1] = e.race end
    if e.class then out[#out + 1] = ns.ClassName(e.class) end
    return #out > 0 and table.concat(out, " ") or "unknown"
end
ns.On("NAME_PLATE_UNIT_ADDED", function(unit) Met(ns.Plain(unit) or "none", true) end)
ns.On("PLAYER_TARGET_CHANGED", function() Met("target") end)
ns.On("UPDATE_MOUSEOVER_UNIT", function() Met("mouseover") end)

-- ------------------------------------------------------------ kills and deaths
-- Was it fair? "even", "more" (more enemies than you were), "less", "high" / "low" (four levels or more apart), nil when not known.
function ns.Fair(f)
    if not (f.n and f.a) then return nil end
    if f.n > f.a then return "more" elseif f.a > f.n then return "less" end
    if not f.level or f.level == 0 or not f.mine then return nil end
    if f.level < 0 or f.level - f.mine >= 4 then return "high" elseif f.mine - f.level >= 4 then return "low" end
    return "even"
end
-- kind: "k" (you killed them) or "d" (they killed you). with: { [name] = true } of enemies known to be in the fight.
function ns.AddWorld(kind, name, with, blow)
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
    local place = sub and sub ~= "" and sub or zone
    local e = name and seen[name] or {}
    if name then
        local f = log.foes[name] or { k = 0, d = 0 }
        log.foes[name] = f
        f[kind] = f[kind] + 1
        f.t, f.zone = ns.Now(), place
        f.class, f.race, f.level, f.guild = e.class or f.class, e.race or f.race, e.level or f.level, e.guild or f.guild
        -- the oldest ones leave when the list gets long
        local n, old = 0, nil
        for key, v in pairs(log.foes) do n = n + 1; if not old or v.t < log.foes[old].t then old = key end end
        if n > 300 then log.foes[old] = nil end
    end
    if e.class then
        local c = log.classes[e.class] or { k = 0, d = 0 }
        log.classes[e.class] = c
        c[kind] = c[kind] + 1
    end
    with = with or {}
    if name then with[name] = true; seen[name] = e end
    local fight = { t = ns.Now(), kind = kind, name = name, class = e.class, race = e.race, level = e.level, guild = e.guild, zone = place, blow = blow,
        n = math.max(1, Count(seen, function(v) return v.fight end, with)), a = 1 + Count(allies, function(v) return v end), mine = ns.Call(UnitLevel, "player") }
    table.insert(log.fights, fight)
    while #log.fights > KEPT do table.remove(log.fights, 1) end
    ns.Changed()
    return fight
end

-- The last things the game said about kills, kept in the saved data to understand one that is missing (/frk diag).
local function Trace(what)
    local log = ns.WorldLog()
    log.trace = log.trace or {}
    table.insert(log.trace, date("%d/%m %H:%M:%S") .. " " .. what)
    while #log.trace > 12 do table.remove(log.trace, 1) end
end
-- The same kill can come twice, by its event and by its honor line.
local recent = {}
local function Kill(name, blow)
    local now = GetTime()
    for i = #recent, 1, -1 do
        local r = recent[i]
        if now - r.t > 8 then table.remove(recent, i)
        elseif r.blow ~= blow and (r.name == name or r.name and name and (r.name:find(name .. " ", 1, true) == 1 or name:find(r.name .. " ", 1, true) == 1) or not (r.name and name) and now - r.t < 2) then
            r.fight.blow = true                            -- told by both now
            table.remove(recent, i)
            return
        end
    end
    recent[#recent + 1] = { name = name, t = now, blow = blow, fight = ns.AddWorld("k", name, nil, blow or nil) }
end
ns.On("PARTY_KILL", function(attacker, victim)
    if not Outside() or not ns.P().world then return end
    attacker, victim = ns.Plain(attacker), ns.Plain(victim)
    if not (attacker and victim) then Trace("party kill, hidden") return end
    if not IsPlayerGuid(victim) then return end
    local mine = attacker == ns.Call(UnitGUID, "player") or attacker == ns.Call(UnitGUID, "pet")
    Trace("party kill, " .. (mine and "yours" or "of the group"))
    if not mine then return end
    local function try(left)
        local name = FromGuid(victim)
        if name or left == 0 then Kill(name, true) else C_Timer.After(0.4, function() ns.Safe("kill", try, left - 1) end) end
    end
    try(3)
end)
ns.On("CHAT_MSG_COMBAT_HONOR_GAIN", function(text)
    text = ns.Plain(text)
    if not text or not Outside() or not ns.P().world then return end
    Trace("honor: " .. text)
    local name = ns.ReadFormat(text, ns.Plain(COMBATLOG_HONORGAIN)) or ns.ReadFormat(text, ns.Plain(COMBATLOG_HONORGAIN_NO_RANK))
    if name then Kill(ns.JoinName(name), false) end
end)

-- Who killed you: name, { [name] = true } of every player in the recap. false: read, and no player did it. nil: nothing to read yet.
local function Killer(diedAt, wall)
    local events = ns.Call(C_DeathRecap and C_DeathRecap.GetRecapEvents)
    if type(events) ~= "table" then return nil end
    local newest, blow, last, with
    for i = 1, 50 do
        local e = ns.Field(events, i)
        if type(e) ~= "table" then break end
        local t, over = ns.Field(e, "timestamp"), ns.Field(e, "overkill")
        if type(t) == "number" and (not newest or t > newest) then newest = t end
        local guid, name = ns.Field(e, "sourceGUID"), ns.JoinName(ns.Field(e, "sourceName"))
        if IsPlayerGuid(guid) and guid ~= ns.Call(UnitGUID, "player") then
            name = FromGuid(guid) or name
            if name then
                with = with or {}
                with[name] = true
                seen[name] = seen[name] or {}
                if not last or type(t) == "number" and t >= last.t then last = { t = t or 0, name = name } end
                if type(over) == "number" and over > 0 then blow = name end
            end
        end
    end
    -- an older death's recap can still be there
    if not newest or math.min(math.abs(newest - diedAt), math.abs(newest - wall)) > 20 then return nil end
    return blow or last and last.name or false, with
end
ns.On("PLAYER_DEAD", function()
    if not Outside() or not ns.P().world then return end
    local at, wall, clock = ns.Now(), time(), GetTime()
    local waits = { 0.5, 1, 1.5, 3 }
    local function try(i)
        C_Timer.After(waits[i], function()
            ns.Safe("death", function()
                local name, with = Killer(at, wall)
                if name then ns.AddWorld("d", name, with) return end
                if name == nil and waits[i + 1] then try(i + 1) return end
                if name == nil then
                    -- no recap at all: the last enemy player who had you as a target
                    local best, last
                    for n, e in pairs(seen) do if e.fight and clock - e.fight < 15 and (not last or e.fight > last) then best, last = n, e.fight end end
                    if best then ns.AddWorld("d", best) end
                end
            end)
        end)
    end
    try(1)
end)
