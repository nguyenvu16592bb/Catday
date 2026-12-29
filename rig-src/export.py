"""Xuất rig cô gái và người áo đen ra Spine 4.2 (json + atlas + png), PNG từng mảnh và GIF 4 trạng thái."""
import json,os,shutil,cv2,zipfile,numpy as np
from PIL import Image
from rig import make,draw,FPS,S
O='/home/claude/cuu/out/rig-nhan-vat/';os.makedirs(O,exist_ok=True)
for kind,nm in(('girl','co-gai-ao-trang'),('ninja','nguoi-ao-den')):
    P,B,SL,AN,poses=make(kind);D=O+nm+'/';os.makedirs(D+'png',exist_ok=True);names=list(B);ix={n:i for i,n in enumerate(names)}
    for k in P:cv2.imwrite(D+f'png/{k}.png',P[k][0])
    A=json.load(open(f'../game/assets/rig/{kind}.atlas.json'));shutil.copy(f'../game/assets/rig/{kind}.png',D+nm+'.png')
    open(D+nm+'.atlas','w').write(f"{nm}.png\nsize:{A['width']},{A['height']}\nfilter:Linear,Linear\n"+''.join(f"{r['path']}\nbounds:{r['x']},{r['y']},{r['width']},{r['height']}\n" for r in A['regions']))
    bones=[]
    for n in names:
        p,x,y=B[n];q=B[p] if p else (0,0,0);b=dict(name=n)
        if p:b['parent']=p;b['x']=round(x-q[1],2);b['y']=round(-(y-q[2]),2)
        bones.append(b)
    first=lambda n,ks:AN['idle'][1].get(n) if (n in AN['idle'][1] or n in('skirt','run_n','run_f','arm_n','arm_f','coil')) else ks[0]
    slots=[];skin={}
    for n,ks,wf,g in SL:
        s=dict(name=n,bone='root');f=first(n,ks)
        if f:s['attachment']=f
        slots.append(s);skin[n]={}
        for k in ks:
            im,x0,y0=P[k];w,h=im.shape[1]/S,im.shape[0]/S;V=[];U=[];T=[];N=g[0]+1
            for j in range(g[1]+1):
                for i in range(g[0]+1):
                    X,Y=x0+w*i/g[0],y0+h*j/g[1];U+=[round(i/g[0],4),round(j/g[1],4)];q=[(b,c) for b,c in wf(X,Y) if c>.004];t=sum(c for _,c in q);V.append(len(q))
                    for b,c in q:V+=[ix[b],round(X-B[b][1],2),round(-(Y-B[b][2]),2),round(c/t,4)]
            for j in range(g[1]):
                for i in range(g[0]):a=j*N+i;T+=[a,a+1,a+N+1,a,a+N+1,a+N]
            skin[n][k]=dict(type='mesh',uvs=U,triangles=T,vertices=V,hull=0,width=round(w*S),height=round(h*S))
    anims={}
    for a,(L,vis) in AN.items():
        bn={}
        for n in names:
            if n=='root':continue
            p=B[n][0];r=[-(poses[a][f][n][2]-poses[a][f][p][2]) for f in range(L+1)];t={}
            if max(map(abs,r))>.02:t['rotate']=[dict(time=round(f/FPS,4),value=round(v,2)) for f,v in enumerate(r)]
            if n=='hips':t['translate']=[dict(time=round(f/FPS,4),x=round(poses[a][f][n][0]-B[n][1],2),y=round(-(poses[a][f][n][1]-B[n][2]),2)) for f in range(L+1)]
            if t:bn[n]=t
        sl={n:dict(attachment=[dict(time=0,name=(vis.get(n) or None) if (n in vis or n in('skirt','run_n','run_f','arm_n','arm_f','coil')) else ks[0])]) for n,ks,_,_ in SL if len(ks)>1 or n in vis or n in('skirt','run_n','run_f','arm_n','arm_f','coil')}
        anims[a]=dict(slots=sl,bones=bn)
    json.dump(dict(skeleton=dict(hash='velo',spine='4.2.40',x=-110,y=0,width=220,height=250),bones=bones,slots=slots,skins=[dict(name='default',attachments=skin)],animations=anims),open(D+nm+'.json','w'),separators=(',',':'))
    with zipfile.ZipFile(D+nm+'-spine4.2.zip','w',zipfile.ZIP_DEFLATED) as z:
        for e in('.json','.atlas','.png'):z.write(D+nm+e,nm+e)
    R=(P,B,SL,AN,poses);fr=[]
    for f in range(60):
        c=[]
        for a in AN:
            L=AN[a][0];im=draw(R,a,int(f*FPS/25)%L,1.1,W0=270,H0=300);cv2.putText(im,a,(12,24),0,.65,(60,50,40),2,cv2.LINE_AA);c.append(im)
        fr.append(Image.fromarray(np.hstack(c)[...,::-1]).quantize(72,dither=0))
    fr[0].save(O+nm+'-4-trang-thai.gif',save_all=True,append_images=fr[1:],duration=40,loop=0)
    print(nm,os.path.getsize(O+nm+'-4-trang-thai.gif')//1000)
