"""Fail on known network and global input APIs. Not a runtime traffic test."""
import json, plistlib, re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
project=(root/'macos-dock-cc-v2.xcodeproj/project.pbxproj').read_text()
for catalog in (root/'Resources').glob('*.xcstrings'):
    json.loads(catalog.read_text())
info=plistlib.loads((root/'Resources/Info.plist').read_bytes())
assert info['CFBundleDisplayName']=='流光 Dock'
assert not any(k.startswith('SU') for k in info)
assert 'Sparkle' not in project and 'XCRemoteSwiftPackageReference' not in project
icons=root/'Resources/Assets.xcassets/AppIcon.appiconset'
for icon in json.loads((icons/'Contents.json').read_text())['images']:
    assert (icons/icon['filename']).exists()
pattern=re.compile(r'URLSession|URLRequest|NSURLConnection|NW(Connection|Listener|Browser)|import (Network|Sparkle|WebKit)|\bsocket\s*\(|https?://(?!www.w3.org/)|\.tapCreate|CGEventTapCreate|addGlobalMonitorForEvents|RegisterEventHotKey|FSEventStreamCreate|makeFileSystemObjectSource|tungstenedge\.app')
files=[p for folder in ['App','Platform','UI','Core'] for p in (root/folder).rglob('*') if p.suffix in {'.swift','.m','.h','.c'}]
errors=[]
for p in files:
    for n,line in enumerate(p.read_text().splitlines(),1):
        if not line.lstrip().startswith('//') and pattern.search(line):
            errors.append(f'{p}:{n}: {line.strip()}')
if errors: raise SystemExit('\n'.join(errors))
print(f'Checked {len(files)} source files, Xcode dependencies, localizations, icons and Info.plist')
