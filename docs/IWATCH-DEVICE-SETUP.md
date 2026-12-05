# 手表真机上线前的后台配置（给 Tango 照做）

一句话：**证书和描述文件你不用传**，Xcode 会自己生成。你在后台只需要点两个能力项，
然后插上一台实体 Apple Watch 跑一遍。

- 要动的是 **developer.apple.com → Certificates, Identifiers & Profiles**，不是 App Store Connect（ITC）。
- ITC 只在要发 TestFlight / 上架时才需要，见 §6。

工程的既有事实（不用改）：

| 项 | 值 |
|---|---|
| Team ID | `UKXWZ3FS84`（Xcode 已登录，Individual 账号） |
| iOS Bundle ID | `app.dongke.ios` |
| Watch Bundle ID | `app.dongke.ios.watchkitapp` |
| App Group | `group.com.dongke.shared` |
| 签名方式 | `CODE_SIGN_STYLE: Automatic`，模拟器免签 |
| 本机 provisioning profiles | **0 个** → 说明还没跑过真机，第一次连机会自动生成 |

---

## 1. 后台要点的两个能力（约 5 分钟）

### 1.1 注册 App Group

1. 打开 https://developer.apple.com/account/resources/identifiers/list/applicationGroup
2. 右上角 **＋** → Register an App Group
3. Description：`DongKe`；Identifier：**精确填 `group.com.dongke.shared`**（必须与
   `DongKeCore/Data/AppGroupsStore.swift` 的 `containerID` 一字不差，否则运行时取不到容器）
4. Continue → Register

### 1.2 把能力勾到两个 App ID 上

同一页左侧 **Identifiers → App IDs**，两个都要改：

| App ID | 要勾的 Capability | 为什么 |
|---|---|---|
| `app.dongke.ios` | **App Groups** → 勾 `group.com.dongke.shared` | 手机侧存断点副本与待补写日志 |
| `app.dongke.ios.watchkitapp` | **App Groups** → 勾同一个 | 手表侧存上下文缓存与待发队列 |

若列表里没有这两个 App ID：**＋ → App IDs → App → Explicit**，Bundle ID 精确填上表里的值，
描述随便写（`DongKe iOS` / `DongKe Watch`）。Watch App ID 建完不用动别的，
`WKCompanionAppBundleIdentifier` 已经写在 `project.yml` 里。

改完点 **Save**，等 1–2 分钟生效（新能力不会立刻出现在已下载的描述文件里）。

### 1.3 Time Sensitive —— 已按 A 处理，但它和 PRD 的 P0 冲突

**现状（2026-12-06）**：`DongKeWatch/DongKeWatch.entitlements` 里的
`com.apple.developer.usernotifications.time-sensitive` 已删。理由是它挂错了端：
这个能力授权的是「**发送方**把通知标成时效性」，而本项目排通知的是 iPhone
（`NotificationService`），手表只负责展示与处理；而且全仓没有一处设过
`content.interruptionLevel`。

**但 `docs/PRD.md` 的「通知级别」一行是 P0**：训练提醒与休息结束提醒**采用
time-sensitive**，以尽可能穿透专注模式。所以这一步等于那条 P0 暂时没做。

两条路，后台要不要开能力取决于你选哪条：

| 选 | 后台要做的 | 代码要做的（我可以写） |
|---|---|---|
| **A. 接受这条 P0 暂缺**（当前） | 什么都不用开 | 无；已在 `docs/specs/BACKLOG.md` 记账 |
| **B. 按 PRD 补上** | 给 **`app.dongke.ios`** 勾 **Time Sensitive Notifications** | 两类通知设 `.timeSensitive`，watch 端保持不加；约 30 行 + 1 条单测 |

B 只在你想让「组间休息结束」在专注模式下也能提醒时才值得；如果你平时不开专注模式，
A 完全够用，将来要了再走 B，成本一样。

---

## 2. 证书与描述文件：不需要你手动创建

- Xcode 里 **Settings → Accounts** 已登录 `zhenzhi Tang (UKXWZ3FS84)`，`project.yml` 是
  `CODE_SIGN_STYLE: Automatic`。第一次连真机时 Xcode 会自动：注册设备 → 生成
  `Apple Development` 证书 → 生成描述文件 → 把 App Group 能力带进去。
- 本机现有证书里有一条 `Apple Development: zhenzhi Tang (7H6TJ2PN25)` —— **那是另一个团队**。
  如果 Build 报 `No profiles for 'app.dongke.ios' were found` 或 team 不匹配：
  Xcode → Settings → Accounts → 删掉那个多余账号（或取消它的 Signing 权限），只留 `UKXWZ3FS84`。
- 报 `Provisioning profile doesn't include the App Groups capability`：说明 §1.2 没生效或没等够，
  回后台确认两个 App ID 都勾上了，再 Xcode → Settings → Accounts → Download Manual Profiles。

---

## 3. 你手上的设备准备

1. iPhone：设置 → 隐私与安全性 → **开发者模式**打开，重启手机。
2. Apple Watch：与这台 iPhone **已配对**、已解锁、戴在手上（不戴会锁屏，收不到推送态）。
3. 两台设备登录**同一个 Apple ID**（与 Xcode 登录的账号一致）。
4. 手表上要先装上「动刻」：用 Xcode 跑一次 iPhone target，Watch App 会随伴生安装
   （首次可能要在 iPhone 的「Watch」App 里等它同步过去）。
5. 测试通知前关掉「专注模式」，否则普通通知会被静音（这正是 §1.3 选 B 的理由）。

---

## 4. 真机上怎么算通过（三条能力验收 + 剩余 4 项）

三条能力一次性验完，顺序别换：

| 步骤 | 通过标准 | 证明的是 |
|---|---|---|
| 1. iPhone 起一次训练 | 手表几秒内出现训练页（动作名 / 第 N 组 / 目标） | WCSession 通 + 上下文能解 |
| 2. 手表点「完成本组」 | iPhone 记录页出现这一组，「本周有效组」+1 | 日志回传 + App Group outbox |
| 3. 手表上滑杀掉 App，再打开 | 仍显示同一组（不是「请在 iPhone 上开始训练」） | 手表本地缓存 + App Group 容器可用 |

然后补 `docs/IWATCH-PHASE1-VERIFY.md` 里模拟器验不了的 4 项：

- [ ] 点「+15 秒」「完成本组」的命中区与手感（模拟器 headless，点不了）
- [ ] 通知到点（排程 → 到点 → 抬腕可见）
- [ ] VoiceOver 读整页是否连成一句、不重复
- [ ] 触觉时机（休息结束那一下）

Phase 2 的 10 项清单在 `.scratch/iwatch-tickets/TICKETS.md` 的 W2.7，同样只能真机做。

---

## 5. 出错先看这张表

| 现象 | 多半是 | 处理 |
|---|---|---|
| `No profiles for 'app.dongke.ios' were found` | Xcode 账号不是 UKXWZ3FS84，或没登录 | Settings → Accounts 重登录 |
| `requires a provisioning profile with the App Groups feature` | §1.2 没勾或没等生效 | 回后台确认两个 App ID，再 Download Manual Profiles |
| `entitlement not permitted`（time-sensitive） | 选了 A 却没删 entitlements | 删掉那两行，或按 B 在 iOS 侧开能力 |
| App 跑起来但手表一直「请在 iPhone 上开始训练」 | App Group 容器取不到（entitlement 没进描述文件） | 先验步骤 1；再 `xcrun simctl`/Console 看 `containerURL` 是否为 nil |
| 手表点了「完成本组」，iPhone 没有那组 | 回传失败或 inbox 没跑 | 看 iPhone Console 的 `watch log received` / `watch log store failed` |

---

## 6. App Store Connect 什么时候才需要

现在**不需要**。发 TestFlight 内测或上架时才建 App 记录：

1. https://appstoreconnect.apple.com → 我的 App → **＋ 新建 App**
2. 平台选 iOS，Bundle ID 选 **`app.dongke.ios`**（Watch App 是伴生包，**不单独建**）
3. 之后 Xcode 里 Archive → Distribute 才会出现 TestFlight 通道

上架前这三件必须先清掉（现在还不到时候，先知道）：

- `DongKe/Resources/ai-defaults.json` 里的内置 Key 必须摘掉（已 gitignore，但会被打进包）；
- `VoiceClips/*.wav` 是 macOS `say` 产物，**不能随包上架**；
- 图示素材是 bryllim/workout-guide（衍生自 Everkinetic，CC BY-SA 4.0），署名与 share-alike 要处理。

---

## 7. 我这边等你的两句话

1. §1.3 选 A 还是 B？（选 A 我就把 watch entitlements 那两行删掉，选 B 我就顺手把
   `interruptionLevel = .timeSensitive` 加到休息结束那条通知上并补一条单测）
2. 真机接上后，要不要我把 `docs/IWATCH-PHASE1-VERIFY.md` 的 4 项 + W2.7 的 10 项整理成
   一张「边点边勾」的走查单，你照着点就行？
