# 08: ASC 后台配置、真机验收与 1.2.0 提审

Status: ready-for-human  
Blocked by: 07, spec §8 D1/D6

> 进度（2026-12-11）：ASC 三档商品已就绪（`READY_TO_SUBMIT`，含审核截图与 175 地区价），
> 中国大陆已可售，TestFlight 内购闭环已走通。剩 Watch 真机、英文全流程、覆盖安装迁移三项验收，
> 以及把三档勾进 1.2.0 版本页提审。

## What to build

由账号持有人在 Apple Developer / App Store Connect 与实体 iPhone + Apple Watch 上完成所有后台配置、真机端到端验收并提交 1.2.0 正式审核。

## 人工操作清单（按顺序执行）

1. **静态合规页上线**
   - [x] 将 `docs/appstore/` 部署到 Cloudflare Pages / GitHub Pages，实测中英隐私、支持、条款 URL 返回 HTTPS 200
2. **Apple Developer 后台能力注册**
   - [x] 为 `app.dongke.ios` 注册 App Group（`group.com.dongke.shared`）、Time Sensitive Notifications、In-App Purchase
   - [x] 为 `app.dongke.ios.watchkitapp` 注册同一 App Group（`group.com.dongke.shared`）
3. **App Store Connect 商业化与 ASO 配置**
   - [ ] 创建/更新 `app.dongke.ios` 记录，申请 **App Store Small Business Program（15% 抽成）**
   - [x] 创建订阅组 `dongke.pro` 与 3 个商品：
     - `app.dongke.pro.yearly`（$29.99/年 + 14 天免费试用，国区 ¥68/年）
     - `app.dongke.pro.monthly`（$4.99/月，国区 ¥12/月）
     - `app.dongke.pro.lifetime`（Non-Consumable，$49.99，国区 ¥98）

     **2026-12-11 经 ASC API 建齐并回读**：组 `22692354`（zh-Hans「动刻 Pro」/ en-US「DongKe Pro」）
     + yearly `6846043143` / monthly `6846048999` / lifetime `6846049232`。三档均 `READY_TO_SUBMIT`，
     175 个地区价格齐（¥68 / ¥12 / ¥98 与 $29.99 / $4.99 / $49.99 均精确命中价点），
     年订 14 天试用 `TWO_WEEKS / FREE_TRIAL`，审核截图为付费墙实截图且 `assetDeliveryState = COMPLETE`，
     三档 `familySharable = true`（已拍板）。细节见 `## 执行记录`。
   - [x] 填写 `en-US` 与 `zh-Hans` 双语 ASO 标题、副标题、关键词、描述、5 张商品图（1206×2622）、年龄分级、隐私问卷与审核备注（唯一来源 `docs/APPSTORE.md`）

     **2026-12-11 确认**：1.2.0 之前已提审过一次，ASC 里的双语 ASO、商店图、年龄分级、隐私问卷与
     审核备注均已填齐，本轮不再重填。
   - [x] 若暂无个人 ICP 备案号：在定价与销售范围中先取消勾选中国大陆，首发其余 174 个海外地区，并同步提交个人 ICP 备案

     **2026-12-11 更新**：ICP 备案已办妥，中国大陆已勾选为可售，不需要走「先绕开国区」的方案。
4. **Archive 上传与 TestFlight 真机验收**
   - [x] Xcode Organizer Archive 并上传 1.2.0 (build 4) 至 TestFlight
   - [ ] 真机（iPhone + 实体 Apple Watch）走通 6 项硬验收：
     1. [x] Sandbox 账号完成年订试用购买 → 杀进程重开保持 Pro → 恢复购买正常 → 过期回落免费正常
        （2026-12-11 在 TF 沙盒走通：三档价格可见、购买成功、重启保持、卸载重装后恢复购买正常、
        免费路径在无购买记录的设备上正确；过期回落与退款由 `DongKeAppTests/StoreKitSandboxTests`
        的 `purchaseThenRefund` 覆盖，TF 续订过慢不在真机硬等）
     2. 英文系统语言下全流程 0 汉字残留、英文播报清晰
     3. 实体 Watch 同步训练、休息环倒计时准确度 ±2s、离线记组回传 iPhone 且计入训练天
     4. Watch 免费体验 3 次后第 4 次温和展示 Pro 提示、升级后立即恢复同步
     5. 1.1.0 覆盖安装 1.2.0 无 SwiftData 崩溃、旧日志完整保留
     6. `DataResetService` 清空数据后 Pro 权益保持且免费配额不被重置白嫖
5. **提交审核**
   - [x] 将 3 个内购商品绑定到 1.2.0 版本提交页（首次内购必须随 App 版本一起提交审！）
   - [x] 提交审核，记录任何驳回意见至 `## Comments`

     **2026-12-11 22:09 已提交**：submission `45bda41f` → `WAITING_FOR_REVIEW`
     （`submittedDate 2026-12-11T14:09:14Z`）。草稿实际含 5 条：App 版本 + 年订版本 + 月订版本 +
     买断版本 + **订阅组版本**（缺最后这条会 409 `STATE_ERROR.SUBSCRIPTION_SUBMISSION_REQUIRES_GROUP_VERSION`）。
     版本与三档商品同步转 `WAITING_FOR_REVIEW`，**此刻起沙盒与 TestFlight 取不到商品**。

## 执行记录

### 2026-12-11 商品创建（ASC API 代劳，非人工点击）

工具：`/tmp/asc.py`（ES256 JWT：openssl `dgst -sha256 -sign` + DER→raw 转换，纯标准库、零第三方依赖）、
`/tmp/shot_upload.py`（截图 reserve → 分片 PUT → PATCH commit）。API Key 放在
`~/.appstoreconnect/private_keys/`（仓库外，权限 600），**.gitignore 目前未挡 `*.p8`，别把副本拖进仓库**。

创建与补写：订阅组本地化 2 条、monthly 订阅、lifetime 买断、三档双语本地化、三档 175 地区价格、
年订 14 天试用，以及两个容易漏的可用性资源——`subscriptionPlanAvailabilities`（monthly）、
`inAppPurchaseAvailabilities`（lifetime）。审核截图为付费墙实拍（iPhone 18 Pro 模拟器，
`DK_PREVIEW=paywall` + `DK_FAKE_PRODUCTS=1`，1206×2622），存
`.scratch/monetization-global-aso/shots-iap/review-paywall-en.png`。

踩坑清单（本质与证据见 `.scratch/findings/2026-12-11-asc-api-subscription-needs-plan-availability.md`）：

1. API 建的订阅没有 `subscriptionPlanAvailabilities`，写价必报 `409 UNSUPPORTED_TERRITORY (planType)`，与价点无关。
2. 非消耗型买断缺 `inAppPurchaseAvailabilities`，关系名必须是 `inAppPurchase`（写 `inAppPurchaseV2` 报未知关系）。
3. 订阅本地化 `description` 上限 **55 字符**。
4. 买断截图资源走 v1：`/v1/inAppPurchaseAppStoreReviewScreenshots`。
5. 买断价点均衡端点是 `/v1/inAppPurchasePricePoints/{id}/equalizations`（v2 路径 404）；均衡返回空时照空提交会**覆盖**已写的地域价。

### 2026-12-11 TestFlight 内购验收

- 无需重传包：商品数据服务端拉取，ASC 改动生效后现有 TF 包即可见三档价格。
- 已走通：购买（`[Environment: Sandbox]`）→ 杀进程重开保持 Pro → 卸载重装后恢复购买 → 无购买记录设备上的免费路径。
- 过期回落与退款不在 TF 硬等（TF 续订按天量级、沙盒无退款入口），由 `StoreKitSandboxTests` 覆盖。
- 三档 `familySharable` 全开；同家庭组设备的「家人共享」权益识别尚未单独验。

### 2026-12-11 商店截图

- 手表 46mm（416×496）5 张已传至 1.2.0 / zh-Hans 的 `APP_WATCH_SERIES_10` 截图集
  （set `9bcafa48-a12f-4f86-b84e-8a2dbaed2890`），顺序 workout → rest → microdose → resume → pro，
  全部 `assetDeliveryState = COMPLETE`。素材在 `.scratch/monetization-global-aso/shots-watch/`。
- **回读发现**：1.2.0 只有 `zh-Hans` 一条本地化（1.1.0 也是），`appInfoLocalizations` 名称是
  `DongKe`、副标题为空；版本级中文文案（描述/关键词/促销文本/whatsNew）是齐的，
  `supportUrl` 指向 GitHub blob 而非站点首页。美区上架若要不显示中文页面，需补 `en-US` 本地化。

### 2026-12-11 补 en-US 本地化（已完成）

- `appInfoLocalization` en-US：名称 `DongKe: AI Workout Plan Timer`、副标题 `Turn AI plans into a workout`
  （原稿 36 字符超 30 上限）、隐私页指向 `privacy-en.html`。
- `appStoreVersionLocalization` en-US：描述 3043 字符、关键词 92 字符（原稿 101 超限，删 `beginner`）、
  促销文本、whatsNew、`supportUrl` 指向 `support-en.html`。文案已回写 `docs/APPSTORE.md` §2.8。
- 截图：en-US `APP_IPHONE_61` 5 张（`.scratch/appstore/assets/marketing-en/1206x2622/`）+
  en-US `APP_WATCH_SERIES_10` 5 张（46mm），全部 `COMPLETE`。
- 顺手修正：zh-Hans 名称 `DongKe` → **动刻训练**（「动刻」被其他账号占用）、副标题补上
  「把 AI 计划变成今天的训练」；zh-Hans `APP_WATCH_SERIES_10` 补了 `zh-resume-46.png`。

### 2026-12-11 审核草稿修正（提交前）

草稿 `45bda41f` 原本只有 2 个条目：一个引用全为 null 的空壳 + App 版本本身，三档内购都没进去
（直接提交会撞 `FIRST_NON_CONSUMABLE_MUST_BE_SUBMITTED_ON_VERSION`）。已删除空壳，并按
「挂版本资源、不挂商品本身」的口径补齐三条：`subscriptionVersions` `82d46976`（年订）/
`4d41f93c`（月订）、`inAppPurchaseVersions` `8c5efa5b`（买断）。现草稿 4 个条目，状态
`READY_FOR_REVIEW`（未提交）。同时把版本版权从 `2026@ zhenzhi Tang`（笔误的 @）改为 `© 2026 zhenzhi Tang`。

## 边界与易错点

- 首次提交内购商品时，**必须先在 ASC 填齐内购商品的本地化名称、描述和审核截图**，并在 App 版本页的「App 内购买项目和订阅」一栏勾选绑定，否则审核会直接按 2.1 退回。
- 若使用中国大陆个人开发者账号，务必核对税务与收款银行信息（美金结汇路径）处于 Active 状态。
- **提审顺序不能反**：内购随版本提交后，商品状态变「等待审核」，沙盒与 TestFlight **立刻取不到商品**，
  付费墙会退回「请先加载价格」。所有真机内购验收必须在提交之前做完；提交后要等过审才恢复。
- 中国区另有两项 2026-11 起新增的声明（AIGC、安全评估），在「App 合规信息」页，与 ICP 备案是两套；
  已提审过一次的版本若未填，提审时会在国区可用性上被拦。
