-- ============================================================
-- HEX-VECTORS | Precision Placement & Coordinate Utility
-- Developed by JustJason | Official Release 1.0.1
-- https://github.com/JustJason-Dev
-- ============================================================

fx_version 'cerulean'
game 'gta5'

-- Resource information
name 'hex-vectors'
author 'JustJason-Dev'
description 'Standalone FiveM precision placement utility with 70m targeting, three-axis prop rotation and live vector copying'
version '1.0.1'

-- User interface
ui_page 'html/index.html'

files {
    'html/index.html'
}

-- Resource scripts
client_script 'client.lua'
server_script 'server.lua'
