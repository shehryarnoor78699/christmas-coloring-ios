from pathlib import Path
import subprocess, re, json
root=Path(__file__).resolve().parents[1]
web=root/'FruitySaga/Web'
for p in web.glob('*.js'):subprocess.run(['node','--check',str(p)],check=True)
html=(web/'index.html').read_text(encoding='utf-8')
for name in re.findall(r'<script src="([^"]+)"',html):assert (web/name).is_file(),name
tests=['mechanics','five-rainbow','garden-activities','orchard','player','prism-combos','progression','rating','save-scale','recovery-journey','premium','board-input','motion-sequencing']
for name in tests:subprocess.run(['node',str(root/'Tests/Web'/f'{name}.cjs')],check=True,cwd=root)
print('All selected core and premium checks passed. Native tests run on macOS.')

assert 'com.fruitmori.matchgrow.ios' in (root/'scripts/ci_signing.py').read_text()
assert json.loads((root/'project.yml').read_text())['targets']['FruitySaga']['settings']['base']['PRODUCT_BUNDLE_IDENTIFIER']=='com.fruitmori.matchgrow.ios'
