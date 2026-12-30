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
# --- banks: STRAIGHT vertical shore edge (v1.3.2, user: "mép nước bo thẳng liền ko cong") ---
# Displayed 80x240 centred at (pond_edge-18, ground_y+120): image x=232 maps
# exactly onto the pond edge, image y=0 at ground_y. Dirt wall is a straight
# vertical line at x=232 from the grass line down; top stays transparent so
# the ground grass shows through seamlessly; foam dashes sit in the water.
palettes=[ # grass, dirt, dirt_dark, outline (sampled from ground*.png)
 ((168,217,72),(194,132,77),(166,103,59),(122,75,38)),
 ((220,185,74),(185,119,79),(148,84,58),(110,62,42)),
 ((124,196,90),(169,133,86),(131,96,57),(100,72,42)),
 ((84,148,154),(78,74,120),(58,54,97),(42,40,72)),
 ((255,255,255),(143,162,184),(108,128,152),(84,102,126)),
]
EDGE=232
for idx,(grass,dirt,dark,out) in enumerate(palettes):
    W,H=320,720; ss=2
    im=Image.new('RGBA',(W*ss,H*ss),(0,0,0,0)); d=ImageDraw.Draw(im,'RGBA')
    # straight dirt wall: smooth light->dark gradient, no hard horizontal seam
    for yy in range(100,H):
        t=min(1,max(0,(yy-280)/220)); t=t*t*(3-2*t)
        d.rectangle([0,yy*ss,EDGE*ss,(yy+1)*ss],fill=lerp(dirt,dark,t)+(255,))
    # vertical outline exactly on the pond edge, full height of the wall
    d.line([(EDGE*ss,100*ss),(EDGE*ss,H*ss)],fill=out+(255,),width=6*ss)
    # thin light rim just inside the edge so the wall reads as one block
    d.line([((EDGE-7)*ss,104*ss),((EDGE-7)*ss,H*ss)],fill=(255,255,255,46),width=5*ss)
    # no foam dashes: clean straight edge
    # dirt speckles (away from edge)
    for cx,cy,r in [(60,300,10),(120,430,13),(50,560,11),(150,620,9),(90,200,8)]:
        d.ellipse([(cx-r)*ss,(cy-r//2)*ss,(cx+r)*ss,(cy+r//2)*ss],fill=dark+(150,))
    im=im.resize((W,H),Image.LANCZOS)
    name='bank.png' if idx==0 else f'bank{idx+1}.png'
    im.save(S+name)
print('ok straight banks')
