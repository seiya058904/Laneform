"""Private on-screen review of public building photos. No source pictures in the application."""
import requests,io,contextlib,concurrent.futures,json
from PIL import Image,ImageDraw
links=json.load(open('studies/school-links.json',encoding='utf-8-sig'))
def fetch(i):
    with contextlib.suppress(Exception):
        r=requests.get(links[i][1],timeout=10)
        r.raise_for_status()
        im=Image.open(io.BytesIO(r.content)).convert('RGB')
        im.thumbnail((383,217))
        return i,im
    return i,None
def take(ids,cols,name):
    atlas=Image.new('RGB',(cols*384,218*((len(ids)+cols-1)//cols)),(33,37,43))
    draw=ImageDraw.Draw(atlas)
    with concurrent.futures.ThreadPoolExecutor(4) as ex:
        for n,(i,im) in enumerate(ex.map(fetch,ids)):
            xy=(n%cols*384,n//cols*218)
            if im is not None:atlas.paste(im,xy)
            draw.text(xy,str(i),fill='white',stroke_width=2,stroke_fill='black')
    atlas.save('artifacts/audit/'+name+'.jpg',quality=92)
if __name__=='__main__':take([1,2,3,4,5,6,7,8,9,10,11,15,16,19,21],3,'campusphotos')
