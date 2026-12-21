"""Private visual bibliography for estimating proportions. Never export source photos."""
import json,io,concurrent.futures
from PIL import Image,ImageDraw
from pathlib import Path
import requests
def fetch(line):
    j,page,url=line
    try:
        r=requests.get(url,timeout=11)
        r.raise_for_status()
        im=Image.open(io.BytesIO(r.content))
        im.thumbnail((610,366))
        return (j,im)
    except Exception as e:
        print(str(e)[:91]);return j,None
if __name__=='__main__':
    links=json.loads(Path('studies/vehicle-links.json').read_text())
    links=[r for r in links if r[0]>=20]
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        pics=[(j,im) for j,im in pool.map(fetch,links) if im]
    p=Image.new('RGB',(1220,366*((len(pics)+1)//2)))
    d=ImageDraw.Draw(p)
    for i,(j,im) in enumerate(pics):
        x,y=i%2*610,i//2*366
        p.paste(im,(x,y));d.text((x,y+15),str(j),fill='white',stroke_width=3,stroke_fill='black')
    p.save('artifacts/audit/ortho.jpg',quality=94)
