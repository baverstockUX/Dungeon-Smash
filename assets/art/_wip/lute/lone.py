import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build as B, numpy as np
from scipy import ndimage as ndi
for an,a in B.ANIMS.items():
  for fi,f in enumerate(a['frames']):
    o=B.outline_and_rim(B.compose(f))
    res=[]
    for ch in sorted(set(o.ravel())-{'.','K'}):
        lab,n=ndi.label(o==ch,structure=np.ones((3,3)))
        sz=ndi.sum(np.ones_like(lab),lab,range(1,n+1))
        for k,s in enumerate(sz,1):
            if s<2:
                ys,xs=np.where(lab==k); res.append(f'{ch}({xs[0]},{ys[0]})')
    print(an,fi,' '.join(res))
