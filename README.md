# 苦瓜YN · iOS 版（Swift / UIKit）

「智慧校园 · 假条小助手」的 iOS 版本，与 Android 版（`../kugua-yn`）功能对齐：纯原生 UIKit，无第三方依赖（不用 CocoaPods / SPM，系统框架即可编译）。


**备注：仅支持广西二轻技师学院**

> 说明：当前工作机是 Windows，没有 macOS / Xcode 工具链，所以这里交付的是**完整可编译的 Xcode 工程源码**，并附一条 GitHub Actions 流水线（自带 macOS runner），推上 GitHub 即可自动产出**未签名 `.ipa`**；签名由你自己完成（Xcode 自动签名 / 自备重签工具）。

---

## 功能对照（Android → iOS）

| 功能 | Android 版 | iOS 版 |
| --- | --- | --- |
| 卡片式登录页 | ✅ | ✅ `LoginViewController` |
| 保存账号密码（卡片下方标注姓名 + 学号） | ✅ | ✅ 最多保存 **2 个账号**（`savedAccounts` JSON），每张卡片显示姓名 + 学号，点哪条就填入哪条；登录过的账号自动排到最前，超出 2 个时挤掉最旧的 |
| 密码显示 / 隐藏 | ✅ | ✅ 眼睛按钮「显示/隐藏」 |
| 登录按钮反馈 | ✅ | ✅ 按压缩放 + 触感 + Toast「正在登录…」+ 转圈 |
| 冷启动卡片逐个飞入动画 | ✅ | ✅ `playLoginEntrance()`（3 张卡依次弹簧弹入） |
| 登录后进入功能页 | ✅ | ✅ `LoginViewController → MainViewController` |
| 退出账号在左上角 | ✅ | ✅ 左上「退出账号」+ 确认框 |
| 读取最近待审核假条 | ✅ | ✅ `refreshLeavesAsync`（status==3 或 已自批） |
| 通过 / 追回 两个按钮 | ✅ | ✅ 底部玻璃按钮「通 过 / 追 回」 |
| 勾选假条后通过并监控 8101 同步 | ✅ | ✅ `onApproveClick` + `monitorLoop`（15 秒一轮） |
| 同步后提示可以出校 | ✅ | ✅ Toast + 本地通知 + 弹窗 |
| 自批假条标注「自批」 | ✅ | ✅ 卡片橙色「自批」徽标 + UserDefaults 持久化 |
| 通知功能 + 索要通知权限 | ✅ | ✅ `UNUserNotificationCenter` + `POST_NOTIFICATIONS` 等价权限弹窗 |
| 追回：先打回审核中再追回，理由填「无」 | ✅ | ✅ `doRecall`（verify status=3 → doProcTask approvalType=5） |
| 追回成功后自动删除假条（走智慧校园删除接口） | ✅ | ✅ `deleteLeave` |
| 成功弹窗（带过渡动画） | ✅ | ✅ `showSuccessPopup`（遮罩 + 弹簧卡片） |
| 日志控件（点击悬浮弹窗，再点收回，有动画，不挡功能区） | ✅ | ✅ 底部「日志 ▲」面板，主内容底部让出 210pt |
| iOS 液态玻璃按钮 | —（Android 为玻璃拟态） | ✅ `GlassButton`（毛玻璃 + 渐变高光 + 描边 + Ripple→缩放反馈） |
| 查询闸机同步面板 | ✅ | ✅ 底部「查询 ▲」只读面板 + 刷新 ⟳ |
| 刷新假条时卡片弹出动画 | ✅ | ✅ `renderList()` 逐张弹簧弹出 |
| 面板互斥（日志/查询/监控同时只开一个） | ✅ | ✅ `setActivePanel` 状态机（防连点卡死） |

---

## 目录结构

```
kugua-yn-ios/
├─ project.yml                 # XcodeGen 工程描述（生成 KuguaYN.xcodeproj 用）
├─ build_ipa.sh                # 一键：xcodegen → xcodebuild archive → 打未签名 ipa（LF 换行）
├─ make_icon.py                # 从苦瓜素材图生成 AppIcon / logo（已生成好，无需再跑）
├─ .github/workflows/ios.yml   # GitHub Actions：macos-14 自动出未签名 ipa
└─ KuguaYN/
   ├─ Info.plist               # 显示名 苦瓜YN / ATS 允许 HTTP / 竖屏 / iOS 15+
   ├─ AppDelegate.swift        # @main，入口
   ├─ Theme.swift              # 渐变背景、GlassView、GlassButton、TapScaleButton、LogCenter、Toast
   ├─ Api.swift                # 登录（RSA）、假条列表/详情、通过、追回、删除、8101 令牌与同步数据
   ├─ LoginViewController.swift
   ├─ MainViewController.swift # 主界面 + 列表 + 勾选 + 刷新/退出
   ├─ MainPanels.swift         # 日志 / 查询 / 监控 三个底部面板 + 成功弹窗 + 通知
   ├─ MainFlows.swift          # 通过 / 追回 / 删除 / 同步监控 15s 轮询 全流程
   └─ Assets.xcassets/         # AppIcon（1024）与 Logo（1x/2x/3x）
```

---

## 方式一：GitHub Actions 出未签名 IPA（推荐，无需 Mac）

1. 把**本目录全部内容**推到你的 GitHub 仓库（保持 `.github/workflows/ios.yml` 的相对路径）。
2. 仓库 → **Actions** → 左侧选 **iOS Unsigned IPA** → 右上 **Run workflow**（或 push 到 `main`/`master` 自动触发）。
3. 等 `macos-14` runner 跑完（大约 3–5 分钟）→ 在本次运行页面的 **Artifacts** 下载 `KuguaYN-unsigned-ipa`（里面是 `KuguaYN.ipa`）。
4. 这个 IPA 是**未签名**的，用你自己的签名方式重签后安装即可（见下方「签名」）。

> Runner 是 `macos-14`（Apple Silicon），自带 Xcode；流程里只额外装一个 `xcodegen`。
> 若 Actions 报错，点开 `Build unsigned IPA` 步骤看 `build_xcodebuild.log` 的报错行改代码即可。

## 方式二：有一台 Mac（直接编 / 直接装）

```bash
brew install xcodegen
cd kugua-yn-ios
xcodegen generate
open KuguaYN.xcodeproj
```

- 在 Xcode 里选中工程 → **Signing & Capabilities** → 选你自己的 Apple ID（Team），改不改 Bundle Identifier（默认 `com.kugua.yn`）都行。
- 连上 iPhone 直接 Run，或在 **Product → Archive** 后导出 IPA。

命令行一键出未签名 IPA（不经过 Xcode 手动点）：

```bash
./build_ipa.sh     # 产物：build/KuguaYN.ipa（未签名）
```

## 签名（由你自己完成）

- **Xcode 自动签名**：方式二里选好 Team 直接安装 / Archive。
- **对 Actions 出来的未签名 IPA 重签**：用你惯用的工具（Mac 上的 `codesign` / `ldid` / Resign；Windows 上的 Sideloadly / 爱思助手 / 牛蛙助手 / ESign 等），准备你的 `.p12` 证书与 `.mobileprovision` 描述文件即可。
- 重签后 Bundle ID 若改成你的描述文件对应的 ID，安装前请确认与描述文件一致。

---

## 关键配置说明

| 项 | 值 | 原因 |
| --- | --- | --- |
| 最低系统 | iOS 15.0 | `UILaunchScreen` + 现代 UIKit API |
| Bundle ID | `com.kugua.yn` | 可自行改（`project.yml` / Xcode） |
| 网络 | `NSAllowsArbitraryLoads = true` | 8101 闸机整合平台是 **http**（`113.12.66.114:8101`） |
| 权限 | 通知 | 需要用户授权（iOS 首次使用会弹窗；Android 的 `POST_NOTIFICATIONS` 等价） |
| 本地存储 | `UserDefaults`（`savedAccounts` 最多 2 个账号的 JSON + `un` / `pwd` / `name` / `org` / `selfApproved`） | 与 Android 的 SharedPreferences 一致（明文，仅本机）；旧版单账号数据启动时自动迁移 |
| 端口 | 8101 | 与 Android 版同一套接口（`/api/ynedut-gate/leave/list`） |

## 与 Android 版相同的接口（便于排错）

- 登录：`GET /identification/captcha?...` → `POST /identification/user-pass?...`（RSA PKCS#1 v1.5，5 位盐）→ `GET /portal/api/login/user`
- 列表：`GET /ynedut/studentLeaveManage/queryMyLeavePassPageinfoByUserId.htm?...`
- 详情：`GET /ynedut/studentLeaveManage/queryMoraleduLeavePassShowById.htm?leavePassId=...`
- 通过：`POST /ynedut/teacherLeaveManage/verifyLeavePassInfoByTeacher.htm`（`status=1`）
- 追回：`POST /ynedut/commonFlowJs/doProcTask.htm`（`approvalType=5`，`approvalOpinion=无`；`status != 3` 先 verify `status=3`）
- 删除：`POST /ynedut/studentLeaveManage/deleteLeavePassinfoById.htm?ids=...&version=V1.0`
- 8101 令牌：`POST /uaa/oauth/token`（client_credentials）
- 8101 假条同步：`GET http://113.12.66.114:8101/api/ynedut-gate/leave/list?userNumber=...&pageNum=1&pageSize=50`

## 已知 / 注意

- 本机无 macOS，未做过 `xcodebuild` 真编译；已用 tree-sitter 对 7 个 Swift 文件做过语法解析（0 error），并逐项核对了类签名。CI 第一次跑可能有个别 Swift 编译告警/错误，按 `build_xcodebuild.log` 修即可。
- 8101 端口此前多次 502，属目标侧平台状态，不是 App 问题；App 会在日志/监控面板里如实显示「等待同步」或「查询失败」。
- App 只做「读取—改状态—监控」，不写闸机设备、不下发开闸指令。
