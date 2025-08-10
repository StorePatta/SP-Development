fx_version 'cerulean'
game 'gta5'

author 'SP Developments'
description 'QBCore Car Rental'
version '1.0.0'

lua54 'yes'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'shared/config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

dependencies {
    'qb-core',
    'qb-menu',
    'qb-target',
    'qb-input'
}