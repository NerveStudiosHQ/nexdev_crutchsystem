Config = {}

-- ============================================================================
-- Language
-- ============================================================================
-- Locale loaded from locales/<Config.Locale>.json (e.g. 'en', 'fr', 'de').
-- Falls back to 'en' if the file is missing.
Config.Locale = 'en'

-- ============================================================================
-- Crutch prop / use mechanics
-- ============================================================================
Config.crutchModel = `v_med_crutch01`
Config.clipSet     = 'move_lester_CaneUp'

-- The player can use a crutch this many times before it gets removed from inventory.
Config.TimeUsedBeforeDelete = 5

-- Inventory item name (ox_inventory). Set to false to disable the item-use path
-- (auto-force from EMS still works without an item if ForceGiveItem = false).
Config.CrutchItem = 'crutch'

Config.pickupAnim = {
    dict = 'pickup_object',
    name = 'pickup_low',
}

-- ============================================================================
-- Restrictions while crutched
-- ============================================================================
-- Block ALL fighting while a crutch is equipped: punching/melee, aiming and
-- shooting are disabled and any drawn weapon is instantly holstered. Because
-- combat can't start, the crutch no longer drops when the player tries to
-- punch — it stays attached until removed (EMS/admin or the hospital NPC).
Config.BlockCombat = false

-- Block sprinting while crutched (the crutch clipset already limits speed).
Config.BlockSprint = false

-- Auto-force settings (used by an ambulancejob after check-in / respawn).
-- During ForceDuration the player cannot manually unequip the crutch.
-- Set ForceDuration to 0 to allow immediate manual unequip.
Config.ForceDuration   = 10 * 60 -- seconds
Config.ForceGiveItem   = false    -- also place a `crutch` item in the player's inventory if they don't have one
Config.ForceItemAmount = 1

-- ============================================================================
-- EMS permissions
-- ============================================================================
-- Jobs allowed to give/remove crutches via ox_target on other players.
-- Compatible with ANY ambulance resource: this script only reads the player's
-- job name through the bridge, so as long as your ambulance job sets one of
-- these names, it works.
Config.AllowedJobs = {
    ['ambulance']  = true,
    ['ems']        = true,
    ['doctor']     = true,
    ['ems_chief']  = true,
    ['medic']      = true,
    ['paramedic']  = true,
}

-- Max distance (meters) between EMS and the target.
Config.GiveDistance   = 5.0
Config.RemoveDistance = 5.0

-- ============================================================================
-- Hospital NPC remover
-- ============================================================================
Config.NPCModel = 's_m_m_doctor_01'

-- How the player interacts with the hospital medic NPC.
--   'target' = ox_target third-eye (requires ox_target running)
--   'textui' = ox_lib proximity prompt + key bind (no ox_target needed)
Config.Interaction = 'target'

-- Proximity-prompt options used when Config.Interaction = 'textui'.
Config.TextUI = {
    distance = 2.0,                       -- meters to NPC before prompt shows
    label    = '[E] Remove Crutch',       -- string shown in the prompt
    key      = 38,                        -- control id: 38 = E (see https://docs.fivem.net/docs/game-references/controls)
    icon     = 'crutch',                  -- font-awesome icon (omit 'fa-')
    position = 'right-center',            -- 'right-center', 'left-center', 'top-center', 'bottom-center'
}

-- Enable charging money for crutch removal at the hospital NPC.
Config.ChargeMoney   = true
Config.RemovalPrice  = 2500
Config.MoneyAccount  = 'cash' -- 'cash' or 'bank'

Config.Animation = {
    dict     = 'mini@repair',
    anim     = 'fixing_a_ped',
    duration = 3000,
}

-- Third-party crutch resources also cleared on successful removal (hospital
-- NPC and EMS "Remove Crutch"). Each entry must have a `resource` plus EITHER:
--   event  = 'srv-event'    -> TriggerServerEvent(event, serverId)
--   export = 'ExportName'   -> exports[resource]:Export(... , serverId) on the client
-- Optional:
--   isActiveExport = 'Name' -> client export returning true while the LOCAL
--     player wears that resource's crutch (wasabi_crutch: IsCrutchActive).
--     When set, the hospital NPC offers removal to players who only have that
--     external crutch — not just the nexdev_crutchsystem one.
-- The internal nexdev_crutchsystem crutch is ALWAYS removed regardless of this list.
Config.CrutchResources = {
    { resource = 'wasabi_crutch',  export = 'RemoveCrutch', isActiveExport = 'IsCrutchActive' },
    { resource = 'ak47_crutch',    event  = 'ak47_crutch:remove' },
    { resource = 'ak47_qb_crutch', event  = 'ak47_qb_crutch:remove' },
}

Config.SpawnDistance = 60.0

Config.MedicLocations = {
    {
        name   = 'Pillbox Medical Center',
        coords = vector4(296.268127, -591.969238, 43.265259, 73.700790),
        radius = 50.0,
        blip   = {
            enabled = true,
            sprite  = 61,
            color   = 2,
            scale   = 0.8,
            label   = 'Crutch Doctor',
        },
    },
}

-- ============================================================================
-- UI
-- ============================================================================
Config.UI = {
    -- Master switch. If false, falls back to ox_lib menus/progressBar/notifications.
    Enabled       = true,
    -- Per-flow switches.
    MedicDialog   = true, -- hospital NPC interaction
    EmsMenu       = true, -- EMS third-eye give/remove
    PatientHUD    = true, -- forced-crutch HUD
    AdminPanel    = true, -- /crutchui admin command
    Theme         = 'monochrome', -- visual theme key; the React app reads this

    -- Accent color that drives the ENTIRE UI (buttons, glows, bars, highlights).
    -- White-on-black by default; set any hex ('#ffffff', '#e11d48', '#22d3ee')
    -- or an 'r,g,b' triplet to recolor every menu/HUD at once. On-accent text
    -- (e.g. primary buttons) auto-flips black/white for readability.
    AccentColor   = '#ffffff',

    -- Patient HUD anchor. One of:
    --   'top', 'right', 'bottom', 'left',
    --   'top-left', 'top-right', 'bottom-left', 'bottom-right'
    HUDPosition   = 'right',
}

Config.Notifications = {
    success         = 'Crutch removed successfully!',
    notEnoughMoney  = 'You need $%s to remove the crutch!',
    cancelled       = 'Crutch removal cancelled.',
}

-- ============================================================================
-- Chat commands
-- ============================================================================
-- Names registered with the chat. Set any entry to false (or '') to skip
-- registering that command entirely.
Config.Commands = {
    add    = 'addcrutch',    -- /addcrutch    <id> [seconds]   (group.admin)
    remove = 'removecrutch', -- /removecrutch <id>             (group.admin)
    admin  = 'crutchadmin',  -- /crutchadmin                    (opens React admin panel; server callback gates it)
}
