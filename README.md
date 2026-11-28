# K70至尊版GSI通话修复

[中文](#中文) | [English](#english)

> ✅ 已在 Redmi K70 至尊版 (rothko) + Android 16 GSI + 中国联通上验证通话正常

---

## 中文

修复 **Redmi K70 至尊版 (rothko)** 刷入 GSI 后「有移动数据但打不了电话」的问题。

### 症状

- 移动数据正常，能上网
- 拨号无反应、立即挂断，或提示无法连接
- 状态栏没有 VoLTE 图标
- 收不到短信（部分情况）
- 三大运营商均可能触发

### 根因

设备 vendor 分区是 **Android 14**，刷入的 GSI 是 **Android 16**。

MTK 的 IMS 实现（`com.mediatek.ims`，编译于 Android 13）在取 `MmTelFeature` 时使用旧接口：

```
Trying to get MmTelFeature when it is still setting up, curr subId=1, target subId=-1
com.android.ims.ImsException: Service is still initializing(106)
```

`target subId` 被解析成 `-1`（无效值），导致连锁失败：

1. `ImsManager.isVolteEnabledByPlatform()` 返回 false
2. MTK IMS 不下发 VoLTE 能力给 modem
3. modem 拒绝建立 IMS PDN，返回 `MIPC_DATA_ACT_CALL_REQ error ret=0x150102`
4. MMTel 能力只剩 `EMERGENCY_OVER_MMTEL`，没有 Voice
5. 国内运营商已是 5G/4G only，没有 VoLTE 就等于完全无法通话

### 方案

AOSP 的 `isVolteEnabledByPlatform()` 判断链里有一个官方调试开关：

```java
return mConfigVolteAvailable || SystemProperties.getBoolean("persist.dbg.volte_avail_ovr", false);
```

置 1 即可绕过运营商配置判定。本模块在开机时自动设置：

- `persist.dbg.volte_avail_ovr` = 1
- `persist.dbg.vt_avail_ovr` = 1

### 生效验证

开机后 IMS 链路应呈现：

| 项目 | 期望值 |
|---|---|
| `updateVoiceCellFeatureValue` | available / enabled / provisioned / voLteFeatureOn 全 true |
| MMTel 能力 | `Voice: true, UT: true, SMS: true` |
| IMS PDN | ConnectedState，且已获取 pcscf 地址 |
| VoPS | `vopsSupported = 1` |

检查命令：

```bash
adb shell su -c 'getprop persist.dbg.volte_avail_ovr'   # 应返回 1
adb shell su -c 'cat /data/local/tmp/volte_fix.log'     # 开机脚本日志
```

### 安装

1. 下载 [K70至尊版GSI通话修复-v1.0.zip](./K70至尊版GSI通话修复-v1.0.zip)
2. 用 Magisk / KernelSU / APatch 刷入
3. 重启

### 卸载

在 Root 管理器里移除模块并重启。`uninstall.sh` 会把两个属性还原为 0。

### 安全性

**不修改任何分区。**

- 模块位于 `/data/adb/modules/`，属数据分区
- 仅通过 `resetprop` 修改运行时属性与数据区的持久化存储
- 卸载后完全还原

### 已知限制

- 视频通话（ViLTE）需额外配置，本模块只保证语音
- 若 GSI 内核不支持，属性设置成功也可能不生效
- 更换 GSI 版本后建议重新验证

### 诊断过程摘要

| 尝试 | 结果 |
|---|---|
| 改 `persist.vendor.mtk.volte.enable` 等 MTK 属性 | 无效，modem 仍拒绝 |
| 改 `volte_subscription0` | 无效 |
| 注入 carrier config 覆盖 `carrier_volte_available_bool` | 配置生效，但 `available` 仍 false |
| **设置 `persist.dbg.volte_avail_ovr=1`** | **成功** |

前几项是必要的铺垫，但缺了最后一个总闸，`available` 永远卡在 false。

---

## English

> ✅ Verified working on Redmi K70 Ultra (rothko) + Android 16 GSI + China Unicom

Fixes "mobile data works but calls fail" on **Redmi K70 Ultra (rothko)** after flashing a GSI.

### Symptoms

- Mobile data works fine
- Dialing does nothing, drops immediately, or reports "cannot connect"
- No VoLTE icon in the status bar
- SMS may also fail
- Affects all three major Chinese carriers

### Root cause

The vendor partition is **Android 14**, but the GSI is **Android 16**.

MediaTek's IMS stack (`com.mediatek.ims`, built for Android 13) resolves `MmTelFeature` through an outdated interface:

```
Trying to get MmTelFeature when it is still setting up, curr subId=1, target subId=-1
com.android.ims.ImsException: Service is still initializing(106)
```

`target subId` resolves to `-1`, which cascades:

1. `ImsManager.isVolteEnabledByPlatform()` returns false
2. MTK IMS never advertises VoLTE capability to the modem
3. The modem rejects IMS PDN setup: `MIPC_DATA_ACT_CALL_REQ error ret=0x150102`
4. MMTel capabilities collapse to `EMERGENCY_OVER_MMTEL` — no Voice
5. Chinese carriers are 5G/LTE-only, so no VoLTE means no calls at all

### Fix

AOSP's `isVolteEnabledByPlatform()` has an official debug escape hatch:

```java
return mConfigVolteAvailable || SystemProperties.getBoolean("persist.dbg.volte_avail_ovr", false);
```

Setting it to `1` bypasses the carrier-config gate. This module sets both at boot:

- `persist.dbg.volte_avail_ovr` = 1
- `persist.dbg.vt_avail_ovr` = 1

### Verification

After boot, the IMS chain should look like:

| Item | Expected |
|---|---|
| `updateVoiceCellFeatureValue` | available / enabled / provisioned / voLteFeatureOn all true |
| MMTel capabilities | `Voice: true, UT: true, SMS: true` |
| IMS PDN | ConnectedState with pcscf addresses present |
| VoPS | `vopsSupported = 1` |

Check with:

```bash
adb shell su -c 'getprop persist.dbg.volte_avail_ovr'   # should be 1
adb shell su -c 'cat /data/local/tmp/volte_fix.log'     # boot script log
```

### Install

1. Download [K70至尊版GSI通话修复-v1.0.zip](./K70至尊版GSI通话修复-v1.0.zip)
2. Flash it in Magisk / KernelSU / APatch
3. Reboot

### Uninstall

Remove the module in your root manager and reboot. `uninstall.sh` restores both properties to `0`.

### Safety

**No partitions are modified.**

- The module lives in `/data/adb/modules/` (data partition)
- Only `resetprop` is used, touching runtime properties and the data-partition persistent store
- Fully reversible on uninstall

### Limitations

- Video calling (ViLTE) needs extra configuration; this module only guarantees voice
- If the GSI kernel lacks support, the property may be set yet still not take effect
- Re-verify after switching GSI builds

### Diagnosis summary

| Attempt | Result |
|---|---|
| Set MTK props like `persist.vendor.mtk.volte.enable` | No effect, modem still rejects |
| Set `volte_subscription0` | No effect |
| Inject carrier config overriding `carrier_volte_available_bool` | Config applied, but `available` stayed false |
| **Set `persist.dbg.volte_avail_ovr=1`** | **Worked** |

The earlier attempts were necessary groundwork, but without the final gate, `available` stayed false indefinitely.

---

## License

MIT
