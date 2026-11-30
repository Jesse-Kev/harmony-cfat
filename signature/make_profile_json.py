"""从调试 profile 模板生成签名用的 profile.json（注入 bundle 名、有效期、设备 UDID 白名单）"""
import json
import sys
import time

tpl, devices_file, out = sys.argv[1], sys.argv[2], sys.argv[3]

BUNDLE = "com.example.first"
VALID_YEARS = 10

with open(devices_file, encoding="utf-8") as f:
    udids = []
    for ln in f:
        ln = ln.split("#", 1)[0].strip()  # 去掉整行注释和行尾备注
        if ln:
            udids.append(ln)

if not udids:
    sys.exit("devices.txt 里没有任何 UDID，调试包会装不上任何设备")

with open(tpl, encoding="utf-8") as f:
    d = json.load(f)

now = int(time.time())
d["validity"] = {"not-before": now - 3600, "not-after": now + VALID_YEARS * 365 * 24 * 3600}
d["bundle-info"]["bundle-name"] = BUNDLE
d["debug-info"]["device-ids"] = udids

with open(out, "w", encoding="utf-8") as f:
    json.dump(d, f, ensure_ascii=False, indent=2)

print(f"profile.json: bundle={BUNDLE}, 设备 {len(udids)} 台, 有效期 {VALID_YEARS} 年")
