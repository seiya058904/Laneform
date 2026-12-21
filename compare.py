import cv2 as c,glob,numpy as np
a=[]
for p in sorted(glob.glob('report/[0-9][0-9][0-9].jpg')):
 t=p[-7:-4];r=c.imread('evidence/'+t+'.jpg')
 f=c.resize(c.imread(p),(636,358))
 c.putText(f,t,(12,35),0,1,(0,255,255),2)
 a.append(np.hstack([r,f]))
for j in range(0,len(a),6):c.imwrite('report/pair%d.jpg'%j,np.vstack(a[j:j+6]))
c.imwrite('report/grid.jpg',np.vstack([np.hstack([c.resize(i[:,636:],(340,191)) for i in a[j:j+3]]) for j in range(0,30,3)]))
import json
nodes=json.load(open('world/path.json',encoding='utf8'))['nodes']
T,X,Z,A,S=zip(*nodes)
with open('report/index.html','w',encoding='utf8') as f:
 print("""<!doctype html><html lang=zh-CN><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>金星西路 · 影像核对</title>
<style>body{background:#101619;color:#eef1e8;font:16px/1.6 'Microsoft YaHei',sans-serif;margin:3vw}h1{font-size:clamp(28px,4vw,64px);margin:0}header,section{padding:1.6em 0;border-bottom:1px solid #435157}a,b{color:#98dac5}article{display:grid;grid-template-columns:repeat(2,1fr);gap:10px}img{width:100%;display:block}span{color:#acb9be;font-size:14px}nav{display:flex;gap:20px;flex-wrap:wrap}h2{font-size:21px}figure{margin:0}figcaption{font-size:14px;color:#aab9bf;padding:.35em 0}@media(max-width:760px){article{grid-template-columns:1fr}}</style>
<header><b>北京 · 大兴　 /　 31 组空间对照</b><h1>从综合楼到芦求路</h1>
<p>上排为录屏与无遮挡虚拟视野，下排为两次独立驾驶在相近位置的实测画面。点击图片可看原图。位置按时间锚点插值，驾驶测试按道路位置配对，速度与交通不要求同步。视频拍摄于车内后方，座舱相机在左前驾驶位。</p>
<nav><a href="points.csv">坐标表</a><a href="flow.csv">光流索引</a><a href="dense.log">运行记录</a><a href="#t120">校内</a><a href="#t175">汇入</a><a href="#t232">下穿</a><a href="#t268">过街</a><a href="#t327">直线</a><a href="#t363">掉头</a><a href="#t398">靠边</a></nav><p><a href="overlay.jpg"><img src="overlay.jpg"></a></p><span>底图 Esri World Imagery · 路网与建筑 © OpenStreetMap contributors · 仅作本地核对 · <a href="sky.jpg">查看高处环视</a></span></header>""",file=f)
 for p in sorted(glob.glob('report/[0-9][0-9][0-9].jpg')):
  t=int(p[-7:-4]);a0=min(nodes,key=lambda a:abs(a[0]-t))
  print(f'<section id=t{t}><h2><b>{t//60:02}:{t%60:02}</b>　{a0[4]}附近　<span>西 {np.interp(t,T,X):.0f} m　北 {np.interp(t,T,Z):.0f} m</span></h2><article>',file=f)
  for label,path in [('教学视频','../evidence/'),('无遮挡视野',''),('驾驶位','view0_'),('跟随镜头','view1_')]:
   src=path+'%03d.jpg'%t
   print(f'<figure><a href="{src}"><img loading=lazy src="{src}"></a><figcaption>{label}</figcaption></figure>',file=f)
  print('</article></section>',file=f)
 print('</html>',file=f)


