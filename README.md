<div align="center">

<img src="app_icon.png" width="100" alt="落·乾坤" />

# 落·乾坤

*乾坤易 · 离线多端版*

一枚硬币，一部手机，随时随地起卦问事。

**v1.1.1**

[![全平台编译](https://github.com/starfall-miao/luo-qiankun/actions/workflows/build-apk.yml/badge.svg)](https://github.com/starfall-miao/luo-qiankun/actions/workflows/build-apk.yml)

<br />

</div>

---

## ❤️ 致谢

本应用灵感来源于 Gitee 开源项目 **「乾坤易」** 六爻排盘工具，由 **@ihsang** 开发维护，其 Web 版提供了出色的排盘体验。**落·乾坤** 在此基础之上以 Flutter 重构，实现离线多端运行。

---

## ✨ 功能一览

### 🧮 排盘 · 五种术数，纯 Dart 离线计算

| 术数 | 起卦方式 | 核心能力 |
|---|---|---|
| **六爻纳甲** | 手工 / 机器摇卦 / 时间 / 数字 | 纳甲装卦、六亲、六神、旺衰、月破、旬空、暗动、世应、伏神、变卦、化进退化、纳音、神煞 |
| **梅花易数** | 三数 / 日期 / 物象 | 本卦 / 变卦 / 互卦，体用生克，动爻推演 |
| **八字** | 出生时间 | 四柱、五鼠遁、十神、藏干、旺衰、大运（顺逆 / 起运年龄 / 纳音）、流年、空亡 |
| **小六壬** | 月日时 / 数字 / 随机 | 六掌诀（大安 / 留连 / 速喜 / 赤口 / 小吉 / 空亡），农历月日起课 |
| **大六壬** | 月将加时 | 天地盘、四课、三传、九宗门课体、贵人顺逆、遁干、六亲天将 |

> 排盘引擎不依赖网络，全部本地计算，历法基于精确节气分界。

### 🗂️ 卦例管理
- 增删改查、搜索、标签、统计卡、详情弹窗
- 导出到文件（`.json`）/ 剪贴板，从文件 / 剪贴板导入（按 id 去重合并）
- **AI 解卦**：OpenAI 兼容接口流式输出、多轮追问、超时重试与非流式回退、推理过程折叠展示

### 📅 万年历
公历 / 农历 / 干支 / 节气 / 生肖 / 宜忌 / 值神 / 六曜 / 二十八宿

### 📖 参考资料
六十四卦爻辞、神煞、纳音、二十八宿、象意、禽星、动变等 10 个分类，顶部搜索直达

### 🧭 工具
- **二十四山罗盘**：实时方位，详情交叉引用
- **排盘结果保存为图片**：一键导出分享

### 🖥️ 多端适配
桌面端（> 900px）左侧导航栏 + 内容限宽居中；移动端底部导航栏；兼容触控、鼠标与键盘快捷键（`1`–`5` 切换主页面）

---

## 🛠️ 技术栈

- **Flutter (Dart)** — 跨平台 UI 框架（Android / iOS / Windows / Linux / macOS）
- **Provider** — 状态管理
- **Drift (SQLite)** — 卦例本地数据库，含旧版数据自动迁移
- **tyme4dart** — 公历 / 农历 / 干支 / 节气 / 宜忌历法
- **flutter_device_compass** — 罗盘方位传感器
- **HarmonyOS Sans** — 鸿蒙字体

---

## 🚀 获取应用

### 方式一：下载预编译产物（推荐）

推送至 `main` 分支会自动触发 [GitHub Actions](https://github.com/starfall-miao/luo-qiankun/actions) 全平台编译，并在 Release 页发布 Beta 版，包含：

> 产物命名规则：`luo-qiankun-v<版本>-beta.<构建号>-<平台>-<架构>.<扩展名>`

| 平台 | 产物 | 说明 |
|---|---|---|
| 📱 Android | `luo-qiankun-v1.1.1-beta.<构建号>-android-universal.apk` | 已签名通用包，含全部架构 |
| 📱 Android | `...-android-arm64-v8a.apk` / `...-android-armeabi-v7a.apk` / `...-android-x86_64.apk` | 单架构拆分包，**体积更小**，按机型选用 |
| 📲 iOS | `...-ios.ipa` | 自签名，可 sideload（需信任开发者） |
| 🪟 Windows | `...-windows-x64.zip` | 含 VC++ 运行时 |
| 🐧 Linux | `...-linux-x64.zip` | — |
| 🍎 macOS | `...-macos-arm64.zip` / `...-macos-x64.zip` | Apple Silicon / Intel 各一份 |

### 方式二：本地构建

```bash
# 克隆
git clone https://github.com/starfall-miao/luo-qiankun.git
cd luo-qiankun

# 拉取依赖（Drift 需先做代码生成）
flutter pub get
dart run build_runner build

# 运行
flutter run

# 构建发布包
flutter build apk --release            # Android
flutter build apk --release --split-per-abi   # Android 单架构（更小）
flutter build macos --release          # macOS
flutter build windows --release        # Windows
flutter build linux --release          # Linux
```

### Android 签名（可选）

如需构建已签名的 Release 包，在 `android/` 下配置 `key.properties`，或设置 CI Secrets（`KEYSTORE_BASE64`、`KEYSTORE_PASSWORD`、`KEY_PASSWORD`、`KEY_ALIAS`）。未配置时自动回退 Debug 签名。

---

## 🧪 测试

项目包含排盘引擎正确性、全链路、序列化、数据库迁移与 UI 回归测试：

```bash
flutter test
```

---

## 📜 开源许可

本应用仅供学习交流使用，请尊重原作者版权。
乾坤易 原始项目版权归原作者 **@ihsang** 所有。
落·乾坤 修改版遵循 **MIT 协议** 开源。

---

<div align="center">

© 2026 落·乾坤 Contributors
Made with ❤️ for the I Ching community.

</div>
