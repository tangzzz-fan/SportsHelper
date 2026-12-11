# 内购上线操作手册（从零到可买，含 TestFlight 验收与提审）

> 来源：动刻 1.2.0（2026-12-11）实际走通的一轮。文中所有端点、枚举、报错都是**当时真实返回值**，
> 不是文档推测。换 App 时只替换：Bundle ID、App 数字 ID、商品 ID、价格、截图。
>
> 跨项目副本：`~/Developments/workbuddy-config/docs/runbooks/ios-iap.md`（新 App 直接照那份走）。
>
> 配套记录：`.scratch/findings/2026-12-11-asc-api-subscription-needs-plan-availability.md`（坑的来龙去脉）。

## 0. 先分清三个环境，别互相套用

| 环境 | 商品数据来自 | 谁能看到 | 容易误判 |
|---|---|---|---|
| Xcode 本地沙盒（`.storekit` 文件） | 本地配置，**不进包** | 只有 Xcode Run | 改了 `.storekit` 却去 TestFlight 找效果 |
| TestFlight | **App Store Connect**，沙盒环境 | TF 安装包 | 以为和本地一样会读到配置文件 |
| 生产 | ASC，正式环境 | 商店版 | 沙盒买过 ≠ 生产已买 |

**结论**：本地跑通不代表 TF 能跑。TF 只认 ASC 里的商品，配置再漂亮，ASC 没建就是空的。

## 1. 三条硬规则（不知道会白干一轮）

1. **首次内购必须随 App 版本一起提交。** 想单独提审首个商品会返回
   `FIRST_NON_CONSUMABLE_MUST_BE_SUBMITTED_ON_VERSION`（订阅同理）。必须去网页把商品勾进版本。
2. **提交之后，沙盒与 TestFlight 立刻取不到商品。** 商品转 `WAITING_FOR_REVIEW`，
   `Product.products(for:)` 返回空，付费墙变灰。**所有真机验收必须在提交之前做完。**
3. **付费协议与店面是前置条件。** Paid Apps Agreement 必须 Active，银行/税务信息齐全；
   测试机 App Store 账号所在店面必须在 App 可售地区内、且商品在该区有价。

## 2. ASC API 认证（一次配好，长期复用）

1. ASC → 用户和访问 → 集成 → App Store Connect API → 团队密钥。
2. 顶部那串 UUID 是 **Issuer ID**（团队级，唯一，不是"创建"出来的）。
3. 点 ＋ 生成密钥，角色选 **App 管理（App Manager）**，记下 **Key ID**（10 位）。
4. 下载 `.p8`——**只能下载一次**，丢了只能吊销重建。
5. 放到 `~/.appstoreconnect/private_keys/AuthKey_<KEYID>.p8`，`chmod 600`，**别放进任何 git 仓库**。

签名要点：ES256，header `{"alg":"ES256","kid":<KeyID>}`，payload
`{"iss":<IssuerID>,"iat":now,"exp":now+900,"aud":"appstoreconnect-v1"}`。
`openssl dgst -sha256 -sign` 输出的是 **DER 签名**，JWT 要的是 **raw R||S 各 32 字节**，
必须转换（本机 python 没装 `cryptography` 也能做，纯标准库解析即可）。exp 不要超过 20 分钟。

## 3. 执行顺序（照这个次序，每步都有验证点）

| # | 动作 | 验证点 |
|---|---|---|
| 1 | 确认 App 记录存在（**不能 API 创建**，只能网页加号建） | `GET /v1/apps?filter[bundleId]=<bundle>` 拿到数字 ID |
| 2 | 建订阅组 | `GET /v1/subscriptionGroups?filter[app]=<id>` |
| 3 | 组本地化（显示名，中英各一） | 组本地化条数 = 语言数 |
| 4 | 建订阅 / 买断 | 状态 `MISSING_METADATA` 是正常的 |
| 5 | 商品本地化（名称+描述） | 每个商品 = 语言数条 |
| 6 | **可用性资源**（见坑 1） | 订阅 `planAvailabilities` / 买断 `inAppPurchaseAvailability` 各 1 条 |
| 7 | 价格（先查真实价点再写） | 地区价条数 = 目标地区数 |
| 8 | 促销：首期优惠（试用） | `introductoryOffers` 条数 = 目标地区数 |
| 9 | 审核截图（见 §6） | `assetDeliveryState = COMPLETE`，商品转 `READY_TO_SUBMIT` |
| 10 | 提审：把版本资源挂进审核草稿（见 §7） | 草稿条目 = 1 + 商品数 |

## 4. 端点速查（含 enum 与关系名，都是实测可用的）

### 商品本体

| 用途 | 端点 | 关键字段 |
|---|---|---|
| 建订阅组 | `POST /v1/subscriptionGroups` | `referenceName` |
| 建订阅 | `POST /v1/subscriptions` | `name` `productId` `subscriptionPeriod` `groupLevel` `familySharable`，关系 `group` |
| 建买断 | `POST /v2/inAppPurchases` | `name` `productId` `inAppPurchaseType: NON_CONSUMABLE`，关系 `app` |
| 改组本地化 | `POST /v1/subscriptionGroupLocalizations` | `name` `locale` |
| 订阅本地化 | `POST /v1/subscriptionLocalizations` | `name` `description` `locale` |
| 买断本地化 | `POST /v1/inAppPurchaseLocalizations` | 关系名 **`inAppPurchaseV2`** |

`subscriptionPeriod` 取值：`ONE_WEEK` / `ONE_MONTH` / `TWO_MONTHS` / `THREE_MONTHS` / `SIX_MONTHS` / `ONE_YEAR`。
同组内 `groupLevel` 数字小的优先（年订 1、月订 2，升降级才按等级走）。

### 价格

```http
GET /v1/subscriptions/{subId}/pricePoints?filter[territory]=USA&limit=200
GET /v2/inAppPurchases/{iapId}/pricePoints?filter[territory]=USA&limit=200
```

返回的是 `pricePointId`（base64 里编码了 subscriptionId / territory / point），**不能直接写 `$29.99`**。

```http
POST /v1/subscriptionPrices          # 订阅，一个地区一次
POST /v1/inAppPurchasePriceSchedules # 买断，一次请求写整张表
```

买断价格表用 JSON:API 的 `included`：`manualPrices` 里放 `${p0}`、`${p1}` 占位，`included` 里给每个占位
填 `inAppPurchasePricePoint` + `territory`。**基础地区必须给**（`baseTerritory`）。

### 地区覆盖（API 建的不会自动均衡）

网页建的商品会自动铺满 175 个地区；**API 建的只有你手写的那几个**。要用：

```http
GET /v1/subscriptionPricePoints/{pointId}/equalizations?limit=200
GET /v1/inAppPurchasePricePoints/{pointId}/equalizations?limit=200   # 注意是 v1，v2 会 404
```

返回的每个 id 解码后带地区码，逐个写回。⚠️ 均衡接口返回空时**不要照空列表提交**，
那会把已有的地区价覆盖掉（本仓库亲手踩过）。

### 可用性与促销

```http
POST /v1/subscriptionPlanAvailabilities   # 订阅必须有，关系 subscription + availableTerritories(必填) + planType: UPFRONT
POST /v1/inAppPurchaseAvailabilities      # 买断必须有，关系名 inAppPurchase（不是 V2）+ availableTerritories(必填)
POST /v1/subscriptionIntroductoryOffers   # duration TWO_WEEKS / offerMode FREE_TRIAL / numberOfPeriods 1 / territory
```

## 5. 六个必踩的坑（每个都有真实报错）

| # | 现象 | 本质 | 修法 |
|---|---|---|---|
| 1 | 写价 409 `UNSUPPORTED_TERRITORY (planType)`，指向价点 | API 建的订阅**缺 `subscriptionPlanAvailabilities`**，与价点无关 | 先建可用性再写价 |
| 2 | 买断一直 `MISSING_METADATA`，截图传完也不动 | 缺 `inAppPurchaseAvailabilities` | 补 175 地区可用性 |
| 3 | 本地化 409 `INVALID_TOO_LONG` | 订阅 `description` 上限 **55 字符** | 精简文案 |
| 4 | 409 `RELATIONSHIP.UNKNOWN` | 买断本地化/可用性的关系名不一致（一个是 `inAppPurchaseV2`，一个是 `inAppPurchase`） | 按 §4 表 |
| 5 | 409 `RELATIONSHIP.REQUIRED` | 可用性没给 `availableTerritories` | 从 `GET /v1/territories?limit=200` 取 |
| 6 | 商品名被拒 `DUPLICATE.DIFFERENT_ACCOUNT` | App 名称在**该店面**已被别的账号占用 | 换备选名；名称唯一性按本地化分别判定 |

**通用判断法**：价格被拒先别怀疑价点，去比对「同组里另一个能写价的商品」的资源差异——
少哪个子资源，就是它。

## 6. 截图规范与上传

### 尺寸

| 位置 | displayType | 尺寸 |
|---|---|---|
| iPhone 6.1"/6.3" | `APP_IPHONE_61` | 1206×2622 |
| iPhone 6.9" | `APP_IPHONE_67` | 1320×2868 |
| Apple Watch 42mm / 46mm | `APP_WATCH_SERIES_10` | 374×446 / 416×496 |
| Apple Watch 44mm | `APP_WATCH_SERIES_4` | 368×448 |

**Apple Watch 截图有独立的 `APP_WATCH_*` 集**，不能混进 iPhone 集（尺寸校验会拒）。

### 三步上传（所有图片资源通用）

1. `POST` 资源（`fileSize` + `fileName`）→ 返回 `id` 与 `uploadOperations`
2. 对每个 operation `PUT` 对应字节段（带上返回的 request headers）
3. `PATCH` 该资源，`uploaded: true` + `sourceFileChecksum`（**MD5**）
4. 回读 `assetDeliveryState`，必须是 `COMPLETE`；`UPLOAD_COMPLETE` 还差一步处理

资源与关系名：

| 用途 | 端点 | 关系 |
|---|---|---|
| 订阅审核截图 | `POST /v1/subscriptionAppStoreReviewScreenshots` | `subscription` |
| 买断审核截图 | `POST /v1/inAppPurchaseAppStoreReviewScreenshots` | `inAppPurchaseV2` |
| 商店截图 | `POST /v1/appScreenshotSets` → `POST /v1/appScreenshots` | `appStoreVersionLocalization` / `appScreenshotSet` |

**审核截图 ≠ 商店截图。** 前者是给审核员看的购买页面，每个商品一张；后者是商店页展示图，
每个语言一套。两者都缺会让状态卡住。

## 7. 提审：草稿里到底该放什么

```http
POST /v1/reviewSubmissions                  # 建草稿
POST /v1/reviewSubmissionItems               # 逐条加入
PATCH /v1/reviewSubmissions/{id}             # submitted: true
```

一个草稿 = 1 条 `appStoreVersion` + 每个商品 1 条，**挂的是版本资源，不是商品本身**：

- 订阅 → `subscriptionVersion`，type `subscriptionVersions`
- 买断 → `inAppPurchaseVersion`，type `inAppPurchaseVersions`
- **订阅组 → `subscriptionGroupVersion`，type `subscriptionGroupVersions`**（只要草稿里有订阅就必须带）
- 版本 → `appStoreVersion`

版本资源的 id 在 `GET /v1/subscriptions/{id}/versions`、`GET /v2/inAppPurchases/{id}/versions`、
`GET /v1/subscriptionGroups/{id}/versions` 里。

**漏了订阅组版本会直接 409 `STATE_ERROR.SUBSCRIPTION_SUBMISSION_REQUIRES_GROUP_VERSION`**
（"A subscription must be submitted with its subscription group"），报错只指向订阅版本 id，
不指向组，很容易误判成订阅本身有问题。

**提交前必查**：草稿条目数 = 1 + 商品数 + 1（有订阅时的组版本）；有没有**引用全为 null 的空壳条目**
（会出现，会让提交报错）。
另外版本页的版权字段容易写成 `2026@ 张三`，正确是 `© 2026 张三`。

## 8. TestFlight 验收清单

| # | 动作 | 判据 |
|---|---|---|
| 1 | 付费墙价格可见 | 三档都有价，试用文案出现（说明读的是 ASC 的 Introductory Offer） |
| 2 | 购买 | 系统弹窗标 `[Environment: Sandbox]`，不扣款 |
| 3 | 完成后 | 权益立刻生效，来源标签正确（订阅/终身） |
| 4 | **杀进程重开** | 仍是已购状态（`currentEntitlements` 持久化，最容易假过） |
| 5 | 卸载重装 → 恢复购买 | 成功 |
| 6 | 换一台无购买记录的设备 | 免费态且免费配额从初始值开始 |

沙盒续期加速表（最多自动续 12 次后停止）：

| 周期 | 1 周 | 1 月 | 2 月 | 3 月 | 6 月 | 1 年 |
|---|---|---|---|---|---|---|
| 时长 | 3 分钟 | 5 分钟 | 10 分钟 | 15 分钟 | 30 分钟 | 1 小时 |

**TestFlight 比开发沙盒更慢**（短周期有按天量级的情况），验到期别在 TF 上等。
**沙盒做不到**：退款、取消订阅、订阅管理页——只能在 Xcode + `StoreKitTest` 的
`refundTransaction` 验（这条建议写成宿主 App 单测，别靠人手点）。

改 ASC 后**最长 1 小时**才在沙盒生效，且**不需要重传包**。

## 9. 各字段硬上限（超了直接 409）

| 字段 | 上限 | 备注 |
|---|---|---|
| App 名称 | 30 | 按店面唯一，中英可不同名 |
| 副标题 | 30 | 英文很容易超，先数字符 |
| 关键词 | 100 | 逗号分隔不写空格 |
| 促销文本 | 170 | 可随时改，不用重新提审 |
| 描述 | 4000 | 自动续费条款必须写进去（3.1.2） |
| 订阅本地化描述 | **55** | 最容易漏，只有这一处是 55 |

## 10. 排障决策树：TF 上付费墙是灰的

```
1. 看付费墙形态
   ├─ 转圈不止 → 查询没返回，查网络 / 商店登录态
   ├─ 「商品信息暂时拿不到」→ 取价失败，进 2
   └─ 有价格但按钮灰 → 自己代码里的禁用条件（常见：要求全部档位有价）
2. 连 Console 过滤 subsystem=<你的> category=monetization
   ├─ products=0 → 商品在 ASC 不可见，进 3
   └─ 有报错 → 看错误码
3. ASC 侧逐层查
   ├─ 协议 Active？银行/税务齐？        → 否 = 全部商品为空
   ├─ 商品状态 READY_TO_SUBMIT？        → 是 WAITING_FOR_REVIEW 就一定取不到
   ├─ 本地化 / 价格 / 审核截图齐？       → 缺一个就 MISSING_METADATA
   ├─ 可用性资源在不在？                → 缺了价格根本写不进去
   └─ 测试机店面 ∈ 可售地区、该区有价？   → 否 = 该区商品为空
```

## 11. 代码侧的两条建议（与 ASC 无关，但会放大故障）

1. **别要求「所有档位都有价」才允许购买**。一个档位临时下架，整页会变成不可购买。
   按「当前选中档是否有价」判断，缺失档位单独置灰。
2. **失败态要能自证**：把请求的商品 ID 集合、返回的 ID 集合、两者差集、当前 environment
   打进日志。差集是关键——拼错一个字母只会"少一个商品"，不报错。
