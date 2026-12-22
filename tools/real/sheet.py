import sys
from PIL import Image
o,cols,w,h=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); fs=sys.argv[5:]; rows=-(-len(fs)//cols)
im=Image.new("RGB",(cols*w,rows*h))
for i,f in enumerate(fs): im.paste(Image.open(f).convert("RGB").resize((w,h),Image.LANCZOS),((i%cols)*w,(i//cols)*h))
im.save(o)
