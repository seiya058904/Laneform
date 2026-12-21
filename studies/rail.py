"""Estimate rail skew and intercepts in metre grid from linear high-contrast edges and local database."""
import cv2,numpy as np
from PIL import Image,ImageDraw,ImageFont
from xml.etree import ElementTree as ET
from pathlib import Path
def positions():
    m=ET.parse('references/map.osm')
    pts={n.get('id'):((116.2957-float(n.get('lon')))*85600,(float(n.get('lat'))-39.76166)*111030) for n in m.findall('node')}
    for w in m.findall('way'):
        tags={n.get('k'):n.get('v') for n in w.findall('tag')}
        if 'railway' not in tags:continue
        nodes=[pts[n.get('ref')] for n in w.findall('nd') if n.get('ref') in pts]
        for (x,z),(u,v) in zip(nodes,nodes[1:]):
            if z*v<=0 and not abs(z-v)<.001:
                slope=(x-u)/(z-v)
                c=x-z*slope
                if 620<c<910:
                    print(w.get('id'),tags.get('name','-'),tags.get('bridge'),round(c,1),round(slope,4))
def warp(im,k):
    x,z=np.meshgrid(np.arange(655.,875.,.2),np.arange(101.,-79.,-.2))
    return cv2.remap(im,np.float32((990.-x-k*z)*3.),np.float32((145.-z)*3.),cv2.INTER_LINEAR)
def scores(im):
    gray=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY)
    gray=cv2.Sobel(gray,cv2.CV_32F,1,0,ksize=3)
    scores=[]
    for slope in np.arange(.72,1.01,.002):
        w=warp(gray,slope)
        scores.append((np.std(w.mean(axis=0)),slope))
    k=max(scores)[1]
    print('local peak',k)
    pic=warp(im,k)
    i=Image.fromarray(pic[:,:,::-1])
    d=ImageDraw.Draw(i,'RGBA')
    f=ImageFont.truetype('arial.ttf',12)
    for a in range(660,875,5):
        x=(a-655)*5
        d.line((x,0,x,900),fill=(200,235,242,80 if a%10==0 else 32))
        if a%10==0:
            for j in (5,380,880):d.text((x,j),str(a),font=f,fill='yellow',stroke_fill='black',stroke_width=1)
    for y in range(-70,106,10):
        v=(101-y)*5
        d.line((0,v,1100,v),fill=(200,235,242,65))
        d.text((8,v),str(y),font=f,fill='white',stroke_fill='black',stroke_width=1)
    i.save('artifacts/audit/skew.jpg',quality=94)
if __name__=='__main__':
    positions()
    scores(cv2.imread('artifacts/audit/rail-source.jpg'))

