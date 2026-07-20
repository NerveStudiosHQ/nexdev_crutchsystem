-- ============================================================================
-- nexdev_crutchsystem — Client Bridge (framework-agnostic)
-- ============================================================================
-- Detects ESX / QBCore / QBX / ND / fallback and exposes:
--
--   Bridge.GetJob()                       -> jobName (string|nil)
--   Bridge.OnJobUpdate(cb)                -- cb(jobName)
--   Bridge.Notify(message, kind, title)   -- 'info' | 'success' | 'error'
--   Bridge.OnCrutchRemoved(serverId)      -- post-removal hook (extension point)
--
-- This file is intentionally simple — every check is a soft probe so missing
-- frameworks don't error. Edit Bridge.Notify if you want a different
-- notification system.
-- ============================================================================

Bridge = Bridge or {}

local localJob
local jobListeners = {}

local function emitJob()
    for _, cb in ipairs(jobListeners) do
        pcall(cb, localJob)
    end
end

function Bridge.GetJob()
    return localJob
end

function Bridge.OnJobUpdate(cb)
    if type(cb) ~= 'function' then return end
    jobListeners[#jobListeners + 1] = cb
    if localJob then pcall(cb, localJob) end
end

local function setJob(name)
    if name == localJob then return end
    localJob = name
    emitJob()
end

CreateThread(function()
    -- Give frameworks a moment to load on resource start.
    Wait(2000)

    -- ESX
    if GetResourceState('es_extended') == 'started' then
        local ok, ESX = pcall(function() return exports['es_extended']:getSharedObject() end)
        if ok and ESX then
            local data = ESX.GetPlayerData()
            if data and data.job then setJob(data.job.name) end
        end
        RegisterNetEvent('esx:playerLoaded', function(xPlayer)
            if xPlayer and xPlayer.job then setJob(xPlayer.job.name) end
        end)
        RegisterNetEvent('esx:setJob', function(job)
            if job then setJob(job.name) end
        end)
    end

    -- QBCore
    if GetResourceState('qb-core') == 'started' then
        local ok, QBCore = pcall(function() return exports['qb-core']:GetCoreObject() end)
        if ok and QBCore then
            local pd = QBCore.Functions.GetPlayerData()
            if pd and pd.job then setJob(pd.job.name) end
        end
        RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
            local ok2, QBCore = pcall(function() return exports['qb-core']:GetCoreObject() end)
            if ok2 and QBCore then
                local pd = QBCore.Functions.GetPlayerData()
                if pd and pd.job then setJob(pd.job.name) end
            end
        end)
        RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
            if job then setJob(job.name) end
        end)
    end

    -- QBX (qbx_core)
    if GetResourceState('qbx_core') == 'started' then
        local ok, pd = pcall(function() return exports.qbx_core:GetPlayerData() end)
        if ok and pd and pd.job then setJob(pd.job.name) end
        RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
            local ok2, pd2 = pcall(function() return exports.qbx_core:GetPlayerData() end)
            if ok2 and pd2 and pd2.job then setJob(pd2.job.name) end
        end)
        RegisterNetEvent('qbx_core:client:onSetJob', function(job)
            if job then setJob(job.name) end
        end)
        -- qbx also forwards QBCore:Client:OnJobUpdate
        RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
            if job then setJob(job.name) end
        end)
    end

    -- ND framework (optional)
    if GetResourceState('ND_Core') == 'started' then
        local ok, char = pcall(function() return exports['ND_Core']:getPlayer() end)
        if ok and char and char.job then setJob(char.job) end
        AddEventHandler('ND:updateCharacter', function(char)
            if char and char.job then setJob(char.job) end
        end)
    end
end)

function Bridge.Notify(message, kind, title)
    lib.notify({
        title       = title or 'Crutch System',
        description = message,
        type        = kind or 'inform',
        position    = 'top-right',
    })
end

-- Extension point: called after a crutch is successfully removed via the
-- hospital NPC. Edit this freely.
function Bridge.OnCrutchRemoved(serverId)
    -- e.g. PlaySoundFrontend(-1, 'WAYPOINT_SET', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
end
