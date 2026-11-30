#!/bin/bash
# 现场装机：自动读取当前连接设备的 UDID，即时生成只授权该设备的签名包并安装
# 用法: bash signature/install-now.sh            (用已有构建产物)
#       bash signature/install-now.sh --build    (先重新构建再装)
# 适合: 售后/现场工程师带电脑接 USB 装机，不需要预先收集 UDID 名单
set -e

PROJ="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJ"

DEVECO="/e/Harmony/DevEco Studio"
SDKLIB="$DEVECO/sdk/default/openharmony/toolchains/lib"
PY="C:/Users/Administrator/.workbuddy/binaries/python/versions/3.13.12/python.exe"
export PATH="$PATH:$DEVECO/sdk/default/openharmony/toolchains"

BUNDLE="com.example.first"
HAP_IN="entry/build/default/outputs/default/entry-default-unsigned.hap"

UDID=$(MSYS_NO_PATHCONV=1 hdc shell "bm get --udid" 2>/dev/null | tr -d '\r' | grep -oE '[0-9A-Fa-f]{64}' | head -1)
if [ -z "$UDID" ]; then
  echo "✗ 没读到设备 UDID。检查: USB 线是否支持数据传输 / 设备是否已授权调试 / hdc list targets"
  exit 1
fi
echo "目标设备 UDID: $UDID"

if [ "$1" = "--build" ] || [ ! -f "$HAP_IN" ]; then
  echo "===== 构建 ====="
  devecocli build
fi

echo "===== 生成该设备专属签名 ====="
echo "$UDID" > signature/.tmp-devices.txt
"$PY" signature/make_profile_json.py "$SDKLIB/UnsgnedDebugProfileTemplate.json" signature/.tmp-devices.txt signature/.tmp-profile.json
"$DEVECO/jbr/bin/java.exe" -jar "$SDKLIB/hap-sign-tool.jar" sign-profile -mode "localSign" \
  -keyAlias "OpenHarmony Application Profile Debug" -keyPwd "123456" \
  -profileCertFile "$SDKLIB/OpenHarmonyProfileDebug.pem" \
  -inFile "signature/.tmp-profile.json" -outFile "signature/.tmp.p7b" \
  -keystoreFile "signature/OpenHarmony.p12" -keystorePwd "123456" -signAlg "SHA256withECDSA" > /dev/null

"$DEVECO/jbr/bin/java.exe" -jar "$SDKLIB/hap-sign-tool.jar" sign-app -mode "localSign" \
  -keyAlias "OpenHarmony Application Release" -keyPwd "123456" \
  -appCertFile "signature/app-cert-chain.cer" \
  -profileFile "signature/.tmp.p7b" \
  -inFile "$HAP_IN" -outFile "signature/.tmp-signed.hap" \
  -keystoreFile "signature/OpenHarmony.p12" -keystorePwd "123456" -signAlg "SHA256withECDSA" > /dev/null

echo "===== 安装 ====="
hdc install -r "signature/.tmp-signed.hap"

echo "===== 启动 ====="
MSYS_NO_PATHCONV=1 hdc shell "aa start -b $BUNDLE -a EntryAbility"

rm -f signature/.tmp-devices.txt signature/.tmp-profile.json signature/.tmp.p7b signature/.tmp-signed.hap
echo "完成。"
