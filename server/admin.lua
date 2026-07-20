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

local function cmdName(key)
    local v = Config.Commands and Config.Commands[key]
    if type(v) == 'string' and v ~= '' then return v end
    return nil -- disabled
end

local removeCmd = cmdName('remove')
if removeCmd then
    lib.addCommand(removeCmd, {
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
        CrutchCore.removeCrutch(targetId)
        notify(source, ('Removed crutch from ID %s.'):format(targetId), 'success')
        notify(targetId, locale('ems.admin_removed'), 'inform')
        Logs.send('admin', 'Admin Removed a Crutch', ('via /%s'):format(removeCmd), {
            Logs.field('Admin', Logs.playerBlock(source), true),
            Logs.field('Target', Logs.playerBlock(targetId), true),
        })
    end)
end

local addCmd = cmdName('add')
if addCmd then
    lib.addCommand(addCmd, {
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
        local ok = CrutchCore.forceApply(targetId, duration, 'admin')
        if not ok then
            notify(source, 'Could not force a crutch on that player.', 'error')
            return
        end

        local applied = duration and duration > 0 and duration or Config.ForceDuration
        notify(source, ('Forced a crutch on ID %s for %ss.'):format(targetId, applied), 'success')
        notify(targetId, 'An admin gave you a crutch.', 'inform')
        Logs.send('admin', 'Admin Forced a Crutch', ('via /%s'):format(addCmd), {
            Logs.field('Admin', Logs.playerBlock(source), true),
            Logs.field('Target', Logs.playerBlock(targetId), true),
            Logs.field('Duration', Util.formatSeconds(applied), true),
        })
    end)
end

-- Admin panel data feed.
lib.callback.register('nexdev_crutchsystem:admin:list', function(source)
    if not isAdmin(source) then return { allowed = false, players = {} } end
    return {
        allowed = true,
        players = exports[GetCurrentResourceName()]:ListForced(),
    }
end)

RegisterNetEvent('nexdev_crutchsystem:admin:remove', function(targetId)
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
    CrutchCore.removeCrutch(targetId)
    notify(src, ('Removed crutch from ID %s.'):format(targetId), 'success')
    notify(targetId, locale('ems.admin_removed'), 'inform')
    Logs.send('admin', 'Admin Removed a Crutch', 'via admin panel', {
        Logs.field('Admin', Logs.playerBlock(src), true),
        Logs.field('Target', Logs.playerBlock(targetId), true),
    })
end)
