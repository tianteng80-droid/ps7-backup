# 1. 安装 PowerShell 7 及效率工具
winget install --id Microsoft.PowerShell --source winget
winget install JanDeDobbeleer.OhMyPosh --source winget
winget install ajeetdsouza.zoxide
winget install junegunn.fzf

# 2. 刷新当前窗口环境变量，确保后续命令可用
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# 3. 安装防乱码字体与 PowerShell 插件模块
oh-my-posh font install CascadiaCode
Install-Module -Name Terminal-Icons -Repository PSGallery -Force
Install-Module -Name PSFzf -Scope CurrentUser -Force

# 4. 恢复 PowerShell 7 配置文件
$profileDir = Split-Path $PROFILE
if (!(Test-Path $profileDir)) { New-Item -ItemType Directory -Path $profileDir -Force | Out-Null }
Copy-Item "$PSScriptRoot\Microsoft.PowerShell_profile.ps1" $PROFILE -Force

Write-Host "`n恢复完成！请重启 Windows Terminal 并在设置中将字体改为 CaskaydiaCove Nerd Font。" -ForegroundColor Green
