<p align="center">
  <b>简体中文</b> · <a href="README.en.md">English</a>
</p>

<div align="center">

<img src="build_assets/icon-1024.png" width="112" height="112" alt="专注一下 Ultra 图标">

# 专注一下 Ultra

> 把时间，交给值得的事。  
> **番茄计时 × 学习统计 × AI 复盘 × 花园伙伴 × 多端同步**，一个有温度的学习工作台。

网页 / Android / iOS / Windows / macOS 共用同一套前端核心；支持结束即记录、休息前询问、周报分享、白噪音、花园商店、自带 Key 的 AI 同桌、WebDAV 云同步与可选手表心率联动。

[![Platform](https://img.shields.io/badge/platform-Web%20%7C%20Android%20%7C%20iOS%20%7C%20Windows%20%7C%20macOS-ff8a3d)]()
[![Version](https://img.shields.io/badge/web-2.23.31-2ea44f)]()
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![Local First](https://img.shields.io/badge/data-local--first-8b5cf6)]()
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)]()

</div>

<p align="center">
  <img src="docs/screenshots/focus.png" width="300" alt="专注一下 Ultra 专注计时界面">
</p>

---

## 目录

- [项目亮点](#项目亮点)
- [界面预览](#界面预览)
- [功能特性](#功能特性)
- [项目结构](#项目结构)
- [快速开始](#快速开始)
- [构建各端安装包](#构建各端安装包)
- [HTML 热更新](#html-热更新)
- [数据同步与隐私](#数据同步与隐私)
- [手表与运动健康接口](#手表与运动健康接口)
- [开源说明](#开源说明)
- [许可证](#许可证)

## ✨ 项目亮点

| | |
| --- | --- |
| 🍅 **认真计时，也认真休息** | 绝对时间戳防后台漂移；专注结束立即保存，再询问是否休息，休息时长不混入专注统计。 |
| 📊 **每一分钟都有痕迹** | 专注、任务勾选、文字复盘分开记录；日历、趋势、周报、里程碑和分享卡片一目了然。 |
| 🌱 **让坚持有一点陪伴感** | 番茄花园、伙伴宠物、主题商店、白噪音、成就徽章和模拟自习室，让学习反馈不只是冰冷数字。 |
| 🤖 **自带 Key 的 AI 学习搭子** | 支持复盘、计划、周报和自然语言操作；生成结果持久化，API Key 可端侧加密后随同步数据迁移。 |
| ☁️ **数据优先留在自己手里** | 支持坚果云 / WebDAV 与可选自建账号服务，按记录 ID 和字段合并，不依赖作者服务器。 |
| 🌐 **中英文界面切换** | 「我的 → 外观与扩展 → 界面语言」可跟随系统、简体中文或 English；导航、专注、统计、花园、商店、设置和常用弹窗共用同一语言设置。 |
| ⌚ **可扩展到手机、桌面和手表** | Capacitor + Electron 多端壳，支持热更新、安卓原生桥、小米穿戴互联和运动心率匹配。 |

## 📸 界面预览

> 以下为演示数据截图，实际界面会随版本持续迭代。

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/focus.png" width="220" alt="专注计时页"><br>
      <b>专注计时</b><br>
      <sub>番茄钟、任务意图、每日一言</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/stats.png" width="220" alt="统计分析页"><br>
      <b>统计分析</b><br>
      <sub>近 7 日趋势、时段分布、日历</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/garden.png" width="220" alt="番茄花园"><br>
      <b>番茄花园</b><br>
      <sub>四季场景、访客图鉴、成长反馈</sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/shop.png" width="220" alt="主题商店"><br>
      <b>主题商店</b><br>
      <sub>配色、白噪音、圆环、伙伴装扮</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/ai-coach.png" width="220" alt="AI 成长教练"><br>
      <b>AI 成长教练</b><br>
      <sub>同桌对话、复盘、计划与周报</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/share.png" width="220" alt="分享工坊"><br>
      <b>分享工坊</b><br>
      <sub>多比例成绩单与丰富分享模板</sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/pet.png" width="220" alt="伙伴小屋"><br>
      <b>伙伴小屋</b><br>
      <sub>宠物成长、互动、成就与设置</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/heart-rate.png" width="220" alt="专注心率记录"><br>
      <b>心率记录</b><br>
      <sub>专注区间平均 / 最高 / 最低心率</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/sync.png" width="220" alt="云同步设置"><br>
      <b>云同步</b><br>
      <sub>WebDAV 双向合并与版本更新</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/screenshots/desktop.png" width="860" alt="桌面端宽屏布局">
</p>

## 功能特性

### 专注与休息

- 基于绝对结束时间戳计时，切后台、锁屏或系统休眠后回到前台可自动校准。
- 支持专注、短休息、长休息、循环次数、每日目标、震动与提示音等设置。
- 专注自然结束后**立即保存专注记录**，随后询问是否开始短休息或长休息；不会未经确认自动进入休息。
- 休息时间不计入专注时长、专注统计、周报和学习趋势。
- 异常退出后可从本地状态恢复；重复结束、快速跳过等路径有互斥保护。

### 记录、统计与分享

- 区分真实专注记录、手动任务勾选和文字复盘，避免把任务或复盘数量误报为学习时长。
- 支持任务、标签、专注模式、备注、复盘、起止时间和心率等字段。
- 提供日历详情、近 7 日趋势、周报、里程碑、成就、分享卡片和图片导出。
- 记录按稳定 ID 合并，适合多设备同步与历史导入。

### 个性化与陪伴

- 多套主题、皮肤、配色、桌面小组件样式和分享模板。
- 白噪音、环境音、动态宠物、花园、商店、成就和模拟自习室。
- 移动端针对小屏、安全区域、键盘避让和原生交互做过专门适配。

### AI 能力

- 支持用户自带 API Key，可接入 DeepSeek、Kimi、通义千问、智谱 GLM、OpenAI 兼容接口等服务。
- 支持专注复盘、计划、周报、学习建议和自习室短回复。
- AI 生成结果持久化保存，重开应用后不会丢失。
- API Key 保存在本机；启用云同步时，使用同步密码在端侧加密后随同步数据传输，不以明文形式上传 Key。

### 同步与扩展

- 支持坚果云及其他标准 WebDAV 服务，按记录 ID、更新时间和字段级规则合并。
- `sync-worker/` 提供可选的自建账号同步服务（Cloudflare Worker + D1）。
- Android 端通过 Capacitor 提供原生 HTTP、状态栏、文件、手表桥和运动健康授权等能力。
- 前端资源可通过单文件 HTML 热更新，内置 IndexedDB 缓存、版本比较、启动自检和失败回滚。

## 项目结构

```text
.
├── web/                     # Web 前端与热更新载荷（主要业务代码）
│   ├── index.html           # Web 入口、启动加载器和基础结构
│   └── assets/payload/      # app.js、app.css、version.json、音频等资源
├── mobile/                  # Capacitor 移动端工程
│   ├── www/                 # 由 web/ 同步生成，通常不直接手改
│   ├── android/             # Android 原生工程与插件
│   └── ios/                 # iOS 原生工程
├── desktop/                 # Electron 桌面壳
├── sync-worker/             # 可选的 Cloudflare Worker 账号同步服务
├── tools/                   # 构建、打包、同步和测试脚本
├── build_assets/            # 应用图标和品牌素材
└── .github/workflows/       # GitHub Actions 构建流程
```

> `mobile/www/`、`node_modules/`、构建产物、签名文件和本地 SDK 不纳入 Git。克隆后按下面的步骤从 `web/` 同步。

## 快速开始

### 1. 启动网页版

需要 Python 3.8+：

```bash
git clone https://github.com/david1a21/pomodoro-ultra-app.git
cd pomodoro-ultra-app/web
python3 -m http.server 8080
```

浏览器打开 <http://localhost:8080>。

网页版可以体验大部分界面和本地功能；受浏览器跨域和原生能力限制，WebDAV 直连、手表桥、原生文件能力和热更新安装需要使用桌面壳或移动壳。

### 2. 生成单文件网页 / 热更新包

```bash
python3 tools/build_single.py
```

产物位于 `dist/`：

- `dist/专注一下Ultra.html`：可直接分发的完整单文件网页。
- `dist/update.html`：供应用内更新器读取的单文件热更新源。

### 3. 代码检查

主业务脚本可先做语法检查：

```bash
node --check web/assets/payload/app.js
node --check tools/_sport_sync.js
```

涉及时间归一化、运动区间匹配和休息过滤的回归测试位于历史工作区测试脚本中；修改同步或统计逻辑后，建议补充针对秒/毫秒时间戳、跨天区间、休息记录和重复记录的测试。

## 构建各端安装包

### Android

环境要求：

- Node.js 20+
- JDK 17
- Android SDK，compileSdk / targetSdk 以 `mobile/android/variables.gradle` 为准
- Gradle Wrapper 会自动下载 Gradle

```bash
cd mobile
npm ci

# 将最新 web/ 同步为 Capacitor 的 www 资源
mkdir -p www
rsync -a --delete --exclude upd ../web/ www/

npx cap sync android

cd android
./gradlew assembleRelease
```

产物通常在：

```text
mobile/android/app/build/outputs/apk/release/
```

如果没有 `keystore.properties` 和 `release.keystore`，Gradle 会生成未签名 Release APK。正式分发需要使用自己的签名证书，并妥善保存 keystore、别名和密码。

#### 小米穿戴 SDK

Android 工程包含 Redmi Watch / 小米穿戴互联代码，依赖：

```text
mobile/android/app/libs/xms-wearable-lib_1.4_release.aar
```

该 AAR 属于小米穿戴开放平台 SDK，未直接提交到仓库。需要使用相关功能时，请从小米官方开放平台获取对应版本并放到上述路径；不需要手表互联时，需要同时移除 `WatchBridgePlugin`、Gradle 依赖及前端桥接入口后再构建。

### iOS

环境要求：

- macOS + Xcode（较新的原生玻璃效果使用了新版 iOS SDK，建议按 CI 中的 Xcode 版本准备）
- CocoaPods
- Node.js 20+

```bash
cd mobile
npm ci
mkdir -p www
rsync -a --delete --exclude upd ../web/ www/
npx cap sync ios

cd ios/App
pod install
open App.xcworkspace
```

在 Xcode 的 **Signing & Capabilities** 中选择自己的 Development Team，然后连接真机运行或 Archive。仓库的 CI 默认构建未签名 IPA，安装到普通 iPhone 后仍需自行签名。

### Windows / macOS 桌面版

```bash
python3 tools/build_desktop.py
```

脚本会准备 Electron 运行时并生成 Windows x64、macOS x64 和 macOS arm64 包。macOS 包在本地使用 ad-hoc 签名，首次打开可能需要右键选择“打开”。

## HTML 热更新

应用内入口为 **我的 → 版本与热更新**。

更新器支持：

- 目录型更新源：`version.json` + `app.js` + `app.css`
- 单文件更新源：HTML 内嵌 base64 编码的 JS/CSS 载荷
- IndexedDB 持久化、版本比较、更新前备份和启动失败回滚
- 可在 **我的 → 外观与扩展 → 界面语言** 中切换整个 Web/混合界面语言，也支持跟随系统或通过 `localStorage.pomo_lang` 指定；更新弹窗、更新说明和版本卡片共用同一语言设置

`version.json` 的 `notes` 仍可直接写字符串；需要多语言时使用 `localizedNotes`：

```json
{
  "version": "2.23.33",
  "notes": "未匹配语言时的兜底说明",
  "localizedNotes": {
    "zh-CN": "中文更新说明",
    "en-US": "English release notes"
  }
}
```

语言选择顺序为：已保存语言 → 系统语言 → 中文/英文兜底。

发布自己的热更新时：

1. 修改 `web/assets/payload/` 下的资源。
2. 更新 `web/assets/payload/version.json` 中的版本号与更新说明；`tools/build_single.py` 会自动读取该版本。
3. 执行 `python3 tools/build_single.py`。
4. 将 `dist/update.html` 部署到自己的静态空间或更新服务。
5. 在应用更新设置中填写自己的更新源地址。

> Fork 后请替换默认更新源，避免你的构建继续检查原作者的更新地址。默认地址可在 `web/index.html`、`tools/build_single.py` 和 `app.js` 的更新模块中修改。

## 数据同步与隐私

### 本地数据

专注记录、任务、设置、成就、主题状态和 AI 生成内容默认保存在浏览器/WebView 本地存储中。卸载应用或清除应用数据可能删除未同步内容，请定期导出或开启云同步。

### WebDAV 同步

在 **我的 → 云同步** 中填写 WebDAV 地址、账号和应用密码。坚果云密码应使用“应用密码”，不是网页登录密码。

同步采用保守合并策略：

- 会话记录按 ID 取并集；
- 任务、标签、模式和装扮按更新时间或合并规则处理；
- 番茄币等数值取较大值；
- 设置仅在云端版本更新时覆盖；
- 心率样本和统计字段按字段级规则合并。

### 自建账号同步服务

`sync-worker/` 提供可选的账号体系和同步接口。部署时需要自行创建 Cloudflare D1、执行 `schema.sql`，并通过 Wrangler Secret 设置首次注册口令：

```bash
cd sync-worker
npx wrangler@3 d1 execute pomodoro-ultra-sync --remote --file=schema.sql
npx wrangler@3 secret put SETUP_CODE
npx wrangler@3 deploy
```

### AI 与健康数据

- AI 请求由客户端直接发往用户选择的模型服务商；请自行阅读对应服务商的隐私政策和计费规则。
- 小米运动健康授权令牌保存在 Android 原生本地存储中，请求直接发往对应健康服务；本项目不提供作者侧中转服务器。
- 心率、睡眠、运动等数据仅用于个人记录和统计展示，不构成医疗建议。

## 手表与运动健康接口

Android 端包含两类可选能力：

1. **小米穿戴互联**：与支持的 Redmi Watch / Vela 快应用交换计时状态、设置和心率数据。
2. **运动记录心率匹配**：在用户授权后读取运动与心率样本，按专注时间区间匹配平均、最高、最低心率。

不同设备、系统版本、小米运动健康版本和服务端接口可能改变授权方式、时间戳单位、分页结构或健康数据返回格式。相关实现依赖非完全稳定的厂商接口，可能随官方调整而失效。

无论记录来自手机、电脑、云同步还是手动补录，只要具备可还原的起止时间且属于有效专注区间，都可以参与心率匹配；休息区间不会作为专注时长统计。

## 开源说明

- 本项目是由学生开发者维护的独立开源项目，与番茄钟、坚果云、小米、Redmi、Apple、Google、Capacitor、Electron 等产品或平台没有官方隶属、背书或担保关系。
- 小米、Redmi、Xiaomi、坚果云、DeepSeek、Kimi 等名称、商标和服务接口归各自权利人所有。
- 第三方依赖、音频、图标、字体、SDK 和平台素材沿用其各自许可证与使用条款；如某部分文件带有单独 LICENSE 或版权声明，以该声明为准。
- 本项目不包含 Android 签名密钥、WebDAV 应用密码、AI API Key 或厂商服务密钥。使用者应自行保管签名证书和账号凭据。
- 由于项目包含非官方平台接口和本地数据处理，请在自己的设备、账号和合规范围内使用。

## 贡献

欢迎提交 Issue 和 Pull Request。提交前建议：

1. 说明修改的平台（Web / Android / iOS / Desktop / 同步服务）。
2. 列出已验证的操作路径，例如计时结束、休息询问、云同步、热更新或手表连接。
3. 不提交 `node_modules/`、`build/`、`dist/`、签名文件、本地 SDK、个人数据和密钥。
4. 涉及计时、同步合并或健康数据时，补充时间戳、跨天、重复 ID 和空数据场景测试。

## 许可证

本项目原创代码采用 [GNU General Public License v3.0](LICENSE)（GPL-3.0-only）。第三方依赖、SDK、音频、图标和素材不当然适用 GPL-3.0，详见对应目录、依赖包和厂商许可协议。
