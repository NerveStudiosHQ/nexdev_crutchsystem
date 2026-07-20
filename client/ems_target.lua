-- ============================================================================
-- ox_target options for EMS — give / remove crutch on a player.
-- Opens the NUI EMS menu (if enabled) instead of acting immediately.
-- ============================================================================

CreateThread(function()
    if GetResourceState('ox_target') ~= 'started' then return end

    -- Wait until the bridge has had a chance to read the framework job.
    Wait(2500)

    exports.ox_target:addGlobalPlayer({
        {
            name     = 'nexdev_crutchsystem_ems',
            label    = 'Crutch System (EMS)',
            icon     = 'fa-solid fa-person-cane',
            distance = Config.GiveDistance or 5.0,
            canInteract = function(entity)
                local job = Bridge.GetJob()
                if not job or not Util.isEmsJob(job) then return false end
                if not entity or entity == 0 then return false end
                if not IsPedAPlayer(entity) then return false end
                return true
            end,
            onSelect = function(data)
                local entity = data.entity
                if not entity or entity == 0 then return end
                local playerIdx = NetworkGetPlayerIndexFromPed(entity)
                if playerIdx == -1 then return end
                local serverId = GetPlayerServerId(playerIdx)
                if not serverId or serverId <= 0 then return end

                if Config.UI.Enabled and Config.UI.EmsMenu then
                    NuiBus.openEmsMenu(serverId)
                else
                    -- Fallback: ox_lib menu.
                    lib.registerContext({
                        id = 'nexdev_crutchsystem_emsmenu_fallback',
                        title = ('Crutch — ID %s'):format(serverId),
                        options = {
                            { title = 'Give Crutch', icon = 'hand-holding-medical',
                              onSelect = function() TriggerServerEvent('nexdev_crutchsystem:server:requestGive', serverId) end },
                            { title = 'Remove Crutch', icon = 'person-cane',
                              onSelect = function()
                                  TriggerServerEvent('nexdev_crutchsystem:server:requestRemove', serverId)
                                  FireLegacyCrutchRemoval(serverId)
                              end },
                        },
                    })
                    lib.showContext('nexdev_crutchsystem_emsmenu_fallback')
                end
            end,
        },
    })
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if GetResourceState('ox_target') == 'started' then
        pcall(function() exports.ox_target:removeGlobalPlayer({ 'nexdev_crutchsystem_ems' }) end)
    end
end)
