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

lib.callback.register('nex_crutchsystem:canAfford', function(source, price)
    if rateLimit(source, 'canAfford', 250) then return false end
    if type(price) ~= 'number' or price <= 0 then return true end
    if price ~= Config.RemovalPrice then return false end
    if not playerHasCrutch(source) then return false end
    if not playerNearMedic(source) then return false end
    return Bridge.GetMoney(source, Config.MoneyAccount) >= price
end)

lib.callback.register('nex_crutchsystem:chargeMoney', function(source, price)
    if rateLimit(source, 'chargeMoney', 1000) then return false end
    if type(price) ~= 'number' or price <= 0 then return true end
    if price ~= Config.RemovalPrice then return false end
    if not playerHasCrutch(source) then return false end
    if not playerNearMedic(source) then return false end
    return Bridge.RemoveMoney(source, price, Config.MoneyAccount)
end)
