from pathlib import Path
import subprocess,json,time,os
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'build/evidence';OUT.mkdir(parents=True,exist_ok=True)
def run(*args,**kw):return subprocess.run(args,check=True,**kw)
def data(*args):return json.loads(subprocess.check_output(args))
devices=data('xcrun','simctl','list','devices','available','-j')['devices']
choices=[d for version,ds in devices.items() if 'iOS' in version for d in ds if d.get('isAvailable')]
phone=next((d for d in choices if d['name']=='iPhone 17 Pro Max'),None) or next(d for d in choices if 'iPhone' in d['name'] and 'Max' in d['name'])
pad=next((d for d in choices if 'iPad Pro 13-inch' in d['name']),None) or next(d for d in choices if 'iPad' in d['name'] and '13' in d['name'])
app=ROOT/'build/Derived/Build/Products/Debug-iphonesimulator/FruitySaga.app'
report=[]
for kind,device in [('iphone',phone),('ipad',pad)]:
 udid=device['udid'];subprocess.run(['xcrun','simctl','boot',udid],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
 run('xcrun','simctl','bootstatus',udid,'-b');run('xcrun','simctl','status_bar',udid,'override','--time','9:41','--dataNetwork','wifi','--wifiMode','active','--wifiBars','3','--batteryState','charged','--batteryLevel','100')
 run('xcrun','simctl','install',udid,str(app))
 for route in ['home','stage','map','orchard']:
  subprocess.run(['xcrun','simctl','terminate',udid,'com.fruitmori.matchgrow.ios'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
  run('xcrun','simctl','launch',udid,'com.fruitmori.matchgrow.ios','--capture',route)
  time.sleep(5)
  image=OUT/f'{kind}-{route}.png';run('xcrun','simctl','io',udid,'screenshot',str(image))
  report.append({'device':device['name'],'route':route,'file':image.name})
 run('xcrun','simctl','shutdown',udid)
(OUT/'native-screenshots.json').write_text(json.dumps(report,indent=2))
