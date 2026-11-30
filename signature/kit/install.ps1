# CFAT 压测工具 - 一键安装（由 install.cmd 调用）
$ErrorActionPreference = 'Continue'

$root = $PSScriptRoot
$hdc = Join-Path $root 'tools\hdc.exe'
if (-not (Test-Path $hdc)) { $hdc = 'hdc' }

Write-Host ''
Write-Host '============================================'
Write-Host '   CFAT 压测工具 - 一键安装'
Write-Host '============================================'
Write-Host ''

$targets = @(& $hdc list targets 2>$null | Where-Object { $_ -and $_.Trim() -ne '' -and $_ -ne '[Empty]' } | ForEach-Object { $_.Trim() })

if (-not $targets) {
    Write-Host '[错误] 没有检测到设备。请检查：'
    Write-Host '   1. USB 数据线是否支持数据传输（不是纯充电线）'
    Write-Host '   2. 设备是否已开启 开发者模式 + USB 调试'
    Write-Host '   3. 设备屏幕是否弹出"允许 USB 调试"的确认框，需要点允许'
    Write-Host ''
    Write-Host '当前 hdc 设备列表：'
    & $hdc list targets
    exit 1
}

if ($targets.Count -gt 1) {
    Write-Host "[错误] 检测到 $($targets.Count) 台设备，请只连接一台后重试："
    $targets | ForEach-Object { Write-Host "   $_" }
    exit 1
}

Write-Host "检测到设备: $($targets[0])"
Write-Host ''

$hap = Join-Path $root 'entry-default-signed.hap'
if (-not (Test-Path $hap)) {
    Write-Host '[错误] 安装包缺失：entry-default-signed.hap 不在本目录'
    exit 1
}

Write-Host '正在安装，请稍候...'
$out = (& $hdc install -r $hap 2>&1) -join "`n"
Write-Host "  $out"

if ($out -notmatch 'successfully') {
    Write-Host ''
    if ($out -match '9568332|sign info inconsistent') {
        Write-Host '[安装失败] 设备上已装过用其他证书签名的旧版本。'
        Write-Host '  解决：先双击 uninstall.cmd 卸载，再重新运行 install.cmd'
    }
    elseif ($out -match '9568423|not authorized|device unauthorized') {
        Write-Host '[安装失败] 本设备未被授权（新设备）。'
        Write-Host '  解决：双击 show-udid.cmd，把显示的 64 位编号发给开发加白名单'
    }
    elseif ($out -match '9568322|not trusted') {
        Write-Host '[安装失败] 签名未被系统信任，请联系开发检查证书配置'
    }
    else {
        Write-Host '[安装失败] 请把上面的报错内容发给开发'
        Write-Host '  常见原因：USB 调试未授权 / 数据线不支持传输 / 设备系统版本不匹配'
    }
    exit 1
}

Write-Host ''
Write-Host '安装成功，正在启动...'
& $hdc shell "aa start -b com.example.first -a EntryAbility" | Out-Null
Write-Host '完成。'
exit 0
