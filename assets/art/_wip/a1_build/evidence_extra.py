import json,glob,os,shutil
from PIL import Image
EV='production/qa/evidence/art'
BG=(0x2E,0x25,0x36,255)
for sj in glob.glob('assets/art/sprites/*/sprite.json'):
    s=json.load(open(sj)); d=os.path.dirname(sj); eid=os.path.basename(d); cw,ch=s['cell']
    for k,a in s['anims'].items():
        im=Image.open(os.path.join(d,a['file'])).convert('RGBA'); frames=[]
        for i in range(a['frames']):
            b=Image.new('RGBA',(cw,ch),BG); b.alpha_composite(im.crop((i*cw,0,(i+1)*cw,ch)))
            frames.append(b.convert('RGB').resize((cw*4,ch*4),Image.NEAREST))
        frames[0].save(f'{EV}/{eid}_{k}/anim_4x.gif',save_all=True,append_images=frames[1:],duration=a['frame_ms'],loop=0)
order=['newcomer','rat_swarm','cellar_grunt','cellar_archer','mould_caster','barrel_brute','cellar_warden']
figs=[]
for e in order:
    s=json.load(open(f'assets/art/sprites/{e}/sprite.json')); cw,ch=s['cell']
    im=Image.open(f'assets/art/sprites/{e}/'+s['anims']['idle']['file']).convert('RGBA').crop((0,0,cw,ch))
    figs.append(im.crop(im.getbbox()))
W=sum(f.width for f in figs)+12*(len(figs)+1); H=max(f.height for f in figs)+40
can=Image.new('RGBA',(W,H),BG); x=12; base=H-16
for f in figs:
    can.alpha_composite(f,(x,base-f.height)); x+=f.width+12
for yy in range(base,H):
    for xx in range(W):
        can.putpixel((xx,yy),(0x46,0x3B,0x4F,255) if yy==base or xx%16==0 else (0x1C,0x16,0x22,255))
can.save(f'{EV}/lineup_act1_1x.png'); can.resize((W*4,H*4),Image.NEAREST).save(f'{EV}/lineup_act1_4x.png')
