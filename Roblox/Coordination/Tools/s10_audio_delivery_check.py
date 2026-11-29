import urllib.request,json
ids=[70452176150315,9119802009,9125644410,9114084427,9113841825,128564818526850,97881181065416]
for id in ids:
 try:
  req=urllib.request.Request(f'https://assetdelivery.roblox.com/v1/assetId/{id}',headers={'User-Agent':'Roblox/WinInet'})
  with urllib.request.urlopen(req,timeout=12) as r: data=json.load(r)
  print(id, 'delivery metadata available' if data.get('location') else str(data)[:140])
 except Exception as e:print(id,str(e)[:110])
