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

-- Fire legacy crutch resources' removal hooks (wasabi_crutch, ak47_crutch...).
local function FireLegacyHooks(playerId)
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
    if not (CrutchState and CrutchState.isUsing and CrutchState.isUsing()) then
        return { ok = false, error = 'You are not using a crutch.' }
    end

    local price = (Config.ChargeMoney and Config.RemovalPrice) or 0
    if price > 0 then
        local canAfford = lib.callback.await('nex_crutchsystem:canAfford', false, price)
        if not canAfford then
            return { ok = false, error = string.format(Config.Notifications.notEnoughMoney, price) }
        end
    end

    StartNpcAnimation(npc)
    return { ok = true }
end

function MedicFlow.complete(npc)
    local price = (Config.ChargeMoney and Config.RemovalPrice) or 0

    if price > 0 then
        local charged = lib.callback.await('nex_crutchsystem:chargeMoney', false, price)
        if not charged then
            StopNpcAnimation(npc)
            return { ok = false, error = string.format(Config.Notifications.notEnoughMoney, price) }
        end
    end

    StopNpcAnimation(npc)

    local playerId = GetPlayerServerId(PlayerId())
    TriggerServerEvent('nex_crutchsystem:server:selfRemoveInternal')
    FireLegacyHooks(playerId)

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

    exports.ox_target:addLocalEntity(npc, {
        {
            name     = 'nex_crutchsystem_npc_' .. index,
            icon     = 'fas fa-crutch',
            label    = Config.ChargeMoney and ('Remove Crutch ($' .. Config.RemovalPrice .. ')') or 'Remove Crutch',
            distance = 2.5,
            -- Soft pre-filter: the player must actually be using a crutch.
            -- CrutchState.isUsing() is the local state machine; the server
            -- still re-validates on selfRemoveInternal.
            canInteract = function()
                return CrutchState and CrutchState.isUsing and CrutchState.isUsing()
            end,
            onSelect = onTargetSelect,
        },
    })
end

local function despawnAt(index)
    local npc = spawned[index]
    if not npc then return end
    if DoesEntityExist(npc) then
        exports.ox_target:removeLocalEntity(npc)
        DeleteEntity(npc)
    end
    spawned[index] = nil
end

CreateThread(function()
    if GetResourceState('ox_target') ~= 'started' then
        print('^3[nex_crutchsystem]^7 ox_target not started — hospital NPC interaction disabled.')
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
