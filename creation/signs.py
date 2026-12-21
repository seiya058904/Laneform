"""Original sign graphics. Symbols and approximate legible copy only, no real plate numbers."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
from instruments import draw_text,font
import math
WHITE='#f0efdf';BLUE='#155c99';RED='#bf211e';DARK='#27282b';GOLD='#e5ad2b'
def put(img,key):
    img.save('world/maps/sign_'+key+'.png')
def blue(width,height,fill=BLUE):
    img=Image.new('RGB',(width,height),fill); d=ImageDraw.Draw(img)
    margin=int(min(width,height)*.04)
    d.rounded_rectangle((margin,margin,width-margin,height-margin),int(margin*1.1),outline=WHITE,width=max(3,margin//3))
    return img,d
def info(key,lines,w=752,h=512,pad=55):
    img,d=blue(w,h)
    size=min(int((w-2*pad)/max(map(len,lines))),int((h-2*pad)/len(lines)*.86))
    for i,line in enumerate(lines):draw_text(d,(w/2,pad+(i+.44)*(h-2*pad)/len(lines)),line,size,WHITE)
    put(img,key)
def mascot():
    # Scaled academic lettering, no copy of the driving school logo.
    img=Image.new('RGBA',(3072,192));d=ImageDraw.Draw(img)
    for i,t in enumerate('东方时尚驾驶学校'):
        x=190+i*384
        draw_text(d,(x+4,96),t,145,'#37322b')
        draw_text(d,(x,90),t,145,'#c6a76c')
    put(img,'schoolname')
    img=Image.new('RGBA',(2048,230));d=ImageDraw.Draw(img)
    draw_text(d,(1024,101),'东方时尚',212,'#27689d')
    put(img,'headquarters')
def arrow(d,x,y,size,branch=False):
    w=size/2
    d.polygon([(x-w,y+size*.65),(x,y-size*.15),(x+w,y+size*.65),(x+w*.24,y+size*.54),(x+w*.24,y+size*1.65),(x-w*.24,y+size*1.65),(x-w*.24,y+size*.54)],fill=WHITE)
def traffic():
    for num in [30,60]:
        im=Image.new('RGBA',(512,512));d=ImageDraw.Draw(im)
        d.ellipse((4,4,508,508),fill=RED)
        d.ellipse((49,49,463,463),fill=WHITE)
        draw_text(d,(256,244),str(num),265,DARK,'arialbd.ttf')
        put(im,str(num))
    im=Image.new('RGBA',(512,512));d=ImageDraw.Draw(im)
    d.ellipse((3,3,509,509),fill=BLUE,outline=WHITE,width=11)
    d.line((203,444,203,232),fill=WHITE,width=68)
    d.arc((171,151,329,311),180,270,fill=WHITE,width=68)
    d.polygon([(248,151),(313,151),(313,81),(455,184),(313,291),(313,219),(248,219)],fill=WHITE)
    put(im,'right')
    im=Image.new('RGBA',(512,455));d=ImageDraw.Draw(im)
    d.polygon([(0,0),(512,0),(256,453)],fill=RED)
    d.polygon([(73,42),(439,42),(256,359)],fill=WHITE)
    draw_text(d,(256,143),'让',141,DARK);put(im,'yield')
    def man(d,u,v,r,col):
        d.ellipse((u-17*r,v,u+17*r,v+34*r),fill=col)
        for pts,w in [([(0,48),(-22,104)],26),([(-18,98),(-43,154),(-68,178)],16),([(-21,100),(10,132),(29,182)],17),([(-3,58),(-31,63),(-63,97)],13),([(1,57),(12,94),(51,126)],14)]:
            d.line([(u+x*r,v+y*r) for x,y in pts],fill=col,width=round(w*r),joint='curve')
    im,d=blue(512,512)
    d.polygon([(256,47),(470,439),(42,439)],fill=WHITE)
    for i in range(5):
        u=101+67*i
        d.polygon([(u,399),(u+29,399),(u+50,366),(u+23,366)],fill=DARK)
    man(d,264,161,1.1,DARK);put(im,'walk')
    im=Image.new('RGBA',(512,455));d=ImageDraw.Draw(im)
    d.polygon([(256,0),(0,452),(511,452)],fill=DARK)
    d.polygon([(256,51),(40,428),(471,428)],fill='#f0b827')
    man(d,221,171,1.16,DARK);man(d,320,227,.883,DARK)
    put(im,'pupil')
    im=Image.new('RGB',(768,267),WHITE);d=ImageDraw.Draw(im)
    d.rectangle((5,5,763,262),outline=DARK,width=9)
    draw_text(d,(384,122),'前方学校',159,DARK,'simhei.ttf');put(im,'ahead')
    im,d=blue(768,546)
    d.rounded_rectangle((116,73,649,274),16,fill=WHITE)
    for x in range(157,621,83):d.rectangle((x,101,x+69,167),fill=BLUE)
    for x in [213,554]:d.ellipse((x-40,241,x+40,321),fill=WHITE,outline=BLUE,width=9)
    draw_text(d,(384,385),'公共汽车站',96,WHITE)
    put(im,'bus')
    im,d=blue(512,477)
    d.rounded_rectangle((84,71,428,319),15,fill=WHITE)
    d.ellipse((196,111,362,277),fill=BLUE)
    d.ellipse((222,137,336,251),fill=WHITE)
    d.rectangle((100,119,172,153),fill=BLUE)
    draw_text(d,(256,378),'交通监控',87,WHITE)
    put(im,'cam')
    im,d=blue(464,938)
    for j,ch in enumerate('考试路段'):
        draw_text(d,(140,117+165*j),ch,116,WHITE)
    arrow(d,308,217,156)
    d.line((32,738,430,738),fill=WHITE,width=9)
    draw_text(d,(231,823),'前方',91,WHITE)
    put(im,'notice')
    im,d=blue(652,498)
    for j in [-1,1]:
        x=326+j*136
        d.ellipse((x-106,73,x+106,285),fill='#f1ede2',outline=RED,width=18)
        d.line((x-71,110,x+71,251),fill=RED,width=18)
        draw_text(d,(x,171),'P' if j<0 else '鸣',96,DARK,'arialbd.ttf' if j<0 else 'msyhbd.ttc')
    draw_text(d,(326,363),'考试路段',85,WHITE)
    put(im,'stop')
    info('trial',['考试路段','注意安全'])
    info('straight',['直线行驶','考试路段','起 点'],558,868,68)
    info('direction',['〈 出口 〉'],1052,338,42)
    info('avoid',['注意行人'],912,328,50)
    info('jx',['金星西路'],821,266,35)
    info('turn',['靠右行驶'],884,344,43)
    im,d=blue(1552,1072)
    draw_text(d,(775,127),'芦  求  路',124,WHITE)
    draw_text(d,(775,236),'LUQIU   LU',62,WHITE,'arialbd.ttf')
    d.line((160,306,1392,306),fill=WHITE,width=10)
    for x in [344,1204]:
        draw_text(d,(x,487),'芦求路',106,WHITE)
        draw_text(d,(x,593),'LUQIU LU',53,WHITE,'arialbd.ttf')
    d.line((776,953,776,677),fill=WHITE,width=52)
    d.line((268,687,1284,687),fill=WHITE,width=55)
    for x,direction in [(245,-1),(1306,1)]:d.polygon([(x,687),(x-direction*120,597),(x-direction*120,777)],fill=WHITE)
    draw_text(d,(464,903),'金星西路',96,WHITE)
    put(im,'luqiu')
def east():
    im=Image.new('RGBA',(512,1536));d=ImageDraw.Draw(im)
    d.arc((23,496,487,1010),7,183,fill='#e8b532',width=68)
    for i,ch in enumerate('东方时尚'):
        draw_text(d,(259,202+i*371),ch,322,'#173a7e')
    put(im,'gate')
    for tag,text in [('office','报名中心'),('coach','东 方 时 尚 驾 驶 学 校'),('wait','备考大厅'),('station','校  内  班  车')]:
        im=Image.new('RGBA',(1536,203));d=ImageDraw.Draw(im)
        d.text((772,107),text,font=font(167),anchor='mm',fill='#40382c')
        d.text((768,102),text,font=font(167),anchor='mm',fill='#edc763')
        put(im,'gate_'+tag)
if __name__=='__main__':
    mascot();traffic();east()
