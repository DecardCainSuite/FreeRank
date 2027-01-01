-- FreeRank - options and profiles, in Free Hub when it is installed, in their own window otherwise. And /frk diag.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local M = ns.MEDIA

local hub = UI:New({ name = "FreeRankOptions", title = "FreeRank", sub = "Settings and profiles. The plan opens with /frk",
                     addon = ADDON, icon = M .. "icon", circle = M .. "circle", shadow = M .. "shadow", w = 860, h = 640 })
hub.o.tabs = { { "general", "General" }, { "battle", "Battlegrounds" }, { "queue", "Queue" }, { "calls", "Quick calls" }, { "world", "World and sharing" }, { "profiles", "Profiles" } }

-- a window opened from here shows in front of Free Hub (1.12), not behind it
local function Front(f) if FreeHub and FreeHub.BringToFront then FreeHub:BringToFront(f) end end

local function Build()
    if hub.frame then return end
    local pages = hub:Build()
    local function switch(c, text, key, after)
        c:Switch(text, function() return ns.P()[key] end, function(v) ns.P()[key] = v; if after then after(v) end; ns.Changed(); hub:Refresh() end)
    end
    local c = hub:Column(pages.general)
    c:Section("On screen")
    c:Buttons({ { "Open the plan", function() ns.Toggle("plan"); Front(ns.window) end, true, 130 } }, true)
    switch(c, "Compact bar", "bar")
    c:Switch("Minimap button", function() return ns.IsMinimapShown() end, function(v) ns.SetMinimapShown(v); hub:Refresh() end)
    switch(c, "Button and honorable kills on the game's PvP page", "pvpButton")
    switch(c, "Lock the windows in place", "locked")
    c:Section("Plan and gear")
    c:Switch("Count the weekly quests not turned in", ns.QuestsCounted, function(v) ns.CountQuests(v); hub:Refresh() end)
    switch(c, "Compare items with what you wear", "compare")
    c:Section("Alerts")
    switch(c, "Summary after a battleground", "card")
    switch(c, "Weekly recap", "recap")
    switch(c, "New rank, weekly cap, Honor almost full", "alerts")
    switch(c, "New Call to Arms", "ctaAlert")
    c = hub:Column(pages.queue)
    c:Section("Battleground queue")
    c:Buttons({ { "Show a sample", function() ns.QueueDemo() end, true, 130 } }, true)
    switch(c, "Your queues under the compact bar", "queueBar")
    switch(c, "Alert when a queue is paused", "pauseAlert")
    switch(c, "Sound with that alert", "pauseSound")
    switch(c, "Time left to enter, under the invitation window", "inviteTimer")
    c:Hint("The game does not say why a queue is paused. FreeRank shows who is offline, in a dungeon or in a battleground in your group. The sample is paused after 5 seconds, then ready after 22.", true)
    c = hub:Column(pages.world)
    c:Section("Open world")
    switch(c, "Write down kills and deaths", "world")
    switch(c, "Alert when an enemy player comes near", "enemies")
    switch(c, "Sound with that alert", "enemySound")
    switch(c, "Alert when you meet a player who killed you", "grudge")
    c:Section("Sharing")
    switch(c, "Share rank points with the guild", "guild", function() ns.ShareRank(true) end)
    switch(c, "Share rank points with the group", "group", function() ns.ShareRank(true) end)
    c:Hint("Only rank points, class and side are sent, to players who use FreeRank. On by default. Never in a battleground.", true)

    local b = hub:Column(pages.battle)
    b:Section("Battleground window")
    b:Buttons({ { "Show a sample", function() ns.BattleDemo(); Front(FreeRankBattle) end, true, 130 },
        { "Back to the default place", function() if not InCombatLockdown() then ns.P().pos.battle = nil; ns.ResetBattle() end end, false, 180 } }, true)
    switch(b, "Battleground window", "battle", function() ns.BattleChanged() end)
    switch(b, "FreeRank button beside it, in every battleground", "battleIcon", function() ns.BattleChanged() end)
    switch(b, "Score and time left", "score")
    switch(b, "Captures and time left to take a point back", "captures")
    switch(b, "Flag return", "flags")
    switch(b, "Resurrection wave", "wave")
    switch(b, "Release button when you die", "release")
    b:Slider("Size (%)", function() return math.floor(ns.P().scale * 100 + 0.5) end, function(v) ns.P().scale = v / 100; ns.Changed() end, { lo = 60, hi = 160, step = 5, min = 50, max = 200 })
    b = hub:Column(pages.calls)
    b:Section("Quick calls")
    switch(b, "Buttons that speak in the battleground chat", "calls")
    for _, key in ipairs(ns.MAP_ORDER) do
        b:Input(ns.MAPS[key].name, function() return ns.P().callText[key] or ns.CALLS[key] end,
            function(v) v = tostring(v or ""); ns.P().callText[key] = v ~= "" and v ~= ns.CALLS[key] and v or nil; ns.Changed() end)
    end
    b:Hint("Up to six, separated by commas. Inc, Help and Safe add the place where you were when the fight started.", true)
    switch(b, "Shift-click a timer to say it in the battleground chat", "say")

    hub:ProfilesPage(pages.profiles, { mgr = function() return ns.profiles end, title = "FreeRank", switched = function() ns.Changed(); ns.BattleChanged() end })
    hub:Refresh()
end
function ns.ToggleOptions() hub:Toggle("FreeRank", Build) end
ns.BuildOptions = Build
ns.hub = hub

ns.On("PLAYER_LOGIN", function() hub:RegisterHub("FreeRank", Build, function(show) ns.ApplyMinimapVisibility(show) end) end)

-- what the game answers, to understand a problem from a screenshot
function ns.Diagnose(say)
    local r = ns.ReadRank()
    say("FreeRank " .. (ns.Call(C_AddOns and C_AddOns.GetAddOnMetadata, ADDON, "Version") or "?"))
    if r then say(("rank %d, %d points in the rank, total %d, week %d, cap rank %s"):format(r.rank, r.pts, r.total, r.season.week, tostring(r.season.capRank)))
    else say("rank: no answer") end
    local info = ns.Call(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, ns.FACTION)
    say(("game: week number %s, cap ranks %s to %s"):format(tostring(ns.Field(info, "weekNumber")), tostring(ns.Field(info, "previousWeekProgressiveMaxLevel")), tostring(ns.Field(info, "currentWeekProgressiveMaxLevel"))))
    local key, ends, sure = ns.Cta()
    say(("Call to Arms: %s until %s (%s)"):format(ns.MAPS[key].name, date("%d/%m %H:%M", ends), sure and "calendar" or "rotation"))
    say(("honorable kills: lifetime %s, today %s"):format(tostring(ns.Call(GetPVPLifetimeStats)), tostring(ns.Call(GetPVPSessionStats))))
    local honor, most = ns.Honor()
    say("Honor " .. tostring(honor) .. " / " .. tostring(most) .. ", matches kept " .. #ns.Char().matches)
    for _, m in ipairs(ns.MAP_ORDER) do say(ns.MAPS[m].name .. ": reputation " .. tostring((ns.RepOf(m))) .. ", marks " .. tostring(ns.Call(C_Item and C_Item.GetItemCount, ns.MAPS[m].mark, true))) end
    ns.DiagnoseQueue(say)
    local map = ns.CurrentMap()
    if map then
        local model = ns.BattleModel()
        say("in " .. ns.MAPS[map].name .. ": " .. (model and #model.points or 0) .. " points read, score " .. (model and model.score and (model.score.a .. " - " .. model.score.h) or "not read")
            .. ", bases " .. (model and model.score and model.score.held and (model.score.held.A .. " - " .. model.score.held.H) or "not read") .. ", wave " .. (model and model.wave and model.wave.left and ns.Clock(model.wave.left) or "unknown"))
    end
    if map then for _, w in ipairs(ns.TopWidgets()) do say("  widget " .. w.id .. ", type " .. tostring(w.kind)) end end
    for _, kind in ipairs({ "pace", "flagPay" }) do
        for key, byBases in pairs(ns.Store()[kind] or {}) do
            for n = 0, 5 do local l = byBases[n]; if l and #l > 0 then
                say(("%s, %d bases: %s measured %d times (known: %s)"):format(ns.MAPS[key].name, n, kind == "pace" and ("%.2f points a second"):format(ns.Median({ unpack(l) })) or ns.Usual(l) .. " points a flag", #l,
                    kind == "pace" and ("%.2f"):format(ns.PACE[key][n] or 0) or tostring(ns.FLAG_PAY[n])))
            end end
        end
    end
    for _, t in ipairs(ns.Store().trail or {}) do
        local said = {}
        for _, g in ipairs(ns.TrailGaps(t)) do said[#said + 1] = ns.Clock(g.said) .. " with " .. ns.Clock(g.left) .. " really left" end
        say(ns.MAPS[t.map].name .. ", time left foreseen: " .. (#said > 0 and table.concat(said, ", ") or "too short to tell"))
    end
    local log = ns.WorldLog()
    say(("open world: %d fights written, last answers about kills:"):format(#log.fights))
    for _, line in ipairs(log.trace or {}) do say("  " .. line) end
    local errors = ns.Store().errors or {}
    say("errors: " .. #errors)
    if #errors > 0 then say(errors[#errors].where .. ": " .. errors[#errors].msg) end
end
