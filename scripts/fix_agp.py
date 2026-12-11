import pathlib
import re

for p in pathlib.Path("android").rglob("*.gradle*"):
    s = p.read_text(encoding="utf-8")
    s2 = re.sub(r'(com\.android\.application["\']?\s*version\s*["\'])[^"\']+', r'\g<1>8.5.2', s)
    s2 = re.sub(r'(com\.android\.tools\.build:gradle:)[^"\']+', r'\g<1>8.5.2', s2)
    if s2 != s:
        p.write_text(s2, encoding="utf-8")
        print("Updated:", p)
