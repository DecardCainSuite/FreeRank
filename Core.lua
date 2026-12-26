-- FreeRank - core: saved variables, profiles (settings), characters, safe calls, slash command.

local ADDON, ns = ...
local LFP = LibStub and LibStub("LibFreeProfiles-1.0", true)
local PREFIX = "|cffff8a3dFreeRank|r: "

function ns.Print(msg) print(PREFIX .. msg) end

-- In a battleground some answers of the game are "secret": they can be shown but not compared. Those count as no answer.
function ns.Plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
function ns.Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h = pcall(fn, ...)
    if not ok then return nil end
    local P = ns.Plain
    return P(a), P(b), P(c), P(d), P(e), P(f), P(g), P(h)
end
function ns.Field(t, key)
    if type(t) ~= "table" then return nil end
    return ns.Plain(t[key])
end
function ns.Now() return ns.Call(GetServerTime) or time() end

-- An error in one part is kept and passed to the game's error handler; the other parts go on.
function ns.Safe(where, fn, ...)
    local ok, err = pcall(fn, ...)
    if ok then return true end
    local db = ns.Store()
    db.errors = db.errors or {}
    table.insert(db.errors, { time = time(), where = where, msg = tostring(err) })
    while #db.errors > 30 do table.remove(db.errors, 1) end
    local handler = geterrorhandler and geterrorhandler()
    if handler then pcall(handler, "FreeRank " .. where .. ": " .. tostring(err)) end
    return false
end

-- one frame for every event
local events, handlers = CreateFrame("Frame"), {}
function ns.On(event, fn)
    if not handlers[event] then
        if not pcall(events.RegisterEvent, events, event) then return end
        handlers[event] = {}
    end
    table.insert(handlers[event], fn)
end
events:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(handlers[event] or {}) do ns.Safe(event, fn, ...) end
end)

-- ------------------------------------------------------------ saved variables

local DEFAULTS = {
    target = 14, perDay = 12, queue = "cta",
    bar = true, card = true, recap = true, alerts = true, ctaAlert = true, pvpButton = true,
    battle = true, score = true, captures = true, wave = true, release = true, flags = true, calls = true,
    world = true, enemies = false, enemySound = false, guild = false, group = false,
    locked = false, scale = 1, compare = true,
}
local function PrepareProfile(p)
    for k, v in pairs(DEFAULTS) do if p[k] == nil then p[k] = v end end
    p.minimap = p.minimap or { hide = false }
    p.pos = p.pos or {}
    p.callText = p.callText or {}
    return p
end

function ns.Store()
    FreeRankDB = type(FreeRankDB) == "table" and FreeRankDB or {}
    local db = FreeRankDB
    db.chars, db.profiles, db.quests = db.chars or {}, db.profiles or {}, db.quests or {}
    return db
end
-- Matches, weeks and the last known rank of this character.
function ns.Char()
    local db = ns.Store()
    local key = ns.Call(UnitGUID, "player") or "?"
    local c = db.chars[key]
    if not c then c = { matches = {}, weeks = {} }; db.chars[key] = c end
    c.name = (LFP and LFP.FullName and LFP.FullName()) or ns.Call(UnitName, "player") or c.name
    local _, class = ns.Call(UnitClass, "player")
    c.class, c.side = class or c.class, ns.Call(UnitFactionGroup, "player") == "Alliance" and "A" or "H"
    return c
end
function ns.P()
    if ns.profiles then return ns.profiles:Data() end
    ns.fallback = ns.fallback or PrepareProfile({})
    return ns.fallback
end

-- ------------------------------------------------------------ redraw
local listeners, queued = {}, false
function ns.OnChange(fn) table.insert(listeners, fn) end
-- Several changes in one frame draw once.
function ns.Changed()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        ns.context = nil
        for i, fn in ipairs(listeners) do ns.Safe("draw " .. i, fn) end
    end)
end

-- ------------------------------------------------------------ loading
ns.On("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    local db = ns.Store()
    if LFP then
        ns.profiles = LFP:New("FreeRank", db, function() ns.Changed() end, PrepareProfile, nil, { perCharacter = true })
    end
end)
ns.On("PLAYER_LOGIN", function()
    if ns.profiles then ns.profiles:EnsureCharacter(); ns.profiles:Activate() end
    ns.Char()
    ns.ready = true
end)

SLASH_FREERANK1 = "/frk"
SLASH_FREERANK2 = "/freerank"
SlashCmdList["FREERANK"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "" then ns.Toggle()
    elseif msg == "test" then ns.BattleDemo()
    elseif msg == "options" then ns.ToggleOptions()
    elseif msg == "diag" then ns.Diagnose(print)
    else ns.Print("/frk (window), /frk options, /frk test (battleground timers with sample data), /frk diag") end
end
