-- ============================================================================
-- Server-side validation for hospital NPC removal flow.
-- ============================================================================

lib.callback.register('nex_crutchsystem:canAfford', function(source, price)
    if type(price) ~= 'number' or price <= 0 then return true end
    return Bridge.GetMoney(source, Config.MoneyAccount) >= price
end)

lib.callback.register('nex_crutchsystem:chargeMoney', function(source, price)
    if type(price) ~= 'number' or price <= 0 then return true end
    if price ~= Config.RemovalPrice then return false end
    return Bridge.RemoveMoney(source, price, Config.MoneyAccount)
end)
