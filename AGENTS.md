# 鸿蒙应用工程说明（给 AI Agent 的项目上下文）

## 项目概况
- 包名：`com.example.first`
- 工程根：`D:\01_CPTask\The_115_Huawei_CFAT\First`
- 目标设备：SPRING2 10PRO 车载平板（10 寸，1024×600，横屏）
- 设备系统：**OpenHarmony 6.1.0.31，API 23**（注意：不是 HarmonyOS NEXT）
- SDK：DevEco Studio 26.0，位于 `E:\Harmony\DevEco Studio`

## 最重要的三条约束
1. **禁止使用 HMS 能力**（华为账号、推送、支付、AppGallery 等），设备是 OpenHarmony，不是 HarmonyOS。
2. **ArkTS 是强类型受限语言**：不能使用 `any`/`unknown`、对象字面量不能当类型、不支持运行时动态属性、不支持 `Function` 类型的结构化赋值。写代码前不确定就查文档：
   `devecocli docs search "关键词"` 或 `devecocli docs read <路径>`
3. **API 等级必须 ≤ 23**：`build-profile.json5` 里 compatibleSdkVersion / compileSdkVersion / targetSdkVersion 均为 `6.1.0(23)`。用了 24+ 的新 API 会导致真机装不上。

## 构建与部署
签名统一走 `signature/` 下的本地证书（10 年有效，不依赖华为账号，供测试部分发）。
`build-profile.json5` 的 `signingConfigs` 必须保持为空数组——**不要**在 Project Structure 里配签名，
hvigor 的 SignHap 要求 DevEco 加密密码，会把配置绑死在某一台机器上。

**签名由 `hvigorfile.ts` 的构建完成钩子自动完成**：任何方式构建（IDE 锤子 / `devecocli build` /
CI 的 `hvigorw`）结束后，都会把 `entry-default-unsigned.hap` 自动签成同目录下的
`entry-default-signed.hap`。所以 IDE 里点一次锤子就得到可安装的包：

```bash
hdc install -r entry/build/default/outputs/default/entry-default-signed.hap
```

```bash
bash signature/run.sh          # 构建 → 签名 → 安装到当前设备 → 启动（日常开发）
bash signature/run.sh --renew  # devices.txt 改过后，重新生成签名授权
bash signature/make-kit.sh     # 打出给测试部的分发包（dist/CFAT_<时间戳>/）
devecocli build                # 只构建（会自动签名）
```

### 签名规则（重要）
- 签名方式：OpenHarmony SDK 自带证书 + 自定义 debug profile，**有效期至 2036 年**
- profile 的 `device-ids` 白名单来自 `signature/devices.txt`，**新设备必须先把 UDID 加进去再重签**，
  否则安装报 `9568423 device unauthorized`
- 报 `9568332 install sign info inconsistent` = 设备上装着别的证书签的旧包，先 `hdc uninstall com.example.first`
- 不要改回 DevEco 自动签名：那套是华为 AGC 签发的 14 天调试证书，过期即无法安装，
  不适合反复分发给测试部（备份见 `build-profile.json5.bak-deveco-autosign`）
- 分发包结构见 `signature/kit/`：install.cmd / uninstall.cmd / show-udid.cmd / README.txt
- 自动签名钩子写在根目录 `hvigorfile.ts`（`hvigor.buildFinished`），**不要删除**；
  它靠 `jbr/bin/java.exe` + `sdk/.../hap-sign-tool.jar` 定位工具链，DevEco 装在非常规目录时设环境变量 `DEVECO_HOME`

### 如果提示 devecocli 找不到命令
用绝对路径调用（效果与 `devecocli` 完全相同）：

```bash
"C:\Users\Administrator\.workbuddy\binaries\node\versions\22.22.2-6\node.exe" \
  "C:\Users\Administrator\.workbuddy\binaries\node\versions\22.22.2-6\node_modules\@deveco\deveco-cli\dist\cli.js" build
```

签名材料在 `signature/`：
- `profile.json` / `com.example.first.p7b`：debug profile，`device-ids` 白名单（`devices.txt` 列出授权的 UDID）
- `app-cert-chain.cer`：Release → Application CA → Root CA 证书链
- 换设备时：把新 UDID 追加到 `signature/devices.txt`，执行 `bash signature/run.sh --renew`

## 其他可用命令
```bash
devecocli build                      # 编译
devecocli check lint <path>          # ArkTS 代码规范检查（改完代码建议跑）
devecocli check compat [files...]    # 检查 API 版本兼容性
devecocli device list                # 列出设备
devecocli log --bundle-name com.example.first --level E --tail 100   # 看错误日志
devecocli log --crash                # 只看崩溃日志
devecocli ui screenshot --path out.png   # 截屏（可用来验证界面）
devecocli ui layout                  # 导出当前界面节点树（可用来定位元素）
devecocli ui click <x> <y>           # 点击，配合 layout 做 UI 自测
devecocli docs search "ArkUI List"   # 检索本地鸿蒙官方文档
```

## 代码结构约定
- 页面：`entry/src/main/ets/pages/*.ets`，新增页面必须在
  `entry/src/main/resources/base/profile/main_pages.json` 的 `src` 数组里注册
- 新建的 `.ets` 页面用 `@Entry @Component struct 名字 {}`，`build()` 内描述 UI
- 路由跳转：`import { router } from '@kit.ArkUI'`，`router.pushUrl({ url: 'pages/Xxx' })`
- 日志：`import { hilog } from '@kit.PerformanceAnalysisKit'`，domain 用 `0x0000`
- 资源引用：`$r('app.string.xxx')` / `$r('app.color.xxx')`，字符串放
  `entry/src/main/resources/base/element/string.json`
- `module.json5` 的 `deviceTypes` 必须包含 `"default"`（本设备 deviceType=default），
  否则安装报 9568413

## 界面约定
- 目标屏是 1024×600 **横屏**，做界面按横屏布局设计（Column 竖向堆叠 / Row 横向排列）
- 尺寸用 `vp`，颜色统一走资源文件，不要写死十六进制
- 中文文案直接写字符串资源，不要在代码里硬编码长段中文

## 工作方式
- 改动前先读目标文件，改完立刻 `devecocli check lint` 或 `devecocli build` 验证
- 编译不通过就把完整报错读出来修复，不要猜
- 界面类改动完成后用 `devecocli ui screenshot` 截图自查
