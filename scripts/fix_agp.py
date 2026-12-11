import pathlib
import re

target_agp = "8.11.1"

for p in pathlib.Path("android").rglob("*.gradle*"):
    s = p.read_text(encoding="utf-8")
    s2 = re.sub(r'(com\.android\.application["\']?\s*version\s*["\'])[^"\']+', rf'\g<1>{target_agp}', s)
    s2 = re.sub(r'(com\.android\.tools\.build:gradle:)[^"\']+', rf'\g<1>{target_agp}', s2)
    s2 = re.sub(r'\b8\.5\.2\b', target_agp, s2)
    if s2 != s:
        p.write_text(s2, encoding="utf-8")
        print("Updated:", p)

for kts in pathlib.Path("android").rglob("*.gradle.kts"):
    groovy = kts.with_suffix("")
    if groovy.exists():
        kts.unlink()
        print("Removed conflicting kts:", kts)
