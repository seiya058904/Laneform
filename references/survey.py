import xml.etree.ElementTree as E
r=E.parse('references/map.osm')
n={i.get('id'):(float(i.get('lon')),float(i.get('lat'))) for i in r.findall('node')}
def tags(w):return {i.get('k'):i.get('v') for i in w.findall('tag')}
def ways():
 for w in r.findall('way'):
  yield w.get('id'),tags(w),[n[i.get('ref')] for i in w.findall('nd')]
for id,t,a in ways():
 if '金星' in t.get('name','') or '东方时尚' in str(t):print(id,t.get('name'),t.get('lanes'),a[0],a[-1])
for i in r.findall('node'):
 if '东方时尚' in str(tags(i)):print(tags(i).get('name'),n[i.get('id')])
def xy(p):
 x=(116.2957-p[0])*85600;y=(p[1]-39.76166)*111030
 return round(x-.057*y),round(y+.057*x)
for id,t,a in ways():
 b=list(map(xy,a))
 if id in ['42746933','1004827845'] or ('东方时尚' in str(t) and 'building' in t):print(id,t.get('name'),b[:35])
 elif any(-300<x<2300 and -40<y<50 for x,y in b) and ('railway'in t or t.get('highway') in ['primary','secondary','tertiary','trunk','motorway']):print(id,t.get('name'),min(b,key=lambda p:abs(p[1])))
for id,t,a in ways():
 b=list(map(xy,a))
 if any(0<x<2150 and -60<y<90 for x,y in b) and 'highway'in t and '金星' not in str(t):print(id,t.get('name'),b[:2],b[-1])
