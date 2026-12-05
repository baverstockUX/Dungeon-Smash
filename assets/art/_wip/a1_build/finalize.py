"""finalize.py CONFIG.json : run sprite_strip for every anim, write sprite.json and evidence."""
import json, os, shutil, subprocess, sys
from PIL import Image
REPO = '/home/claude/Dungeon-Smash'
TOOL = REPO + '/tools/asset-pipeline/sprite_strip.py'
cfg = json.load(open(sys.argv[1]))
eid = cfg['id']; cw, ch = cfg['cell']; ax, ay = cfg['anchor']
out_dir = f"{REPO}/assets/art/sprites/{eid}"; os.makedirs(out_dir, exist_ok=True)
anims = {}
all_strips = []
for name, a in cfg['anims'].items():
    fname = f"{cfg['prefix']}_{a.get('label', name.replace('_', ''))}_strip{a['n']:02d}.png"
    dst = f"{out_dir}/{fname}"
    cmd = ['python3', TOOL, a['raw'], dst, '--scale', str(a['scale']), '--cell', str(cw), str(ch),
           '--anchor', str(ax), str(ay)] + cfg.get('args', []) + a.get('args', [])
    if 'frames' in a: cmd += ['--frames', a['frames']]
    r = subprocess.run(cmd, capture_output=True, text=True); print(r.stdout.strip(), r.stderr.strip())
    im = Image.open(dst); assert im.width == cw * a['n'], (name, im.width)
    ms = a['ms']; assert len(ms) == a['n']
    anims[name] = {'file': fname, 'frames': a['n'], 'fps': round(1000 * a['n'] / sum(ms), 2),
                   'loop': a['loop'], 'frame_ms': ms}
    ev = f"{REPO}/production/qa/evidence/art/{eid}_{name}"; os.makedirs(ev, exist_ok=True)
    shutil.copy(a['raw'], ev + '/raw.jpg'); shutil.copy(dst, ev + '/' + fname)
    bg = Image.new('RGBA', im.size, (0x2E, 0x25, 0x36, 255)); bg.alpha_composite(im.convert('RGBA'))
    bg.resize((im.width * 4, im.height * 4), Image.NEAREST).save(ev + '/preview_4x.png')
    # contact sheet: frames separated by a Dusk guide line, 4x, with the anchor marked
    sep = 2; con = Image.new('RGBA', (a['n'] * (cw + sep), ch), (0x1C, 0x16, 0x22, 255))
    for i in range(a['n']):
        c = im.crop((i * cw, 0, (i + 1) * cw, ch)).convert('RGBA')
        b = Image.new('RGBA', (cw, ch), (0x2E, 0x25, 0x36, 255)); b.alpha_composite(c)
        b.putpixel((ax, ay), (0xB3, 0x32, 0x2F, 255)) if c.getpixel((ax, ay))[3] == 0 else None
        con.paste(b, (i * (cw + sep), 0))
    con.resize((con.width * 4, con.height * 4), Image.NEAREST).save(ev + '/contact.png')
    all_strips.append(dst)
spec = {'cell': [cw, ch], 'anchor': [ax, ay], 'anims': anims}
json.dump(spec, open(out_dir + '/sprite.json', 'w'), indent=2)
print('wrote', out_dir + '/sprite.json')
# overview of every animation
ev = f"{REPO}/production/qa/evidence/art/{eid}"; os.makedirs(ev, exist_ok=True)
subprocess.run(['python3', '/tmp/a1/view.py', ev + '/contact_all.png', str(cw), str(ch), str(cw), str(ch), '3'] + all_strips)
