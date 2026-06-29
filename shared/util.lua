-- Shared helpers used on both sides.

-- Load ox_lib locales from locales/<locale>.json (driven by the `ox:locale`
-- convar, defaults to 'en'). Strings are then read via locale('key', ...).
lib.locale()

Util = Util or {}

function Util.isEmsJob(jobName)
    return jobName and Config.AllowedJobs[jobName] == true
end

function Util.formatSeconds(s)
    s = math.max(0, math.floor(tonumber(s) or 0))
    local m = math.floor(s / 60)
    local r = s % 60
    return string.format('%d:%02d', m, r)
end
