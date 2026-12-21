"""Read local OpenStreetMap snapshot. © OpenStreetMap contributors, ODbL 1.0.
Only way ids, dated tags and coordinates essential to the local model are retained.
"""
import xml.etree.ElementTree as ET
from functools import lru_cache
import numpy as np
from collections import Counter,namedtuple
Way=namedtuple('Way','id tags pts bounds date')
@lru_cache(None)
def data():
    root=ET.parse('references/map.osm')
    nodes={n.get('id'):(round((116.2957-float(n.get('lon')))*85600,3),round((float(n.get('lat'))-39.76166)*111030,3)) for n in root.iterfind('node')}
    out=[]
    for w in root.iterfind('way'):
        pts=[nodes[n.get('ref')] for n in w.iterfind('nd') if n.get('ref') in nodes]
        if len(pts)<2:continue
        tags={t.get('k'):t.get('v') for t in w.iterfind('tag')}
        if not tags:continue
        x,z=zip(*pts)
        out.append(Way(int(w.get('id')),tags,pts,(min(x),min(z),max(x),max(z)),w.get('timestamp','')[:10]))
    return out
def ways(x0=-720,z0=-1040,x1=3170,z1=1280):
    for item in data():
        l,t,r,b=item.bounds
        if l<x1 and r>x0 and t<z1 and b>z0:yield item
def inspect(key,x,z,X,Z,n=100):
    pick=[]
    for way in ways(x,z,X,Z):
        if key in way.tags:pick.append(way)
    print(len(pick),'ways:',Counter(o.tags[key] for o in pick).most_common(16))
    for o in pick[:n]:
        print(o.id,o.tags[key],o.tags.get('building:levels','-'),o.tags.get('name','-'),','.join(str(round(k)) for k in o.bounds),len(o.pts),o.date)
if __name__=='__main__':
    import sys
    if len(sys.argv)>1:inspect(sys.argv[1],*map(int,sys.argv[2:]))
    else:
        for k in ['building','railway','power','highway','waterway','natural','landuse']:inspect(k,-720,-1040,3170,1280,0)
