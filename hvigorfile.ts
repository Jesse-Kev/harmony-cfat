import { appTasks, OhosPluginId, OhosAppContext, AppJson } from '@ohos/hvigor-ohos-plugin';
import { hvigor, getNode, HvigorNode } from '@ohos/hvigor';
import { execFileSync } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';

/*
 * 构建完成自动签名（CFAT 压测工具）
 * 作用：无论点 IDE 的锤子、还是 CI 里跑 hvigorw / devecocli，构建完成后都会把
 *       entry-default-unsigned.hap 自动签名成 entry-default-signed.hap（同目录）。
 * 证书：signature/app-cert-chain.cer + com.example.first.p7b + OpenHarmony.p12
 * 说明：不写进 build-profile.json5，因此不需要 DevEco 加密密码，多机 / CI 通用。
 */
const ROOT = process.cwd();
const OUT_DIR = path.join(ROOT, 'entry', 'build', 'default', 'outputs', 'default');
const UNSIGNED = path.join(OUT_DIR, 'entry-default-unsigned.hap');
const SIGNED = path.join(OUT_DIR, 'entry-default-signed.hap');
const SIGN_DIR = path.join(ROOT, 'signature');
const PROFILE = path.join(SIGN_DIR, 'com.example.first.p7b');

function findToolchain(): { java: string; jar: string } | null {
  const bases: string[] = [];
  const push = (p?: string, up = 0) => {
    if (!p) {
      return;
    }
    let cur = p;
    for (let i = 0; i < up; i++) {
      cur = path.dirname(cur);
    }
    bases.push(cur);
  };
  // 1) DevEco 自带 node / hvigorw 的路径反推安装根目录
  push(process.execPath, 3);
  push(process.argv[1], 4);
  // 2) 环境变量
  push(process.env.DEVECO_HOME);
  push(process.env.DEVECO_SDK_HOME, 2);
  // 3) 常见安装位置
  bases.push('E:\\Harmony\\DevEco Studio', 'D:\\Harmony\\DevEco Studio',
    'C:\\Program Files\\Huawei\\DevEco Studio', 'C:\\Program Files\\Huawei\\DevEco Studio 6');

  for (const base of Array.from(new Set(bases))) {
    const java = path.join(base, 'jbr', 'bin', 'java.exe');
    const jar = path.join(base, 'sdk', 'default', 'openharmony', 'toolchains', 'lib', 'hap-sign-tool.jar');
    if (fs.existsSync(java) && fs.existsSync(jar)) {
      return { java, jar };
    }
  }
  return null;
}

function autoSign(): void {
  try {
    if (!fs.existsSync(UNSIGNED)) {
      return;
    }
    // signed 需比 unsigned 和 profile（p7b）都新；profile 更新（如新增设备 UDID）时强制重签
    if (fs.existsSync(SIGNED) && fs.statSync(SIGNED).mtimeMs >= fs.statSync(UNSIGNED).mtimeMs
      && (!fs.existsSync(PROFILE) || fs.statSync(SIGNED).mtimeMs >= fs.statSync(PROFILE).mtimeMs)) {
      console.log('[cfat-sign] 签名包已是最新，跳过');
      return;
    }
    const tc = findToolchain();
    if (!tc) {
      console.warn('[cfat-sign] 未找到 DevEco 工具链，跳过自动签名（可手工跑 signature/run.sh）');
      return;
    }
    execFileSync(tc.java, [
      '-jar', tc.jar, 'sign-app', '-mode', 'localSign',
      '-keyAlias', 'OpenHarmony Application Release',
      '-keyPwd', '123456',
      '-appCertFile', path.join(SIGN_DIR, 'app-cert-chain.cer'),
      '-profileFile', path.join(SIGN_DIR, 'com.example.first.p7b'),
      '-inFile', UNSIGNED,
      '-outFile', SIGNED,
      '-keystoreFile', path.join(SIGN_DIR, 'OpenHarmony.p12'),
      '-keystorePwd', '123456',
      '-signAlg', 'SHA256withECDSA'
    ], { stdio: 'pipe' });
    console.log('[cfat-sign] 已签名: entry/build/default/outputs/default/entry-default-signed.hap');
  } catch (err) {
    console.warn('[cfat-sign] 自动签名失败（构建产物仍为 unsigned）：' + (err as Error).message);
  }
}

// 以应用配置中的 versionName 为默认值；标签构建时由当前提交的版本标签覆盖。
function resolveVersionName(fallback: string): string {
  const pattern = /^[vV]?(\d+)\.(\d+)\.(\d+)$/;
  const normalize = (value: string, source: string): string => {
    const match = value.trim().match(pattern);
    if (!match) {
      throw new Error(source + ' 必须是 v1.0.0 或 1.0.0 格式：' + value);
    }
    return match[1] + '.' + match[2] + '.' + match[3];
  };

  const ciTag = process.env.CI_COMMIT_TAG;
  if (ciTag) {
    return normalize(ciTag, 'CI_COMMIT_TAG');
  }

  try {
    const tags = execFileSync('git', ['tag', '--points-at', 'HEAD'], {
      cwd: ROOT, encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore']
    }).split(/\r?\n/).filter(tag => pattern.test(tag));
    if (tags.length > 1) {
      throw new Error('当前提交有多个版本标签：' + tags.join(', '));
    }
    if (tags.length === 1) {
      return normalize(tags[0], 'Git Tag');
    }
  } catch (err) {
    if ((err as Error).message.startsWith('当前提交有多个版本标签')) {
      throw err;
    }
    // 源码目录尚未纳入 Git 时，使用 app.json5 的默认版本。
  }

  const envVersion = process.env.VERSION_NAME;
  return normalize(envVersion || fallback, envVersion ? 'VERSION_NAME' : 'app.json5 versionName');
}

hvigor.nodesEvaluated(() => {
  const node: HvigorNode = getNode(__filename);
  const appContext = node.getContext(OhosPluginId.OHOS_APP_PLUGIN) as OhosAppContext;
  const appJson5: AppJson.AppOptObj = appContext.getAppJsonOpt();
  appJson5.app.versionName = resolveVersionName(appJson5.app.versionName);
  appContext.setAppJsonOpt(appJson5);
  console.log('[cfat-version] versionName=' + appJson5.app.versionName);
});

hvigor.buildFinished((result) => {
  if (result.getError && result.getError()) {
    return;
  }
  autoSign();
});

export default {
  system: appTasks, /* Built-in plugin of Hvigor. It cannot be modified. */
  plugins: []       /* Custom plugin to extend the functionality of Hvigor. */
}
