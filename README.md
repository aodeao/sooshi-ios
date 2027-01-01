# 学习比较通 · iOS 原生客户端

用 iOS 官方组件写的客户端，和 Windows 版、网页版共用同一套服务器同一个账号，**不是网页壳**。

用到的系统组件：

| 用处 | 用的什么 |
| --- | --- |
| 界面 | SwiftUI（NavigationStack / List / TabView / Form，自动跟随系统深浅色） |
| 网络 | URLSession + async/await（手写 `Cookie: sid=`，不走系统 cookie 存储） |
| 数据解析 | Codable，逐字段容错（后端字段名是 snake_case 与驼峰混用） |
| 登录态 | Security 框架 Keychain 存会话，UserDefaults 存服务器地址和上次用户名 |
| 本地缓存 | FileManager + JSON（Application Support/StudyCache），断网照样能翻已同步的题库 |
| 后台刷新 | BackgroundTasks（BGAppRefreshTask，`com.aoder.xuexi.sync`） |
| 联网状态 | Network 框架 NWPathMonitor |
| 图标 | 网站的同一张 logo，脚本去掉透明边生成 1024 AppIcon |

## 页面

- 登录：用户名、密码、服务器地址（默认 `http://189.105.65.14:8787`），登录成功立刻同步
- 题库 tab：科目 → 卡组 → 题目 → 背题；顶部显示同步状态；可搜题干和答案
- 背题页：先看题干自己回想，「显示答案」翻面看答案 / 解析 / AI 解析 / 译文，底部「不会 / 模糊 / 会了」自评后自动下一题
- 云盘 tab：文件名、大小、归属、共享标记
- 小工具 tab：标题与说明
- 设置 tab：账号、服务器地址、上次同步时间、科目 / 卡组 / 云盘 / 工具条数、退出登录

## 同步怎么做的（和 Windows 版对齐）

云端 189 那台服务器是唯一数据源。这台 iPhone 上**没有手动同步按钮**，靠这些时机自动拉：

1. 登录成功 → 立刻全量拉一次
2. 每次冷启动 → 拉一次
3. 从后台回到前台 → 拉一次（5 分钟内不重复拉，避免来回切就狂刷）
4. 系统给的后台刷新窗口（BGAppRefreshTask，最早 20 分钟后）→ 拉一次

拉的内容跟 Windows 版一模一样：科目 `/api/subjects`、卡组 `/api/decks`、每卷题目 `/api/decks/:id/questions`、云盘清单 `/api/drive`、小工具清单 `/api/tools`。任一接口失败不整体回滚，单卷失败就沿用本地旧缓存。

实话说清楚一点：**做题进度、错题、复习记录目前各端存本地、不跨端**（Windows 版也是这个状态）。要做到进度上行同步，需要在后端加一组 `/api/progress/push|pull` 接口并按「账号 + 题目」合并，这一步还没做，等你要的时候再做。

## 前置：编译必须有 Mac

iOS App 只有 macOS + Xcode 能编译成 `.ipa`，Windows 上做不到。两条路子：

1. 借一台 Mac，装 Xcode 15+，`xcodegen generate` 后打开工程，Product → Archive / 直接 Run 到手机。
2. 把 `app/study-ios` 整个目录推成一个 GitHub 仓库，仓库里自带 `.github/workflows/ios-build.yml`，在 Actions 里手动点一次就能拿到**未签名 ipa**（下载后用 Sideloadly / AltStore 用你自己的 Apple ID 签一下再装）。

```bash
brew install xcodegen
cd app/study-ios
xcodegen generate
open XuexiBijiaotong.xcodeproj
```

不想装 XcodeGen 也行：Xcode 新建一个 iOS App 工程（Interface 选 SwiftUI），把 `XuexiBijiaotong/` 下 `App`、`Models`、`Net`、`Store`、`Support`、`Views` 六个目录和 `Resources/` 拖进去，再把 `Resources/Info.plist` 里 ATS、`UIBackgroundModes`、`BGTaskSchedulerPermittedIdentifiers` 三处抄进去。

编译前要改一处：`project.yml` 里的 `DEVELOPMENT_TEAM` 填你自己的 Team ID（或者干脆在 Xcode 的 Signing & Capabilities 里勾自己的 Team）。

## 装到 iPhone

免费 Apple ID 自签（先这么试最省事）：

1. Xcode 连上 iPhone，选自己的 Team，Run 到手机
2. 手机上：设置 → 通用 → VPN 与设备管理 → 信任你的开发者证书
3. 有效期 **7 天**，到期打不开就重新 Run 一次，App 里的缓存和登录态不丢

付费开发者账号 99 美元/年，签名 1 年。企业签官方要求 100+ 员工、D-U-N-S、只发内部员工，个人办不了。所谓「描述文件免签装真 App」不存在，描述文件只能做 WebClip（网页壳）。

## 明文 HTTP 的说明

服务器现在是 `http://189.105.65.14:8787`，没有 HTTPS。`Info.plist` 里只对 `189.105.65.14` 开了 ATS 例外（仅该主机、仅允许不安全 HTTP 加载），没有全局放开 `NSAllowsArbitraryLoads`。以后换域名上 HTTPS，把这条例外删掉更安全。

## 目录

```
XuexiBijiaotong/
  App/          App 入口、RootView、全局状态与同步引擎（AppState）
  Models/       Codable 模型（与服务器 JSON 字段一一对应）
  Net/          APIClient、Keychain
  Store/        本地缓存（LocalStore）
  Support/      网络监听、后台刷新
  Views/        LoginView / HomeView（题库·云盘·工具·设置）/ DeckViews / StudyView / SettingsView
  Resources/    Info.plist、Assets.xcassets（AppIcon 用的是网站同款 logo）
scripts/
  check-ios-sources.ps1   Windows 上也能跑的静态体检（括号配平、类型重名、AppState 引用齐全）
  make-ios-icon.ps1       用 logo 生成无透明边的 1024 AppIcon
.github/workflows/
  ios-build.yml           云 Mac 上出未签名 ipa
```
