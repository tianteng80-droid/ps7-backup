param(
    [switch]$SkipWinget
)

$ErrorActionPreference = 'Stop'

function Refresh-SessionPath {
    $machinePath = [System.Environment]::GetEnvironmentVariable('Path', 'Machine')
    $userPath = [System.Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = ($machinePath, $userPath | Where-Object { $_ }) -join ';'
}

function Backup-IfExists {
    param([Parameter(Mandatory)][string]$TargetPath)
    if (Test-Path -LiteralPath $TargetPath) {
        $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        $backupPath = "$TargetPath.bak_$timestamp"
        Copy-Item -LiteralPath $TargetPath -Destination $backupPath -Force
        Write-Host "已备份原文件 -> $backupPath" -ForegroundColor DarkGray
    }
}

# 1. 使用 winget 安装 Git、Windows Terminal、PowerShell 7 及常用效率工具
if (-not $SkipWinget) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host '[错误] 未检测到 winget，请先在 Microsoft Store 安装或更新“应用安装程序”(App Installer)。' -ForegroundColor Red
        exit 1
    }

    $packages = @(
        @{ Id = 'Git.Git'; Name = 'Git' },
        @{ Id = 'Microsoft.PowerShell'; Name = 'PowerShell 7' },
        @{ Id = 'JanDeDobbeleer.OhMyPosh'; Name = 'Oh My Posh' },
        @{ Id = 'ajeetdsouza.zoxide'; Name = 'zoxide' },
        @{ Id = 'junegunn.fzf'; Name = 'fzf' }
    )

    if (-not (Get-Command wt -ErrorAction SilentlyContinue)) {
        $packages = @(@{ Id = 'Microsoft.WindowsTerminal'; Name = 'Windows Terminal' }) + $packages
    }

    Write-Host '[1/5] 正在安装 Git、PowerShell 7 及效率工具...' -ForegroundColor Cyan
    foreach ($pkg in $packages) {
        Write-Host "  -> 正在检查/安装 $($pkg.Name) ($($pkg.Id))..." -ForegroundColor Gray
        & winget install --id $pkg.Id -e --source winget --accept-package-agreements --accept-source-agreements
        # 0 = 成功, -1978335189 (0x8A15002B) = 已是最新版本
        if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) {
            Write-Warning "$($pkg.Name) 安装返回状态码 $LASTEXITCODE，继续执行后续步骤..."
        }
    }

    Refresh-SessionPath
}

# 2. 如果当前运行在 Windows PowerShell 5.1，自动切换到 PowerShell 7 (pwsh) 执行后续步骤
if ($PSVersionTable.PSVersion.Major -lt 7) {
    $pwshCmd = Get-Command pwsh -ErrorAction SilentlyContinue
    $pwshPath = if ($pwshCmd) {
        $pwshCmd.Source
    } else {
        @(
            "$env:ProgramFiles\PowerShell\7\pwsh.exe",
            "${env:ProgramFiles(x86)}\PowerShell\7\pwsh.exe"
        ) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    }

    if (-not $pwshPath) {
        Write-Host '[错误] 未找到 PowerShell 7 (pwsh.exe)，请重启电脑或手动确认安装后再重新运行本脚本。' -ForegroundColor Red
        exit 1
    }

    Write-Host "`n[2/5] 已检测到 PowerShell 7，正在切换至 pwsh 继续恢复模块与配置..." -ForegroundColor Cyan
    & $pwshPath -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -SkipWinget
    exit $LASTEXITCODE
}

Refresh-SessionPath

# 3. 安装 Nerd Font 字体与 PowerShell 7 插件模块（仅当前用户，无需管理员权限）
Write-Host "`n[3/5] 正在安装防乱码字体与 PowerShell 7 插件模块..." -ForegroundColor Cyan

if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    try {
        & oh-my-posh font install CascadiaCode
    } catch {
        Write-Warning "字体 CascadiaCode 安装失败：$($_.Exception.Message)"
    }
} else {
    Write-Warning '未在 PATH 中找到 oh-my-posh，已跳过字体安装（重启终端后可手动运行 oh-my-posh font install CascadiaCode）。'
}

try {
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted -ErrorAction SilentlyContinue
} catch {
    # 忽略离线或首次初始化时的仓库设置告警
}

foreach ($mod in @('Terminal-Icons', 'PSFzf')) {
    try {
        if (-not (Get-Module -ListAvailable -Name $mod)) {
            Write-Host "  -> 正在安装模块 $mod..." -ForegroundColor Gray
            Install-Module -Name $mod -Repository PSGallery -Scope CurrentUser -Force -AllowClobber
        } else {
            Write-Host "  -> 模块 $mod 已安装，跳过。" -ForegroundColor DarkGray
        }
    } catch {
        Write-Warning "模块 $mod 安装失败：$($_.Exception.Message)"
    }
}

# 4. 恢复 PowerShell 7 配置文件
Write-Host "`n[4/5] 正在恢复 PowerShell 7 配置文件..." -ForegroundColor Cyan
$sourceProfile = Join-Path $PSScriptRoot 'Microsoft.PowerShell_profile.ps1'
if (-not (Test-Path -LiteralPath $sourceProfile)) {
    Write-Host "[错误] 未找到配置文件：$sourceProfile" -ForegroundColor Red
    exit 1
}

$profileDir = Split-Path -Parent $PROFILE
if (-not (Test-Path -LiteralPath $profileDir)) {
    New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
}
Backup-IfExists -TargetPath $PROFILE
Copy-Item -LiteralPath $sourceProfile -Destination $PROFILE -Force
Write-Host "已写入 PowerShell 7 配置 -> $PROFILE" -ForegroundColor Green

# 5. 自动恢复 Windows Terminal 配置（含字体与默认终端）
Write-Host "`n[5/5] 正在恢复 Windows Terminal 配置..." -ForegroundColor Cyan
$sourceWt = Join-Path $PSScriptRoot 'wt-settings.json'
if (Test-Path -LiteralPath $sourceWt) {
    $wtStablePkg = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe'
    $wtStableLocal = Join-Path $wtStablePkg 'LocalState'
    if ((Test-Path -LiteralPath $wtStablePkg) -and (-not (Test-Path -LiteralPath $wtStableLocal))) {
        New-Item -ItemType Directory -Path $wtStableLocal -Force | Out-Null
    }

    $wtCandidates = @(
        (Join-Path $wtStableLocal 'settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json')
    )

    $restoredWt = $false
    foreach ($wtPath in $wtCandidates) {
        $wtDir = Split-Path -Parent $wtPath
        if (Test-Path -LiteralPath $wtDir) {
            Backup-IfExists -TargetPath $wtPath
            Copy-Item -LiteralPath $sourceWt -Destination $wtPath -Force
            Write-Host "已写入 Windows Terminal 配置 -> $wtPath" -ForegroundColor Green
            $restoredWt = $true
        }
    }

    if (-not $restoredWt) {
        Write-Warning '未检测到 Windows Terminal 配置目录，请先打开一次 Windows Terminal 后再重新运行，或手动导入 wt-settings.json。'
    }
}

Write-Host "`n恢复完成！请关闭并重新打开 Windows Terminal 即可生效。" -ForegroundColor Green
