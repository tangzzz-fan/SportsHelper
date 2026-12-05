# 手表 App 编译通过，装上去启动就崩

日期：2026-12-05
位置：`project.yml`（DongKeWatch target）、`DongKeWatch/WatchRestView.swift`

## 前因

W1.3 的环形倒计时做完，第一次真正把 `DongKeWatch.app` 装进 watchOS 模拟器启动，
屏幕直接回到表盘。`simctl launch` 仍然返回了 PID——**看起来像启动成功了**。

## 本质

`DongKeWatch` 主程序的 rpath 只有 `@executable_path`，没有 `@executable_path/Frameworks`。
`DongKeCore.framework` 的 install name 是 `@rpath/DongKeCore.framework/DongKeCore`，
于是 dyld 去 App 根目录找框架——而它实际在 `App/Frameworks/` 下：

```
Library not loaded: @rpath/DongKeCore.framework/DongKeCore
  tried: .../DongKeWatch.app/DongKeCore.framework/DongKeCore (no such file)
```

project.yml 里没有写 `LD_RUNPATH_SEARCH_PATHS`，而 Xcode 在这台机器的 watchOS target
上没有补默认值。iOS 侧有默认值，所以 iPhone App 一直能跑，掩盖了这个缺口。

**这意味着从 W1.1 建 target 到现在，Watch App 一次都没真正跑起来过。**
tickets 里所有「代码完成、真机待验」的项，其实连模拟器都没验过——
因为环境的说法是「本机没有 watchOS runtime」，而实际上 runtime 27.2 早就装了、
46mm/42mm 两台手表模拟器都配对好了。

## 证据

| 项 | 内容 |
|---|---|
| 修复前 rpath | `otool -l … | grep LC_RPATH` → 只有 `@executable_path` |
| 报错 | `dyld: Library not loaded: @rpath/DongKeCore.framework/DongKeCore` |
| 修复 | `LD_RUNPATH_SEARCH_PATHS: "$(inherited) @executable_path/Frameworks"` |
| 修复后 | rpath 含 `@executable_path/Frameworks`；首页、休息页、42mm 均正常渲染 |
| 旁证 | `simctl launch` 返回 PID ≠ 启动成功；必须看 `--console-pty` 的输出或截图 |

## 代价

W1.1 起 12 天的「代码完成」都是编译层面的完成。真正跑起来的第一分钟就暴露了两个
只在运行时才看得见的问题：rpath 缺失，以及环形布局在真实屏幕上被切边（直径没减线宽）。
如果早点装上模拟器，这两个都不会留到今天。

## 如果重来

**「能编译」不是「能启动」。** 加了一个可执行 target，第一条命令应该是
`simctl install` + `simctl launch --console-pty` + 截图，而不是 `build`。
另外：环境前置要现查（`simctl list runtimes`、`simctl list pairs`、`security find-identity`），
不要沿用文档里「本机没有 X」的旧结论——文档写那句话的时候可能是对的。
