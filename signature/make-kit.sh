#!/bin/bash
# 打包给测试部的装机目录：构建 -> 更新签名授权 -> 签名 -> 组装分发包
# 用法: bash signature/make-kit.sh            (正常打包)
#       bash signature/make-kit.sh --no-build (用已有构建产物，只重签名打包)
# 产物: dist/CFAT_<时间戳>/   整个目录发给测试部即可
set -e

PROJ="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJ"

# DevEco 安装目录定位：DEVECO_HOME 环境变量优先，常见安装位兜底（多机通用）
DEVECO=""
for cand in "$DEVECO_HOME" "/e/Harmony/DevEco Studio" "/d/Harmony/DevEco Studio" \
            "/c/Program Files/Huawei/DevEco Studio" "/c/Program Files/Huawei/DevEco Studio 6"; do
  if [ -n "$cand" ] && [ -f "$cand/jbr/bin/java.exe" ]; then DEVECO="$cand"; break; fi
done
[ -n "$DEVECO" ] || { echo "✗ 未找到 DevEco Studio：请设置 DEVECO_HOME 环境变量指向安装根目录"; exit 1; }

SDKLIB="$DEVECO/sdk/default/openharmony/toolchains/lib"
TC="$DEVECO/sdk/default/openharmony/toolchains"
PY="$(command -v python3 || command -v python || command -v py)"
[ -n "$PY" ] || { echo "✗ 未找到 python（python3/python/py 任一即可），打包 build-info 需要它"; exit 1; }
export PATH="$PATH:$TC"

BUNDLE="com.example.first"
HAP_IN="entry/build/default/outputs/default/entry-default-unsigned.hap"
HAP_SIGNED="entry/build/default/outputs/default/entry-default-signed.hap"
TS="$(date +%Y%m%d_%H%M)"
OUT="dist/CFAT_${TS}"

echo "===== 1/4 更新签名授权（按 devices.txt）====="
bash signature/make-profile.sh

if [ "$1" != "--no-build" ]; then
  echo "===== 2/4 构建 ====="
  devecocli build
else
  echo "===== 2/4 跳过构建（--no-build）====="
  [ -f "$HAP_IN" ] || { echo "✗ 找不到构建产物，请去掉 --no-build 重新执行"; exit 1; }
fi

echo "===== 3/4 签名 ====="
if [ -f "$HAP_SIGNED" ] && [ "$HAP_SIGNED" -nt "$HAP_IN" ] \
   && [ "$HAP_SIGNED" -nt "signature/com.example.first.p7b" ]; then
  echo "复用构建阶段自动签名的产物（hvigorfile.ts 钩子，唯一真源: outputs）"
else
  "$DEVECO/jbr/bin/java.exe" -jar "$SDKLIB/hap-sign-tool.jar" sign-app -mode "localSign" \
    -keyAlias "OpenHarmony Application Release" -keyPwd "123456" \
    -appCertFile "signature/app-cert-chain.cer" \
    -profileFile "signature/com.example.first.p7b" \
    -inFile "$HAP_IN" -outFile "$HAP_SIGNED" \
    -keystoreFile "signature/OpenHarmony.p12" -keystorePwd "123456" \
    -signAlg "SHA256withECDSA" > /dev/null
fi
echo "已签名: $HAP_SIGNED"

echo "===== 4/4 组装分发包 ====="
rm -rf "$OUT"
mkdir -p "$OUT/tools"
cp signature/kit/install.cmd signature/kit/install.ps1 \
   signature/kit/uninstall.cmd signature/kit/uninstall.ps1 \
   signature/kit/show-udid.cmd signature/kit/show-udid.ps1 \
   signature/kit/README.txt "$OUT/"
cp "$HAP_SIGNED" "$OUT/entry-default-signed.hap"
cp "$TC/hdc.exe" "$OUT/tools/"
[ -f "$TC/libusb_shared.dll" ] && cp "$TC/libusb_shared.dll" "$OUT/tools/"

# 版本与授权信息
"$PY" - "$OUT/build-info.txt" <<'PYEOF'
import json, re, sys, time
out = sys.argv[1]
app = open('AppScope/app.json5', encoding='utf-8').read()
ver_name = re.search(r'"versionName"\s*:\s*"([^"]+)"', app)
ver_code = re.search(r'"versionCode"\s*:\s*(\d+)', app)
prof = json.load(open('signature/profile.json', encoding='utf-8'))
devs = [l.strip() for l in open('signature/devices.txt', encoding='utf-8')
        if l.strip() and not l.strip().startswith('#')]
nb, na = prof['validity']['not-before'], prof['validity']['not-after']
lines = [
    'CFAT 压测工具 - 本次打包信息',
    '=' * 40,
    f"打包时间    : {time.strftime('%Y-%m-%d %H:%M:%S')}",
    f"应用版本    : {ver_name.group(1) if ver_name else '?'} (versionCode {ver_code.group(1) if ver_code else '?'})",
    f"包名        : {prof['bundle-info']['bundle-name']}",
    f"签名类型    : 本地调试证书 (device 白名单)",
    f"授权设备数  : {len(devs)} 台",
    f"有效期      : {time.strftime('%Y-%m-%d', time.localtime(nb))} 至 {time.strftime('%Y-%m-%d', time.localtime(na))}",
    '',
    '授权设备 UDID 列表:',
] + [f'  {i+1:2d}. {d}' for i, d in enumerate(devs)]
open(out, 'w', encoding='utf-8-sig').write('\n'.join(lines) + '\n')
print(f"build-info 已生成（授权设备 {len(devs)} 台）")
PYEOF

echo ""
echo "✅ 分发包已生成: $PROJ/$OUT"
ls -1 "$OUT"
echo ""
echo "把整个文件夹压缩后发给测试部，对方解压后双击 install.cmd 即可。"
