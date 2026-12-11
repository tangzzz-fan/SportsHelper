# ASC API 建出来的订阅，价格写不进去：缺 `subscriptionPlanAvailabilities`

日期：2026-12-11
场景：票 08，用 App Store Connect API 给 `app.dongke.pro.monthly` 写地区价格。

## 前因

年订（`app.dongke.pro.yearly`）是人工在 ASC 网页建的，价格写入正常。月订用
`POST /v1/subscriptions` 建出来后，同一套 payload 写价格被拒：

```
409 ENTITY_ERROR.RELATIONSHIP.UNSUPPORTED_TERRITORY
"The provided territory is not supported for your subscription and planType. (Territory: USA)"
source.pointer = /data/relationships/subscriptionPricePoint/id
```

错误信息把人往「价点 ID 不对」引，但价点是从
`GET /v1/subscriptions/{id}/pricePoints?filter[territory]=USA` 原样取回的，ID 里编码的订阅 ID
和地区都对。

## 本质

订阅除了价格，还有一条独立的「计划可用性」资源 `subscriptionPlanAvailabilities`
（`planType: UPFRONT` + `availableInNewTerritories` + `availableTerritories`）。
网页建的订阅会自动带一条；**API 建的订阅没有**。没有这条，任何地区都被判为
「该订阅在该 planType 下不支持这个地区」，与价点无关。

对比证据（同一时刻）：

| 订阅 | planAvailabilities |
|---|---|
| yearly（网页建） | 1 条，`planType=UPFRONT`，`availableInNewTerritories=true` |
| monthly（API 建） | **0 条** |

补 `POST /v1/subscriptionPlanAvailabilities`（`availableTerritories` 是**必填关系**，
漏了会 409 `RELATIONSHIP.REQUIRED`）之后，同样的价格请求立刻 201。

同一个坑在买断上也有一份，形态相同、资源名不同：非消耗型商品建完同样是
`MISSING_METADATA`，缺的是 `inAppPurchaseAvailabilities`（关系名是 `inAppPurchase`，
写成 `inAppPurchaseV2` 会 409 `RELATIONSHIP.UNKNOWN`）；它的截图资源 `inAppPurchaseLocalizations`
在 v1（`/v1/inAppPurchaseAppStoreReviewScreenshots`），v2 路径 404。

## 代价

- 误判方向两次：先怀疑价点过期，再怀疑价点 filter 被忽略，白跑 3 轮读请求。
- 一次错的重试（拿旧的价点 ID 重发）同样 409，错误码不变，说明报错与价点无关——这是能
  一次性排除价点嫌疑的信号，当时没抓住。
- 另外踩了两个同类的「网页会兜底、API 不会」：订阅本地化 `description` 上限 **55 字符**
  （409 `INVALID.TOO_LONG`）；买断本地化的关系名是 `inAppPurchaseV2`，写成 `inAppPurchase`
  会 409 `UNKNOWN`。

## 影响面

- 任何用 API 创建 auto-renewable subscription 的流程都会撞上，不分项目。
- 不补这条，商品状态可以看起来「本地化齐、价格齐」，但沙盒和 TF 里买不了——症状与
  「商品没建」完全一样，很容易再被误判成 ASC 状态问题。
- 同理：API 建的商品不会自动均衡其它地区价格（年订网页建的有 175 条，月订 API 建的只有
  手写的 US/CN 两条），要么逐地区写，要么去网页点「自动均衡」。

## 如果重来

1. 用 API 建订阅，**创建后立刻补一条 `subscriptionPlanAvailabilities`**，再碰价格。
2. 价格被 409 时，先比对「同组里另一个能写价的订阅」的资源差异，而不是怀疑 ID。
3. 把「网页会兜底、API 不会」当成默认假设：可用性、均衡价、本地化长度限制、关系名大小写。
