# 08: ASC 后台配置、真机验收与 1.2.0 提审

Status: ready-for-human
Blocked by: 07, spec §8 D1/D6

## What to build

由账号持有人在 Apple Developer / App Store Connect 与实体 iPhone + Apple Watch 上完成所有后台配置、真机端到端验收并提交 1.2.0 正式审核。

## 人工操作清单（按顺序执行）

1. **静态合规页上线**
   - [ ] 将 `docs/appstore/` 部署到 Cloudflare Pages / GitHub Pages，实测中英隐私、支持、条款 URL 返回 HTTPS 200
2. **Apple Developer 后台能力注册**
   - [ ] 为 `app.dongke.ios` 注册 App Group（`group.com.dongke.shared`）、Time Sensitive Notifications、In-App Purchase
   - [ ] 为 `app.dongke.ios.watchkitapp` 注册同一 App Group（`group.com.dongke.shared`）
3. **App Store Connect 商业化与 ASO 配置**
   - [ ] 创建/更新 `app.dongke.ios` 记录，申请 **App Store Small Business Program（15% 抽成）**
   - [ ] 创建订阅组 `dongke.pro` 与 3 个商品：
     - `app.dongke.pro.yearly`（\$29.99/年 + 14 天免费试用，国区 ¥68/年）
     - `app.dongke.pro.monthly`（\$4.99/月，国区 ¥12/月）
     - `app.dongke.pro.lifetime`（Non-Consumable，\$49.99，国区 ¥98）
   - [ ] 填写 `en-US` 与 `zh-Hans` 双语 ASO 标题、副标题、关键词、描述、5 张商品图（1206×2622）、年龄分级、隐私问卷与审核备注（唯一来源 `docs/APPSTORE.md`）
   - [ ] 若暂无个人 ICP 备案号：在定价与销售范围中先取消勾选中国大陆，首发其余 174 个海外地区，并同步提交个人 ICP 备案
4. **Archive 上传与 TestFlight 真机验收**
   - [ ] Xcode Organizer Archive 并上传 1.2.0 (build 3) 至 TestFlight
   - [ ] 真机（iPhone + 实体 Apple Watch）走通 6 项硬验收：
     1. Sandbox 账号完成年订试用购买 → 杀进程重开保持 Pro → 恢复购买正常 → 过期回落免费正常
     2. 英文系统语言下全流程 0 汉字残留、英文播报清晰
     3. 实体 Watch 同步训练、休息环倒计时准确度 ±2s、离线记组回传 iPhone 且计入训练天
     4. Watch 免费体验 3 次后第 4 次温和展示 Pro 提示、升级后立即恢复同步
     5. 1.1.0 覆盖安装 1.2.0 无 SwiftData 崩溃、旧日志完整保留
     6. `DataResetService` 清空数据后 Pro 权益保持且免费配额不被重置白嫖
5. **提交审核**
   - [ ] 将 3 个内购商品绑定到 1.2.0 版本提交页（首次内购必须随 App 版本一起提交审！）
   - [ ] 提交审核，记录任何驳回意见至 `## Comments`

## 边界与易错点

- 首次提交内购商品时，**必须先在 ASC 填齐内购商品的本地化名称、描述和审核截图**，并在 App 版本页的「App 内购买项目和订阅」一栏勾选绑定，否则审核会直接按 2.1 退回。
- 若使用中国大陆个人开发者账号，务必核对税务与收款银行信息（美金结汇路径）处于 Active 状态。
