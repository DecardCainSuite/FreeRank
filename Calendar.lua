-- FreeRank - Call to Arms: read in the game's calendar, which gives exact dates; the known rotation otherwise.
-- The calendar's answers are secret during a match, so it is read outside of one and kept.

local ADDON, ns = ...

-- server clock - epoch time, to the quarter of an hour (zones are never finer)
function ns.WallOffset()
    local c = ns.Call(C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime)
    if type(c) ~= "table" or not ns.Plain(c.year) then return ns.wallOffset or 0 end
    ns.wallOffset = math.floor((ns.WallSeconds(c) - ns.Now()) / 900 + 0.5) * 900
    return ns.wallOffset
end

function ns.Cta(t)
    return ns.CtaAt(t or ns.Now(), ns.WallOffset(), ns.Store().cta)
end

-- the battlegrounds' names as this client writes them
local function MapNames()
    local out = {}
    for key, m in pairs(ns.MAPS) do
        local info = ns.Call(C_Map and C_Map.GetMapInfo, m.ui)
        out[key] = { m.name:lower(), (ns.Field(info, "name") or m.name):lower() }
    end
    return out
end

local function ReadCalendar()
    local cal = C_Calendar
    if not (cal and cal.GetMonthInfo) or IsInInstance() then return end
    local today, month = ns.Call(C_DateAndTime.GetCurrentCalendarTime), ns.Call(cal.GetMonthInfo, 0)
    if not (today and month and month.month) then return end
    local names, offset, found, list = MapNames(), ns.WallOffset(), {}, {}
    -- the calendar counts months from the one it shows
    local first = (today.year - month.year) * 12 + today.month - month.month
    for ahead = 0, 27 do
        local off, day = first, today.monthDay + ahead
        local info = ns.Call(cal.GetMonthInfo, off)
        if not info then break end
        if day > info.numDays then day = day - info.numDays; off = off + 1 end
        for i = 1, ns.Call(cal.GetNumDayEvents, off, day) or 0 do
            local e = ns.Call(cal.GetDayEvent, off, day, i)
            local title = ns.Field(e, "title")
            if type(title) == "string" and ns.Field(e, "calendarType") == "HOLIDAY" then
                for key, n in pairs(names) do
                    if title:lower():find(n[1], 1, true) or title:lower():find(n[2], 1, true) then
                        local from, to = ns.WallSeconds(e.startTime) - offset, ns.WallSeconds(e.endTime) - offset
                        if to > from and to - from <= 9 * ns.DAY and not found[from .. key] then
                            found[from .. key] = true
                            list[#list + 1] = { from = from, to = to, key = key }
                        end
                    end
                end
            end
        end
    end
    if #list > 0 then ns.Store().cta = list; ns.Changed() end
end

ns.On("CALENDAR_UPDATE_EVENT_LIST", ReadCalendar)
ns.On("PLAYER_LOGIN", function()
    C_Timer.After(8, function()
        if C_Calendar and C_Calendar.OpenCalendar and not IsInInstance() then ns.Safe("calendar", C_Calendar.OpenCalendar) end
    end)
end)

-- tells once when the battleground of the week changes
function ns.CheckCta()
    local key = ns.Cta()
    local char = ns.Char()
    if char.ctaSeen and char.ctaSeen ~= key and ns.P().ctaAlert then
        local win, loss = ns.Pay(char.matches, true)
        ns.Toast(ns.MapIcon(key), "Call to Arms: " .. ns.MAPS[key].name, ("+%d / +%d"):format(win, loss))
    end
    char.ctaSeen = key
end
