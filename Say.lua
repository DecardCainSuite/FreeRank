-- FreeRank - what a Shift-click on a timer of the battleground window says in the chat, and how often it may.

local ADDON, ns = ...
local FULL = {}
for full, short in pairs(ns.SHORT) do FULL[short] = full end
local SIDE = { A = "Alliance", H = "Horde" }

-- the end of the match: always "about" and "if nothing changes", since it is an estimate; the final scores when they are known
function ns.SayEnd(s)
    if not (s and s.ends and SIDE[s.who or ""]) then return nil end
    local w, l = s.fa, s.fh
    if s.who == "H" then w, l = l, w end
    local score = w and l and (", around %s to %s"):format(ns.Num(math.floor(w + 0.5)), ns.Num(math.floor(l / 10 + 0.5) * 10)) or ""
    return ("%s wins in about %s%s, if nothing changes"):format(SIDE[s.who], ns.Clock(s.ends), score)
end

-- a row of the window: capture, flag or resurrection wave; nil when its time is not known
function ns.SayRow(r)
    if not r.left then return nil end
    local clock, name = ns.Clock, FULL[r.name] or r.name
    if r.kind == "wave" then return ("Next resurrection (%s) in %s%s"):format(name, r.exact and "" or "about ", clock(r.left)) end
    if r.kind == "flag" then
        if (r.early or 0) <= 0 then return ("%s in about %s"):format(r.name, clock(r.left)) end
        local from = r.left - r.early
        if from <= 0 then return ("%s any moment, %s at most"):format(r.name, clock(r.left)) end
        return ("%s in %s to %s"):format(r.name, clock(from), clock(r.left))
    end
    local tower = ns.POINT[r.texture] == "tower"
    -- already running when you came in: only the latest end is known
    local at = clock(r.left) .. (r.unsure and " or sooner" or "")
    if not r.theirs then return ("%s: %s in %s, hold it"):format(name, tower and "burns" or "ours", at) end
    local left = r.left - ns.RECAP
    return ("%s: %s in %s, %s"):format(name, tower and "burns" or "lost", at,
        r.unsure and "recap now" or left <= 0 and "too late to recap" or clock(left) .. " left to recap")
end

-- the same timer waits 10 seconds, another one 3
local SAME, OTHER = 10, 3
local said, last = {}, nil
function ns.SayWait(key)
    local now = GetTime()
    if said[key] and now - said[key] < SAME then return SAME - (now - said[key]), true end
    if last and now - last < OTHER then return OTHER - (now - last), false end
end
function ns.SaidAgo(key) return said[key] and GetTime() - said[key] end
function ns.MarkSaid(key) last = GetTime(); said[key] = last end
