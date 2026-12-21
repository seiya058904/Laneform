"""Configure real mip chains + 3D compression for surface inputs after first editor import."""
from pathlib import Path
def settings(path):
    p=path.read_text(encoding='utf8')
    props={'mipmaps/generate':'true','detect_3d/compress_to':'0','compress/mode':'2','compress/high_quality':'true'}
    if '_normal.' in path.name:props['compress/normal_map']='1'
    if path.name.endswith('.hdr.import'):props['compress/mode']='3'
    if path.name.startswith(('sign','leaf','display','dial','face','badge')):props['compress/mode']='0'
    r='\n'.join(l.split('=')[0]+'='+props[l.split('=')[0]] if l.split('=')[0] in props else l for l in p.split('\n'))
    if r!=p:
        path.write_text(r,encoding='utf8')
        print(path.name)
if __name__=='__main__':
    for p in Path('world/maps').glob('*.import'):settings(p)

