-- ============================================================================
-- nex_crutchsystem — Server crutch logic
-- Uses the framework-agnostic Bridge for job / money / inventory access so it
-- works with ESX, QB, QBX, etc.
-- ============================================================================

local uses          = {} -- per-source use counter
local forcedPlayers = {} -- [src] = { expiresAt = epochMs, sourceLabel = 'EMS'|'system'|... }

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

-- Called by ox_inventory when the player uses the `crutch` item.
local function useCrutch(source, item, slot, data)
    if not source or source <= 0 then return end

    local current = getUses(source) + 1
    uses[source] = current

    TriggerClientEvent('nex_crutchsystem:client:crutch', source)

    if current >= Config.TimeUsedBeforeDelete then
        Wait(50)
        local removed = Bridge.RemoveItem(source, Config.CrutchItem or 'crutch', 1, slot)
        if removed then notify(source, Locale.info.broken, 'error') end
        uses[source] = 0
    else
        local left = Config.TimeUsedBeforeDelete - current
        notify(source, string.format(Locale.info.uses_left, left), 'inform')
    end
end

exports('useCrutch', useCrutch)

-- Programmatic auto-force entry. Optional `duration` in seconds.
local function forceApply(target, duration, label)
    target = tonumber(target)
    if not target or target <= 0 then return false end
    if not GetPlayerName(target) then return false end

    duration = tonumber(duration) or Config.ForceDuration
    if duration <= 0 then duration = Config.ForceDuration end

    if Config.ForceGiveItem then
        local count = Bridge.HasItem(target, Config.CrutchItem or 'crutch') or 0
        if count < 1 then
            local added = Bridge.AddItem(target, Config.CrutchItem or 'crutch', Config.ForceItemAmount or 1)
            if not added then
                notify(target, "EMS tried to give you a crutch but your inventory is full.", 'error')
            end
        end
    end

    forcedPlayers[target] = {
        expiresAt   = os.time() + duration,
        sourceLabel = label or 'EMS',
    }

    TriggerClientEvent('nex_crutchsystem:client:forceCrutch', target, duration)
    return true
end

local function clearForce(target)
    target = tonumber(target)
    if not target or target <= 0 then return false end
    forcedPlayers[target] = nil
    TriggerClientEvent('nex_crutchsystem:client:clearForce', target)
    return true
end

local function removeCrutch(target)
    target = tonumber(target)
    if not target or target <= 0 then return false end
    if not GetPlayerName(target) then return false end
    forcedPlayers[target] = nil
    TriggerClientEvent('nex_crutchsystem:client:forceRemove', target)
    return true
end

exports('ForceCrutch', forceApply)
exports('ClearForce', clearForce)
exports('RemoveCrutch', removeCrutch)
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

-- ============================================================================
-- EMS distance helper
-- ============================================================================
local function distanceBetween(a, b)
    local pedA = GetPlayerPed(a)
    local pedB = GetPlayerPed(b)
    if pedA == 0 or pedB == 0 then return math.huge end
    return #(GetEntityCoords(pedA) - GetEntityCoords(pedB))
end

-- ============================================================================
-- EMS net events
-- ============================================================================
local function emsGive(src, targetId)
    targetId = tonumber(targetId)
    if not targetId or targetId <= 0 or targetId == src then return end

    if not Util.isEmsJob(Bridge.GetJob(src)) then
        notify(src, Locale.ems.not_ems, 'error')
        return
    end

    if not GetPlayerName(targetId) then
        notify(src, Locale.ems.invalid_target, 'error')
        return
    end

    if distanceBetween(src, targetId) > (Config.GiveDistance or Config.RemoveDistance) then
        notify(src, Locale.ems.too_far, 'error')
        return
    end

    local hasCrutch = Bridge.HasItem(src, Config.CrutchItem or 'crutch') or 0
    if hasCrutch < 1 then
        notify(src, Locale.ems.no_crutch_self, 'error')
        return
    end

    if not Bridge.RemoveItem(src, Config.CrutchItem or 'crutch', 1) then
        notify(src, Locale.ems.could_not_remove, 'error')
        return
    end

    forceApply(targetId, nil, 'EMS')
    notify(src, string.format(Locale.ems.gave, targetId), 'success')
    notify(targetId, Locale.ems.prescribed, 'inform')
end

local function emsRemove(src, targetId)
    targetId = tonumber(targetId)
    if not targetId or targetId <= 0 or targetId == src then return end

    if not Util.isEmsJob(Bridge.GetJob(src)) then
        notify(src, Locale.ems.not_ems, 'error')
        return
    end

    if not GetPlayerName(targetId) then
        notify(src, Locale.ems.invalid_target, 'error')
        return
    end

    if distanceBetween(src, targetId) > Config.RemoveDistance then
        notify(src, Locale.ems.too_far, 'error')
        return
    end

    if removeCrutch(targetId) then
        notify(src, Locale.ems.removed_self, 'success')
        notify(targetId, Locale.ems.removed_target, 'inform')
    end
end

RegisterNetEvent('nex_crutchsystem:server:requestGive', function(targetId)
    emsGive(source, targetId)
end)
RegisterNetEvent('nex_crutchsystem:server:requestRemove', function(targetId)
    emsRemove(source, targetId)
end)

-- Internal removal triggered by the hospital NPC flow. Re-validated server-side.
RegisterNetEvent('nex_crutchsystem:server:selfRemoveInternal', function()
    removeCrutch(source)
end)

AddEventHandler('playerDropped', function()
    uses[source] = nil
    forcedPlayers[source] = nil
end)

AddEventHandler('onResourceStart', function(resource)
    if resource == GetCurrentResourceName() then
        uses = {}
        forcedPlayers = {}
    end
end)
