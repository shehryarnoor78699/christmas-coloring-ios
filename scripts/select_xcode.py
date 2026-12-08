"""Use the newest stable installed Xcode 26+; fail clearly if absent."""
from pathlib import Path
import re
import subprocess

choices = []
for path in Path('/Applications').glob('Xcode*.app'):
    if 'beta' in path.name.lower():
        continue
    result = subprocess.run([str(path/'Contents/Developer/usr/bin/xcodebuild'), '-version'], capture_output=True, text=True)
    match = re.search(r'Xcode (\d+(?:\.\d+)*)', result.stdout)
    if match:
        version = tuple(int(x) for x in match.group(1).split('.'))
        if version[0] >= 26:
            choices.append((version, path))
if not choices:
    raise SystemExit('Xcode 26+ is not installed on this runner. Select an updated macOS runner image.')
selected = max(choices, key=lambda x:x[0])[1] / 'Contents/Developer'
subprocess.run(['sudo', 'xcode-select', '--switch', str(selected)], check=True)
print('Selected', selected)
