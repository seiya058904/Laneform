from saloon import *
import time
def player():
    c=Shop()
    exterior(c)
    try:
        import cockpit
    except ImportError:
        cockpit=None
    if cockpit:cockpit.interior(c)
    c.save('world/car/vehicle')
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
