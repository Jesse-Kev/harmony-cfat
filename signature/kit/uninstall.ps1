# 卸载设备上的 CFAT 压测工具
$ErrorActionPreference = 'Continue'

$root = $PSScriptRoot
$hdc = Join-Path $root 'tools\hdc.exe'
if (-not (Test-Path $hdc)) { $hdc = 'hdc' }

Write-Host ''
Write-Host '=== 卸载 CFAT 压测工具 ===' -ForegroundColor Cyan
Write-Host ''

$targets = & $hdc list targets 2>$null | Where-Object { $_ -and $_.Trim() -ne '' -and $_ -ne '[Empty]' }
if (-not $targets) {
    Write-Host '[错误] 没有检测到设备，请连接后重试。' -ForegroundColor Red
    exit 1
}

& $hdc uninstall com.example.first
Write-Host ''
Write-Host '卸载完成。现在可以运行 install.cmd 重新安装。' -ForegroundColor Green
exit 0
