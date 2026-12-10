#!/usr/bin/env python3
"""String Catalog 覆盖率门禁。

UI 里每一处 `String(localized: "...")` 都必须在对应 target 的 Localizable.xcstrings
里有键，否则英文环境会原样显示中文。插值的键要把 `(expr)` 换成格式说明符，
说明符种类（%lld/%lf/%@）由插值表达式类型决定，没法从源码静态判定——
所以这里穷举组合去匹配，只要有一种组合命中即视为有键。

用法：python3 scripts/check-localization-keys.py   （退出码 1 表示有缺键）
"""
import re
import glob
import json

han = re.compile(r'[\u4e00-\u9fff]')

def key_of(lit):
    exprs, i, depth, start = [], 0, 0, None
    while i < len(lit) - 1:
        if lit[i] == '\\' and lit[i+1] == '(':
            depth, start, j = 1, i + 2, i + 2
            while j < len(lit) and depth:
                if lit[j] == '(': depth += 1
                elif lit[j] == ')': depth -= 1
                j += 1
            exprs.append(lit[start:j-1]); i = j; continue
        i += 1
    key = lit
    for e in reversed(exprs):
        idx = key.rfind('\\(' + e + ')')
        if idx < 0: continue
        key = key[:idx] + '%@' + key[idx + len(e) + 3:]
    return key

catalogs = {
    'DongKe': json.load(open('DongKe/Resources/Localizable.xcstrings'))['strings'],
    'DongKeWatch': json.load(open('DongKeWatch/Resources/Localizable.xcstrings'))['strings'],
}
KNOWN_PARAM = ('%\u200b',)
missing = []
for f, cat in (('DongKe', catalogs['DongKe']), ('DongKeWatch', catalogs['DongKeWatch'])):
    files = glob.glob(f + '/**/*.swift', recursive=True)
    for path in files:
        if 'Tests' in path or path.endswith('AppLanguage.swift'):
            continue
        s = open(path).read()
        for m in re.finditer(r'String\(localized: "((?:[^"\\]|\\.)*)"\)', s):
            lit = m.group(1)
            if not han.search(lit):
                continue
            k = key_of(lit)
            # 插值键的说明符可能是 %lld/%lf，逐个试
            variants = {k}
            slots = k.count('%@')
            for combo in range(3 ** slots):
                specs, c = [], combo
                for _ in range(slots):
                    specs.append(('%lld', '%lf', '%@')[c % 3])
                    c //= 3
                parts = k.split('%@')
                v = parts[0]
                for i, spec in enumerate(specs):
                    v += spec + parts[i + 1]
                variants.add(v)
            if not any(v in cat for v in variants):
                missing.append((path, s.count('\n', 0, m.start()) + 1, k))

print('missing keys', len(missing))
for p, line, k in missing:
    print(f'{p}:{line}  {k!r}')
raise SystemExit(1 if missing else 0)
