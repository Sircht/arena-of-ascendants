from PIL import Image
import glob
fs=[f for f in sorted(glob.glob('/tmp/prova-atlas-*.png')) if '-60' not in f]
ims=[Image.open(f).convert('RGB') for f in fs]
ims[0].save('/tmp/prova-atlas.gif',save_all=True,append_images=ims[1:],duration=180,loop=0)
print('atlas gif frames',len(ims))
