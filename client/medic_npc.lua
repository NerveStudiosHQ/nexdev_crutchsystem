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

local function PlayRemovalAnimation(npc)
    local dict = Config.Animation.dict
    local anim = Config.Animation.anim

    lib.requestAnimDict(dict)
    TaskPlayAnim(npc, dict, anim, 8.0, -8.0, Config.Animation.duration, 1, 0, false, false, false)

    local success = lib.progressBar({
        duration     = Config.Animation.duration,
        label        = 'Removing crutch...',
        useWhileDead = false,
        canCancel    = true,
        disable      = { car = true, move = true, combat = true },
    })

    ClearPedTasks(npc)
    return success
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

local function ExecuteRemoval(npc)
    local price = (Config.ChargeMoney and Config.RemovalPrice) or 0

    if price > 0 then
        local canAfford = lib.callback.await('nex_crutchsystem:canAfford', false, price)
        if not canAfford then
            Bridge.Notify(string.format(Config.Notifications.notEnoughMoney, price), 'error')
            return
        end
    end

    local success = PlayRemovalAnimation(npc)
    if not success then
        Bridge.Notify(Config.Notifications.cancelled, 'error')
        return
    end

    if price > 0 then
        local charged = lib.callback.await('nex_crutchsystem:chargeMoney', false, price)
        if not charged then
            Bridge.Notify(string.format(Config.Notifications.notEnoughMoney, price), 'error')
            return
        end
    end

    local playerId = GetPlayerServerId(PlayerId())

    -- Internal removal (the new merged crutch).
    TriggerServerEvent('nex_crutchsystem:server:selfRemoveInternal')
    -- Legacy resources.
    FireLegacyHooks(playerId)

    Bridge.Notify(Config.Notifications.success .. (price > 0 and (' (-$' .. price .. ')') or ''), 'success')
    Bridge.OnCrutchRemoved(playerId)
end

-- Used by nui.lua so we can launch ExecuteRemoval against the NPC the player
-- targeted, after a confirmation in the React dialog.
MedicFlow = MedicFlow or {}
function MedicFlow.confirm(npcHandle)
    if npcHandle and DoesEntityExist(npcHandle) then
        ExecuteRemoval(npcHandle)
    end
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
        ExecuteRemoval(npc)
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
