"""Xuất 3 nhân vật áo thú ra Spine 4.2 (json + atlas + png), PNG từng mảnh và 1 GIF."""
import json,os,shutil,cv2,zipfile,numpy as np
from PIL import Image
from cos import make,draw,FPS,S,KINDS
NM={'deer':'be-trai-ao-huou','tiger':'be-gai-ao-ho','cat':'be-gai-ao-meo'};O='/home/claude/cuu/out/rig-ao-thu/';shutil.rmtree(O,ignore_errors=True);ALL=[]
for kind in KINDS:
    nm=NM[kind];R=make(kind);P,B,SL,AN,poses,slo=R;ALL.append(R);D=O+nm+'/';os.makedirs(D+'png');names=list(B);ix={n:i for i,n in enumerate(names)}
    for k in P:cv2.imwrite(D+f'png/{k}.png',P[k][0])
    A=json.load(open(f'../game/assets/rig/{kind}.atlas.json'));shutil.copy(f'../game/assets/rig/{kind}.png',D+nm+'.png')
    open(D+nm+'.atlas','w').write(f"{nm}.png\nsize:{A['width']},{A['height']}\nfilter:Linear,Linear\n"+''.join(f"{r['path']}\nbounds:{r['x']},{r['y']},{r['width']},{r['height']}\n" for r in A['regions']))
    bones=[]
    for n in names:
        p,x,y=B[n];q=B[p] if p else (0,0,0);b=dict(name=n)
        if p:b.update(parent=p,x=round(x-q[1],2),y=round(-(y-q[2]),2))
        bones.append(b)
    slots=[];skin={}
    for (n,ks,_,_),sl in zip(SL,slo):
        s=dict(name=n,bone='root');f=AN['idle'][1].get(n)
        if f:s['attachment']=f
        slots.append(s);skin[n]={}
        for at in sl['attachments']:
            m=at['mesh'];V=[];im=P[at['path']][0]
            for i,w in enumerate(m['weights']):
                X,Y=m['vertices'][2*i:2*i+2];t=sum(w.values());V.append(len(w))
                for b,c in w.items():V+=[ix[b],round(X-B[b][1],2),round(-(Y-B[b][2]),2),round(c/t,4)]
            skin[n][at['path']]=dict(type='mesh',uvs=m['uvs'],triangles=m['triangles'],vertices=V,hull=0,width=im.shape[1],height=im.shape[0])
    anims={}
    for a,(L,vis) in AN.items():
        bn={}
        for n in names[1:]:
            p=B[n][0];r=[-(poses[a][f][n][2]-poses[a][f][p][2]) for f in range(L+1)];t={}
            if max(map(abs,r))>.02:t['rotate']=[dict(time=round(f/FPS,4),value=round(v,2)) for f,v in enumerate(r)]
            if n=='hips':t['translate']=[dict(time=round(f/FPS,4),x=round(poses[a][f][n][0]-B[n][1],2),y=round(-(poses[a][f][n][1]-B[n][2]),2)) for f in range(L+1)]
            if t:bn[n]=t
        anims[a]=dict(slots={n:dict(attachment=[dict(time=0,name=vis.get(n))]) for n,_,_,_ in SL},bones=bn)
    json.dump(dict(skeleton=dict(hash='velo',spine='4.2.40',x=-110,y=0,width=220,height=250),bones=bones,slots=slots,skins=[dict(name='default',attachments=skin)],animations=anims),open(D+nm+'.json','w'),separators=(',',':'))
fr=[]
for f in range(60):
    rows=[]
    for R in ALL:rows.append(np.hstack([draw(R,a,int(f*FPS/25)%R[3][a][0],.95,W0=235,H0=262) for a in R[3]]))
    im=np.vstack(rows)
    for i,a in enumerate(ALL[0][3]):cv2.putText(im,a,(8+235*i,20),0,.55,(60,50,40),1,cv2.LINE_AA)
    fr.append(Image.fromarray(im[...,::-1]).quantize(96,dither=0))
G='/home/claude/gui/cat-day-cuu-nguoi/ba-nhan-vat-4-trang-thai.gif';fr[0].save(G,save_all=True,append_images=fr[1:],duration=40,loop=0);print(os.path.getsize(G)//1000,'KB')
