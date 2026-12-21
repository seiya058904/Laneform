from pathlib import Path as P
import json,csv,re
from PIL import Image
def put(path,s): P(path).write_text(s,encoding="utf-8-sig")
controls="""金星路 · 北京大兴 | JINXING 02
将 Jinxing.exe 与 Jinxing.pck 放在同一目录，双击 EXE，默认自动示范。
V 切换驾驶席与跟车，按住鼠标右键环视，滚轮调距离，Q / E 左右看，M 俯视。
W 油门并接管，F 自由驾驶，S 制动，A / D 转向，手动时空格急刹。停稳后 X 切换前进与倒车，按 W 起步。
P 从起点练习，G 恢复示范，自动时空格暂停或继续，T 切换速度。R 重回检查点，[ 和 ] 前后跳段。
Z / C 左右转向灯，再按关闭。B 车灯，L 循环三档画质，H 隐藏界面，F11 全屏，Alt+F4 退出。
练习仅供熟悉环境，不能替代现场教学。地理底图 © OpenStreetMap contributors，ODbL https://www.openstreetmap.org/copyright
环境材质与天空含 Poly Haven CC0 资源 https://polyhaven.com/license 。详见 creation/cc0.json。引擎许可见 Godot-LICENSE.txt。
"""
put("使用说明.md",controls.replace("\n","\n\n"))
put("build/操作与来源.txt",controls)
page="""<!doctype html><html lang=zh-CN><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>金星路 · 实景对照</title>
<style>body{margin:0 auto;padding:4vw;max-width:1800px;background:#101a20;color:#e5eae9;font:16px/1.7 system-ui}h1{font-size:clamp(32px,5vw,82px);margin:0;letter-spacing:.03em}b,a{color:#8cdcca;text-decoration:none}section{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}img,video{width:100%;display:block;margin:6px 0 14px}article{border-top:1px solid #304348;margin:28px 0;padding-top:14px}aside{display:grid;grid-template-columns:1fr 1fr;gap:15px}small{color:#afbfca}@media(max-width:760px){section,aside{grid-template-columns:1fr}}</style>
<b>BEIJING　/　DAXING　　 02　·　2.605 KM</b><h1>金星路沿线实景对照</h1>
<p>东方时尚大兴总校　/　<a href="../报告.md">总报告</a>　 ·　 <a href="../使用说明.md">操作说明</a>　 ·　 <a href="#route">31 组对照 ↓</a></p>
<aside><div>驾驶席<video controls preload=metadata src="cockpit.mp4"></video></div><div>跟车<video controls preload=metadata src="follow.mp4"></video></div></aside>
<small>正式资源包运行采集，物理 120 Hz，每秒取 6 帧，24 fps 四倍速无声播放。视频 720p，点击下方游戏图片查看原始 4K。</small>
<h2>车身与沿线空间</h2><section>"""
def photo(f,l):
 p=P("report")/f
 assert p.exists(),p
 if f.startswith("gallery"): assert Image.open(p).size==(3840,2160)
 return f'<a href="{f}"><small>{l}</small><img loading=lazy src="{f}" alt="{l}"></a>'
for i,p in enumerate(sorted(P('report/gallery').glob("extra*.jpg"))):page+=photo("gallery/"+p.name,f"{i+1:02}　空间观察")
page+='</section><h2 id=route>教学视频时间索引</h2>按教学事件和道路位置近似匹配。视频有停帧，驾驶员眼位、视场及行驶速度存在差异。第三列下方为跟车对比。'
frames=sorted(P('report/gallery').glob('v2_0_*.jpg'))
assert len(frames)==31
for p in frames:
 t=p.stem[-3:]
 page+=f'<article><b>{int(t)//60:02}:{int(t)%60:02}</b><section>'+photo('../evidence/'+t+'.jpg','教学视频')+photo('../baseline/report/view0_'+t+'.jpg','上一版 · 驾驶席')+photo('gallery/'+p.name,'本版 · 驾驶席')+'<div></div>'+photo('../baseline/report/view1_'+t+'.jpg','上一版 · 跟车')+photo('gallery/v2_1_'+t+'.jpg','本版 · 跟车')+'</section></article>'
put('report/index.html',page+'</html>')
for i in range(2):
 rows=list(csv.DictReader(open(f'artifacts/film/camera{i}.csv')))
 print(len(rows),max(abs(float(r['error'])) for r in rows),sum(bool(r['hit']) for r in rows),rows[-1]['at'])
for f in (30,60,120):
 log=P(f'artifacts/suite{f}/engine.log').read_text().split('HZ ')[-1]
 if f==30:first=log
 print(f,log==first)

