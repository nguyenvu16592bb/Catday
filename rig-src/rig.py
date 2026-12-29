"""Ghép xương, đặt trọng số, sinh 4 trạng thái (idle bị trói, walk, run, rescued) và xuất định dạng Kine2D của Velo."""
import cv2,json,math,numpy as np,os,sys
from parts import girl,S
FPS=30;sin,cos,pi=math.sin,math.cos,math.pi
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
def rot(v,d):r=math.radians(d);return (v[0]*cos(r)-v[1]*sin(r),v[0]*sin(r)+v[1]*cos(r))
def load_ninja():
    p=json.load(open('ninja/pos.json'));return {k:[cv2.imread(f'ninja/{k}.png',-1),*v] for k,v in p.items()}
def strip(w,h):
    im=np.zeros((h*2,w*2,4),np.uint8);im[...]=(228,232,246,255);im[:,int(w*1.25):]=(204,210,232,255);im[:,:3]=(22,20,18,255);im[:,-3:]=(22,20,18,255);return im
def make(kind):
    G=kind=='girl';P=girl() if G else load_ninja();B={};
    def b(n,p,x,y):B[n]=(p,x,y)
    if G:
        C=dict(hip=(5,-88),neck=(5,-131),hipN=(-3,-60),hipF=(13,-60),L1=25.5,L2=25.5,ank=-11)
        SH={'arm_n':((-11.2,-127),(-32.7,-95),(-46.5,-71)),'arm_f':((17.7,-121),(32.2,-92.5),(48.5,-81)),'run_n':((-17.5,-126.2),(-56.2,-112.5),(-57.5,-97.5)),'run_f':((11.7,-121),(38.7,-90),(50,-117.5))}
        for a,t in(('run_n','arm_n'),('run_f','arm_f')): # dời vai về đúng vai của thân
            dx,dy=SH[t][0][0]-SH[a][0][0],SH[t][0][1]-SH[a][0][1];P[a][1]+=dx;P[a][2]+=dy;SH[a]=tuple((x+dx,y+dy) for x,y in SH[a])
        for s,(hx,_) in(('n',C['hipN']),('f',C['hipF'])):P['leg_'+s]=[strip(11,54),hx-5.5,-61];im,x,y=P['shoe'];P['boot_'+s]=[im,x+hx+1.5,y]
        P.pop('shoe')
    else:
        C=dict(hip=(0,-62),neck=(2,-122),hipN=(-16.5,-50),hipF=(12.5,-50),L1=19,L2=19,ank=-13.5)
        SH={'arm_n':((-32,-116),(-32.5,-82),(-33,-54)),'arm_f':((30,-116),(30.5,-82),(31,-54))}
    b('root','',0,0);b('hips','root',*C['hip']);b('chest','hips',C['hip'][0],C['hip'][1]-6);b('head','chest',*C['neck'])
    for s in'nf':
        h=C['hipN' if s=='n' else 'hipF'];b('thigh_'+s,'hips',*h);b('shin_'+s,'thigh_'+s,h[0],h[1]+(C['ank']-h[1])/2);b('foot_'+s,'shin_'+s,h[0],C['ank'])
        for a in(['arm_','run_'] if G else ['arm_']):
            q=SH[a+s];b(a+'up_'+s,'chest',*q[0]);b(a+'lo_'+s,a+'up_'+s,*q[1]);b(a+'ha_'+s,a+'lo_'+s,*q[2])
    if G:
        b('sk_b','hips',-4,-84);b('sk_f','hips',14,-84)
        b('hair1','head',-9,-168);b('hair2','hair1',-12,-126);b('hair3','hair2',-13,-92)
        for s,X in(('L',(-41,-55,-66)),('R',(37,43,48))):b('v%s1'%s,'head',X[0],-196);b('v%s2'%s,'v%s1'%s,X[1],-150);b('v%s3'%s,'v%s2'%s,X[2],-108)
    names=list(B)
    # ---- trọng số
    chain=lambda Y,N,y:[(N[0],1-ss(Y[0]-12,Y[0]+12,y))]+[(N[i+1],ss(Y[i]-12,Y[i]+12,y)*(1-(ss(Y[i+1]-12,Y[i+1]+12,y) if i+1<len(Y) else 0))) for i in range(len(Y))]
    def limb(a,s):
        q=SH[a+s]
        def f(x,y):
            def seg(p,r):
                d=(r[0]-p[0],r[1]-p[1]);L=math.hypot(*d);t=((x-p[0])*d[0]+(y-p[1])*d[1])/L;c=min(L,max(0,t));return math.hypot(x-p[0]-d[0]*c/L,y-p[1]-d[1]*c/L),t,L
            d1,t1,L1=seg(q[0],q[1]);d2,t2,L2=seg(q[1],q[2]);u=(t1-L1) if d1<=d2 else max(t2,0);k=ss(-9,9,u);h=ss(-5,5,t2-L2) if d2<d1 else 0
            return[(a+'up_'+s,1-k),(a+'lo_'+s,k*(1-h)),(a+'ha_'+s,k*h)]
        return f
    def legw(s):
        h=C['hipN' if s=='n' else 'hipF'];k0=h[1]+(C['ank']-h[1])/2
        return lambda x,y:[('thigh_'+s,1-ss(k0-7,k0+7,y)),('shin_'+s,ss(k0-7,k0+7,y))]
    def skirt(x,y,top=-88):
        k=ss(top,-34,y);c=ss(-16,26,x);return[('hips',1-k),('sk_b',k*(1-c)),('sk_f',k*c)]
    def bodyw(x,y):
        k=ss(-98,-84,y);return[('chest',1-k)]+[(n,v*k) for n,v in skirt(x,y,-76)]
    one=lambda n:(lambda x,y:[(n,1)])
    SL=[] # (khe, [mảnh], hàm trọng số, lưới)
    if G:SL+=[('veil_R',['veil_R'],lambda x,y:chain((-190,-150,-108),('head','vR1','vR2','vR3'),y),(2,9)),('veil_L',['veil_L'],lambda x,y:chain((-190,-150,-108),('head','vL1','vL2','vL3'),y),(3,9)),('hair',['hair'],lambda x,y:chain((-165,-126,-92),('head','hair1','hair2','hair3'),y),(4,9))]
    if G:SL+=[('arm_f',['arm_f'],limb('arm_','f'),(5,6)),('run_f',['run_f'],limb('run_','f'),(6,5))]
    else:SL+=[('arm_f',['arm_f'],limb('arm_','f'),(2,9))]
    for s in'fn':SL+=[('boot_'+s,['boot_'+s],one('foot_'+s),(1,1)),('leg_'+s,['leg_'+s],legw(s),(2,7))]
    if G:SL+=[('skirt',['skirt'],skirt,(6,6)),('body',['torso','body_bound','body_pray'],bodyw,(7,9)),('arm_n',['arm_n'],limb('arm_','n'),(5,6)),('run_n',['run_n'],limb('run_','n'),(6,5))]
    else:SL+=[('body',['torso'],lambda x,y:[('chest',1-ss(-74,-54,y)),('hips',ss(-74,-54,y))],(2,6)),('arm_n',['arm_n'],limb('arm_','n'),(2,9)),('coil',['coil'],one('chest'),(1,1))]
    SL+=[('head',['head_cry','head_smile','head_grin','head_happy'],one('head'),(1,1))]
    # ---- động tác: góc cục bộ (độ, dương = xoay thuận kim, chân/tay thõng xuống thì dương là đưa ra sau)
    def ik(h,t,L1,L2): # gối gập về trước (+x)
        dx,dy=t[0]-h[0],t[1]-h[1];d=min(L1+L2-.05,max(6,math.hypot(dx,dy)));a=math.degrees(math.atan2(-dx,dy));k=math.degrees(math.acos((L1*L1+d*d-L2*L2)/(2*L1*d)));m=math.degrees(math.acos((L1*L1+L2*L2-d*d)/(2*L1*L2)));return a-k,180-m
    def foot(ph,st,stride,lift,off): # chân chạm đất trong phần st của chu kỳ
        ph%=1
        if ph<st:u=ph/st;return(off+stride*(1-2*u),0,(-14 if u<.12 else 0)*(1-u/.12 if u<.12 else 0)+(34*ss(.68,1,u)))
        u=(ph-st)/(1-st);return(off-stride*cos(pi*u),-lift*sin(pi*u)**1.0*(1.25-.5*u),34*(1-ss(0,.6,u))-14*ss(.55,1,u))
    def pose(A,t): # t 0..1 -> (dx,dy hông), góc
        w=lambda k=1,p=0:sin(2*pi*(k*t+p));a={};d=[0,0];ft={}
        if A=='idle':
            d=[.8*w(2),.6*w(2,.2)];a.update(chest=2.2*w(2,.05),head=3.5*w(2,.18)+1.2*w(6),hips=-1.6*w(2))
            k=1 if G else 1.25
            for s,p in(('n',0),('f',.5)):q=w(2,p);a['thigh_'+s]=(9*q-3)*k;a['shin_'+s]=(12+11*w(2,p-.16))*k;a['foot_'+s]=6*w(2,p-.2)
            a.update(sk_b=2.5*w(2,.1),sk_f=2.5*w(2,.45),hair1=2*w(2,-.1),hair2=2.6*w(2,-.2),hair3=3*w(2,-.3),vL1=1.6*w(1,-.1),vL2=2.2*w(1,-.2),vL3=3*w(1,-.3),vR1=1.6*w(1,.3),vR2=2.2*w(1,.2),vR3=3*w(1,.1))
            if not G:a.update(arm_up_n=2*w(2,.1),arm_lo_n=3*w(2),arm_up_f=2*w(2,.6),arm_lo_f=3*w(2,.5))
        if A in('walk','run'):
            R=A=='run';st,sr,lf=(.40,31,27) if R else (.60,22,10);
            if not G:sr*=.86;lf*=.8
            d=[0,(-3.2*w(2,-.02)-3.5 if R else -1.1*w(2,-.08)-.2)];a.update(hips=(6 if R else 1.5)+1.2*w(2),chest=(7 if R else 2)+1.5*w(1,.25),head=(-6 if R else -2)+2*w(2,.3))
            for s,p in(('n',0),('f',.5)):ft[s]=foot(t+p,st,sr,lf,2)
            q=cos(2*pi*(t+.02)) # +1: chân gần ở trước -> tay gần ra sau
            if G and R:a.update(run_up_n=-32+32*q,run_lo_n=-20+20*q,run_up_f=34+34*q*-1*-1,run_lo_f=10+14*q,run_ha_f=0)
            elif G:a.update(arm_up_n=-28+25*q,arm_lo_n=-12+10*q,arm_up_f=18+20*-q*-1-4,arm_lo_f=6+8*q)
            else:
                m=(44,-78,16) if R else (26,-22,8);a.update(arm_up_n=(4 if R else 2)+m[0]*q,arm_lo_n=m[1]-m[2]*-q,arm_up_f=-4-m[0]*q,arm_lo_f=m[1]-m[2]*q)
            if G:
                xs=[ft[s][0] for s in'nf'];fr,bk=max(xs),min(xs);K=.46 if R else .40;a.update(sk_f=-(fr-9)*K,sk_b=-(bk+3)*K+(6 if R else 0))
                m=(1.15 if R else .42);a.update(hair1=13*m+3*w(2,-.05),hair2=17*m+5*w(2,-.17),hair3=12*m+7*w(2,-.3),vL1=19*m+3*w(2,-.05),vL2=19*m+6*w(2,-.2),vL3=9*m+9*w(2,-.35),vR1=12*m+3*w(2,.1),vR2=14*m+6*w(2,-.05),vR3=9*m+9*w(2,-.2))
        if A=='rescued':
            j=max(0,sin(2*pi*2*t))**1.0;d=[0,-3.4*j+1.2*max(0,-sin(4*pi*t))];a.update(hips=0,chest=1.8*w(1),head=4*w(1,-.06)+2)
            for s,o in(('n',-1),('f',1)):ft[s]=(o,-3.4*j if j>0 else 0,8*j)
            a.update(sk_b=2.5*w(2,-.1),sk_f=-2.5*w(2,-.1),hair1=1.5*w(1,-.12),hair2=2.4*w(2,-.15),hair3=3*w(2,-.25),vL1=2+1.5*w(1,-.12),vL2=2.5*w(2,-.15),vL3=4*w(2,-.25),vR1=-2+1.5*w(1,-.12),vR2=2.5*w(2,-.15),vR3=4*w(2,-.25))
            if not G:a.update(arm_up_n=-14+3*w(2),arm_lo_n=-104,arm_ha_n=10,arm_up_f=22+3*w(2),arm_lo_f=108,arm_ha_f=-10)
        return d,a,ft
    def world(A,t):
        d,a,ft=pose(A,t);W={}
        def fk(n):
            p,x,y=B[n]
            if not p:W[n]=(x,y,0);return
            px,py,pr=W[p];qx,qy=B[p][1:];v=rot((x-qx,y-qy),pr);o=d if n=='hips' else (0,0);W[n]=(px+v[0]+o[0],py+v[1]+o[1],pr+a.get(n,0))
        for n in names:
            if n[:5]=='thigh' and n[-1] in ft:
                s=n[-1];fk(n);h=W[n];fx,fy,fr=ft[s];hx=C['hipN' if s=='n' else 'hipF'][0];cx=(C['hipN'][0]+C['hipF'][0])/2
                tx=hx*.35+cx*.65+fx if A in('walk','run') else hx+fx;r=math.radians(fr);tx-=0;ty=C['ank']+fy-(abs(sin(r))*7 if fr>0 else 0)
                u,k=ik((h[0],h[1]),(tx,ty),C['L1'],C['L2']);base=W['hips'][2];a[n]=u-base;a['shin_'+s]=k;a['foot_'+s]=fr-u-k
            fk(n)
        return W
    AN={'idle':(60,dict(head='head_cry',body='body_bound' if G else 'torso',coil='coil',arm_n=0 if G else 'arm_n',arm_f=0 if G else 'arm_f')),'walk':(26,dict(head='head_smile',body='torso',skirt='skirt',arm_n='arm_n',arm_f='arm_f')),'run':(17,dict(head='head_grin',body='torso',skirt='skirt',**(dict(run_n='run_n',run_f='run_f') if G else dict(arm_n='arm_n',arm_f='arm_f')))),'rescued':(60,dict(head='head_happy',body='body_pray' if G else 'torso',arm_n=0 if G else 'arm_n',arm_f=0 if G else 'arm_f'))}
    # ---- atlas
    pcs=sorted(P,key=lambda k:-P[k][0].shape[0]);WD=1024;x=y=2;rh=0;pos={}
    for k in pcs:
        h,w=P[k][0].shape[:2]
        if x+w+2>WD:x=2;y+=rh+3;rh=0
        pos[k]=(x,y,w,h);x+=w+3;rh=max(rh,h)
    HT=y+rh+2;at=np.zeros((HT,WD,4),np.uint8)
    for k,(X,Y,w,h) in pos.items():at[Y:Y+h,X:X+w]=P[k][0]
    # màu dưới điểm trong suốt = màu lân cận để khỏi viền đen khi lọc
    m=(at[...,3]<8).astype(np.uint8);bl=cv2.dilate(at[...,:3]*(1-m)[...,None],np.ones((5,5)));at[...,:3]=np.where(m[...,None]>0,bl,at[...,:3])
    out='../game/assets/rig/'+kind;cv2.imwrite(out+'.png',at,[cv2.IMWRITE_PNG_COMPRESSION,9])
    json.dump(dict(image=kind+'.png',width=WD,height=HT,regions=[dict(path=k,x=a,y=b_,width=w,height=h) for k,(a,b_,w,h) in pos.items()]),open(out+'.atlas.json','w'))
    bones=[dict(name=n,parent=B[n][0],x=round(B[n][1],2),y=round(B[n][2],2),rotation=0,scaleX=1,scaleY=1) for n in names]
    def mesh(k,wf,g):
        im,x0,y0=P[k];w,h=im.shape[1]/S,im.shape[0]/S;V=[];U=[];Wt=[]
        for j in range(g[1]+1):
            for i in range(g[0]+1):u,v=i/g[0],j/g[1];X,Y=x0+w*u,y0+h*v;V+=[round(X,2),round(Y,2)];U+=[round(u,4),round(v,4)];q={};[q.__setitem__(n,round(c,3)) for n,c in wf(X,Y) if c>.004];Wt.append(q)
        T=[];n=g[0]+1
        for j in range(g[1]):
            for i in range(g[0]):a=j*n+i;T+=[a,a+1,a+n+1,a,a+n+1,a+n]
        return dict(path=k,x=0,y=0,mesh=dict(vertices=V,uvs=U,triangles=T,weights=Wt))
    slots=[dict(id=n,name=n,bone='root',displayIndex=0,attachments=[mesh(k,wf,g) for k in ks]) for n,ks,wf,g in SL]
    anims={};poses={}
    for A,(N,vis) in AN.items():
        kf={n:{} for n in names};poses[A]=[]
        for f in range(N+1):
            W=world(A,(f%N)/N);poses[A].append(W)
            for n in names:x_,y_,r=W[n];kf[n][str(f)]=dict(x=round(x_,2),y=round(y_,2),rotation=round(r,2))
        di={n:(ks.index(vis[n]) if vis.get(n) else -1) if (n in vis or n in('skirt','run_n','run_f','arm_n','arm_f','coil')) else 0 for n,ks,_,_ in SL}
        anims[A]=dict(length=N,fps=FPS,keyframes=kf,slotDisplayIndexKeyframes={'0':di})
    json.dump(dict(canvasSize=dict(width=100,height=180),bones=bones,slots=slots,skins=[],animations=anims),open(out+'.skel.json','w'),separators=(',',':'))
    return P,B,SL,AN,poses
# ---- xem thử
def draw(R,A,f,sc=1.4,bg=(236,222,190),W0=330,H0=370):
    P,B,SL,AN,poses=R;im=np.full((H0,W0,3),bg,np.float32);W=poses[A][f];vis=AN[A][1]
    for n,ks,wf,g in SL:
        k=vis.get(n) if (n in vis or n in('skirt','run_n','run_f','arm_n','arm_f','coil')) else ks[0]
        if not k:continue
        tx,x0,y0=P[k];h,w=tx.shape[:2];pts={}
        for j in range(g[1]+1):
            for i in range(g[0]+1):
                X,Y=x0+w/S*i/g[0],y0+h/S*j/g[1];p=np.zeros(2);tt=0
                for b,c in wf(X,Y):
                    if c<=.004:continue
                    v=rot((X-B[b][1],Y-B[b][2]),W[b][2]);p+=c*np.array([W[b][0]+v[0],W[b][1]+v[1]]);tt+=c
                pts[i,j]=p/tt*sc+[W0/2,H0-30]
        T=tx.astype(np.float32);al=T[...,3:]/255;T=np.dstack([T[...,:3]*al,T[...,3:]]);L=np.zeros((H0,W0,4),np.float32)
        for j in range(g[1]):
            for i in range(g[0]):
                for tr in(((i,j),(i+1,j),(i+1,j+1)),((i,j),(i+1,j+1),(i,j+1))):
                    s_=np.float32([(a*w/g[0],b*h/g[1]) for a,b in tr]);d_=np.float32([pts[q] for q in tr]);M=cv2.getAffineTransform(s_,d_);x,y=np.floor(d_.min(0)).astype(int)-1;X,Y=np.ceil(d_.max(0)).astype(int)+2;x,y=max(x,0),max(y,0);X,Y=min(X,W0),min(Y,H0)
                    if X<=x or Y<=y:continue
                    M[:,2]-=[x,y];q=cv2.warpAffine(T,M,(X-x,Y-y),flags=cv2.INTER_AREA);m=np.zeros((Y-y,X-x),np.uint8);cv2.fillConvexPoly(m,np.round((d_-[x,y])*16).astype(np.int32),1,8,4);r=L[y:Y,x:X];r[m>0]=q[m>0]
        im=im*(1-L[...,3:]/255)+L[...,:3]
    return im.astype(np.uint8)
if __name__=='__main__':
    for k in('girl','ninja'):
        R=make(k);rows=[]
        for A in R[3]:
            N=R[3][A][0];rows.append(np.hstack([draw(R,A,int(N*i/6)) for i in range(6)]))
        cv2.imwrite(k+'.jpg',np.vstack(rows));print(k,os.path.getsize(f'../game/assets/rig/{k}.skel.json'),os.path.getsize(f'../game/assets/rig/{k}.png'))
