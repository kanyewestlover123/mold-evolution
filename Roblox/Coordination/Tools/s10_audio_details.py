import urllib.request,json,time
for id in [9113651645,9119834851,9119814101]:
 try:
  with urllib.request.urlopen(f'https://economy.roblox.com/v2/assets/{id}/details',timeout=10) as r:d=json.load(r)
  print(id,json.dumps({k:d.get(k) for k in ['Name','AssetTypeId','Description','Creator','IsPublicDomain']}))
 except Exception as e:print(id,str(e))
 time.sleep(1)
