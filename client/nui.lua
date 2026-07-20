-- ============================================================================
-- NUI message bus + admin command (client side).
-- The React app sends/receives messages with action:'xxx' over the standard
-- FiveM NUI bridge.
-- ============================================================================

NuiBus = NuiBus or {}

local uiVisible       = false
local activeMedicNpc  = nil

local function setFocus(visible, cursor)
    SetNuiFocus(visible, cursor and true or false)
end

local function send(action, data)
    SendNUIMessage({ action = action, data = data })
end

-- ----------------------------------------------------------------------------
-- Patient HUD (always pushed by crutches.lua state ticker)
-- ----------------------------------------------------------------------------
CrutchState.notifyHUD = function(active, secondsLeft, secondsTotal)
    if not (Config.UI.Enabled and Config.UI.PatientHUD) then return end
    send('hud', {
        active       = active and true or false,
        secondsLeft  = math.max(0, math.floor(tonumber(secondsLeft) or 0)),
        secondsTotal = math.max(0, math.floor(tonumber(secondsTotal) or 0)),
        position     = Config.UI.HUDPosition or 'bottom-left',
    })
end

-- ----------------------------------------------------------------------------
-- Medic NPC dialog
-- ----------------------------------------------------------------------------
function NuiBus.openMedicDialog(npc, info)
    activeMedicNpc = npc
    uiVisible = true
    setFocus(true, true)
    send('show', {
        view  = 'medic',
        title = 'Hospital Medic',
        info  = info,
    })
end

-- Preflight (canAfford + start NPC anim). Does NOT close the UI; React keeps
-- the dialog open and drives the visual progress bar.
RegisterNUICallback('medic:start', function(_, cb)
    if not (MedicFlow and MedicFlow.start) then return cb({ ok = false, error = 'flow missing' }) end
    local result = MedicFlow.start(activeMedicNpc) or { ok = false, error = 'unknown' }
    cb(result)
end)

-- Commit (charge + remove). Closes the UI on success.
RegisterNUICallback('medic:complete', function(_, cb)
    if not (MedicFlow and MedicFlow.complete) then return cb({ ok = false, error = 'flow missing' }) end
    local result = MedicFlow.complete(activeMedicNpc) or { ok = false, error = 'unknown' }
    if result.ok then
        setFocus(false, false)
        uiVisible = false
        activeMedicNpc = nil
        send('hide', {})
    end
    cb(result)
end)

RegisterNUICallback('medic:cancel', function(_, cb)
    if MedicFlow and MedicFlow.cancel then MedicFlow.cancel(activeMedicNpc) end
    setFocus(false, false)
    uiVisible = false
    activeMedicNpc = nil
    send('hide', {})
    cb({ ok = true })
end)

-- ----------------------------------------------------------------------------
-- EMS give/remove menu
-- ----------------------------------------------------------------------------
local emsTargetId = nil

function NuiBus.openEmsMenu(targetServerId)
    emsTargetId = targetServerId
    uiVisible = true
    setFocus(true, true)
    send('show', {
        view     = 'ems',
        title    = 'EMS Crutch',
        targetId = targetServerId,
    })
end

RegisterNUICallback('ems:give', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    send('hide', {})
    if emsTargetId then
        TriggerServerEvent('nexdev_crutchsystem:server:requestGive', emsTargetId)
    end
    emsTargetId = nil
    cb({ ok = true })
end)

RegisterNUICallback('ems:remove', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    send('hide', {})
    if emsTargetId then
        TriggerServerEvent('nexdev_crutchsystem:server:requestRemove', emsTargetId)
        FireLegacyCrutchRemoval(emsTargetId)
    end
    emsTargetId = nil
    cb({ ok = true })
end)

RegisterNUICallback('ems:cancel', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    emsTargetId = nil
    send('hide', {})
    cb({ ok = true })
end)

-- ----------------------------------------------------------------------------
-- Admin panel
-- ----------------------------------------------------------------------------
local function openAdminPanel()
    if not (Config.UI.Enabled and Config.UI.AdminPanel) then
        lib.notify({ description = 'Admin panel UI is disabled in config.', type = 'error' })
        return
    end
    lib.callback('nexdev_crutchsystem:admin:list', false, function(result)
        if not result or not result.allowed then
            lib.notify({ description = 'Not authorized.', type = 'error' })
            return
        end
        uiVisible = true
        setFocus(true, true)
        send('show', {
            view    = 'admin',
            title   = 'Crutch System — Admin',
            players = result.players or {},
        })
    end)
end

RegisterNUICallback('admin:refresh', function(_, cb)
    lib.callback('nexdev_crutchsystem:admin:list', false, function(result)
        cb({ ok = true, data = result })
    end)
end)

RegisterNUICallback('admin:remove', function(data, cb)
    local id = tonumber(data and data.id)
    if id and id > 0 then
        TriggerServerEvent('nexdev_crutchsystem:admin:remove', id)
    end
    cb({ ok = true })
end)

RegisterNUICallback('admin:close', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    send('hide', {})
    cb({ ok = true })
end)

do
    local adminCmd = Config.Commands and Config.Commands.admin
    if type(adminCmd) == 'string' and adminCmd ~= '' then
        RegisterCommand(adminCmd, function() openAdminPanel() end, false)
    end
end

-- Generic escape hatch: close from inside the React app.
RegisterNUICallback('close', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    send('hide', {})
    cb({ ok = true })
end)

-- Theme broadcast on first frame so the React app can sync.
CreateThread(function()
    Wait(500)
    send('config', {
        theme           = Config.UI.Theme,
        accent          = Config.UI.AccentColor or '#ffffff',
        flows           = Config.UI,
        currencySymbol  = '$',
    })
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if uiVisible then setFocus(false, false) end
end)
