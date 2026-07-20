-- ============================================================================
-- nexdev_crutchsystem — Inventory item snippet
-- ============================================================================
-- This file is NOT loaded by the resource (it's not in fxmanifest's script
-- lists). It is a reference snippet to copy/paste into YOUR inventory script.
--
-- Image:
--   crutch.png is shipped at the root of this resource. Copy it to:
--     ox_inventory:  ox_inventory/web/images/crutch.png
--     qb-inventory:  qb-inventory/html/images/crutch.png
--
-- Wiring:
--   The server.export below points at the existing useCrutch export in
--   nexdev_crutchsystem/server/crutches.lua, which already handles the
--   per-player use counter, breaking, and the equip/unequip toggle.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 1) ox_inventory  →  ox_inventory/data/items.lua
-- ---------------------------------------------------------------------------
-- Copy the entry below (just the `['crutch'] = { ... },` part — not the
-- surrounding `return { ... }`) into the big items table.
return {

    ['crutch'] = {
        label       = 'Crutch',
        weight      = 1500,
        stack       = false,
        close       = true,
        description = 'A medical crutch. Use to toggle limping on or off.',
        client = {
            image = 'crutch.png',
        },
        server = {
            export = 'nexdev_crutchsystem.useCrutch',
        },
    },

}


-- ---------------------------------------------------------------------------
-- 2) QBCore / Qbox  →  qb-core/shared/items.lua  or  qbx_core/shared/items.lua
-- ---------------------------------------------------------------------------
-- crutch = {
--     name        = 'crutch',
--     label       = 'Crutch',
--     weight      = 1500,
--     type        = 'item',
--     image       = 'crutch.png',
--     unique      = false,
--     useable     = true,
--     shouldClose = true,
--     description = 'A medical crutch. Use to toggle limping on or off.',
-- },
--
-- Then register the use callback (anywhere in a server script):
--
--   QBCore.Functions.CreateUseableItem('crutch', function(source, item)
--       exports['nexdev_crutchsystem']:useCrutch(source, item, item.slot, nil)
--   end)


-- ---------------------------------------------------------------------------
-- 3) ESX legacy
-- ---------------------------------------------------------------------------
-- Register the item in your DB/items table, then bind its use callback:
--
--   ESX.RegisterUsableItem('crutch', function(source)
--       local xPlayer = ESX.GetPlayerFromId(source)
--       local item = xPlayer.getInventoryItem('crutch')
--       exports['nexdev_crutchsystem']:useCrutch(source, item, item and item.slot, nil)
--   end)
