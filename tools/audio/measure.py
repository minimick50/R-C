"""How loud each part of a piece is, and whether it loops without a click.  usage: python measure.py <parts> file.ogg ..."""
import sys, subprocess, numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0] or '.')
from synth import lufs, SR
for p in sys.argv[2:]:
    raw=subprocess.run(['ffmpeg','-v','error','-i',p,'-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True).stdout
    x=np.frombuffer(raw,np.float32).reshape(-1,2).astype(float)
    n=int(sys.argv[1])
    k=len(x)//n; k-=k%4410; x=x[:len(x)-len(x)%4410]
    parts=[lufs(x[i*k:(i+1)*k]) for i in range(n)]
    w=int(.4*SR); quiet=min(np.sqrt((x[i:i+w]**2).mean()) for i in range(0,len(x)-w,w))
    seam=np.abs(x[0]-x[-1]).max(); step=np.abs(np.diff(x[:SR*20],axis=0)).max()
    print('%-11s %5.1f s  all %.1f  sections %s  quietest %.0f dB  seam %.3f (largest step inside %.3f) peak %.2f'%(p.split('/')[-1][:-4],len(x)/SR,lufs(x),' '.join('%.1f'%q for q in parts),20*np.log10(quiet+1e-9),seam,step,np.abs(x).max()))
