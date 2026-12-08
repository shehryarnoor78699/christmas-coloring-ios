import os,subprocess,sys
from pathlib import Path
import ci_signing
if not os.environ.get('BUILD_PROVISION_PROFILE_BASE64'):
 profile=Path('signing/Fruity-Saga-AppStore.mobileprovision')
 if not profile.exists():raise SystemExit('Game-specific distribution profile is missing; no profile from another app will be reused.')
 import base64
 os.environ['BUILD_PROVISION_PROFILE_BASE64']=base64.b64encode(profile.read_bytes()).decode()
try:
 ci_signing.main()
 subprocess.run(['xcodegen','generate','--spec','project.yml'],check=True)
 subprocess.run(['xcodebuild','-project','FruitySaga.xcodeproj','-scheme','FruitySaga','-configuration','Release','-destination','generic/platform=iOS','-archivePath','build/FruitySaga.xcarchive','CURRENT_PROJECT_VERSION='+os.environ['GITHUB_RUN_NUMBER'],'archive'],check=True)
 subprocess.run(['xcodebuild','-exportArchive','-archivePath','build/FruitySaga.xcarchive','-exportOptionsPlist','build/ExportOptions.plist','-exportPath','build/export'],check=True)
 files=list(Path('build/export').glob('*.ipa'))
 if len(files)!=1:raise SystemExit('Expected exactly one signed game IPA')
 subprocess.run(['xcrun','altool','--upload-app','--type','ios','-f',str(files[0]),'--apiKey',os.environ['ASC_KEY_ID'],'--apiIssuer',os.environ['ASC_ISSUER_ID']],check=True)
finally:
 sys.argv=['ci_signing.py','--cleanup'];ci_signing.main()
