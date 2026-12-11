# App Store 提审材料

> 这一页是 App Store Connect 各字段的**唯一填写来源**，逐项复制即可。
> 隐私政策与支持页的正文在 `docs/appstore/`，托管方式见该目录 README。
> 素材（截图）的维护点在 `docs/RELEASE.md` §2.1，这里不重复。

**当前版本**：1.2.0 (build 4) ｜ **Bundle ID**：`app.dongke.ios` ｜ **语言**：简体中文 + 英文（含手表 App）

## 0. 字段总览

| ASC 字段 | 值 | 长度 | 状态 |
|---|---|---|---|
| App 名称 | 动刻训练 | 4 / 30 | ✅ 已落地（「动刻」被其他账号占用，见 §1） |
| 副标题 | 把 AI 计划变成今天的训练 | 14 / 30 | ✅ |
| 促销文本 | 见 §2.2 | 68 / 170 | ✅ 可随时改，不用重新提审 |
| 描述 | 见 §2.3 | 854 / 4000 | ✅ |
| 关键词 | 见 §2.4 | 71 / 100 | ✅ |
| 支持 URL | 见 §2.5 | — | ⚠️ 现指向 GitHub blob，建议换站点首页 |
| 隐私政策 URL | 见 §2.5 | — | ⚠️ 现指向 GitHub blob，建议换站点首页 |
| 营销 URL | 可留空 | — | 选填 |
| 类别 | 健康健美（Health & Fitness） | — | ✅ 次要类别留空 |
| 版权 | 2026 动刻 DongKe | — | ✅ ASC 版权栏仍要填真实姓名/公司名 |
| SKU | `DONGKE-IOS-001` | — | ✅ 只用于报表，可自定 |
| 定价 | 免费下载 + 内购（年/月/终身） | — | ✅ 见 §2.7 |
| 年龄分级 | 4+ | — | ✅ 问卷答案见 §3 |
| 审核备注 | 见 §5 | — | ✅ 邮箱已填 |

## 1. 名称与备选

主选 **动刻**（与 `CFBundleDisplayName` 一致，改了要同步 `project.yml` 第 62 行）。

ASC 的名称在**同一店面内唯一**，先建 app 记录时就能看出是否被占。被占时按顺序换：

1. 动刻训练
2. 动刻 · 把计划做完
3. 刻练

**2026-12-11 实测**：中文店面里「动刻」已被**另一个账号**占用（`PATCH` 返回
`ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE.DIFFERENT_ACCOUNT`），因此实际落地为备选 1
**「动刻训练」**（副标题「把 AI 计划变成今天的训练」）。英文店面名
**`DongKe: AI Workout Plan Timer`**（29 字符）未被占，已建。
注意：ASC 名称唯一性是**按本地化分别判定**的，中英可以不同名。

不要选「动刻健身」——健身类目里带「健身」二字的重名率最高。

## 2. 商店文本

### 2.1 副标题

```
把 AI 计划变成今天的训练
```

### 2.2 促销文本（170 字，可随时改）

```
三种入口都能把 AI 写的计划变成今天的日程：粘贴、直连 AI、或者用本地规则直接排一周。练的时候逐组播报，做不动只降这一组，不判失败。
```

### 2.3 描述（4000 字，已按 854 字定稿）

```
动刻不写计划，它负责把计划做完。

你用 ChatGPT、Claude 或别的模型写过训练计划——粘进动刻，它变成「今天几点、做哪个动作、几组几次、休息多久」的日程。到点提醒，跟着做，一组一组打勾。

【三种入口，总有一条能进】
· 粘贴：一段文字或 JSON 都行，自动拆成动作、组数、次数与休息；识别完先在校对页逐条改，再保存
· 直连 AI 生成：填一个 OpenAI 兼容接口（如 DeepSeek），点一下就能排；不填也能用前两条
· 不想写也行：按目标、器械、每周天数、单次时长，用本地规则排一周，不联网也能用

【练的时候不用记】
· 逐组引导：当前动作、第几组、共几组、做几次，一屏只看一件事
· 组间休息自动计时，结束前 3 秒倒数；可以加 30 秒，也可以直接跳下一组
· 语音播报：整节课逐组念出来，手机放口袋也能跟
· 做不动有出口：「这组做不动」只降这一组，不算失败；也可以降阶成更轻的同类动作，或跳过并记下原因
· 想加一组就加：加的那组不进完成率分母，完成率只算计划内的
· 中途退出不丢：回来从断点继续，不从头再来

【练完看得见】
· 完成率、降阶率、跳过率三个数并列——100% 不会掩盖「每组都减半」
· 剂量报告：总组数、总次数、总时长、总距离
· 记录页有「这周练到哪儿」、四周有效组走势、跳过原因分布，以及最近几次训练
· 训练日提醒按计划自动排，最多 7 条，不轰炸

【58 个动作，每个都有要点和更轻的替代】
36 个常用动作配了起始、过程、结束三帧线条图示，另附常见错误。

【数据只在这台手机上】
没有账号，不用登录。档案、计划和打卡记录都存在本机，卸载即清空。除了你主动点「AI 生成」与语音输入，它不联网——录音优先在本机识别。

【先把话说清楚】
本应用提供通用训练安排和动作提示，不提供医疗建议，不能替代医生或康复师。有伤病史、慢性病或处于孕期，请先咨询专业人士。训练中出现关节刺痛、麻木、头晕、胸闷，请立即停止。

计划是你选的。动刻只负责让它发生。
```

> ✅ **D4 已定：`ai-defaults.json` 的 `apiKey` 保持空串，商店文案与 app 内一律不提「内置 Key」。**
> 上面这条已经按这个口径改好，§5 审核备注也删掉了相应段落。
> 归档后仍要复核一次：解包 ipa，`DongKe.app/ai-defaults.json` 里不该有密钥。

### 2.4 关键词（100 字，逗号分隔，不写空格）

```
健身,力量训练,居家,自重,哑铃,无器械,减脂,增肌,组数,计时,打卡,动作库,运动记录,私教,跟练,断点续练,健身计划,家庭健身,核心,热身
```

不重复副标题里已有的「训练计划」「AI」——名称与副标题本身已进索引，关键词位置留给同义词。

### 2.5 URL

| 字段 | 值 |
|---|---|
| 支持 URL | `https://<域名>/support.html`（英文店面用 `support-en.html`） |
| 隐私政策 URL | `https://<域名>/privacy.html`（英文 `privacy-en.html`） |
| 订阅条款 | `https://<域名>/terms.html`（英文 `terms-en.html`），同时写进描述 |
| 营销 URL | 留空 |

页面已写好：`docs/appstore/` 下六个页面（隐私 / 支持 / 订阅条款 × 中英）+ 一份共用 `style.css`，互有语言切换链接，都不引用外部资源（无 CDN、无字体、无统计），可以直接丢到任意静态托管。联系邮箱 `1139658353@qq.com`、主体「动刻 DongKe」已填。

### 2.6 更新说明（1.2.0，粘进「此版本的新增内容」）

```
动刻 1.2 有两件大事：能上手表，也能说英文。

· 动刻 Pro：免费版照旧能完整跟练、看全部记录；Pro 解锁无限次 AI / 文本导入、
  无限次腕上跟练、无限次训练回执，以及每 4 周自动减载。年订含 14 天免费试用。
· Apple Watch 伴生 App：抬腕看当前动作、第几组、目标；组间倒计时在手腕上；
  在手表上记的组会同步回 iPhone，iPhone 不在身边也不丢。
· 英文界面：整套界面、58 个动作的英文要领、英文语音播报。
· 计划页的星期改用缩写，周四不再折行。
```

### 2.7 内购配置（ASC → App 内购买）

| 商品 ID | 类型 | 参考价 | 说明 |
|---|---|---|---|
| `app.dongke.pro.yearly` | 自动续期 · 1 年 | $29.99 / ¥68 | 主推，带 14 天 Introductory Offer（`P2W`） |
| `app.dongke.pro.monthly` | 自动续期 · 1 月 | $4.99 / ¥12 | 锚点，衬托年订 |
| `app.dongke.pro.lifetime` | 非消耗型 | $49.99 / ¥98 | 早鸟买断 |

三个订阅放在同一个订阅组 `dongke.pro` 里（同组内升降级才自动处理）。商品 ID 与
`DongKeCore/Monetization/ProProductID.swift` 必须逐字一致，改一处要改两处。
本地沙盒配置在 `DongKe/Resources/DongKe.storekit`。

> 从零建商品、传截图、走 TestFlight 验收、修审核草稿的完整流程与踩坑清单，见
> **`docs/IAP-PLAYBOOK.md`**（与具体 App 解耦，换 App 只改 ID/价格/截图）。

**ASC 现状（2026-12-11）**：三档已建齐并 `READY_TO_SUBMIT`——yearly `6846043143`、monthly `6846048999`、
lifetime `6846049232`；订阅组 `22692354`（显示名「动刻 Pro」/「DongKe Pro」）。全部 175 个地区有价，
年订带 14 天免费试用，三档 `familySharable = true`（家庭共享已开，订阅端开启后不可关闭）。
审核截图为付费墙实拍，存 `.scratch/monetization-global-aso/shots-iap/review-paywall-en.png`。
中国大陆已可售。首次提审时三档须与 App 版本一起提交，提交后商品转「等待审核」、沙盒与 TestFlight 会取不到商品。

免费额度（改这些要同时改 `FreeQuotaPolicy` 的常量与单测）：**2 次导入 + 3 次手表 + 1 次回执**。

### 2.8 英文店面文本

名称：`DongKe: AI Workout Plan Timer`（桌面图标仍是 `DongKe`）

副标题：

```
Turn AI plans into a workout
```

原稿 `Turn an AI plan into today's workout` 是 36 字符，**超过 ASC 副标题 30 字符上限**，
2026-12-11 改为现在这句（28 字符）后写入成功。

关键词（ASC 上限 100 字符，逗号分隔，不写空格）：

```
workout,plan,gym,timer,home,bodyweight,dumbbell,fitness,log,rest,watch,routine,strength,reps
```

原稿末尾的 `beginner` 让总长到 101 字符，已删掉这一词，现 92 字符。

英文描述（2026-12-11 已写入 ASC，实际长度 3043 / 4000 字符；改这段要同步回 ASC）：

```
DongKe doesn't write your plan. It makes sure the plan happens.

You already have a training plan from ChatGPT, Claude or another model - paste it into DongKe and it becomes today's schedule: which exercise, how many sets and reps, how long to rest. A reminder at the right time, then one tap per set.

THREE WAYS IN
- Paste: plain text or JSON. It splits out exercises, sets, reps and rest, then you review every line before saving.
- Bring your own AI key: point it at any OpenAI-compatible endpoint and generate a week in one tap.
- No plan yet: pick a goal, equipment, days per week and session length. Local rules build a week on device, no network needed.

WHILE YOU TRAIN
- One screen, one thing: current exercise, set 2 of 4, target reps.
- Rest starts itself and counts the last 3 seconds down. Add 30 seconds, or skip ahead.
- Voice cues read each set out loud so the phone can stay in your pocket.
- "This set isn't happening" lowers only that set - it isn't a failure. Swap to an easier variation, or skip and note why.
- Extra sets you add stay out of the completion denominator; completion only measures the plan.
- Leave mid-session and come back at the breakpoint, not from the top.

AFTER
- Completion, scaled-down and skip rates side by side, so 100% can't hide "every set halved".
- Dose report: total sets, reps, time and distance.
- History shows where this week stands, a four-week trend of effective sets, why sets were skipped, and recent sessions.
- Training-day reminders scheduled from the plan - up to seven, never a barrage.

58 EXERCISES, EACH WITH CUES AND A LIGHTER SUBSTITUTE
35 of them come with three-frame line illustrations and the mistakes people make most.

YOUR DATA STAYS ON THIS PHONE
No account, no sign-in, no cloud. Profile, plans and logs live on the device and are gone when you delete the app. It goes online only when you tap AI generation or voice input, and recording is transcribed on device first.

ONE THING TO BE CLEAR ABOUT
DongKe gives general training structure and exercise cues. It is not medical advice and does not replace a doctor or physiotherapist. If you have an injury history, a chronic condition, or you are pregnant, talk to a professional first. Stop immediately if you feel sharp joint pain, numbness, dizziness or chest tightness.

DongKe Pro is an optional upgrade: unlimited AI import, Apple Watch sync, training receipts and automatic deload. Yearly includes a 14-day free trial. Payment is charged to your Apple Account at confirmation. Subscriptions renew automatically unless cancelled at least 24 hours before the end of the current period; manage or cancel any time in Settings. Prices are shown in the app before purchase.

Privacy Policy: https://github.com/tangzzz-fan/SportsHelper/blob/main/docs/appstore/privacy-en.html
Terms of Use: https://github.com/tangzzz-fan/SportsHelper/blob/main/docs/appstore/terms-en.html
Support: https://github.com/tangzzz-fan/SportsHelper/blob/main/docs/appstore/support-en.html

The plan is yours. DongKe just makes it happen.
```

描述取中文版对应段落，重点改三处：AI 段写「bring your own key or paste」，
订阅段写清三档与 14 天试用，隐私段写「no account, no cloud」。

## 3. 年龄分级问卷

结果应为 **4+**。逐项（选项名以 ASC 实际界面为准，2025 年后是 4+/9+/13+/16+/18+ 五档）：

| 问卷项 | 答案 | 理由 |
|---|---|---|
| 卡通或幻想暴力 | 无 | — |
| 写实暴力 | 无 | — |
| 长时间的血腥暴力 | 无 | — |
| 脏话或粗俗幽默 | 无 | — |
| 成熟或暗示性主题 | 无 | — |
| 恐怖或惊悚主题 | 无 | — |
| 医疗或治疗信息 | **无** | 只有通用训练动作与日程，不做诊断、不给用药建议，页内有免责声明 |
| 烟酒毒 | 无 | — |
| 赌博（含模拟） | 无 | — |
| 色情或裸露 | 无 | — |
| 无限制网页访问 | **否** | 只有 AI 接口的 HTTPS 请求，没有内嵌浏览器 |
| 用户生成内容 | **否** | 用户输入只用于生成自己的计划，不公开、不分享给他人 |
| 消息与聊天 | 否 | — |
| 广告 | 否 | 无广告 SDK |
| App 内购买 | **是** | 有年订 / 月订 / 终身买断三档（StoreKit 2） |
| 家长控制 / 年龄保证 | 不适用 | 不做家长控制功能 |

## 4. App 隐私问卷

必须与 `DongKe/PrivacyInfo.xcprivacy` 一致。仓库里那份写的是：`NSPrivacyTracking = false`，采集 `UserContent` / 非关联 / 非追踪 / 用途 App 功能，访问 API 只有 UserDefaults `CA92.1`。

**是否收集数据：是**（只有一类）

| ASC 里的项 | 答案 |
|---|---|
| 数据类型 | 用户内容 → **其他用户内容**（用户写的训练需求、粘进来的计划文本） |
| 用途 | App 功能 |
| 是否与用户身份关联 | **否**（没有账号、没有设备标识） |
| 是否用于追踪 | **否** |
| 健康与健身 | **不勾**——训练记录只在设备本地，从不上传 |
| 标识符 / 使用数据 / 诊断 | 不勾 |
| 位置 / 联系人 / 照片 / 音频 | 不勾（录音不上传，也不存盘） |

一句话依据：Apple 的定义是「数据离开设备才算收集」。本 app 只有一处出网——用户点「AI 生成」时把需求文本发给模型服务商，所以只勾这一项。

## 5. 审核备注（英文，粘进 App Review Information → Notes）

```
Thank you for reviewing DongKe (动刻).

WHAT IT IS
DongKe turns a training plan into an executable schedule: which exercise today,
how many sets and reps, how long to rest. It is a scheduling and execution tool,
not a medical or coaching service.

NO ACCOUNT
There is no sign-up, login, or user account, so no demo credentials are needed.
A fresh install opens a 5-step questionnaire (basics, goal, level, availability,
health & reminder), then generates a weekly plan on device.

HOW TO REACH EVERY FEATURE (about 2 minutes)
1. Launch, complete the 5 steps. A weekly plan is generated locally, no network.
2. Tab 今日, tap 开始训练. The workout runs set by set with spoken cues and a
   rest timer. Tap 完成本组 to advance; the rest screen offers +30s and skip.
3. Finish the session to see the summary (completion / deload / skip rate and a
   dose report). Tab 记录 shows weekly distribution and a 4-week trend.
4. Tab 计划, use 生成 or 导入 to create another plan. 动作库 lists 58 exercises
   with cues, common mistakes and regression options.

AI FEATURE AND NETWORK USE
The app does NOT ship with any model key. To use the direct AI path, the user enters
their own OpenAI-compatible endpoint and API key in 设置, AI 直连. The app also works
with no AI at all: any plan text can be pasted and is parsed entirely on device.
Network is used only when the user taps 用 AI 生成. On failure the app shows the
error, and if the key is rejected it offers a shortcut to that settings card. AI is
one of three ways to create a plan: the on-device generator (used during onboarding
and in 计划, 调整) needs no network at all, so the app stays fully usable offline.
No training records are transmitted; only the text the user typed and the profile
answers required to build the plan.

MICROPHONE AND SPEECH RECOGNITION
Voice input on the plan screen is optional. Recognition runs on device when the
device supports it (requiresOnDeviceRecognition = true). If not supported, the
app asks for explicit consent before using Apple's online recognition. Audio is
never stored or sent to our servers.

NOTIFICATIONS
Local notifications only: up to 7 weekly repeating triggers per plan, one per
training day. Permission is requested during onboarding; declining leaves the
app fully usable.

HEALTH
The app provides general exercise scheduling. It does not diagnose, treat or
rehabilitate. A disclaimer is shown in 设置, 健康提示与免责, and is repeated in the
App Store description.

IN-APP PURCHASE
Three products in one subscription group plus a non-consumable lifetime option:
yearly (with a 14-day introductory trial), monthly, and lifetime. Free users keep
2 AI/paste imports, 3 watch sessions and 1 receipt copy; everything else — local
planning, set-by-set training, the 58-exercise library, history — is free with no
limit. Paywall only appears when a Pro action is tapped; training is never
interrupted. 恢复购买 is available on the paywall. Subscription terms:
https://<域名>/terms.html (auto-renewal, cancellation, refunds).

OTHER
No advertising, no third-party SDKs, no analytics, no tracking. Data is stored
locally with SwiftData; 设置, 清空全部数据 removes all of it.

Contact: 1139658353@qq.com
```

## 6. 出口合规

`ITSAppUsesNonExemptEncryption = NO` 已在 `project.yml` 配好（第 63 行），ASC 里选「App 不使用加密，或仅使用豁免的加密」即可——只有 HTTPS 标准加密。

## 7. 提交前的卡点

### 7.1 必做，不做提交不了

| # | 事项 | 归属 |
|---|---|---|
| 1 | 六页网页（隐私/支持/条款 × 中英）托管，拿到真实 URL 并替换文中的 `<域名>` | 见 `docs/appstore/README.md` |
| 2 | 建 ASC app 记录（`app.dongke.ios`），确认「动刻」可否用 | 账号持有人 |
| 3 | 隐私政策与支持页里的联系邮箱、运营主体换成真的 | 账号持有人 |
| 4 | ASC 建三个内购商品（年订含 14 天试用 / 月订 / 终身）+ 小企业计划 | 账号持有人 |
| 5 | 手表包 App Icon | 已在 `DongKeWatch/Resources/Assets.xcassets`，单尺寸 1024 与 Apple 自家 Watch App 同构。**换 iOS 图标后必须跑 `python3 scripts/gen-watch-icon.py` 重派生**，直接拷 iOS 那张会被圆形遮罩切掉星角 |

### 7.2 应该做，影响观感或审核

| # | 事项 | 说明 |
|---|---|---|
| 6 | `05-记录.png` 重拍 | 用 `DK_SEED_DEMO=1 DK_SEED_RECORDS=1 DK_SEED_SESSION=1` 同时播种档案、组日志与会话，三个数才自洽（2026-12-10 已验证：3 有效组 / 2 训练天 / 1 day 连续） |
| 7 | 计划页底部标签栏 | 已由 `AppShell` 的 `safeAreaInset` 让位（票 06）。内容比一屏长时（剂量卡）中间态仍会滚到岛下方，属正常滚动；商品图不截此页 |
| 8 | 真机听感复核 | 496 条音条已装 iPhone 16 Pro，音色一致性、音量、停顿还没回 |
| 9 | 上线前跑一遍引导 | Release 包不 seed 演示数据（`#if DEBUG` 包着），首次启动是干净问卷 |
| 10 | App 预览视频 | 选填。要传就 15–30 秒、H.264、886×1920（6.9"）或 1206×2622 档，不能含设备外框 |

### 7.3 已拍板（2026-12-09，不再讨论）

- **定价**：美区 $29.99/年（14 天试用）/ $4.99/月 / $49.99 终身；国区 ¥68 / ¥12 / ¥98。
  代码读 `Product.displayPrice`，改价不用改代码。
- **中国区**：先上 174 个海外区，ICP 备案获批后再勾选大陆。
- **AI 口径**：`ai-defaults.json` 保持空 Key，纯 BYOK + 粘贴导入；商店文案、设置页、
  健康提示三处已统一（2026-12-10 改完）。

## 8. 提交时序

1. 托管两页网页 → 填 URL
2. ASC 建 app 记录 → 填 §1–§6
3. 上传构建（Xcode Organizer，见 `docs/RELEASE.md` §5）
4. TestFlight 内测一轮：安装包、音条、通知、断点续练
5. 选构建 → 提交审核 → 附 §5 备注
