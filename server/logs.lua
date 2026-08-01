-- ============================================================================
-- Discord webhook logging. Webhook URLs are read EXCLUSIVELY from convars —
-- no URL ever lives in a config file. In server.cfg (use `set`, never `setr`,
-- so the URLs stay server-side and are never replicated to clients):
--
--   set nexdev_crutchsystem:webhook:default "https://discord.com/api/webhooks/…"
--   set nexdev_crutchsystem:webhook:ems_give "https://…"  -- per-event override
--   set nexdev_crutchsystem:webhook:admin "off"           -- silence one event
--
-- Events: ems_give, ems_remove, npc_removal, force, admin, item_broken.
-- Any event without its own convar falls back to `default`; with no convars
-- set, logging is off and Logs.send returns before building anything.
-- Appearance (bot name, avatar, colors, identifiers) stays in config/sv_config.lua.
-- ============================================================================

Logs = Logs or {}

local cfg = (ServerConfig and ServerConfig.Logs) or {}

local CONVAR_PREFIX = 'nexdev_crutchsystem:webhook:'

local function convarUrl(name)
    local v = GetConvar(CONVAR_PREFIX .. name, '')
    if v == '' then return nil end
    return v
end

local function webhookFor(event)
    local url = convarUrl(event)
    if url == 'off' then return nil end -- explicitly silenced event
    if not url then url = convarUrl('default') end
    if not url or url == 'off' or not url:find('^https://') then return nil end
    return url
end

-- 'Name [id]' plus license/discord identifiers when ShowIdentifiers is on.
function Logs.playerBlock(src)
    src = tonumber(src) or 0
    if src <= 0 then return 'Server / Console' end
    local name = GetPlayerName(src) or 'Disconnected'
    local block = ('%s [%s]'):format(name, src)
    if cfg and cfg.ShowIdentifiers then
        for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
            if id:find('^license:') or id:find('^discord:') then
                block = block .. '\n`' .. id .. '`'
            end
        end
    end
    return block
end

function Logs.field(name, value, inline)
    return { name = name, value = value, inline = inline == true }
end

function Logs.send(event, title, description, fields)
    local url = webhookFor(event)
    if not url then return end

    local colors  = cfg.Colors or {}
    local payload = {
        username = cfg.Name or 'NEX.dev Crutch System',
        embeds   = {{
            title       = title,
            description = description,
            color       = colors[event] or colors.default or 5793266,
            fields      = fields,
            footer      = { text = ('nexdev_crutchsystem v%s • %s'):format(
                GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '?', event) },
            timestamp   = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        }},
    }
    if type(cfg.Avatar) == 'string' and cfg.Avatar ~= '' then
        payload.avatar_url = cfg.Avatar
    end

    PerformHttpRequest(url, function(status)
        if status ~= 200 and status ~= 204 then
            print(('^3[nexdev_crutchsystem]^7 Discord log `%s` failed (HTTP %s) — check the `%s*` convars in server.cfg'):format(event, tostring(status), CONVAR_PREFIX))
        end
    end, 'POST', json.encode(payload), { ['Content-Type'] = 'application/json' })
end
