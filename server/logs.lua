-- ============================================================================
-- Discord webhook logging. URLs live in sv_config.lua (server-only, never
-- streamed to clients). Every send is fire-and-forget; when logging is
-- disabled Logs.send returns before building anything.
-- ============================================================================

Logs = Logs or {}

local cfg = ServerConfig and ServerConfig.Logs

local function webhookFor(event)
    if not (cfg and cfg.Enabled) then return nil end
    local hooks = cfg.Webhooks or {}
    local url = hooks[event]
    if url == false then return nil end -- explicitly silenced event
    if type(url) ~= 'string' or url == '' then url = hooks.default end
    if type(url) ~= 'string' or url == '' then return nil end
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
        username = cfg.Name or 'NEX Crutch System',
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
            print(('^3[nexdev_crutchsystem]^7 Discord log `%s` failed (HTTP %s) — check the webhook URL in sv_config.lua'):format(event, tostring(status)))
        end
    end, 'POST', json.encode(payload), { ['Content-Type'] = 'application/json' })
end
