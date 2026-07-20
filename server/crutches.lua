-- ============================================================================
-- nexdev_crutchsystem — Server crutch logic
-- Source of truth for who is currently crutched. Two paths feed it:
--   * useCrutch() — player used the inventory item
--   * forceApply() — EMS/admin auto-force
-- The client client/crutches.lua also reports its own toggle/unequip back to
-- the server so the server stays in sync if the player manually toggles off.
-- ============================================================================

local uses          = {} -- per-source use counter (item-consume tracker)
local forcedPlayers = {} -- [src] = { expiresAt = epochSec, sourceLabel = ... }
local equipped      = {} -- [src] = true (currently has the prop attached)
local lastAction    = {} -- [src..':'..action] = gameTimerMs (rate limit)

-- ----------------------------------------------------------------------------
-- Helpers
-- ----------------------------------------------------------------------------
local function notify(src, msg, kind)
    TriggerClientEvent('ox_lib:notify', src, {
        title       = 'Crutch System',
        description = msg,
        type        = kind or 'inform',
        position    = 'top-right',
    })
end

local function getUses(src)
    uses[src] = uses[src] or 0
    return uses[src]
end

-- Returns true if the source is rate-limited for the given action.
local function rateLimited(src, action, cooldownMs)
    local key  = src .. ':' .. action
    local now  = GetGameTimer()
    local last = lastAction[key] or 0
    if (now - last) < cooldownMs then return true end
    lastAction[key] = now
    return false
end

local function hasCrutchOn(src)
    if equipped[src] then return true end
    if forcedPlayers[src] then return true end
    return false
end

-- Exposed for other resources to check.
exports('IsPlayerCrutched', function(src) return hasCrutchOn(tonumber(src) or 0) end)

-- ----------------------------------------------------------------------------
-- ox_inventory item use
-- ----------------------------------------------------------------------------
local function useCrutch(source, item, slot, data)
    if not source or source <= 0 then return end
    if not Config.CrutchItem then return end -- item-use path disabled
    if rateLimited(source, 'use', 250) then return end

    local current = getUses(source) + 1
    uses[source] = current

    -- The client toggles on/off based on its own local state; treat any
    -- "use" event as a toggle and let the client tell us the resulting state.
    TriggerClientEvent('nexdev_crutchsystem:client:crutch', source)

    if current >= Config.TimeUsedBeforeDelete then
        Wait(50)
        local removed = Bridge.RemoveItem(source, Config.CrutchItem, 1, slot)
        if removed then
            notify(source, locale('info.broken'), 'error')
            Logs.send('item_broken', 'Crutch Item Broke', nil, {
                Logs.field('Player', Logs.playerBlock(source), true),
                Logs.field('Uses', tostring(Config.TimeUsedBeforeDelete), true),
            })
        end
        uses[source] = 0
    else
        local left = Config.TimeUsedBeforeDelete - current
        notify(source, locale('info.uses_left', left), 'inform')
    end
end

exports('useCrutch', useCrutch)

-- Client → server sync. Tells us the canonical equipped state on the client.
RegisterNetEvent('nexdev_crutchsystem:server:reportState', function(isEquipped)
    local src = source
    if not src or src <= 0 then return end
    equipped[src] = (isEquipped == true) or nil
end)

-- ----------------------------------------------------------------------------
-- Force lifecycle
-- ----------------------------------------------------------------------------
local function forceApply(target, duration, label)
    target = tonumber(target)
    if not target or target <= 0 then return false end
    if not GetPlayerName(target) then return false end

    duration = tonumber(duration) or Config.ForceDuration
    if duration <= 0 then duration = Config.ForceDuration end

    if Config.ForceGiveItem and Config.CrutchItem then
        local count = Bridge.HasItem(target, Config.CrutchItem) or 0
        if count < 1 then
            local added = Bridge.AddItem(target, Config.CrutchItem, Config.ForceItemAmount or 1)
            if not added then
                notify(target, "EMS tried to give you a crutch but your inventory is full.", 'error')
            end
        end
    end

    forcedPlayers[target] = {
        expiresAt   = os.time() + duration,
        sourceLabel = label or 'EMS',
    }
    equipped[target] = true

    TriggerClientEvent('nexdev_crutchsystem:client:forceCrutch', target, duration)
    return true
end

local function clearForce(target)
    target = tonumber(target)
    if not target or target <= 0 then return false end
    forcedPlayers[target] = nil
    TriggerClientEvent('nexdev_crutchsystem:client:clearForce', target)
    return true
end

local function removeCrutch(target)
    target = tonumber(target)
    if not target or target <= 0 then return false end
    if not GetPlayerName(target) then return false end
    forcedPlayers[target] = nil
    equipped[target]      = nil
    uses[target]          = 0
    TriggerClientEvent('nexdev_crutchsystem:client:forceRemove', target)
    return true
end

-- Internals shared with sibling server files (admin.lua). They call these
-- directly — not the exports below — so their actions log under the richer
-- 'admin' event instead of double-logging through the export wrappers.
CrutchCore = {
    forceApply   = forceApply,
    clearForce   = clearForce,
    removeCrutch = removeCrutch,
}

-- Exported entry points are what third-party resources (ambulance jobs) call,
-- so they log under the 'force' event.
exports('ForceCrutch', function(target, duration, label)
    local ok = forceApply(target, duration, label)
    if ok then
        local applied = tonumber(duration)
        if not applied or applied <= 0 then applied = Config.ForceDuration end
        Logs.send('force', 'Crutch Forced (export)', nil, {
            Logs.field('Target', Logs.playerBlock(target), true),
            Logs.field('Duration', Util.formatSeconds(applied), true),
            Logs.field('Source', tostring(label or 'EMS'), true),
        })
    end
    return ok
end)
exports('ClearForce', clearForce)
exports('RemoveCrutch', function(target)
    local ok = removeCrutch(target)
    if ok then
        Logs.send('force', 'Crutch Removed (export)', nil, {
            Logs.field('Target', Logs.playerBlock(target), true),
        })
    end
    return ok
end)
exports('ListForced', function()
    local list = {}
    for src, data in pairs(forcedPlayers) do
        list[#list + 1] = {
            id          = src,
            name        = GetPlayerName(src) or '?',
            secondsLeft = math.max(0, (data.expiresAt - os.time())),
            sourceLabel = data.sourceLabel,
        }
    end
    return list
end)

-- ----------------------------------------------------------------------------
-- Distance helper (server-trusted)
-- ----------------------------------------------------------------------------
local function distanceBetween(a, b)
    local pedA = GetPlayerPed(a)
    local pedB = GetPlayerPed(b)
    if pedA == 0 or pedB == 0 then return math.huge end
    return #(GetEntityCoords(pedA) - GetEntityCoords(pedB))
end

-- ----------------------------------------------------------------------------
-- EMS net events
-- ----------------------------------------------------------------------------
local function emsGive(src, targetId)
    if rateLimited(src, 'emsGive', 500) then return end
    targetId = tonumber(targetId)
    if not targetId or targetId <= 0 or targetId == src then return end

    if not Util.isEmsJob(Bridge.GetJob(src)) then
        notify(src, locale('ems.not_ems'), 'error')
        return
    end

    if not GetPlayerName(targetId) then
        notify(src, locale('ems.invalid_target'), 'error')
        return
    end

    if distanceBetween(src, targetId) > (Config.GiveDistance or Config.RemoveDistance) then
        notify(src, locale('ems.too_far'), 'error')
        return
    end

    -- Only require/consume a physical item when the item path is enabled.
    if Config.CrutchItem then
        local hasCrutch = Bridge.HasItem(src, Config.CrutchItem) or 0
        if hasCrutch < 1 then
            notify(src, locale('ems.no_crutch_self'), 'error')
            return
        end

        if not Bridge.RemoveItem(src, Config.CrutchItem, 1) then
            notify(src, locale('ems.could_not_remove'), 'error')
            return
        end
    end

    forceApply(targetId, nil, 'EMS')
    notify(src, locale('ems.gave', targetId), 'success')
    notify(targetId, locale('ems.prescribed'), 'inform')
    Logs.send('ems_give', 'EMS Prescribed a Crutch', nil, {
        Logs.field('EMS', Logs.playerBlock(src), true),
        Logs.field('Patient', Logs.playerBlock(targetId), true),
        Logs.field('Force duration', Util.formatSeconds(Config.ForceDuration), true),
    })
end

local function emsRemove(src, targetId)
    if rateLimited(src, 'emsRemove', 500) then return end
    targetId = tonumber(targetId)
    if not targetId or targetId <= 0 or targetId == src then return end

    if not Util.isEmsJob(Bridge.GetJob(src)) then
        notify(src, locale('ems.not_ems'), 'error')
        return
    end

    if not GetPlayerName(targetId) then
        notify(src, locale('ems.invalid_target'), 'error')
        return
    end

    if distanceBetween(src, targetId) > Config.RemoveDistance then
        notify(src, locale('ems.too_far'), 'error')
        return
    end

    if removeCrutch(targetId) then
        notify(src, locale('ems.removed_self'), 'success')
        notify(targetId, locale('ems.removed_target'), 'inform')
        Logs.send('ems_remove', 'EMS Removed a Crutch', nil, {
            Logs.field('EMS', Logs.playerBlock(src), true),
            Logs.field('Patient', Logs.playerBlock(targetId), true),
        })
    end
end

RegisterNetEvent('nexdev_crutchsystem:server:requestGive', function(targetId)
    emsGive(source, targetId)
end)
RegisterNetEvent('nexdev_crutchsystem:server:requestRemove', function(targetId)
    emsRemove(source, targetId)
end)

-- ----------------------------------------------------------------------------
-- NPC self-remove flow — server is the gate. Only fires if the caller is
-- actually crutched, and re-validates location against MedicLocations.
-- ----------------------------------------------------------------------------
local function nearAnyMedicLocation(src)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local pos = GetEntityCoords(ped)
    for _, loc in ipairs(Config.MedicLocations or {}) do
        local lc = loc.coords
        if lc and #(pos - vector3(lc.x, lc.y, lc.z)) <= (loc.radius or Config.SpawnDistance or 60.0) then
            return true
        end
    end
    return false
end

-- Expose to client.lua via callback so we don't need to listen on a noisy net event.
exports('PlayerHasCrutch', function(src) return hasCrutchOn(tonumber(src) or 0) end)
exports('PlayerNearMedic', function(src) return nearAnyMedicLocation(tonumber(src) or 0) end)

RegisterNetEvent('nexdev_crutchsystem:server:selfRemoveInternal', function(claimsExternal)
    local src = source
    if rateLimited(src, 'selfRemove', 1000) then return end
    local hasInternal = hasCrutchOn(src)
    -- A wasabi/third-party-only patient has nothing internal to remove; the
    -- claim (validated against running resources) suppresses the error so the
    -- external removal hooks can do their job without a bogus notification.
    local hasExternal = (claimsExternal == true) and Util.externalCrutchDetectable()
    if not hasInternal and not hasExternal then
        notify(src, "You don't have a crutch to remove.", 'error')
        return
    end
    if not nearAnyMedicLocation(src) then
        notify(src, 'You must be at a medical center to remove a crutch.', 'error')
        return
    end
    if hasInternal then removeCrutch(src) end
    Logs.send('npc_removal', 'Crutch Removed at Hospital NPC', nil, {
        Logs.field('Patient', Logs.playerBlock(src), true),
        Logs.field('Paid', Config.ChargeMoney and ('$' .. tostring(Config.RemovalPrice)) or 'Free', true),
        Logs.field('Crutch', hasInternal and 'nexdev_crutchsystem' or 'Third-party only', true),
    })
end)

AddEventHandler('playerDropped', function()
    local src = source
    uses[src]          = nil
    forcedPlayers[src] = nil
    equipped[src]      = nil
    -- Best-effort cleanup of rate-limit keys for this src.
    for key in pairs(lastAction) do
        if key:sub(1, #tostring(src) + 1) == (src .. ':') then
            lastAction[key] = nil
        end
    end
end)

AddEventHandler('onResourceStart', function(resource)
    if resource == GetCurrentResourceName() then
        uses          = {}
        forcedPlayers = {}
        equipped      = {}
        lastAction    = {}
    end
end)
