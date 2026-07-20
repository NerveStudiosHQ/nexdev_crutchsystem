-- ============================================================================
-- nexdev_crutchsystem — SERVER-ONLY config
-- ============================================================================
-- This file is loaded exclusively as a server_script: nothing in here is ever
-- streamed to clients, which makes it the safe place for webhook URLs.
-- (Never put webhooks in config.lua — that file is shared with every client.)

ServerConfig = {}

-- ----------------------------------------------------------------------------
-- Discord logging
-- ----------------------------------------------------------------------------
-- Set Enabled = true and paste at least the `default` webhook URL to log
-- crutch activity to Discord. Any event without its own URL falls back to
-- `default`; set an event to false to silence just that event.
ServerConfig.Logs = {
    Enabled = false,

    -- Webhook bot appearance.
    Name   = 'NEX Crutch System',
    Avatar = '', -- optional image URL shown as the webhook avatar

    -- Per-event webhook URLs.
    Webhooks = {
        default     = '', -- fallback for every event below
        ems_give    = '', -- EMS prescribed a crutch to a patient
        ems_remove  = '', -- EMS removed a patient's crutch
        npc_removal = '', -- player removed their crutch at the hospital NPC
        force       = '', -- ForceCrutch/RemoveCrutch exports (ambulance job integrations)
        admin       = '', -- /addcrutch, /removecrutch, admin panel actions
        item_broken = '', -- crutch item consumed after Config.TimeUsedBeforeDelete uses
    },

    -- Embed accent color per event (decimal color value).
    Colors = {
        default     = 5793266,  -- blurple
        ems_give    = 5763719,  -- green
        ems_remove  = 16776960, -- yellow
        npc_removal = 5793266,  -- blurple
        force       = 15105570, -- orange
        admin       = 15548997, -- red
        item_broken = 9807270,  -- grey
    },

    -- Append license/discord identifiers under each player in the log entry.
    ShowIdentifiers = true,
}
