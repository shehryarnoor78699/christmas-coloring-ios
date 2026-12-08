"""GitHub macOS runner only. Reads signing secrets without printing credentials."""
from pathlib import Path
import base64
import json
import os
import plistlib
import re
import secrets
import shutil
import subprocess
import sys

def run(*args, capture=False):
    return subprocess.run(args, check=True, stdout=subprocess.PIPE if capture else subprocess.DEVNULL, stderr=subprocess.DEVNULL).stdout

def main():
    if sys.platform != 'darwin' or os.environ.get('GITHUB_ACTIONS') != 'true':
        raise SystemExit('This signing helper only runs on the GitHub macOS runner.')
    temp = Path(os.environ['RUNNER_TEMP']) / 'fruity-saga-signing'
    chain = temp / 'fruity-saga.keychain-db'
    if '--cleanup' in sys.argv:
        if chain.exists(): run('security','delete-keychain',str(chain))
        profile_marker = temp / 'installed-profile.txt'
        if profile_marker.exists(): Path(profile_marker.read_text()).unlink(missing_ok=True)
        api_marker = temp / 'installed-api-key.txt'
        if api_marker.exists(): Path(api_marker.read_text()).unlink(missing_ok=True)
        if temp.exists(): shutil.rmtree(temp)
        return
    names=['BUILD_CERTIFICATE_BASE64','P12_PASSWORD','BUILD_PROVISION_PROFILE_BASE64','ASC_KEY_P8_BASE64','ASC_KEY_ID','ASC_ISSUER_ID','TEAM_ID']
    if any(not os.environ.get(name) for name in names): raise SystemExit('Required signing secrets or Apple Team ID are missing.')
    if not re.fullmatch(r'[A-Z0-9]{10}',os.environ['TEAM_ID']) or not re.fullmatch(r'[A-Z0-9]{10}',os.environ['ASC_KEY_ID']): raise SystemExit('Invalid Apple signing identifier.')
    temp.mkdir(parents=True, exist_ok=True)
    certificate=temp/'certificate.p12'; profile=temp/'profile.mobileprovision'
    certificate.write_bytes(base64.b64decode(os.environ['BUILD_CERTIFICATE_BASE64'],validate=True))
    profile.write_bytes(base64.b64decode(os.environ['BUILD_PROVISION_PROFILE_BASE64'],validate=True))
    decoded=plistlib.loads(run('security','cms','-D','-i',str(profile),capture=True))
    team=os.environ['TEAM_ID']; bundle='com.fruitmori.matchgrow.ios'
    if decoded.get('TeamIdentifier')!=[team] or decoded['Entitlements'].get('application-identifier')!=team+'.'+bundle: raise SystemExit('Provisioning profile does not match the Apple Team and bundle ID.')
    uuid=decoded['UUID']
    if not re.fullmatch(r'[A-Fa-f0-9-]{36}',uuid): raise SystemExit('Invalid profile UUID.')
    destination=Path.home()/'Library/Developer/Xcode/UserData/Provisioning Profiles'/f'{uuid}.mobileprovision'
    destination.parent.mkdir(parents=True,exist_ok=True); shutil.copyfile(profile,destination)
    (temp/'installed-profile.txt').write_text(str(destination))
    password=secrets.token_urlsafe(32)
    run('security','create-keychain','-p',password,str(chain)); run('security','set-keychain-settings','-lut','21600',str(chain))
    run('security','unlock-keychain','-p',password,str(chain))
    run('security','import',str(certificate),'-P',os.environ['P12_PASSWORD'],'-A','-t','cert','-f','pkcs12','-k',str(chain))
    run('security','set-key-partition-list','-S','apple-tool:,apple:','-k',password,str(chain))
    run('security','list-keychains','-d','user','-s',str(chain))
    api=Path.home()/'.appstoreconnect/private_keys'/('AuthKey_'+os.environ['ASC_KEY_ID']+'.p8')
    api.parent.mkdir(parents=True,exist_ok=True); api.write_bytes(base64.b64decode(os.environ['ASC_KEY_P8_BASE64'],validate=True)); api.chmod(0o600)
    (temp/'installed-api-key.txt').write_text(str(api))
    with open(os.environ['GITHUB_ENV'],'a',encoding='utf-8') as env: env.write('PROFILE_UUID='+uuid+'\n')
    project=Path('project.yml'); spec=json.loads(project.read_text(encoding='utf-8'))
    spec['targets']['FruitySaga']['settings']['base'].update({'DEVELOPMENT_TEAM':team,'CODE_SIGN_STYLE':'Manual','CODE_SIGN_IDENTITY':'Apple Distribution','PROVISIONING_PROFILE_SPECIFIER':uuid})
    project.write_text(json.dumps(spec,indent=2),encoding='utf-8')
    build=Path('build'); build.mkdir(exist_ok=True)
    (build/'ExportOptions.plist').write_bytes(plistlib.dumps({'method':'app-store-connect','destination':'export','teamID':team,'signingStyle':'manual','signingCertificate':'Apple Distribution','provisioningProfiles':{bundle:uuid},'uploadSymbols':True}))
    print('Signing prepared in the ephemeral runner keychain; credentials are not logged.')

if __name__=='__main__': main()
