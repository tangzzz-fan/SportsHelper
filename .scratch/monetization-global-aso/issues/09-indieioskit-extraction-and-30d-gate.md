# 09: 抽离 IndieIOSKit 底座与 30 天冷启动验收

Status: needs-info
Blocked by: 08

## What to build

在 1.2.0 正式过审上线后，同步完成两件事：① 执行零成本双平台冷启动拿首批真实用户与首批美金/人民币订阅；② 将本轮写就的零依赖商业化模块抽离沉淀为个人 `IndieIOSKit` 底座，直接服务下一款高天花板产品（AI 摄影辅助构图 App）。

## 任务清单

### 1. 零成本双平台冷启动（上线后 72 小时内执行）
- [ ] 在 ASC 为 `app.dongke.pro.yearly` / `.lifetime` 生成首批 30 个 Promo / Offer Codes
- [ ] **海外 Reddit 精准冷启动**：在 `r/AppleWatchFitness` 与 `r/iosapps` 发布真实开发者故事帖（痛点：受够把 ChatGPT 健身计划扔备忘录手动按秒表 → 做了一个 100% 离线隐私、粘贴文本直接同步 Apple Watch 跟练的小工具；前 20 条真实反馈送兑换码）
- [ ] **国内小红书实测内容**：发布 15 秒居家抬腕跟练实拍演示 + 粘贴 AI 减脂计划 3 秒变课表对比（若国区暂未过 ICP，先引流外区账号或收集内测反馈，同步积累个人 Build in Public 流量）
- [ ] 在 X (Twitter) 公开记录 `DongKe 1.2.0` 过审与 StoreKit 2 改造复盘（作为后续海外高客单接单 / 套件分销的真实 Live Proof）

### 2. 抽离可复用 `IndieIOSKit` v0.1（约 2 小时）
- [ ] 将经过真实过审验证的 4 个模块脱敏整理为独立模板仓库：
  1. `StoreKitService` + `FreeQuotaPolicy` + `FreeUsageStore`（零第三方 Swift 6 并发安全）
  2. `PaywallSheet`（Apple 原生 Liquid Glass + iOS 18 回退 + 3.1.2 合规底栏）
  3. `CoreLocale` + `xcstrings` 双语工程规范
  4. `compose.py` 双语自动化商品图脚本

### 3. 30 天硬止损验收（上线满 30 天执行）
- [ ] 核对 App Store Connect 真实数据：自然展示量、页面转化率、试用开启率、付费转化率、首月 Proceeds
- [ ] **裁决开关**：
  - 若自然搜索持续爬升或产生稳定自然付费订阅 → 列入长期维护资产，开 1.3.0（补日文 `ja`、按反馈评估 HealthKit / 多计划）
  - 若 30 天后几乎无自然下载且转化停滞 → 立刻转入低维护放养，**全速切入 P0「AI 摄影辅助构图 App」**，零沉没后悔（你已免费拿齐过审 Live Proof + `IndieIOSKit` v0.1！）

## 边界与易错点

- 在未看到自然付费转化之前，**严禁花钱投 Apple Search Ads 或小红书薯条**（守住 `Re-Init` 财务红线：验证前投流预算 = 0 元）。
