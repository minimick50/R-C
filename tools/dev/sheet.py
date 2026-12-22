import sys,glob
from PIL import Image,ImageDraw
fs=sorted(glob.glob(sys.argv[1]+'/*.png')); c=int(sys.argv[3]) if len(sys.argv)>3 else 5
w,h=Image.open(fs[0]).size; W=Image.new('RGB',(c*w,-(-len(fs)//c)*h))
for i,f in enumerate(fs):
    W.paste(Image.open(f).convert('RGB').resize((w,h)),((i%c)*w,i//c*h)); ImageDraw.Draw(W).text(((i%c)*w+5,i//c*h+5),f.split('/')[-1][:-4],fill=(255,255,0))
W.save(sys.argv[2])
