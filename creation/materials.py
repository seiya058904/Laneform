"""Fetch only CC0 maps used by Jinxing. This is an optional offline build step."""
import requests,json,hashlib,time
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
home=Path('world/maps')
def grab(pair):
    name,(asset,scale)=pair
    s=requests.Session()
    s.headers.update({'User-Agent':'JinxingDaxing/2.0 (offline driving simulator; Godot material build)'})
    def get(url):
        for i in range(3):
            try:
                r=s.get(url,timeout=35)
                r.raise_for_status()
                return r
            except requests.RequestException:
                if i==2:raise
                time.sleep(2)
    desc=get('https://api.polyhaven.com/files/'+asset).json()
    maps={'hdr':'hdri'} if name.startswith('sky') else {'color':'Diffuse','normal':'nor_gl','pbr':'arm'}
    refs={}
    for k,channel in maps.items():
        ext='hdr' if channel=='hdri' else 'jpg'
        if channel not in desc and channel=='arm':channel='Rough'
        ref=desc[channel][scale][ext]
        out=home/(name+'_'+k+'.'+ext)
        if not out.exists():
            b=get(ref['url']).content
            assert hashlib.md5(b).hexdigest()==ref['md5'],ref['url']
            out.write_bytes(b)
        assert hashlib.md5(out.read_bytes()).hexdigest()==ref['md5']
        refs[out.name]=dict(url=ref['url'],md5=ref['md5'],channel=channel)
    print(name,'verified',flush=True)
    return name,dict(source='https://polyhaven.com/a/'+asset,license='CC0',maps=refs)
if __name__=='__main__':
    selected={
        'sky':('kloofendal_overcast_puresky','2k'),
        'sky_sunny':('kloofendal_48d_partly_cloudy_puresky','2k'),
        'sky_golden':('evening_road_01_puresky','2k'),
        'road':('asphalt_02','2k'),
        'tar':('clean_asphalt','2k'),
        'cast':('concrete_wall_003','2k'),
        'path':('rectangular_paving','1k'),
        'grass':('grass_ground','2k'),
        'bark':('chinese_hackberry_bark','1k'),
        'curb':('rough_concrete','1k'),
    }
    with ThreadPoolExecutor(max_workers=3) as pool:
        source=dict(pool.map(grab,selected.items()))
    Path('creation/cc0.json').write_text(json.dumps(source,indent=2))
