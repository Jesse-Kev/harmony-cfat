#!/bin/bash
# 根据 signature/devices.txt 里的 UDID 列表重新生成调试签名 profile（p7b）
# 用法: bash signature/make-profile.sh
# 说明: 每台要装包的设备，其 UDID 必须在 devices.txt 里，否则安装会报 9568423
set -e

PROJ="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJ"

DEVECO="/e/Harmony/DevEco Studio"
SDKLIB="$DEVECO/sdk/default/openharmony/toolchains/lib"
PY="C:/Users/Administrator/.workbuddy/binaries/python/versions/3.13.12/python.exe"

"$PY" signature/make_profile_json.py "$DEVECO/sdk/default/openharmony/toolchains/lib/UnsgnedDebugProfileTemplate.json" signature/devices.txt signature/profile.json

"$DEVECO/jbr/bin/java.exe" -jar "$SDKLIB/hap-sign-tool.jar" sign-profile -mode "localSign" \
  -keyAlias "OpenHarmony Application Profile Debug" -keyPwd "123456" \
  -profileCertFile "$SDKLIB/OpenHarmonyProfileDebug.pem" \
  -inFile "signature/profile.json" -outFile "signature/com.example.first.p7b" \
  -keystoreFile "signature/OpenHarmony.p12" -keystorePwd "123456" \
  -signAlg "SHA256withECDSA"

echo "profile 已更新，包含设备数: $(grep -v '^\s*#' signature/devices.txt | grep -v '^\s*$' | wc -l)"
