"""Author original vector-style vehicle markings and functional gauge faces."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
from math import *
from functools import lru_cache
@lru_cache(None)
def font(size,name='msyhbd.ttc'):
    return ImageFont.truetype('C:/Windows/Fonts/'+name,size)
def draw_text(d,pos,text,size,col,name='msyhbd.ttc',anchor='mm'):
    d.text(pos,text,fill=col,font=font(size,name),anchor=anchor)
def save(img,name):
    img.save(Path('world/maps')/('face_'+name+'.png'))
def plates():
    for k,t in [('exam_plate','京 · 练 0 3 学'),('street_plate','京 · 模 0 1 号')]:
        img=Image.new('RGB',(792,252),'#f4b429' if k.startswith('exam') else '#1d4382')
        d=ImageDraw.Draw(img)
        fg='#141510' if k.startswith('exam') else '#eceee7'
        d.rounded_rectangle((9,9,783,242),16,outline=fg,width=7)
        for i,x in enumerate(t.split()):
            draw_text(d,(90+i*122,117),x,129,fg)
        save(img,k)
    img=Image.new('RGB',(1024,200),'#fff8e4')
    d=ImageDraw.Draw(img)
    draw_text(d,(336,93),'考  试  车',141,'#ae272a')
    draw_text(d,(794,93),'03',169,'#a92025','arialbd.ttf')
    d.line((651,19,651,182),fill='#b84f3f',width=4)
    save(img,'exam_roof')
    for name,size,tx,fs,ff in [
        ('exam_door',(1112,162),'东 方 时 尚   ·   考 试 车',92,'msyhbd.ttc'),
        ('marque_cn',(874,105),'一 汽 - 大 众',79,'msyhbd.ttc'),
        ('marque_rear',(862,100),'JETTA    VA3',85,'arialbi.ttf')]:
        img=Image.new('RGBA',size,(0,0,0,0));d=ImageDraw.Draw(img)
        color='#b03731' if name=='exam_door' else '#42494e'
        draw_text(d,(size[0]//2,size[1]//2),tx,fs,color,ff)
        if name!='exam_door':draw_text(d,(size[0]//2-2,size[1]//2-5),tx,fs,'#a4abba',ff)
        save(img,name)
def dials():
    for tach in [True,False]:
        sz=1024
        img=Image.new('RGB',(sz,sz),'#121215')
        d=ImageDraw.Draw(img)
        for i in range(502,0,-2):
            g=round(23+15*(1-i/502)**1.6)
            d.ellipse((512-i,512-i,512+i,512+i),fill=(g,g+1,g+3))
        d.ellipse((20,20,1004,1004),outline='#717577',width=7)
        d.ellipse((43,43,981,981),outline='#38393b',width=2)
        def point(theta,r):
            t=radians(theta)
            return (512+r*cos(t),512+r*sin(t))
        n=8 if tach else 12
        for j in range(n*10+1):
            angle=135+270*j/(n*10)
            if tach and j>=60:col='#cb3028'
            else:col='#e7e9e3'
            heavy=j%10==0
            med=j%5==0
            d.line((point(angle,465),point(angle,389 if heavy else 411 if med else 435)),fill=col,width=11 if heavy else 7 if med else 3)
            if heavy:
                text=str(j//10 if tach else j*2)
                draw_text(d,point(angle,327),text,74 if tach else 68,col,'arialbd.ttf')
        draw_text(d,(512,705),'1/min ×1000' if tach else 'km/h',37,'#dfded9','arial.ttf')
        d.ellipse((450,450,574,574),fill='#1c1d20',outline='#44444a',width=4)
        save(img,'tacho' if tach else 'speed')
    for tex,specs in [('console',['FM     89.5    MHz','SCAN   1   2   3   4   5   6   MENU']),('exam_display',['      科 目 三    ·    道路驾驶','专项练习     03    |    大兴'])]:
        img=Image.new('RGB',(1024,512),'#111319' if tex=='console' else '#17293e')
        d=ImageDraw.Draw(img)
        if tex=='console':
            d.rounded_rectangle((48,39,975,298),18,outline='#353638',width=6)
            draw_text(d,(512,156),specs[0],67,'#bab9a7','consolab.ttf')
            draw_text(d,(512,425),specs[1],39,'#bdbec1','consola.ttf')
        else:
            d.rectangle((0,0,1024,112),fill='#225279')
            draw_text(d,(456,54),specs[0],48,'#bcd4de')
            draw_text(d,(502,451),specs[1],38,'#7490a6')
            for i in range(4):
                x=70+i*225
                d.rounded_rectangle((x,177,x+199,362),16,fill='#27445a')
                draw_text(d,(x+100,270),['起步','转向','变道','停车'][i],42,'#9bafbd')
        save(img,tex)
if __name__=='__main__':
    plates();dials()
