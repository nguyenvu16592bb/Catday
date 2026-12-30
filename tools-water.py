from PIL import Image, ImageDraw
import math
S='assets/sprites/'
# --- water.png 1024x480, sliced: top wave preserved, body stretches ---
W,H=1024,480
im=Image.new('RGBA',(W,H),(0,0,0,0)); px=im.load()
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
top=(140,220,248); mid=(72,183,232); bot=(31,132,196)
for y in range(H):
    t=y/H
    c=lerp(top,mid,t*2) if t<.5 else lerp(mid,bot,(t-.5)*2)
    for x in range(W):
        surf=34+7*math.sin(x/W*math.pi*8)+5*math.sin(x/W*math.pi*20+1.3)
        if y<surf-7: continue
        a=255
        if y<surf: a=int(255*(y-(surf-7))/7)
        px[x,y]=c+(a,)
d=ImageDraw.Draw(im,'RGBA')
# foam crest following surface
pts=[(x,34+7*math.sin(x/W*math.pi*8)+5*math.sin(x/W*math.pi*20+1.3)) for x in range(0,W+1,4)]
d.line(pts,fill=(240,252,255,235),width=9,joint='curve')
d.line([(x,y+13) for x,y in pts],fill=(190,238,252,120),width=6,joint='curve')
# sparkle arcs (seamless-ish, away from edges)
for cx,cy,r in [(150,150,44),(420,230,54),(700,140,40),(900,260,50),(260,350,48),(610,390,56),(90,300,34),(820,420,44)]:
    d.arc([cx-r,cy-r//3,cx+r,cy+r//3],180,360,fill=(205,244,255,170),width=9)
im.save(S+'water.png')
# --- water_front.png: translucent tint, soft top fade, no wave line ---
im=Image.new('RGBA',(256,480),(0,0,0,0)); px=im.load()
for y in range(480):
    t=y/480; c=lerp((120,210,245),(28,125,190),t)
    a=int(70+110*min(1,y/90))
    for x in range(256): px[x,y]=c+(a,)
im.save(S+'water_front.png')
open(S+'water_front.png.meta','w').write(open(S+'water.png.meta').read().replace('sp_water','sp_water_front'))
# --- banks: curved shore, grass cap + dirt slope + foam edge ---
palettes=[ # grass, dirt, dirt_dark, outline
 ((137,188,52),(194,132,77),(166,103,59),(122,75,38)),
 ((183,154,52),(190,124,80),(148,84,58),(132,72,51)),
 ((79,154,69),(169,133,86),(131,96,57),(116,83,49)),
 ((59,111,116),(78,74,120),(58,54,97),(50,46,85)),
 ((207,227,240),(143,162,184),(108,128,152),(95,114,138)),
]
for idx,(grass,dirt,dark,out) in enumerate(palettes):
    W,H=320,720; ss=2
    im=Image.new('RGBA',(W*ss,H*ss),(0,0,0,0)); d=ImageDraw.Draw(im,'RGBA')
    # shore curve: x edge from top-right sweeping left-down (water on right)
    def edge(y): return (W*0.98 - W*0.58*(y/H)**2.0)*ss
    poly=[(0,0)]+[(edge(y),y*ss) for y in range(0,H+1,10)]+[(0,H*ss)]
    d.polygon(poly,fill=dirt+(255,))
    # darker lower dirt
    poly2=[(0,H*0.52*ss)]+[(edge(y),y*ss) for y in range(int(H*0.52),H+1,10)]+[(0,H*ss)]
    d.polygon(poly2,fill=dark+(255,))
    # grass cap with scalloped bottom
    pts=[]
    for x in range(0,int(W*0.95),6):
        pts.append((x*ss,(64+20*abs(math.sin(x/34)))*ss))
    d.polygon([(0,0),(W*0.98*ss,0)]+pts[::-1]+[(0,64*ss)],fill=grass+(255,))
    # outline along shore + foam dashes just right of edge in water
    shore=[(edge(y),y*ss) for y in range(0,H+1,8)]
    d.line(shore,fill=out+(255,),width=7*ss,joint='curve')
    for y in range(70,H-40,64):
        x=edge(y)/ss
        d.arc([(x+4)*ss,(y-10)*ss,(x+52)*ss,(y+16)*ss],90,270,fill=(240,252,255,200),width=6*ss)
    # dirt speckles
    for cx,cy,r in [(60,300,10),(110,430,13),(50,560,11),(140,620,9)]:
        d.ellipse([(cx-r)*ss,(cy-r//2)*ss,(cx+r)*ss,(cy+r//2)*ss],fill=dark+(160,))
    im=im.resize((W,H),Image.LANCZOS)
    name='bank.png' if idx==0 else f'bank{idx+1}.png'
    im.save(S+name)
print('ok')
