"""Builder. Run from repository root, Python 3.12."""
import time
import grade,street,land,rail,course,fleet,campus,furniture,green,precincts
from mesh import Atlas
def main():
    start=time.perf_counter()
    grade.save()
    course.write()
    s=Atlas()
    for fn in (street.roads,land.terrain,rail.rail,campus.campus,precincts.precincts,furniture.fixtures,green.plant,fleet.parked):
        fn(s)
        print(fn.__name__, round(time.perf_counter()-start,2),flush=True)
    s.save()
    import sys
    if '--bake' in sys.argv:
        from skylight import bake
        bake(s)
if __name__=='__main__':main()
