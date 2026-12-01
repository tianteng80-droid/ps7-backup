# 1. 加载 Oh My Posh 主题（paradox 为经典简洁主题）
oh-my-posh init pwsh | Invoke-Expression

# 2. 开启基于历史记录的自动补全
Set-PSReadLineOption -PredictionSource History

# 3. 补全显示样式：ListView（下拉列表），喜欢行内灰色提示可改为 InlineView
Set-PSReadLineOption -PredictionViewStyle ListView

# 4. 上下方向键按输入前缀筛选历史命令
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# --- 常用快捷别名 ---
# 快速打开并编辑当前配置文件
function ep { notepad $PROFILE }

# 快速返回上一级 / 上两级目录
function .. { Set-Location .. }
function ... { Set-Location ..\.. }

# 类似 Linux 的 ll，列出所有文件（含隐藏文件）
function ll { Get-ChildItem -Force @args }

# 常用 Git 快捷命令
function gs { git status }
function ga { git add . }
function gp { git push }
function gl { git pull }

# 开启 ls / ll 彩色文件图标
Import-Module -Name Terminal-Icons

# 初始化 zoxide 快速目录跳转
Invoke-Expression (& { (zoxide init powershell | Out-String) })

# 启用 PSFzf 模糊搜索
Import-Module PSFzf

# 绑定快捷键：Ctrl+R 搜索历史命令，Ctrl+T 搜索当前目录文件
Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
