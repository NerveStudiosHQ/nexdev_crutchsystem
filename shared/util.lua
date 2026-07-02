-- Shared helpers used on both sides.

-- Load ox_lib locales from locales/<Config.Locale>.json. Strings are then read
-- via locale('key', ...).
lib.locale(Config.Locale)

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

-- True when at least one Config.CrutchResources entry that declares an
-- isActiveExport is running. The server uses this to sanity-check a client's
-- "I have an external crutch" claim — the claim can only be honored on servers
-- that actually run a detectable third-party crutch resource.
function Util.externalCrutchDetectable()
    for _, entry in ipairs(Config.CrutchResources or {}) do
        if entry.isActiveExport and GetResourceState(entry.resource) == 'started' then
            return true
        end
    end
    return false
end
