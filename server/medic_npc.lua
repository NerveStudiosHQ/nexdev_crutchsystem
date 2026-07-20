-- ============================================================================
-- Server-side validation for hospital NPC removal flow.
-- ============================================================================

local lastCheck = {} -- [src..action] = gameTimerMs

local function rateLimit(src, action, cooldownMs)
    local key  = src .. ':' .. action
    local now  = GetGameTimer()
    local last = lastCheck[key] or 0
    if (now - last) < cooldownMs then return true end
    lastCheck[key] = now
    return false
end

local SELF = GetCurrentResourceName()

local function playerHasCrutch(src)
    return exports[SELF]:PlayerHasCrutch(src) == true
end

local function playerNearMedic(src)
    return exports[SELF]:PlayerNearMedic(src) == true
end

-- The server can't query third-party crutch state (wasabi_crutch only exposes
-- a client-side IsCrutchActive), so the client sends a claim. Only honor it
-- when a detectable external crutch resource is actually running — worst case
-- a spoofed claim charges the spoofer for a removal they didn't need.
local function externalClaimValid(claimsExternal)
    return claimsExternal == true and Util.externalCrutchDetectable()
end

lib.callback.register('nexdev_crutchsystem:canAfford', function(source, price, claimsExternal)
    if rateLimit(source, 'canAfford', 250) then return false end
    if type(price) ~= 'number' or price <= 0 then return true end
    if price ~= Config.RemovalPrice then return false end
    if not playerHasCrutch(source) and not externalClaimValid(claimsExternal) then return false end
    if not playerNearMedic(source) then return false end
    return Bridge.GetMoney(source, Config.MoneyAccount) >= price
end)

lib.callback.register('nexdev_crutchsystem:chargeMoney', function(source, price, claimsExternal)
    if rateLimit(source, 'chargeMoney', 1000) then return false end
    if type(price) ~= 'number' or price <= 0 then return true end
    if price ~= Config.RemovalPrice then return false end
    if not playerHasCrutch(source) and not externalClaimValid(claimsExternal) then return false end
    if not playerNearMedic(source) then return false end
    return Bridge.RemoveMoney(source, price, Config.MoneyAccount)
end)
