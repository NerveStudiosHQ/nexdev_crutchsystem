fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'nex_crutchsystem'
author 'NEX.dev (donk & wreckz)'
description 'Crutch system — usable item, EMS prescribe/remove, hospital NPC remover, framework-agnostic, React/Tailwind NUI'
version '1.0.5'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared/util.lua',
}

files {
    'locales/*.json',
    'web/dist/index.html',
    'web/dist/assets/*',
}

client_scripts {
    'bridge/client.lua',
    'client/crutches.lua',
    'client/medic_npc.lua',
    'client/ems_target.lua',
    'client/nui.lua',
}

server_scripts {
    'sv_config.lua',
    'bridge/server.lua',
    'server/logs.lua',
    'server/crutches.lua',
    'server/medic_npc.lua',
    'server/admin.lua',
    'server/version_check.lua',
}

ui_page 'web/dist/index.html'

dependencies {
    'ox_lib',
}

escrow_ignore {
    'config.lua',
    'sv_config.lua',
    'bridge/*.lua',
}