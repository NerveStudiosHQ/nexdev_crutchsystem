-- ============================================================================
-- Admin command + callback for the React admin panel.
-- ============================================================================

local function isAdmin(src)
    return IsPlayerAceAllowed(src, 'group.admin') or IsPlayerAceAllowed(src, 'command.removecrutch')
end

local function notify(src, msg, kind)
    TriggerClientEvent('ox_lib:notify', src, {
        title       = 'Crutch System',
        description = msg,
        type        = kind or 'inform',
        position    = 'top-right',
    })
end

lib.addCommand('removecrutch', {
    help   = '[ADMIN] Remove a forced crutch from any player',
    params = { { name = 'id', type = 'playerId', help = 'Target player ID' } },
    restricted = 'group.admin',
}, function(source, args)
    local targetId = tonumber(args.id)
    if not targetId or targetId <= 0 then
        notify(source, 'Invalid target ID.', 'error')
        return
    end
    if not GetPlayerName(targetId) then
        notify(source, 'Player is not online.', 'error')
        return
    end
    exports[GetCurrentResourceName()]:RemoveCrutch(targetId)
    notify(source, ('Removed crutch from ID %s.'):format(targetId), 'success')
    notify(targetId, Locale.ems.admin_removed, 'inform')
end)

lib.addCommand('addcrutch', {
    help   = '[ADMIN] Force a crutch onto any player (duration in seconds)',
    params = {
        { name = 'id',       type = 'playerId', help = 'Target player ID' },
        { name = 'duration', type = 'number',   help = 'Duration in seconds (optional)', optional = true },
    },
    restricted = 'group.admin',
}, function(source, args)
    local targetId = tonumber(args.id)
    if not targetId or targetId <= 0 then
        notify(source, 'Invalid target ID.', 'error')
        return
    end
    if not GetPlayerName(targetId) then
        notify(source, 'Player is not online.', 'error')
        return
    end

    local duration = tonumber(args.duration)
    local ok = exports[GetCurrentResourceName()]:ForceCrutch(targetId, duration, 'admin')
    if not ok then
        notify(source, 'Could not force a crutch on that player.', 'error')
        return
    end

    local applied = duration and duration > 0 and duration or Config.ForceDuration
    notify(source, ('Forced a crutch on ID %s for %ss.'):format(targetId, applied), 'success')
    notify(targetId, 'An admin gave you a crutch.', 'inform')
end)

-- Admin panel data feed.
lib.callback.register('nex_crutchsystem:admin:list', function(source)
    if not isAdmin(source) then return { allowed = false, players = {} } end
    return {
        allowed = true,
        players = exports[GetCurrentResourceName()]:ListForced(),
    }
end)

RegisterNetEvent('nex_crutchsystem:admin:remove', function(targetId)
    local src = source
    if not isAdmin(src) then
        notify(src, 'Not authorized.', 'error')
        return
    end
    targetId = tonumber(targetId)
    if not targetId or targetId <= 0 then return end
    if not GetPlayerName(targetId) then
        notify(src, 'Player is not online.', 'error')
        return
    end
    exports[GetCurrentResourceName()]:RemoveCrutch(targetId)
    notify(src, ('Removed crutch from ID %s.'):format(targetId), 'success')
    notify(targetId, Locale.ems.admin_removed, 'inform')
end)
