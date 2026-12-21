from saloon import *
import time
def player():
    for lod, out_name in [(0, 'world/car/vehicle'), (1, 'world/car/vehicle_web')]:
        c=Shop(lod=lod)
        exterior(c)
        try:
            import cockpit
        except ImportError:
            cockpit=None
        if cockpit:cockpit.interior(c)
        c.save(out_name)
def others():
    for variant,training,alt in [('fleet',True,True),('learner',True,False),('roadcar',False,False)]:
        c=Shop(lod=2)
        exterior(c,training,alt)
        from fleet import pack
        pack(c)
        c.save('world/car/'+variant)
if __name__=='__main__':
    import sys
    t=time.time()
    if '--other' not in sys.argv:player()
    if '--player' not in sys.argv:others()
    print(round(time.time()-t,2),'s')
