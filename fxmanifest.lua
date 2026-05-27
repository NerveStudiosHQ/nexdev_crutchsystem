fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'nex_crutchsystem'
author 'nex'
description 'Crutch system — usable item, EMS prescribe/remove, hospital NPC remover, framework-agnostic, React/Tailwind NUI'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'locales/en.lua',
    'shared/util.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/crutches.lua',
    'client/medic_npc.lua',
    'client/ems_target.lua',
    'client/nui.lua',
}

server_scripts {
    'bridge/server.lua',
    'server/crutches.lua',
    'server/medic_npc.lua',
    'server/admin.lua',
}

ui_page 'html/dist/index.html'

files {
    'html/dist/index.html',
    'html/dist/assets/*',
    'crutch.png',
}

dependencies {
    'ox_lib',
}
