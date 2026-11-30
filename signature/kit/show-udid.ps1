# 显示当前连接设备的 UDID（新设备需要把它发给开发加白名单）
$ErrorActionPreference = 'Continue'

$root = $PSScriptRoot
$hdc = Join-Path $root 'tools\hdc.exe'
if (-not (Test-Path $hdc)) { $hdc = 'hdc' }

Write-Host ''
Write-Host '=== 读取设备 UDID ===' -ForegroundColor Cyan
Write-Host ''

$targets = & $hdc list targets 2>$null | Where-Object { $_ -and $_.Trim() -ne '' -and $_ -ne '[Empty]' }
if (-not $targets) {
    Write-Host '[错误] 没有检测到设备，请连接后重试。' -ForegroundColor Red
    exit 1
}

$raw = & $hdc shell "bm get --udid" 2>$null
$udid = ($raw -join ' ') -replace '[^0-9A-Fa-f]', ''
if ($udid.Length -lt 64) {
    Write-Host '[错误] 未能读取 UDID，原始输出：' -ForegroundColor Red
    $raw | ForEach-Object { Write-Host "  $_" }
    exit 1
}

$udid = $udid.Substring($udid.Length - 64)
Write-Host '本机 UDID（请完整复制这一行发给开发）：' -ForegroundColor Yellow
Write-Host ''
Write-Host "  $udid" -ForegroundColor Green
Write-Host ''
exit 0
