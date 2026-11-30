#!/bin/bash
# 鸿蒙工程一键：签名授权 -> 构建 -> 签名 -> 安装 -> 启动
# 用法: bash signature/run.sh            (正常构建部署)
#       bash signature/run.sh --renew    (devices.txt 改了设备后，重新生成签名授权)
# 前提: 目标设备的 UDID 必须在 signature/devices.txt 里
#
# 签名唯一真源: entry/build/default/outputs/default/entry-default-signed.hap
# （hvigorfile.ts 钩子和本脚本的兜底签名都直接产出它；DevEco 播放键部署的也是它）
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
export PATH="$PATH:$DEVECO/sdk/default/openharmony/toolchains"

BUNDLE="com.example.first"
HAP_IN="entry/build/default/outputs/default/entry-default-unsigned.hap"
HAP_SIGNED="entry/build/default/outputs/default/entry-default-signed.hap"

if [ "$1" = "--renew" ] || [ ! -f "signature/com.example.first.p7b" ]; then
  echo "===== 0/5 更新签名授权 ====="
  bash signature/make-profile.sh
fi

echo "===== 1/5 构建 ====="
devecocli build

echo "===== 2/5 签名 ====="
if [ -f "$HAP_SIGNED" ] && [ "$HAP_SIGNED" -nt "$HAP_IN" ] \
   && [ "$HAP_SIGNED" -nt "signature/com.example.first.p7b" ]; then
  echo "复用构建阶段自动签名的产物（hvigorfile.ts 钩子）"
else
  echo "钩子签名缺失或过期，直接补签进 outputs（唯一真源）"
  "$DEVECO/jbr/bin/java.exe" -jar "$SDKLIB/hap-sign-tool.jar" sign-app -mode "localSign" \
    -keyAlias "OpenHarmony Application Release" -keyPwd "123456" \
    -appCertFile "signature/app-cert-chain.cer" \
    -profileFile "signature/com.example.first.p7b" \
    -inFile "$HAP_IN" -outFile "$HAP_SIGNED" \
    -keystoreFile "signature/OpenHarmony.p12" -keystorePwd "123456" \
    -signAlg "SHA256withECDSA"
fi

echo "===== 3/5 安装 ====="
hdc install -r "$HAP_SIGNED"

echo "===== 4/5 启动 ====="
hdc shell aa start -b "$BUNDLE" -a EntryAbility

echo "===== 5/5 完成 ====="
echo "查看日志: hdc shell hilog | grep $BUNDLE"
