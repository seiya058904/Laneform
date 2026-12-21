"""Replay both packages with the same Godot player and measure process counters."""
import os, sys, time, json, re, statistics, argparse, subprocess as sp
from pathlib import Path
import psutil, win32pdh as pdh, numpy as np
ROOT=Path(__file__).resolve().parents[1]
ENGINE=Path(os.environ.get('GODOT4',r'D:\tools\godot\4.7.2\Godot_v4.7.2-stable_win64.exe'))
def counters(pid):
    q=pdh.OpenQuery()
    instances=pdh.EnumObjectItems(None,None,'GPU Process Memory',pdh.PERF_DETAIL_WIZARD)[1]
    paths=[]
    for n in set(instances):
        if n.startswith('pid_%d_'%pid):
            paths.append(pdh.AddCounter(q,pdh.MakeCounterPath((None,'GPU Process Memory',n,None,-1,'Dedicated Usage'))))
    if paths:return q,paths
    pdh.CloseQuery(q)
def launch(pck,out,script,extra=(),resolution="1280x720",timeout=900):
    out.mkdir(parents=True,exist_ok=True)
    log=out/'engine.log'
    opt=sp.STARTUPINFO()
    opt.dwFlags=sp.STARTF_USESHOWWINDOW
    opt.wShowWindow=0
    cmd=[ENGINE,'--main-pack',pck,'--resolution',resolution,'--log-file',log,'--script',ROOT/'lab'/script,'--',out,*map(str,extra)]
    start=time.monotonic()
    proc=psutil.Popen(cmd,cwd=ROOT,startupinfo=opt)
    rows=[]; handle=None; ready=None
    while proc.poll() is None:
        t=time.monotonic()-start
        if t>timeout:
            proc.terminate()
            raise TimeoutError(cmd)
        if ready is None and log.exists() and 'READY ' in log.read_text('utf-8',errors='replace'):ready=t
        try:
            if handle is None and t>1: handle=counters(proc.pid)
            mem=proc.memory_info().rss
            gpu=0
            if handle:
                pdh.CollectQueryData(handle[0])
                gpu=sum(pdh.GetFormattedCounterValue(h,pdh.PDH_FMT_LARGE)[1] for h in handle[1])
            rows.append([round(t,3),mem,gpu])
        except (pdh.error,psutil.NoSuchProcess):pass
        time.sleep(.12)
    if handle:pdh.CloseQuery(handle[0])
    (out/'memory.json').write_text(json.dumps(rows))
    msg=log.read_text('utf-8',errors='replace')
    print(msg[-1500:],flush=True)
    if proc.returncode or 'ERROR:' in msg:raise RuntimeError(proc.returncode)
    return dict(ready_s=ready,max_rss_MB=max((r[1] for r in rows),default=0)/1048576,max_dedicated_MB=max((r[2] for r in rows),default=0)/1048576)
def summary(out,system):
    for m,rows in json.loads((out/'frames.json').read_text()).items():
        a=np.array(rows)
        dt=a[:,1]/1000
        p=np.percentile(dt,[50,95,99,99.9])
        low=1000/np.mean(sorted(dt,reverse=True)[:int(np.ceil(len(dt)/100))])
        system[m]=dict(n=len(dt),fps=1000/dt.mean(),low1=low,median=p[0],p95=p[1],p99=p[2],p999=p[3],worst=dt.max(),over16=int((dt>16.667).sum()),over33=int((dt>33.333).sum()),gpu95=np.percentile(a[:,2],95),vram_alloc_MB=a[:,3].max()/2**20,draws_p95=np.percentile(a[:,4],95),primitives_p95=np.percentile(a[:,5],95))
    text=json.dumps(system,indent=2)
    (out/'summary.json').write_text(text)
    print(text)
if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('pack')
    ap.add_argument('dir')
    ap.add_argument('--script',default='match.gd')
    ap.add_argument('--params',nargs='*',default=['1'])
    ap.add_argument('--size',default='1280x720')
    args=ap.parse_args()
    out=ROOT/args.dir
    s=launch(ROOT/args.pack,out,args.script,args.params,args.size)
    if args.script=='match.gd':summary(out,s)
