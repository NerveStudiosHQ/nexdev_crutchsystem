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
CrutchState.notifyHUD = function(active, secondsLeft)
    if not (Config.UI.Enabled and Config.UI.PatientHUD) then return end
    send('hud', {
        active      = active and true or false,
        secondsLeft = math.max(0, math.floor(tonumber(secondsLeft) or 0)),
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

RegisterNUICallback('medic:confirm', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    send('hide', {})
    local npc = activeMedicNpc
    activeMedicNpc = nil
    if MedicFlow and MedicFlow.confirm then
        CreateThread(function() MedicFlow.confirm(npc) end)
    end
    cb({ ok = true })
end)

RegisterNUICallback('medic:cancel', function(_, cb)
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
        TriggerServerEvent('nex_crutchsystem:server:requestGive', emsTargetId)
    end
    emsTargetId = nil
    cb({ ok = true })
end)

RegisterNUICallback('ems:remove', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    send('hide', {})
    if emsTargetId then
        TriggerServerEvent('nex_crutchsystem:server:requestRemove', emsTargetId)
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
    lib.callback('nex_crutchsystem:admin:list', false, function(result)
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
    lib.callback('nex_crutchsystem:admin:list', false, function(result)
        cb({ ok = true, data = result })
    end)
end)

RegisterNUICallback('admin:remove', function(data, cb)
    local id = tonumber(data and data.id)
    if id and id > 0 then
        TriggerServerEvent('nex_crutchsystem:admin:remove', id)
    end
    cb({ ok = true })
end)

RegisterNUICallback('admin:close', function(_, cb)
    setFocus(false, false)
    uiVisible = false
    send('hide', {})
    cb({ ok = true })
end)

RegisterCommand('crutchui', function()
    openAdminPanel()
end, false)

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
        flows           = Config.UI,
        currencySymbol  = '$',
    })
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if uiVisible then setFocus(false, false) end
end)
