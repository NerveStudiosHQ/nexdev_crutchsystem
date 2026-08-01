-- ============================================================================
-- nexdev_crutchsystem — SERVER-ONLY config
-- ============================================================================
-- This file is loaded exclusively as a server_script: nothing in here is ever
-- streamed to clients.

ServerConfig = {}

-- ----------------------------------------------------------------------------
-- Discord logging
-- ----------------------------------------------------------------------------
-- Webhook URLs are CONVARS ONLY — they are never read from this file. Add them
-- to server.cfg with `set` (never `setr`, which would replicate the URL to
-- every client):
--
--   set nexdev_crutchsystem:webhook:default "https://discord.com/api/webhooks/…"
--
-- Per-event overrides (each falls back to `default` when unset):
--
--   set nexdev_crutchsystem:webhook:ems_give    "…"  -- EMS prescribed a crutch
--   set nexdev_crutchsystem:webhook:ems_remove  "…"  -- EMS removed a crutch
--   set nexdev_crutchsystem:webhook:npc_removal "…"  -- removal at the hospital NPC
--   set nexdev_crutchsystem:webhook:force       "…"  -- ForceCrutch/RemoveCrutch exports
--   set nexdev_crutchsystem:webhook:admin       "…"  -- admin commands/panel actions
--   set nexdev_crutchsystem:webhook:item_broken "…"  -- crutch item consumed
--
-- Set an event's convar to "off" to silence just that event. Logging is active
-- whenever an event resolves to a URL; with no convars set, nothing is sent.
-- Only the embed appearance is configured below.
ServerConfig.Logs = {
    -- Webhook bot appearance.
    Name   = 'NEX.dev Crutch System',
    Avatar = '', -- optional image URL shown as the webhook avatar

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
