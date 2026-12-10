#!/usr/bin/env python3
"""String Catalog 覆盖率门禁。

凡是会出现在界面上的中文字面量，都必须在对应 target 的 `Localizable.xcstrings`
里有键——否则英文环境会原样显示中文（键就是中文原文，见票 06）。

覆盖两类写法：

- `String(localized: "...")`（动态拼出来的句子必须包这一层）；
- 直接传给 SwiftUI 本地化入口的字面量（`Text` / `Button` / `accessibilityLabel`
  等），走自动本地化，但**键缺失时只回落中文，不报错**，所以也要扫。

插值的键要把 `(expr)` 换成格式说明符，说明符种类（%lld/%lf/%@）由插值表达式
类型决定，没法从源码静态判定——所以这里穷举组合去匹配，只要有一种命中即视为有键。

用法：python3 scripts/check-localization-keys.py   （退出码 1 表示有缺键）
"""
import glob
import json
import re

han = re.compile(r'[\u4e00-\u9fff]')

# 不是界面文案、因此不归 catalog 管的文件。加白名单要给理由。
SKIP_FILES = {
    'DongKe/Data/SamplePlan.swift': '示例计划数据：动作名与块名走 Core 语言参数',
    'DongKe/App/DongKeApp.swift': 'DEBUG 播种数据（示例会话、示例动作）',
    'DongKe/Services/NotificationService.swift': '日志文案',
    'DongKe/Services/SystemSpeechRenderer.swift': '日志文案',
    'DongKe/Services/ScriptedSpeechTranscriber.swift': 'DEBUG 语音识别替身的台词',
}


def literals(source):
    """逐个取出字符串字面量，跳过插值里的嵌套引号。"""
    i, n, out = 0, len(source), []
    while i < n:
        if source[i] != '"':
            i += 1
            continue
        j, buf = i + 1, []
        while j < n:
            c = source[j]
            if c == '\\':
                if j + 1 < n and source[j + 1] == '(':
                    # 整个 \(…) 原样收进来，里面可能有引号（如 joined(separator: "、")）
                    depth, k = 1, j + 2
                    while k < n and depth:
                        if source[k] == '(':
                            depth += 1
                        elif source[k] == ')':
                            depth -= 1
                        k += 1
                    buf.append(source[j:k])
                    j = k
                    continue
                buf.append(source[j:j + 2])
                j += 2
                continue
            if c == '"':
                break
            buf.append(c)
            j += 1
        out.append((i, ''.join(buf)))
        i = j + 1
    return out


def key_of(lit):
    exprs, i, depth = [], 0, 0
    while i < len(lit) - 1:
        if lit[i] == '\\' and lit[i + 1] == '(':
            depth, start, j = 1, i + 2, i + 2
            while j < len(lit) and depth:
                if lit[j] == '(':
                    depth += 1
                elif lit[j] == ')':
                    depth -= 1
                j += 1
            exprs.append(lit[start:j - 1])
            i = j
            continue
        i += 1
    key = lit
    for e in reversed(exprs):
        idx = key.rfind('\\(' + e + ')')
        if idx < 0:
            continue
        key = key[:idx] + '%@' + key[idx + len(e) + 3:]
    return key


def variants(key):
    """插值键的说明符可能是 %lld/%lf，逐个试。"""
    out = {key}
    slots = key.count('%@')
    if slots > 4:
        return out
    for combo in range(3 ** slots):
        specs, c = [], combo
        for _ in range(slots):
            specs.append(('%lld', '%lf', '%@')[c % 3])
            c //= 3
        parts = key.split('%@')
        value = parts[0]
        for i, spec in enumerate(specs):
            value += spec + parts[i + 1]
        out.add(value)
    return out


catalogs = {
    'DongKe': json.load(open('DongKe/Resources/Localizable.xcstrings'))['strings'],
    'DongKeWatch': json.load(open('DongKeWatch/Resources/Localizable.xcstrings'))['strings'],
}

missing = []
for target, cat in catalogs.items():
    for path in glob.glob(target + '/**/*.swift', recursive=True):
        if 'Tests' in path or path.endswith('AppLanguage.swift'):
            continue
        if path in SKIP_FILES:
            continue
        source = open(path).read()
        for pos, lit in literals(source):
            if not han.search(lit):
                continue
            line_start = source.rfind('\n', 0, pos) + 1
            if '//' in source[line_start:pos]:
                continue
            # AppLanguage.text 的中文是双语 API 的参数，不经过 catalog。
            if 'AppLanguage.text(' in source[max(0, pos - 80):pos]:
                continue
            key = key_of(lit)
            if not any(v in cat for v in variants(key)):
                missing.append((path, source.count('\n', 0, pos) + 1, key))

print('missing keys', len(missing))
for path, line, key in missing:
    print(f'{path}:{line}  {key!r}')
raise SystemExit(1 if missing else 0)
