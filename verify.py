import glob,cv2 as c,numpy as np,re,json
from pathlib import Path
def read(p):return Path(p).read_text(encoding='utf-8-sig')
nodes=json.loads(read('world/path.json'))['nodes']
assert all(p[0]<q[0] for p,q in zip(nodes,nodes[1:]))
a=[]
for f in sorted(glob.glob('report/view?_*.jpg')):
 im=c.imread(f)
 assert im.shape[:2]==(2160,3840),f
 a.append(c.resize(im,(242,136),interpolation=c.INTER_AREA))
assert len(a)==62
for j in range(2):
 b=a[j*31:j*31+31]+[a[j*31+30]]
 c.imwrite('report/overview%d.jpg'%j,np.vstack([np.hstack(b[i:i+4]) for i in range(0,32,4)]))
for name in re.findall(r'(?:href|src)="(.*?)"',read('report/index.html')):
 if not name.startswith('#'):assert (Path('report')/name).is_file(),name
log=read('report/dense.log')
for p in ('windows','dense','capture','export'):
 assert 'ERROR:' not in read('report/'+p+'.log')
assert '3840.0, 2160.0' in log
dist=re.findall('traveled ([0-9.]+) / ([0-9.]+)',log)
assert len(dist)==2 and all(abs(float(a)-float(b))<.5 for a,b in dist)
test=read('report/windows.log')
for token in ['finish true','straight warning 直线','indicator 变道','3s warning empty true','braked 0.0','keyboard false true']:assert token in test,token
assert 'bad transform' not in test
assert 0<float(re.search('bridge camera ([0-9.]+)',test)[1])<6.8
for name in ['Jinxing.exe','Jinxing.pck']:assert (Path('build')/name).stat().st_size>4e6
print(len(nodes),'anchors, 31 comparison sets, 62 UHD pictures, gallery links, both routes, export and control checks passed')

