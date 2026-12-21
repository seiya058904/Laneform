"""Local JPEG stream from the actual release player, 6 samples/s presented at 24 fps."""
import subprocess as sp, socket,sys, pathlib
P=pathlib.Path.cwd()
dst=P/'artifacts/film'
dst.mkdir(exist_ok=True)
def film(m):
 with socket.socket() as server:
  server.bind(('127.0.0.1',0))
  server.listen(1)
  server.settimeout(20)
  game=sp.Popen([r'D:\tools\godot\4.7.2\Godot_v4.7.2-stable_win64.exe','--main-pack',P/'build/Jinxing.pck','--fixed-fps','6','--disable-vsync','--resolution','1280x720','--script',P/'lab/film.gd','--log-file',dst/f'log{m}.txt','--',dst,str(m),str(server.getsockname()[1])])
  with server.accept()[0] as s:
   encoder=sp.Popen(['ffmpeg','-loglevel','error','-y','-f','mjpeg','-framerate','24','-i','pipe:0','-pix_fmt','yuv420p','-c:v','libx264','-threads','5','-preset','veryfast','-crf','17','-movflags','+faststart',str(P/'report'/['cockpit.mp4','follow.mp4'][m])],stdin=sp.PIPE)
   while data:=s.recv(512*1024):encoder.stdin.write(data)
   encoder.stdin.close()
   print('film',m,encoder.wait(),game.wait(timeout=10),flush=True)
if __name__=='__main__':
 for m in (map(int,sys.argv[1:]) if len(sys.argv)>1 else [0,1]):film(m)
