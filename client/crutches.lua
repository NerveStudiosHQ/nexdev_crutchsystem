-- ============================================================================
-- nexdev_crutchsystem — Crutch prop / clipset / force state machine
-- ============================================================================

CrutchState = CrutchState or {}

local isUsingCrutch  = false
local crutchObject   = nil
local walkStyle      = nil
local isForced       = false
local forceTotalSecs = 0
local forceExpiresAt = 0

local function notify(msg, kind)
    Bridge.Notify(msg, kind or 'inform', 'Crutch System')
end

local function loadClipSet(set)
    RequestClipSet(set)
    while not HasClipSetLoaded(set) do Wait(10) end
end

local function loadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(10) end
end

local function displayHelpText(msg)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, 0, 1, 50)
end

local function createCrutch()
    if not HasModelLoaded(Config.crutchModel) then
        RequestModel(Config.crutchModel)
        while not HasModelLoaded(Config.crutchModel) do Wait(10) end
    end
    local ped = PlayerPedId()
    crutchObject = CreateObject(Config.crutchModel, GetEntityCoords(ped), true, false, false)
    AttachEntityToEntity(crutchObject, ped, 70, 1.18, -0.36, -0.20, -20.0, -87.0, -20.0, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(Config.crutchModel)
end

local function canPlayerEquipCrutch()
    local ped = PlayerPedId()
    if IsPedArmed(ped, 7) then
        -- With BlockCombat the weapon is going away anyway — holster and equip.
        if Config.BlockCombat then
            SetCurrentPedWeapon(ped, joaat('WEAPON_UNARMED'), true)
        else
            return false, locale('info.weapon')
        end
    end
    if IsPedInAnyVehicle(ped, false) then return false, locale('info.vehicle') end
    if IsEntityDead(ped) then             return false, locale('info.dead')    end
    if IsPedInMeleeCombat(ped) then       return false, locale('info.combat')  end
    if IsPedFalling(ped) then             return false, locale('info.falling') end
    if IsPedRagdoll(ped) then             return false, locale('info.ragdoll') end
    return true
end

-- Networked-entity-safe deletion. DeleteEntity silently no-ops when we don't
-- own the entity, which is what was leaving the prop welded to the ped.
local function safeDeleteCrutch()
    local ent = crutchObject
    crutchObject = nil
    if not ent or not DoesEntityExist(ent) then return end

    pcall(DetachEntity, ent, true, true)
    SetEntityAsMissionEntity(ent, true, true)

    if not NetworkHasControlOfEntity(ent) then
        NetworkRequestControlOfEntity(ent)
        local tries = 0
        while not NetworkHasControlOfEntity(ent) and tries < 50 do
            Wait(10)
            tries = tries + 1
        end
    end

    DeleteEntity(ent)
    if DoesEntityExist(ent) then DeleteObject(ent) end
end

local function unequipCrutch()
    -- Stop maintenance threads BEFORE delete to avoid the 750ms re-create race.
    isUsingCrutch  = false
    isForced       = false
    forceExpiresAt = 0

    pcall(TriggerServerEvent, 'nexdev_crutchsystem:server:reportState', false)
    safeDeleteCrutch()

    local ped = PlayerPedId()
    if walkStyle then
        loadClipSet(walkStyle)
        SetPedMovementClipset(ped, walkStyle, 1.0)
        RemoveClipSet(walkStyle)
    else
        ResetPedMovementClipset(ped)
    end

    CrutchState.notifyHUD(false, 0)
end

local function startCrutchThread()
    CreateThread(function()
        local fallCount = 0
        local isCrutchHidden = false
        while isUsingCrutch do
            Wait(250)
            if not isUsingCrutch then break end

            if isForced and GetGameTimer() >= forceExpiresAt then
                unequipCrutch()
                break
            end

            local ped = PlayerPedId()

            if IsPedInAnyVehicle(ped, true) or (IsPedArmed(ped, 7) and not Config.BlockCombat) then
                if not isCrutchHidden then
                    isCrutchHidden = true
                    safeDeleteCrutch()
                end
            elseif not DoesEntityExist(crutchObject) then
                Wait(750)
                if not isUsingCrutch then break end
                createCrutch()
                isCrutchHidden = false
            elseif not IsEntityAttachedToEntity(crutchObject, ped) then
                local traceObject = true
                while traceObject and isUsingCrutch do
                    local wait = 0
                    if DoesEntityExist(crutchObject) then
                        ped = PlayerPedId()
                        if not IsPedFalling(ped) and not IsPedRagdoll(ped) then
                            local dist = #(GetEntityCoords(ped) - GetEntityCoords(crutchObject))
                            if dist < 2.0 then
                                displayHelpText(locale('info.pickup'))
                                if IsControlJustReleased(0, 38) then
                                    loadAnimDict(Config.pickupAnim.dict)
                                    TaskPlayAnim(ped, Config.pickupAnim.dict, Config.pickupAnim.name, 2.0, 2.0, -1, 0, 0, false, false, false)
                                    local failCount = 0
                                    while not IsEntityPlayingAnim(ped, Config.pickupAnim.dict, Config.pickupAnim.name, 3) and failCount < 25 do
                                        failCount = failCount + 1
                                        Wait(50)
                                    end
                                    if failCount >= 25 then
                                        ClearPedTasks(ped)
                                    else
                                        Wait(800)
                                    end
                                    RemoveAnimDict(Config.pickupAnim.dict)
                                    safeDeleteCrutch()
                                    Wait(900)
                                    if not isUsingCrutch then break end
                                    createCrutch()
                                    traceObject = false
                                end
                            elseif dist < 200.0 then
                                wait = dist * 10
                            else
                                traceObject = false
                            end
                        else
                            wait = 250
                        end
                    else
                        traceObject = false
                    end
                    Wait(wait)
                end
            elseif IsPedRagdoll(ped) or IsEntityDead(ped) then
                DetachEntity(crutchObject, true, true)
            elseif IsPedInMeleeCombat(ped) and not Config.BlockCombat then
                Wait(400)
                DetachEntity(crutchObject, true, true)
            elseif IsPedFalling(ped) then
                fallCount = fallCount + 1
                if fallCount > 3 then
                    DetachEntity(crutchObject, true, true)
                    fallCount = 0
                end
            elseif fallCount > 0 then
                fallCount = fallCount - 1
            end
        end
    end)
end

local function applyClipset()
    loadClipSet(Config.clipSet)
    SetPedMovementClipset(PlayerPedId(), Config.clipSet, 1.0)
end

-- Re-enforce the clipset; bed wake-up / death sequences clobber it otherwise.
local function startClipsetEnforcer()
    CreateThread(function()
        while isUsingCrutch do
            local ped = PlayerPedId()
            if not IsPedInAnyVehicle(ped, false)
                and not IsEntityDead(ped)
                and not IsPedRagdoll(ped)
                and not IsPedFalling(ped)
                and not IsPedArmed(ped, 7) then
                applyClipset()
            end
            Wait(2000)
        end
        RemoveClipSet(Config.clipSet)
    end)
end

-- Frame-level lockout while crutched. Config.BlockCombat holsters weapons and
-- disables every attack/aim control so the crutch can never be dropped by
-- fighting; Config.BlockSprint kills the sprint key. Controls must be
-- re-disabled every frame, hence Wait(0).
local lastBlockNotify = 0
local function startRestrictionThread()
    if not (Config.BlockCombat or Config.BlockSprint) then return end
    CreateThread(function()
        local playerId = PlayerId()
        while isUsingCrutch do
            local ped = PlayerPedId()
            if Config.BlockCombat then
                if IsPedArmed(ped, 7) then
                    SetCurrentPedWeapon(ped, joaat('WEAPON_UNARMED'), true)
                    local now = GetGameTimer()
                    if (now - lastBlockNotify) > 5000 then
                        lastBlockNotify = now
                        notify(locale('info.combat_blocked'), 'error')
                    end
                end
                DisablePlayerFiring(playerId, true)
                DisableControlAction(0, 24, true)  -- INPUT_ATTACK
                DisableControlAction(0, 25, true)  -- INPUT_AIM
                DisableControlAction(0, 37, true)  -- INPUT_SELECT_WEAPON (weapon wheel)
                DisableControlAction(0, 140, true) -- INPUT_MELEE_ATTACK_LIGHT
                DisableControlAction(0, 141, true) -- INPUT_MELEE_ATTACK_HEAVY
                DisableControlAction(0, 142, true) -- INPUT_MELEE_ATTACK_ALTERNATE
                DisableControlAction(0, 143, true) -- INPUT_MELEE_BLOCK
                DisableControlAction(0, 257, true) -- INPUT_ATTACK2
                DisableControlAction(0, 263, true) -- INPUT_MELEE_ATTACK1
                DisableControlAction(0, 264, true) -- INPUT_MELEE_ATTACK2
            end
            if Config.BlockSprint then
                DisableControlAction(0, 21, true)  -- INPUT_SPRINT
            end
            Wait(0)
        end
    end)
end

local function startHUDTicker()
    CreateThread(function()
        while isUsingCrutch do
            if isForced then
                local left = math.max(0, math.floor((forceExpiresAt - GetGameTimer()) / 1000))
                CrutchState.notifyHUD(true, left, forceTotalSecs)
            else
                CrutchState.notifyHUD(false, 0, 0)
            end
            Wait(1000)
        end
        CrutchState.notifyHUD(false, 0, 0)
    end)
end

local function equipCrutch()
    local canEquip, msg = canPlayerEquipCrutch()
    if not canEquip then
        notify(msg, 'error')
        return false
    end
    applyClipset()
    createCrutch()
    isUsingCrutch = true
    pcall(TriggerServerEvent, 'nexdev_crutchsystem:server:reportState', true)
    startCrutchThread()
    startClipsetEnforcer()
    startHUDTicker()
    startRestrictionThread()
    return true
end

local function equipCrutchWhenReady(timeoutMs)
    local deadline = GetGameTimer() + (timeoutMs or 120000)
    while GetGameTimer() < deadline do
        local ped = PlayerPedId()
        -- Don't let a drawn weapon stall a forced equip when combat is blocked
        -- anyway — holster it and proceed.
        if Config.BlockCombat and IsPedArmed(ped, 7) then
            SetCurrentPedWeapon(ped, joaat('WEAPON_UNARMED'), true)
        end
        if not IsEntityDead(ped) and not IsPedRagdoll(ped) and not IsPedFalling(ped) and not IsPedInAnyVehicle(ped, false) and not IsPedArmed(ped, 7) then
            Wait(1500)
            local ped2 = PlayerPedId()
            if not IsEntityDead(ped2) and not IsPedRagdoll(ped2) and not IsPedInAnyVehicle(ped2, false) then
                return equipCrutch()
            end
        end
        Wait(500)
    end
    return false
end

-- ============================================================================
-- Public state used by other client modules.
-- ============================================================================
function CrutchState.isUsing()       return isUsingCrutch end
function CrutchState.isForced()      return isForced end
function CrutchState.forceExpiresAt() return forceExpiresAt end

-- Hooked from nui.lua; default stub before NUI registers.
CrutchState.notifyHUD = function(_, _) end

-- ============================================================================
-- Exports — keep compatible names so external code keeps working.
-- ============================================================================
exports('SetWalkStyle', function(walk) walkStyle = walk end)
exports('IsUsingCrutch', function() return isUsingCrutch end)
exports('IsForced', function() return isForced end)

-- ============================================================================
-- Net events
-- ============================================================================
local function toggleHandler()
    if isUsingCrutch then
        if isForced and GetGameTimer() < forceExpiresAt then
            notify(locale('info.forced'), 'error')
            return
        end
        unequipCrutch()
    else
        equipCrutch()
    end
end

RegisterNetEvent('nexdev_crutchsystem:client:crutch', toggleHandler)

local function forceHandler(duration)
    duration = tonumber(duration) or Config.ForceDuration
    if duration <= 0 then duration = Config.ForceDuration end

    if isUsingCrutch then
        isForced = true
        forceTotalSecs = duration
        forceExpiresAt = GetGameTimer() + (duration * 1000)
        return
    end

    if equipCrutchWhenReady(120000) then
        isForced = true
        forceTotalSecs = duration
        forceExpiresAt = GetGameTimer() + (duration * 1000)
    end
end

RegisterNetEvent('nexdev_crutchsystem:client:forceCrutch', forceHandler)

local function clearForceHandler()
    isForced = false
    forceExpiresAt = 0
    forceTotalSecs = 0
end
RegisterNetEvent('nexdev_crutchsystem:client:clearForce', clearForceHandler)

local function forceRemoveHandler()
    isForced = false
    forceExpiresAt = 0
    forceTotalSecs = 0
    if isUsingCrutch then unequipCrutch() end
end
RegisterNetEvent('nexdev_crutchsystem:client:forceRemove', forceRemoveHandler)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if isUsingCrutch then unequipCrutch() end
end)
