# 学习比较通 · iOS 原生客户端

用 iOS 官方组件写的原生 App，和网页版、Windows 桌面版共用同一台服务器、同一个账号，**不是网页壳**。
设计语言（配色、间距、字号、页面结构）跟网页端一致，只有控件材质交给 Apple —— iOS 26 上就是系统原生的 Liquid Glass。

## 版本号约定

`X.Y.Z`，每次更新只动一处：

- 大更新（整块新页面、新能力）→ 加第一段，如 `1.1.0` → `2.0.0`
- 小功能 / 普通更新 → 加第二段，如 `1.1.0` → `1.2.0`
- 修 bug → 加第三段，如 `1.1.0` → `1.1.1`

改的是 `project.yml` 里的 `MARKETING_VERSION`，`CURRENT_PROJECT_VERSION` 每次 +1。

## 页面（与网页侧栏一一对应）

底部五个页签：首页 / 题库 / 云盘 / 小工具 / 我的。

| 页 | 对应网页 | 内容 |
| --- | --- | --- |
| 首页 | `index.html` | 问候 + 右上一个「使用分享码」；今日概览四格（题库 / 题目 / 待复习 / 正确率）；四个入口（练习 / 背题复习 / 错题本 / 口语练习）；「海经服务」四个外链；「我的题库」最近三卷 |
| 题库 | `bank.html` | 「使用分享码（SJ）」「下载模板」「新建科目」「选择」；全站共享卡（不可删）+ 自己的科目卡；选择模式下全选 / 批量删除 |
| 云盘 | `drive.html` | 「使用分享码（YP）」「上传文件」；「共 N 个文件，占用 X」；文件行带公共标记、自己那份分享码（点一下复制）、打开 / 下载 / 删除 |
| 小工具 | `tools.html` | 网页端上传的 html 小工具清单 |
| 我的 | `me.html` | 账号、同步状态、科目/卡组/云盘/工具计数、服务器地址、退出登录、版本 |

做题与背题：科目 → 习题集 → 题目 → 背题翻面自评（不会 / 模糊 / 会了）。

## 用到的系统组件

| 用处 | 用的什么 |
| --- | --- |
| 界面 | SwiftUI（NavigationStack / TabView / LazyVGrid），深浅色自动跟随 |
| 玻璃材质 | iOS 26 的 `glassEffect(.regular, in:)`；老系统回落成网页同款白卡 + 细描边 |
| 网络 | URLSession + async/await（手写 `Cookie: sid=`，不走系统 cookie 存储） |
| 数据解析 | Codable 逐字段容错（后端 snake_case 与驼峰混用） |
| 登录态 | Security 框架 Keychain |
| 本地缓存 | FileManager + JSON（Application Support/StudyCache），断网照样翻已同步的题库 |
| 后台刷新 | BackgroundTasks（`com.aoder.xuexi.sync`，最早 20 分钟后） |
| 联网状态 | Network 框架 NWPathMonitor |
| 文件选择 / 预览 | `fileImporter` + `quickLookPreview`（云盘上传、模板与文件预览） |

## 同步口径

云端 `https://sooshi.fun` 是唯一数据源。App 里没有手动同步按钮，靠这些时机自动拉：

1. 登录成功 → 立刻全量拉
2. 冷启动 → 拉一次
3. 从后台回到前台 → 拉一次（5 分钟内不重复，避免来回切狂刷）
4. 系统给的后台刷新窗口 → 拉一次

拉的内容：统计 `/api/stats`、科目 `/api/subjects`（含全站共享统计）、卡组 `/api/decks`、每卷题目、云盘 `/api/drive`（含总占用）、小工具 `/api/tools`。
任一接口失败不整体回滚；单卷失败沿用本地旧缓存。断网时界面走本地缓存并提示离线，联网恢复后下一次进入前台即拉。

各端进度（做题记录、错题、复习计划）目前各端本地保存，要跨端上行需要后端加 `/api/progress/push|pull`，还没做。

## 怎么出 ipa（不需要本地 Mac）

仓库自带 `.github/workflows/ios-build.yml`，跑在 GitHub 的 `macos-26` runner（自带 Xcode 26.6）：

```bash
# 手动触发
curl -X POST -H "Authorization: Bearer <你的PAT>" \
  -H "Accept: application/vnd.github+json" \
  https://api.github.com/repos/aodeao/sooshi-ios/actions/workflows/ios-build.yml/dispatches \
  -d '{"ref":"main"}'
```

构建完成后在该次 run 的 Artifacts 里下 `XuexiBijiaotong-unsigned-ipa`，约 3 分钟。

本地有 Mac 才需要这段（可选）：

```bash
brew install xcodegen
cd app/study-ios
xcodegen generate
open XuexiBijiaotong.xcodeproj
```

## 装到 iPhone

1. 下载未签名 ipa，用 Sideloadly / AltStore，配自己的免费 Apple ID 签名安装
2. 手机上：设置 → 通用 → VPN 与设备管理 → 信任开发者证书
3. 免费签名 **7 天**到期，重新签一次即可，App 内缓存与登录态不丢

付费开发者账号 99 美元/年，签名 1 年。「描述文件免签装真 App」不存在，描述文件只能做 WebClip（网页壳）。

## 服务器与证书

- 主站与 API：`https://sooshi.fun`（`www.sooshi.fun` 同证书，Let's Encrypt，到 2027-03-31）
- 同步端口 `8787` 保留供各端直连；裸 IP 直访已关闭（444）

## 目录

```
XuexiBijiaotong/
  App/          App 入口、RootView、全局状态与同步引擎（AppState）
  Models/       Codable 模型 + 统计/共享统计（ExtraModels）
  Net/          APIClient、APIClientExtra（统计/科目/云盘/分享码）、Keychain
  Store/        本地缓存（LocalStore）
  Support/      网络监听、后台刷新
  UI/           Theme（网页同款 token）、Glass（玻璃卡 / 胶囊按钮 / 入口方块）
  Views/        LoginView / HomeView（五页签）/ HomeDashboardView / BankView / DriveView
                MeView / RedeemSheet / DeckViews / StudyView
  Resources/    Info.plist、Assets.xcassets（AppIcon 用网站同款 logo）
scripts/
  check-ios-sources.ps1   静态体检（括号配平、类型重名、AppState 引用齐全）
  make-ios-icon.ps1       用 logo 生成无透明边 1024 AppIcon
.github/workflows/
  ios-build.yml           云 Mac 出未签名 ipa
```
