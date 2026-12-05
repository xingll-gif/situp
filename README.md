# 久坐提醒（SitUp）

一个只为 iPhone 做的久坐打卡提醒 App：点「坐下」开始计时，45 分钟后系统通知催你起身；点「起身」结束并取消后续提醒。**全部逻辑本地运行，无服务器、无账号、无网络请求。**

- 目标设备：iPhone 14 / iOS 26.3.1（部署目标 iOS 17+，仅 iPhone 竖屏）
- 签名方式：免费 Apple ID + Sideloadly（7 天有效期，需每周续签）
- 构建方式：GitHub Actions 云端 macOS 构建出**未签名 IPA**，Windows 上没有 Xcode 也能开发

> 本仓库是个人自用项目，不通过 App Store 分发。

---

## 1. 功能

| 功能 | 说明 |
|---|---|
| 坐下打卡 | 记录开始时间，按设置（默认 45 分钟）预约本地通知 |
| 起身打卡 | 结束本次久坐，取消该会话全部待发提醒 |
| 通知动作 | 锁屏上直接点「我起来了」或「5 分钟后再提醒」 |
| 超时升级 | 到点未起身：每 5 分钟再提醒一次，默认最多 3 次 |
| 免打扰 | 可设时段（默认关闭），落在时段内的提醒自动跳过 |
| 今日概览 | 坐姿时长、起身次数、最长一次 |
| 近 7 日统计 | 每日坐姿时长柱状图 |
| 历史记录 | 最近 50 条会话，含进行中状态 |
| 备份 | 导出 / 导入 JSON；清空记录 |
| 权限引导 | 通知被拒绝时首页与设置页都有入口跳系统设置 |

提醒是**本地通知**（`UNUserNotificationCenter`），不依赖 APNs 远程推送，因此免费签名也能用，断网、锁屏、杀进程、重启手机后仍然准时触发。

## 2. 仓库结构

```
situp/
├── project.yml                    # XcodeGen 工程定义（不提交 .xcodeproj）
├── Info.plist                     # 手写 Info.plist（由 project.yml 引用）
├── SitUp/
│   ├── App/                       # 入口、AppDelegate、通知、存储、主题
│   ├── Features/Home/             # 首页 + 状态机 VM + 引导页
│   ├── Features/History/          # 统计与历史
│   ├── Features/Settings/         # 设置 + 备份文档
│   └── Resources/Assets.xcassets  # AppIcon（1024 单尺寸）、主题色
├── SitUpCore/                     # 纯逻辑包（只依赖 Foundation，可单元测试）
│   ├── Sources/SitUpCore/
│   └── Tests/SitUpCoreTests/
├── scripts/make_icon.py           # 重新生成图标（Pillow）
└── .github/workflows/ios.yml      # macOS 构建 + 运行 Core 测试
```

## 3. 构建（无需 Mac）

每次 push 到 `main`，GitHub Actions 会：

1. `swift test --package-path SitUpCore` 跑核心逻辑单元测试；
2. `brew install xcodegen && xcodegen generate` 生成 Xcode 工程；
3. 用 `xcodebuild` + `CODE_SIGNING_ALLOWED=NO` 编译出未签名 App；
4. 打包成 `SitUp-unsigned.ipa` 上传为 artifact（保留 14 天）。

下载方式：仓库 → Actions → 对应运行 → Artifacts → `SitUp-unsigned-ipa`。

本地 Windows 无法编译 iOS，也不用装 Xcode；所有编译验证都在 CI 完成。

## 4. 安装到 iPhone（Windows）

### 4.1 一次性准备

1. 安装 [iTunes](https://www.apple.com/itunes/)（**Apple 官网版**，不是 Microsoft Store 版）——提供 iPhone USB 驱动。
2. 安装 [Sideloadly](https://sideloadly.io/)（Windows 版）。
3. iPhone：设置 → 隐私与安全性 → **开发者模式** → 打开 → 重启手机并确认。
4. iPhone 用 USB 连接电脑，手机上点「信任此电脑」。

### 4.2 安装

1. 下载 `SitUp-unsigned.ipa`。
2. 打开 Sideloadly，把 `.ipa` 拖进去，设备选你的 iPhone。
3. Apple ID 填一个**专用的免费 Apple ID**（不要用主账号），按提示输入密码和双重认证验证码。
4. 点 Start，等待完成。
5. iPhone：设置 → 通用 → VPN 与设备管理 → 信任该开发者证书。

> 免费 Apple ID 限制：签名 **7 天**有效；每周最多注册 10 个 App ID；最多同时侧载 3 个 App。本项目只占 1 个，bundle ID 固定为 `com.xingllgif.situp`，不要随意改。

### 4.3 续签（保持可用）

- **推荐**：电脑安装 [AltStore](https://altstore.io/)（AltServer，Windows），用同一 Apple ID 登录；电脑常开、手机与电脑同一 Wi-Fi，AltStore 会自动续签（AltStore 里能看到剩余天数）。
- **备用**：每周用 Sideloadly 重新安装同一个 `.ipa`（同一 bundle ID 覆盖安装，**数据保留**）。
- iOS 26 上 AltStore 若不兼容，可改用 SideStore / 3uTools / 爱思助手，任选其一重新签名。
- App 设置页写明了 7 天规则；到期后图标还在但打不开，重新签名安装即可，不要先删除 App。

## 5. 使用

1. 首次启动会请求通知权限（建议选「允许」，并到 设置 → 通知 → 久坐提醒 打开「时间敏感通知」，以便穿透专注模式）。
2. 坐下时点「坐下打卡」；45 分钟后收到通知。
3. 起身时点「起来打卡」，或在锁屏通知上点「我起来了」。
4. 没空起身时点「5 分钟后再提醒」。
5. 设置里可改时长（15–180 分钟）、重复次数/间隔、免打扰、提示音，并导出备份。

## 6. 开发流程

```text
改代码 → git push → GitHub Actions → 下载 SitUp-unsigned-ipa → Sideloadly 安装
```

- 想快速验证提醒：设置里把久坐时长调到 15 分钟，或点「发送测试通知」（10 秒后弹出）。
- 想跑核心测试：CI 的 `Core tests` job；或任意 macOS 上 `swift test --package-path SitUpCore`。
- 修改工程配置：编辑 `project.yml`，无需手改 `.xcodeproj`。

## 7. 常见问题

**通知不响？**
- 检查 设置 → 通知 → 久坐提醒 是否允许；
- 检查是否开了专注模式，并允许「时间敏感通知」；
- 检查是否在免打扰时段内；
- 静音拨片打开时没有声音，但通知仍会出现。

**App 打不开了？**
- 大概率是 7 天签名到期：重新用 Sideloadly 安装同一 `.ipa`，**先别删除 App**，覆盖安装可保留数据。

**数据会丢吗？**
- 数据保存在 App 沙盒内，卸载会丢；7 天续签的覆盖安装不会丢。建议定期「导出备份」到「文件」。

**需要服务器或联网吗？**
- 不需要。App 没有任何网络代码，提醒由系统的本地通知调度。

## 8. 已知限制

- 免费签名 7 天，需要每周续签（可用 AltStore 自动化）。
- 无远程推送、无小组件、无 Live Activity（免费签名下不建议这些权限）。
- 起身打卡是手动行为，App 无法验证你是否真的站了起来。
- iOS 26 + 免费签名工具（Sideloadly/AltStore）兼容性需要首次真机验证；若失败会回退到 3uTools/SideStore。

## 9. 隐私

全部数据仅保存在本机 `Application Support/SitUp/situp-state.json` 与 `UserDefaults`；无统计 SDK、无网络请求、无账号。
