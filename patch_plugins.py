from pathlib import Path
import re
root = Path('packages/built_in_kotlin_patches')
modified = []
for path in root.rglob('build.gradle*'):
    text = path.read_text(encoding='utf-8')
    orig = text
    if path.suffix == '.kts':
        text = re.sub(r'(?ms)^buildscript\s*\{.*?org\.jetbrains\.kotlin:kotlin-gradle-plugin.*?\n\}', '', text)
        text = re.sub(r'^\s*id\("kotlin-android"\)\s*\n', '', text, flags=re.M)
        text = re.sub(r'^\s*apply\(plugin = "org\.jetbrains\.kotlin\.android"\)\s*\n', '', text, flags=re.M)
        text = re.sub(r'(?ms)^\s*if\s*\(agpMajor < 9\)\s*\{.*?apply plugin: \'kotlin-android\'.*?\n\s*\}', '', text)
        text = re.sub(r'^\s*plugins\s*\{\s*\n(\s*)\}', 'plugins {\n}', text, flags=re.M)
    else:
        text = re.sub(r'^\s*classpath\s+["\']org\.jetbrains\.kotlin:kotlin-gradle-plugin.*?\n', '', text, flags=re.M)
        text = re.sub(r'^\s*apply plugin:\s*\'kotlin-android\'\s*\n', '', text, flags=re.M)
        text = re.sub(r'(?ms)^\s*def agpMajor = .*?\n.*?if \(agpMajor < 9\) \{.*?apply plugin: \'kotlin-android\'.*?\n\s*\}', '', text)
        text = re.sub(r'(?ms)^\s*dependencies \{\s*\n\s*\}', '', text)
    if text != orig:
        path.write_text(text, encoding='utf-8')
        modified.append(str(path))
print('modified', len(modified))
for p in modified:
    print(p)
