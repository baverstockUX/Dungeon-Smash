import sys
from PIL import Image
# view.py out.png cellw cellh crop_w crop_h scale strip1 strip2 ... -> rows stacked, each cell centre-cropped (bottom kept)
out=sys.argv[1]; cw,ch,kw,kh,sc=map(int,sys.argv[2:7]); strips=[Image.open(p).convert('RGBA') for p in sys.argv[7:]]
n=max(s.width//cw for s in strips)
canvas=Image.new('RGBA',(n*(kw+2),len(strips)*(kh+2)),(0x1C,0x16,0x22,255))
for r,s in enumerate(strips):
    for i in range(s.width//cw):
        c=s.crop((i*cw+(cw-kw)//2, ch-kh, i*cw+(cw-kw)//2+kw, ch))
        bg=Image.new('RGBA',c.size,(0x2E,0x25,0x36,255)); bg.alpha_composite(c)
        canvas.paste(bg,(i*(kw+2),r*(kh+2)))
canvas.resize((canvas.width*sc,canvas.height*sc),Image.NEAREST).save(out)
