@echo off
chcp 65001 >nul
echo 正在一键安装 PowerShell 7 及终端配置，请稍候...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0restore.ps1"
pause
