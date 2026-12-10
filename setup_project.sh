#!/usr/bin/env bash
set -euo pipefail

python3 - << 'EOF_V171'
import pathlib, re

def patch_file(path_str, replacements):
    p = pathlib.Path(path_str)
    txt = p.read_text(encoding="utf-8")
    for idx, (old, new) in enumerate(replacements):
        if old not in txt:
            raise RuntimeError(f"Patch failed on {path_str} step {idx}: anchor not found:\n{old[:200]}")
        txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")

def guard_var_statements(code, var_name):
    out = []
    i = 0
    n = len(code)
    pat = re.compile(r'\b' + re.escape(var_name) + r'\.[a-zA-Z_][a-zA-Z0-9_]*\s*\(')
    while i < n:
        m = pat.search(code, i)
        if not m:
            out.append(code[i:])
            break
        start = m.start()
        prefix = code[max(0, start - 40):start]
        if f'if ({var_name} != null)' in prefix:
            out.append(code[i:m.end()])
            i = m.end()
            continue
        depth = 0
        j = m.end() - 1
        in_str = False
        esc = False
        while j < n:
            ch = code[j]
            if in_str:
                if esc:
                    esc = False
                elif ch == '\\':
                    esc = True
                elif ch == '"':
                    in_str = False
            else:
                if ch == '"':
                    in_str = True
                elif ch == '(':
                    depth += 1
                elif ch == ')':
                    depth -= 1
                    if depth == 0:
                        j += 1
                        break
            j += 1
        k = j
        while k < n and code[k] in ' \t\r\n':
            k += 1
        if k < n and code[k] == ';':
            out.append(code[i:start])
            out.append(f'{{ if ({var_name} != null) {code[start:k+1]} }}')
            i = k + 1
        else:
            out.append(code[i:m.end()])
            i = m.end()
    return ''.join(out)

# 1. Bump version to v17.1 (versionCode 23)
patch_file("app/build.gradle", [
    ("versionCode 22", "versionCode 23"),
    ("versionName '17.0'", "versionName '17.1'")
])

# 2. Null-guard EVERY statusPill and speedBanner method call in MainActivity.java
ma_p = pathlib.Path("app/src/main/java/com/chargealarm/app/MainActivity.java")
ma_txt = ma_p.read_text(encoding="utf-8")
ma_txt = ma_txt.replace("Material You v17.0", "Material You v17.1")
ma_txt = guard_var_statements(ma_txt, "statusPill")
ma_txt = guard_var_statements(ma_txt, "speedBanner")
ma_p.write_text(ma_txt, encoding="utf-8")
print("v17.1 NPE crash fix applied cleanly!")
EOF_V171
