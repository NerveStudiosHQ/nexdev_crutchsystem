-- ============================================================================
-- Hospital medic NPC — interact to pay & remove a crutch.
-- ============================================================================

local RESOURCE = GetCurrentResourceName()
local pedModel = joaat(Config.NPCModel)
local spawned  = {} -- [index] = pedHandle
local blips    = {}

local function CreateLocationBlip(location)
    if not (location.blip and location.blip.enabled) then return end
    local blip = AddBlipForCoord(location.coords.x, location.coords.y, location.coords.z)
    SetBlipSprite(blip, location.blip.sprite)
    SetBlipColour(blip, location.blip.color)
    SetBlipScale(blip, location.blip.scale)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(location.blip.label)
    EndTextCommandSetBlipName(blip)
    blips[#blips + 1] = blip
end

local function StartNpcAnimation(npc)
    local dict = Config.Animation.dict
    local anim = Config.Animation.anim
    lib.requestAnimDict(dict)
    TaskPlayAnim(npc, dict, anim, 8.0, -8.0, Config.Animation.duration, 1, 0, false, false, false)
end

local function StopNpcAnimation(npc)
    if npc and DoesEntityExist(npc) then ClearPedTasks(npc) end
end

-- Fire third-party crutch resources' removal hooks (wasabi_crutch, ak47_crutch...).
-- Global on purpose: nui.lua / ems_target.lua reuse it for the EMS remove flow.
function FireLegacyCrutchRemoval(playerId)
    for _, entry in ipairs(Config.CrutchResources or {}) do
        if GetResourceState(entry.resource) == 'started' then
            if entry.export then
                pcall(function() exports[entry.resource][entry.export](nil, playerId) end)
            elseif entry.event then
                TriggerServerEvent(entry.event, playerId)
            end
        end
    end
end

-- True while the local player wears a crutch from a third-party resource that
-- exposes an is-active check (e.g. wasabi_crutch's IsCrutchActive). Cached
-- briefly — ox_target canInteract / the textUI loop poll this every frame.
local extActive, extCheckedAt = false, 0
local function HasExternalCrutch()
    local now = GetGameTimer()
    if (now - extCheckedAt) < 500 then return extActive end
    extCheckedAt = now
    extActive = false
    for _, entry in ipairs(Config.CrutchResources or {}) do
        if entry.isActiveExport and GetResourceState(entry.resource) == 'started' then
            local ok, active = pcall(function()
                return exports[entry.resource][entry.isActiveExport](nil)
            end)
            if ok and active == true then
                extActive = true
                break
            end
        end
    end
    return extActive
end

-- ----------------------------------------------------------------------------
-- Three-step medic flow (driven by React):
--   start    → preflight: canAfford + begin NPC animation
--   complete → commit:    charge money + remove crutch
--   cancel   → abort:     stop animation, no charge
-- ----------------------------------------------------------------------------
MedicFlow = MedicFlow or {}

function MedicFlow.start(npc)
    if not npc or not DoesEntityExist(npc) then
        return { ok = false, error = 'No medic nearby.' }
    end
    local usingInternal = CrutchState and CrutchState.isUsing and CrutchState.isUsing()
    if not usingInternal and not HasExternalCrutch() then
        return { ok = false, error = 'You are not using a crutch.' }
    end

    local price = (Config.ChargeMoney and Config.RemovalPrice) or 0
    if price > 0 then
        local canAfford = lib.callback.await('nexdev_crutchsystem:canAfford', false, price, HasExternalCrutch())
        if not canAfford then
            return { ok = false, error = string.format(Config.Notifications.notEnoughMoney, price) }
        end
    end

    StartNpcAnimation(npc)
    return { ok = true }
end

function MedicFlow.complete(npc)
    local price       = (Config.ChargeMoney and Config.RemovalPrice) or 0
    local hasExternal = HasExternalCrutch()

    if price > 0 then
        local charged = lib.callback.await('nexdev_crutchsystem:chargeMoney', false, price, hasExternal)
        if not charged then
            StopNpcAnimation(npc)
            return { ok = false, error = string.format(Config.Notifications.notEnoughMoney, price) }
        end
    end

    StopNpcAnimation(npc)

    local playerId = GetPlayerServerId(PlayerId())
    TriggerServerEvent('nexdev_crutchsystem:server:selfRemoveInternal', hasExternal)
    FireLegacyCrutchRemoval(playerId)

    Bridge.Notify(
        Config.Notifications.success .. (price > 0 and (' (-$' .. price .. ')') or ''),
        'success'
    )
    Bridge.OnCrutchRemoved(playerId)
    return { ok = true }
end

function MedicFlow.cancel(npc)
    StopNpcAnimation(npc)
    return { ok = true }
end

local function onTargetSelect(data)
    local npc = data.entity
    if Config.UI.Enabled and Config.UI.MedicDialog then
        NuiBus.openMedicDialog(npc, {
            price       = (Config.ChargeMoney and Config.RemovalPrice) or 0,
            account     = Config.MoneyAccount,
            chargeMoney = Config.ChargeMoney and true or false,
            duration    = Config.Animation.duration,
        })
    else
        -- Headless fallback: run the whole flow with ox_lib progressBar.
        local start = MedicFlow.start(npc)
        if not start.ok then
            Bridge.Notify(start.error or 'Cannot start.', 'error')
            return
        end
        local ok = lib.progressBar({
            duration     = Config.Animation.duration,
            label        = 'Removing crutch...',
            useWhileDead = false,
            canCancel    = true,
            disable      = { car = true, move = true, combat = true },
        })
        if not ok then
            MedicFlow.cancel(npc)
            Bridge.Notify(Config.Notifications.cancelled, 'error')
            return
        end
        local fin = MedicFlow.complete(npc)
        if not fin.ok then
            Bridge.Notify(fin.error or 'Failed.', 'error')
        end
    end
end

-- ----------------------------------------------------------------------------
-- Interaction mode dispatch
-- ----------------------------------------------------------------------------
local function isCrutchedLocal()
    if CrutchState and CrutchState.isUsing and CrutchState.isUsing() then return true end
    return HasExternalCrutch()
end

local function attachTarget(index, npc)
    exports.ox_target:addLocalEntity(npc, {
        {
            name     = 'nexdev_crutchsystem_npc_' .. index,
            icon     = 'fas fa-crutch',
            label    = Config.ChargeMoney and ('Remove Crutch ($' .. Config.RemovalPrice .. ')') or 'Remove Crutch',
            distance = 2.5,
            canInteract = function() return isCrutchedLocal() end,
            onSelect = onTargetSelect,
        },
    })
end

local function detachTarget(npc)
    if GetResourceState('ox_target') == 'started' then
        pcall(function() exports.ox_target:removeLocalEntity(npc) end)
    end
end

-- textUI mode: per-NPC thread that polls distance + watches the configured key.
-- Adaptive sleep: 500ms when far, 0ms while in range so the key feels snappy.
local function attachTextUI(index, npc)
    CreateThread(function()
        local tu      = Config.TextUI or {}
        local maxDist = tonumber(tu.distance) or 2.0
        local key     = tonumber(tu.key) or 38
        local shown   = false
        local label   = tu.label or '[E] Remove Crutch'

        while spawned[index] == npc do
            local ped  = PlayerPedId()
            local dist = #(GetEntityCoords(ped) - GetEntityCoords(npc))
            if dist <= maxDist and isCrutchedLocal() then
                if not shown then
                    shown = true
                    lib.showTextUI(label, { icon = tu.icon, position = tu.position })
                end
                if IsControlJustReleased(0, key) then
                    lib.hideTextUI()
                    shown = false
                    CreateThread(function() onTargetSelect({ entity = npc }) end)
                end
                Wait(0)
            else
                if shown then
                    shown = false
                    lib.hideTextUI()
                end
                Wait(dist > 10.0 and 500 or 100)
            end
        end
        if shown then lib.hideTextUI() end
    end)
end

local function spawnAt(index, location)
    if spawned[index] then return end
    if not lib.requestModel(pedModel, 10000) then return end

    local c   = location.coords
    local npc = CreatePed(0, pedModel, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetModelAsNoLongerNeeded(pedModel)
    SetEntityInvincible(npc, true)
    SetBlockingOfNonTemporaryEvents(npc, true)
    FreezeEntityPosition(npc, true)
    SetPedDiesWhenInjured(npc, false)
    SetPedCanPlayAmbientAnims(npc, true)
    SetPedCanRagdollFromPlayerImpact(npc, false)

    spawned[index] = npc

    if Config.Interaction == 'textui' then
        attachTextUI(index, npc)
    else
        attachTarget(index, npc)
    end
end

local function despawnAt(index)
    local npc = spawned[index]
    if not npc then return end
    if DoesEntityExist(npc) then
        if Config.Interaction ~= 'textui' then
            detachTarget(npc)
        end
        DeleteEntity(npc)
    end
    spawned[index] = nil
end

CreateThread(function()
    if Config.Interaction ~= 'textui' and GetResourceState('ox_target') ~= 'started' then
        print('^3[nexdev_crutchsystem]^7 ox_target not started — hospital NPC interaction disabled. (Set Config.Interaction = \'textui\' to skip ox_target.)')
        return
    end
    for i, location in ipairs(Config.MedicLocations) do
        CreateLocationBlip(location)
        lib.points.new({
            coords   = vector3(location.coords.x, location.coords.y, location.coords.z),
            distance = location.radius or Config.SpawnDistance,
            onEnter  = function() spawnAt(i, location) end,
            onExit   = function() despawnAt(i) end,
        })
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= RESOURCE then return end
    for index in pairs(spawned) do despawnAt(index) end
    for i = 1, #blips do
        if DoesBlipExist(blips[i]) then RemoveBlip(blips[i]) end
    end
end)
