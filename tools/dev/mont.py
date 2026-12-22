import sys,glob
from PIL import Image
files=sorted(glob.glob(sys.argv[1])); out=sys.argv[2]
cols=2; W,H=640,360
rows=(len(files)+1)//2
im=Image.new('RGB',(W*cols,H*rows))
for i,f in enumerate(files):
    t=Image.open(f).convert('RGB').resize((W,H)); im.paste(t,((i%2)*W,(i//2)*H))
im.save(out); print(files)
