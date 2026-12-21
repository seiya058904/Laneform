"""Contact sheets for the private visual audit. Does not modify original captures."""
from PIL import Image,ImageDraw
from pathlib import Path
import sys,math
def sheet(paths,dest,size=620,cols=2):
    h=round(size*9/16)
    out=Image.new('RGB',(size*cols,h*math.ceil(len(paths)/cols)))
    draw=ImageDraw.Draw(out)
    for i,p in enumerate(paths):
        xy=(i%cols*size,i//cols*h)
        with Image.open(p) as im:
            im=im.convert('RGB').resize((size,h),Image.Resampling.LANCZOS)
            out.paste(im,xy)
        draw.text((xy[0]+4,xy[1]+5),p.stem,stroke_width=2,stroke_fill='black')
    out.save(dest,quality=93)
if __name__=='__main__':
    d=Path(sys.argv[1])
    sheet(sorted(d.glob(sys.argv[2])),d/'sheet.jpg',*[int(x) for x in sys.argv[3:]])
