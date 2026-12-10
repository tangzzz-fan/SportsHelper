# 隐私政策、支持与订阅条款

纯静态页面，没有构建步骤、没有外部依赖（不引用 CDN、字体、统计脚本），丢到任意静态托管即可：

| 文件 | 用途 |
|---|---|
| `privacy.html` / `privacy-en.html` | 隐私政策，ASC 的「隐私政策 URL」 |
| `support.html` / `support-en.html` | 支持页，ASC 的「支持 URL」 |
| `terms.html` / `terms-en.html` | 订阅条款（自动续费、试用、取消、退款），ASC 的「EULA」或描述里的条款链接 |
| `style.css` | 六个页面共用的样式，改配色只改这一处 |

中英页面互相有语言切换链接（页脚 `English` / `中文`），**必须放在同一目录**。

## 占位符已填（2026-12-10）

- 联系邮箱：`1139658353@qq.com`
- 运营主体：`动刻 DongKe`（品牌名。ASC 后台的版权栏仍要填真实姓名或公司名，那是另一处）

自检：

```bash
grep -n "SUPPORT_EMAIL\|待填主体名称" *.html    # 应当没有输出
```

以后换邮箱要六页一起改（每个文件两处：正文联系块 + `mailto:` 链接）。

## 托管

Apple 只要求「公开可访问、不需要登录、能打开」。任选一种：

| 方式 | 成本 | 备注 |
|---|---|---|
| GitHub Pages | 免费 | 建议单开一个 public 仓库放这些文件，不要把主仓库公开 |
| Cloudflare Pages | 免费 | 直接拖文件夹上传，自带 HTTPS |
| 自己的域名 / 对象存储 | 已有就行 | 记得开 HTTPS，别用会弹登录页的分享链接 |

拿到地址后填进 `docs/APPSTORE.md` §2.5，隐私页与条款页的地址还要写进商店描述（Guideline 3.1.2 要求描述里能读到自动续费条款）。

⚠️ 上传前不要在页面里留真实 API Key、内网地址、个人手机号。

## 本地看一眼

```bash
cd docs/appstore && python3 -m http.server 8765
# 打开 http://127.0.0.1:8765/privacy.html
```

深色模式会自动跟随系统，中英各验一次；窄屏（iPhone Safari）也要看一眼表格有没有溢出。
