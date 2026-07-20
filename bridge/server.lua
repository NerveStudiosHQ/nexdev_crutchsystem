-- ============================================================================
-- nexdev_crutchsystem — Server Bridge (framework-agnostic)
-- ============================================================================
-- Auto-detects qbx_core / qb-core / es_extended and exposes:
--
--   Bridge.GetPlayer(source)                     -> opaque player handle (or nil)
--   Bridge.GetJob(source)                        -> jobName (string|nil)
--   Bridge.GetMoney(source, account)             -> number ('cash' | 'bank')
--   Bridge.RemoveMoney(source, amount, account)  -> boolean
--   Bridge.AddItem(source, name, count)          -> boolean
--   Bridge.RemoveItem(source, name, count, slot) -> boolean
--   Bridge.HasItem(source, name)                 -> number (count)
--
-- Designed so missing frameworks degrade gracefully. Edit at will to plug in
-- a custom framework.
-- ============================================================================

Bridge = Bridge or {}

local _framework, _core

local function resolveFramework()
    if _framework ~= nil then return _framework, _core end

    if GetResourceState('qbx_core') == 'started' then
        _framework = 'qbx'
    elseif GetResourceState('qb-core') == 'started' then
        _framework = 'qb'
        local ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
        if ok then _core = core end
    elseif GetResourceState('es_extended') == 'started' then
        _framework = 'esx'
        local ok, core = pcall(function() return exports['es_extended']:getSharedObject() end)
        if ok then _core = core end
    else
        _framework = false
        print('^3[nexdev_crutchsystem]^7 No supported framework detected (qbx_core / qb-core / es_extended). Bridge will run in degraded mode.')
    end

    return _framework, _core
end

local function oxInvActive()
    return GetResourceState('ox_inventory') == 'started'
end

function Bridge.GetPlayer(source)
    local fw, core = resolveFramework()
    if fw == 'qbx' then
        return exports.qbx_core:GetPlayer(source)
    elseif fw == 'qb' and core then
        return core.Functions.GetPlayer(source)
    elseif fw == 'esx' and core then
        return core.GetPlayerFromId(source)
    end
    return nil
end

function Bridge.GetJob(source)
    local fw, core = resolveFramework()
    if fw == 'qbx' then
        local p = exports.qbx_core:GetPlayer(source)
        return p and p.PlayerData and p.PlayerData.job and p.PlayerData.job.name or nil
    elseif fw == 'qb' and core then
        local p = core.Functions.GetPlayer(source)
        return p and p.PlayerData and p.PlayerData.job and p.PlayerData.job.name or nil
    elseif fw == 'esx' and core then
        local x = core.GetPlayerFromId(source)
        return x and x.job and x.job.name or nil
    end
    return nil
end

function Bridge.GetMoney(source, account)
    if account == 'cash' and oxInvActive() then
        local count = exports.ox_inventory:GetItemCount(source, 'money')
        if count and count > 0 then return count end
    end

    local fw, core = resolveFramework()

    if fw == 'qbx' then
        local p = exports.qbx_core:GetPlayer(source)
        return p and (p.PlayerData.money[account] or 0) or 0
    elseif fw == 'qb' and core then
        local p = core.Functions.GetPlayer(source)
        return p and (p.PlayerData.money[account] or 0) or 0
    elseif fw == 'esx' and core then
        local x = core.GetPlayerFromId(source)
        if not x then return 0 end
        if account == 'cash' then return x.getMoney() end
        local acc = x.getAccount(account)
        return acc and acc.money or 0
    end

    return 0
end

function Bridge.RemoveMoney(source, amount, account)
    if account == 'cash' and oxInvActive() then
        local count = exports.ox_inventory:GetItemCount(source, 'money') or 0
        if count >= amount then
            if exports.ox_inventory:RemoveItem(source, 'money', amount) then return true end
        end
        -- fall through to framework cash if ox_inventory money item isn't used
    end

    local fw, core = resolveFramework()

    if fw == 'qbx' then
        local p = exports.qbx_core:GetPlayer(source)
        if not p or (p.PlayerData.money[account] or 0) < amount then return false end
        p.Functions.RemoveMoney(account, amount, 'nexdev_crutchsystem')
        return true
    elseif fw == 'qb' and core then
        local p = core.Functions.GetPlayer(source)
        if not p or (p.PlayerData.money[account] or 0) < amount then return false end
        p.Functions.RemoveMoney(account, amount, 'nexdev_crutchsystem')
        return true
    elseif fw == 'esx' and core then
        local x = core.GetPlayerFromId(source)
        if not x then return false end
        if account == 'cash' then
            if x.getMoney() < amount then return false end
            x.removeMoney(amount)
            return true
        end
        local acc = x.getAccount(account)
        if not acc or acc.money < amount then return false end
        x.removeAccountMoney(account, amount)
        return true
    end

    return false
end

function Bridge.AddItem(source, name, count)
    count = count or 1
    if oxInvActive() then
        return exports.ox_inventory:AddItem(source, name, count) and true or false
    end
    local fw, core = resolveFramework()
    if fw == 'qbx' then
        return exports.qbx_core:AddItem(source, name, count) and true or false
    elseif fw == 'qb' and core then
        local p = core.Functions.GetPlayer(source)
        return p and p.Functions.AddItem(name, count) and true or false
    elseif fw == 'esx' and core then
        local x = core.GetPlayerFromId(source)
        if not x then return false end
        x.addInventoryItem(name, count)
        return true
    end
    return false
end

function Bridge.RemoveItem(source, name, count, slot)
    count = count or 1
    if oxInvActive() then
        return exports.ox_inventory:RemoveItem(source, name, count, nil, slot) and true or false
    end
    local fw, core = resolveFramework()
    if fw == 'qbx' then
        return exports.qbx_core:RemoveItem(source, name, count) and true or false
    elseif fw == 'qb' and core then
        local p = core.Functions.GetPlayer(source)
        return p and p.Functions.RemoveItem(name, count, slot) and true or false
    elseif fw == 'esx' and core then
        local x = core.GetPlayerFromId(source)
        if not x then return false end
        x.removeInventoryItem(name, count)
        return true
    end
    return false
end

function Bridge.HasItem(source, name)
    if oxInvActive() then
        local v = exports.ox_inventory:Search(source, 'count', name)
        return tonumber(v) or 0
    end
    local fw, core = resolveFramework()
    if fw == 'qbx' then
        local items = exports.qbx_core:GetInventory(source) or {}
        local total = 0
        for _, it in pairs(items) do
            if it and it.name == name then total = total + (it.amount or it.count or 1) end
        end
        return total
    elseif fw == 'qb' and core then
        local p = core.Functions.GetPlayer(source)
        if not p then return 0 end
        local it = p.Functions.GetItemByName(name)
        return it and (it.amount or 0) or 0
    elseif fw == 'esx' and core then
        local x = core.GetPlayerFromId(source)
        if not x then return 0 end
        local it = x.getInventoryItem(name)
        return it and (it.count or 0) or 0
    end
    return 0
end
