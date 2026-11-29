import urllib.request,json,time
from pathlib import Path
ids=[9113651645,9119802009,9125644410,9114084427,9113841825,128564818526850,9119834851]
results=[]
for id in ids:
 d={'id':id}
 try:
  with urllib.request.urlopen(f'https://economy.roblox.com/v2/assets/{id}/details',timeout=10) as r: info=json.load(r)
  d.update({k:info.get(k) for k in ['Name','AssetTypeId','Description','IsPublicDomain']});d['Creator']=info.get('Creator',{}).get('Name')
 except Exception as e:d['metadataError']=str(e)
 time.sleep(1)
 try:
  with urllib.request.urlopen(f'https://assetdelivery.roblox.com/v1/assetId/{id}',timeout=10) as r:info=json.load(r)
  d['deliveryAvailable']=bool(info.get('location'));d['deliveryError']=info.get('errors')
 except Exception as e:d['deliveryError']=str(e)
 results.append(d);print(id,d.get('Name'),d.get('IsPublicDomain'),d.get('deliveryAvailable'),d.get('deliveryError'))
 time.sleep(1)
Path('Coordination/Tools/s10-selected-audio-metadata.json').write_text(json.dumps(results,indent=2))
