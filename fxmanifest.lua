fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'suimag-detective'
description '違法探偵：NPC案件を調べて推理を売る副業（Qbox）'
version '0.1.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/locale.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
    'client/board.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/cases/*.lua',
    'server/profile.lua',
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies {
    'qbx_core',
    'ox_lib',
    'ox_inventory',
    'ox_target',
    'oxmysql',
}
