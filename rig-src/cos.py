"""Ba nhân vật áo thú (hươu nam, hổ nữ, mèo nữ): cắt mảnh từ ảnh mẫu, dựng xương, 4 trạng thái, xuất Kine2D."""
import cv2,json,math,numpy as np,os
from scipy import ndimage as nd
import matte
S=2;FPS=30;sin,cos,pi=math.sin,math.cos,math.pi
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
SS=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def rot(v,d):r=math.radians(d);return (v[0]*cos(r)-v[1]*sin(r),v[0]*sin(r)+v[1]*cos(r))
KINDS=('deer','tiger','cat')
# gốc (giữa hai chân, mặt đất) của 4 hình mẫu và khung bao
O={'idle':(1014,420),'walk':(1216,420),'run':(1028,712),'res':(1217,707)}
BOX={'idle':(925,165,1090,428),'walk':(1112,165,1296,428),'run':(902,455,1096,714),'res':(1125,455,1296,714)}
CH={'idle':(1021,293.5),'walk':(1224,293.5),'run':(1036,585),'res':(1227,578.5)} # chóp cằm mũ
HOLES={'deer':[(1187,336),(985,615),(988,608)],'tiger':[(1240,294),(1012,407),(1217,694)],'cat':[(1184,352),(1011,407),(1217,694)]}
PATH={'deer':[(-90,-20),(-49,-12.5),(-37,-4.5),(-27,-.5),(-12,1.5),(0,2.5),(12,0),(20,-2.5),(30,-6),(42,-14),(90,-20)]}
PATH['cat']=[(-90,-20),(-49,-12.5),(-37,-4),(-27,-.5),(-12,0),(2,.5),(12,-1.5),(20,-3.5),(30,-6.5),(42,-14),(90,-20)]
PATH['tiger']=[(-90,-6),(-52,-7),(-40,-4),(-29,0),(-19,2),(-13,-1),(-6,1),(-1,4),(5,0),(12,-3),(18,-2),(23,1),(30,-4),(45,-12),(90,-12)]
def sheet(k):
    M=matte.matte(k);L=M[...,:3].mean(2);w=(L>205)&(np.ptp(M[...,:3],2)<18)&(M[...,3]>250);lab,_=nd.label(w);bg=np.zeros(L.shape,bool)
    for x,y in HOLES[k]:
        r=lab[int(y)-1:int(y)+2,int(x)-1:int(x)+2];v=r[r>0]
        if len(v):
            m=lab==v[0]
            if m.sum()<900:bg|=m
            else:print(k,'lỗ quá to',x,y,m.sum())
        else:print(k,'không có lỗ',x,y)
    b2=nd.binary_dilation(bg,iterations=1);M[...,3][b2]=0
    e=nd.binary_dilation(b2,iterations=1)&~b2;M[...,3][e]*=.6;M[...,:3][e]*=.5
    if k=='tiger': # khe trắng giữa hai ủng và cạnh tóc
        ww=(L>175)&(np.ptp(M[...,:3],2)<26);yy,xx=np.mgrid[:L.shape[0],:L.shape[1]]
        z=((yy>680)&(yy<712)&(abs(xx-1218)<9))|((yy>398)&(yy<414)&(abs(xx-1012)<6))|((yy>287)&(yy<300)&(abs(xx-1241)<6));M[...,3][nd.binary_dilation(ww&z)]=0
    out={}
    for n,(x0,y0,x1,y1) in BOX.items(): # chỉ giữ khối chính, bỏ nét rung
        a=np.zeros_like(M);r=M[y0:y1,x0:x1];lab,c=nd.label(r[...,3]>70,np.ones((3,3)));sz=nd.sum_labels(np.ones_like(lab),lab,range(1,c+1));keep=nd.binary_dilation(lab==1+np.argmax(sz));a[y0:y1,x0:x1]=r*keep[...,None];out[n]=a
    return out
INK=np.array([24,27,38.])
def finish(im,x0,y0,o,ink):
    """Làm mượt đường cắt rồi vẽ nét viền sẫm ở vùng ink(X,Y)=0..1 (toạ độ ảnh gốc)."""
    im=cv2.copyMakeBorder(im,4,4,4,4,cv2.BORDER_CONSTANT);h,w=im.shape[:2];x0-=2;y0-=2
    Y,X=np.mgrid[:h,:w].astype(np.float32);k=ink(X/S+x0+o[0],Y/S+y0+o[1]).astype(np.float32);a=im[...,3].astype(np.float32);c=im[...,:3].astype(np.float32)
    hard=(a>110).astype(np.float32);g=cv2.GaussianBlur(hard,(0,0),2.2);big=cv2.resize(g,(w*4,h*4),interpolation=cv2.INTER_CUBIC);hs=(big>.5).astype(np.uint8);sm=cv2.resize(hs*255,(w,h),interpolation=cv2.INTER_AREA).astype(np.float32)
    d=cv2.resize(cv2.distanceTransform(hs,cv2.DIST_L2,5)/4,(w,h),interpolation=cv2.INTER_AREA);b=1-SS(2.7,4.0,d)
    # màu ở chỗ vừa lấp: lan từ trong ra
    miss=((a<200)&(sm>0)).astype(np.uint8);c=cv2.inpaint(c.clip(0,255).astype(np.uint8),miss,3,cv2.INPAINT_TELEA).astype(np.float32) if miss.any() else c
    kk=(b*k)[...,None];c=c*(1-kk)+INK*kk;a2=np.where(k>.5,sm,a) if k.max()>0 else a;a2=a*(1-k)+sm*k
    return [np.dstack([c,a2]).clip(0,255).astype(np.uint8),x0,y0]
def piece(M,o,mask,up=None):
    """mask: hàm (X,Y toạ độ ảnh) -> 0..1. Trả về [RGBA 2x, x0, y0] theo đơn vị nhân vật."""
    A=M[...,3:]/255;Z=6;ys,xs=np.where(M[...,3]>8);H,W=M.shape[:2]
    yy,xx=np.mgrid[:H,:W].astype(np.float32);m0=mask(xx,yy)*(M[...,3]>8);ys,xs=np.where(m0>.02);x0,x1,y0,y1=xs.min()-3,xs.max()+4,ys.min()-3,ys.max()+4
    if up:y0-=12
    w,h=(x1-x0)*S,(y1-y0)*S;T=np.array([[1/S,0,x0+.5/S-.5],[0,1/S,y0+.5/S-.5]],np.float32)
    im=np.clip(cv2.warpAffine(np.dstack([M[...,:3]*A,M[...,3:]]),T,(w,h),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP),0,255)
    Y,X=np.mgrid[:h*2,:w*2].astype(np.float32);m=cv2.resize(mask((X+.5)/(2*S)+x0-.5+0,(Y+.5)/(2*S)+y0-.5).astype(np.float32),(w,h),interpolation=cv2.INTER_AREA)
    a=im[...,3];c=np.where(a[...,None]>1,im[...,:3]*255/np.maximum(a,1)[...,None],0);a=np.clip((a-50)*255/165,0,255)
    c=np.clip(c+(c-cv2.GaussianBlur(c,(0,0),1.6))*.35,0,255) # nét hơn một chút sau khi phóng 2x
    a=a*m
    lab,n=nd.label(a>40)
    if n>1:sz=nd.sum_labels(np.ones_like(a),lab,range(1,n+1));a=a*nd.binary_dilation(lab==1+np.argmax(sz),iterations=2)
    if up: # nối cổ lên dưới mũ: kéo màu mép trên lên
        I=range(int((up[0]-x0)*S),int((up[1]-x0)*S));tp={i:np.where(a[:,i]>200)[0][0] for i in I if (a[:,i]>200).any()};mc=np.median([c[t+5,i] for i,t in tp.items()],0)
        for i,t in tp.items():c[max(0,t-up[2]*S):t+3,i]=mc;a[max(0,t-up[2]*S):t+3,i]=255
    return [np.dstack([c,a]).clip(0,255).astype(np.uint8),float(x0-o[0]),float(y0-o[1])]
def both(f,g):return lambda X,Y:f(X,Y)*g(X,Y)
def poly(P,soft=None):
    P=np.array(P,np.float32)
    def f(X,Y):
        w,h=X.shape[1],X.shape[0];sx=X[0,1]-X[0,0];q=(P-[X[0,0],Y[0,0]])/sx;m=np.zeros((h,w),np.uint8);cv2.fillPoly(m,[np.round(q*16).astype(np.int32)],255,cv2.LINE_AA,4);m=m.astype(np.float32)/255
        for px,py,nx,ny,wd in soft or []:m=m*SS(0,wd,(X-px)*nx+(Y-py)*ny)
        return m
    return f
def parts(k):
    M=sheet(k);P={};pt=PATH[k]
    for n,s in(('head_cry','idle'),('head_smile','walk'),('head_grin','run'),('head_happy','res')):
        c=CH[s];P[n]=piece(M[s],O[s],poly([(c[0]+x,c[1]+y) for x,y in pt]+[(c[0]+90,c[1]-140),(c[0]-90,c[1]-140)]))
    def below(s,dy=0):c=CH[s];return [(c[0]+x,c[1]+y+dy) for x,y in pt]+[(c[0]+110,c[1]+150),(c[0]-120,c[1]+150)]
    for n,s in(('body_bound','idle'),('body_pray','res')):c=CH[s];P[n]=piece(M[s],O[s],poly(below(s)),up=(c[0]-21,c[0]+13,8))
    d={'deer':0,'tiger':-1.6,'cat':-3.4}[k];c=CH['walk'];top=[(c[0]+x,c[1]+y) for x,y in pt if -20<x<14]
    P['torso']=piece(M['walk'],O['walk'],poly(top+[(1239.5,293),(1243.5,298),(1244.3,306),(1243.4,316),(1245,328),(1248,345),(1241,365),(1230,374),(1216,378),(1202,376),(1193+d,367),(1190.5+d,358),(1189.7+d,346),(1191.5+d,333),(1194+d*.6,324),(1195,314),(1196,304),(1199,297),(1204,292)]),up=(1201,1236,8))
    P['arm_n']=piece(M['walk'],O['walk'],poly([(1208,294),(1195,293),(1166,316),(1157.5,334),(1158.5,347),(1162,352),(1167,355),(1175,355.5),(1182,350),(1184,342.5),(1189,335),(1197,322.5),(1205.5,313),(1211,303)] if k=='cat' else [(1208,294),(1195,293),(1160,320),(1150,350),(1160,362),(1174,360),(1179+d,351),(1184+d*.7,344.5),(1189.5+d*.5,336),(1197,322.5),(1205.5,313),(1211,303)],[(1211,303,-.93,.36,7)]))
    P['arm_f']=piece(M['walk'],O['walk'],poly([(1232,295),(1238,291),(1290,310),(1290,360),(1262,356),(1246,340),(1242,332),(1237,316),(1234,303)]))
    P['run_n']=piece(M['run'],O['run'],poly([(1004,580),(985,577),(960,588),(950,612),(956,629),(969,628.5),(975,624.5),(979.5,619),(984.5,607),(995,601.5),(1006,601.5),(1012,592)],[(1013,590,-1,.1,8)]))
    P['run_f']=piece(M['run'],O['run'],poly([(1037,588),(1048,582),(1062,592),(1068,578),(1096,574),(1096,625),(1052,628),(1042.5,616),(1040,602)]))
    R=[(1220,650),(1219.5,656),(1217.5,670),(1217,682),(1218,692),(1221.4,699),(1221.6,713)]
    # chân: đầu đùi là chỏm tròn quanh khớp háng để xoay không hở; xoá mảng bụng sáng dính trong đùi
    leg=M['res'].copy();im=leg[...,:3].astype(np.uint8);mk=np.zeros(im.shape[:2],np.uint8);cv2.fillPoly(mk,[np.array([(1205,628),(1242,628),(1241,650),(1232,655),(1222,658),(1211,653),(1205,646)],np.int32)],255);mk[(leg[...,3]<200)]=0;leg[...,:3]=cv2.inpaint(im,mk,4,cv2.INPAINT_TELEA)
    def legm(cx,P_,soft):
        g=poly(P_)
        def f(X,Y):d=np.hypot(X-cx,Y-647);cap=SS(16,16-soft,d);return np.where(Y<647,cap,g(X,Y))
        return f
    for n,st in(('arm_n','walk'),('arm_f','walk'),('run_n','run'),('run_f','run')):
        cx,cy=CH[st];g=poly(below(st,1));im,x,y=P[n];h,w=im.shape[:2];Y,X=np.mgrid[:h,:w].astype(np.float32);im[...,3]=(im[...,3]*g(X/S+x+O[st][0],Y/S+y+O[st][1])).astype(np.uint8)
    P['torso']=finish(*P['torso'],O['walk'],lambda X,Y:SS(293,298,Y)*(1-SS(360,370,Y)))
    P['arm_n']=finish(*P['arm_n'],O['walk'],lambda X,Y:SS(9,14,np.hypot(X-1203,Y-300))*(X<1204))
    P['arm_f']=finish(*P['arm_f'],O['walk'],lambda X,Y:SS(1244,1250,X))
    P['run_n']=finish(*P['run_n'],O['run'],lambda X,Y:1-SS(995,1001,X))
    P['run_f']=finish(*P['run_f'],O['run'],lambda X,Y:SS(1047,1053,X))
    P['leg_n']=piece(leg,O['res'],legm(1203,[(1186,640),(1220,640)]+[(x+.8,y) for x,y in R]+[(1180,713),(1184,690),(1187+d*.3,655)],6))
    P['leg_f']=piece(leg,O['res'],legm(1231,[(1218,640)]+[(x-.8,y) for x,y in R]+[(1256,713),(1256,640)],1));P['leg_f'][0][...,:3]=(P['leg_f'][0][...,:3]*np.array([.82,.87,.91])).astype(np.uint8)
    P['leg_n']=finish(*P['leg_n'],O['res'],lambda X,Y:np.where(X>1208,SS(653,662,Y),SS(646,652,Y)));P['leg_f']=finish(*P['leg_f'],O['res'],lambda X,Y:SS(646,652,Y));P['leg_n'][1]+=2.5;P['leg_f'][1]-=3
    if k=='deer':P['tail']=piece(M['res'],O['res'],poly([(1160,615),(1180,615),(1188,633),(1188,655),(1160,655)]));P['tail'][1]+=7
    else:x={'tiger':978,'cat':980}[k];P['tail']=piece(M['run'],O['run'],poly([(902,592),(945,592),(958,626),(x-3,630),(x,636),(x-1,652),(902,652)]));P['tail'][1]+=20
    return P
HIDE=('body','torso','arm_n','arm_f','run_n','run_f','leg_n','leg_f','tail')
def make(kind,out='../game/assets/rig/'):
    P=parts(kind);B={};LT=kind!='deer'
    def b(n,p,x,y):B[n]=(p,x,y)
    C=dict(hip=(0,-66),neck=(6,-128),hipN=(-11.5,-60),hipF=(11,-60),L1=24.6,L2=24.6,ank=-12)
    SH={'arm_n':((-17,-117),(-32,-94),(-43,-79)),'arm_f':((22,-116),(34,-98),(47,-87)),'run_n':((-29,-121),(-54,-114),(-57,-101)),'run_f':((14,-120),(30,-98),(45,-112))}
    for a,t in(('run_n','arm_n'),('run_f','arm_f')):
        dx,dy=SH[t][0][0]-SH[a][0][0],SH[t][0][1]-SH[a][0][1];P[a][1]+=dx;P[a][2]+=dy;SH[a]=tuple((x+dx,y+dy) for x,y in SH[a])
    b('root','',0,0);b('hips','root',*C['hip']);b('chest','hips',0,-74);b('head','chest',*C['neck'])
    for s in'nf':
        h=C['hipN' if s=='n' else 'hipF'];b('thigh_'+s,'hips',*h);b('shin_'+s,'thigh_'+s,h[0],h[1]+(C['ank']-h[1])/2);b('foot_'+s,'shin_'+s,h[0],C['ank'])
        for a in('arm_','run_'):q=SH[a+s];b(a+'up_'+s,'chest',*q[0]);b(a+'lo_'+s,a+'up_'+s,*q[1]);b(a+'ha_'+s,a+'lo_'+s,*q[2])
    TL=[(-26,-70)] if not LT else [(-26,-70),(-46,-71),(-67,-90)]
    for i,q in enumerate(TL):b(f'tail{i+1}',f'tail{i}' if i else 'hips',*q)
    if LT:b('ti1','hips',-33,-52);b('ti2','ti1',-54,-30);b('tr1','hips',-30,-64);b('tr2','tr1',-48,-78);b('tr3','tr2',-56,-94)
    names=list(B);LMID={'idle':1,'res':2}
    def limb(a,s):
        q=SH[a+s]
        def f(x,y):
            def seg(p,r):
                d=(r[0]-p[0],r[1]-p[1]);L=math.hypot(*d);t=((x-p[0])*d[0]+(y-p[1])*d[1])/L;c=min(L,max(0,t));return math.hypot(x-p[0]-d[0]*c/L,y-p[1]-d[1]*c/L),t,L
            d1,t1,L1=seg(q[0],q[1]);d2,t2,L2=seg(q[1],q[2]);u=(t1-L1) if d1<=d2 else max(t2,0);k=ss(-9,9,u);h=ss(-5,5,t2-L2) if d2<d1 else 0
            return[(a+'up_'+s,1-k),(a+'lo_'+s,k*(1-h)),(a+'ha_'+s,k*h)]
        return f
    def legw(s):
        k0=C['hipN'][1]+(C['ank']-C['hipN'][1])/2
        def f(x,y):k=ss(k0-9,k0+9,y);h=ss(-17,-9,y);return[('thigh_'+s,1-k),('shin_'+s,k*(1-h)),('foot_'+s,k*h)]
        return f
    def whole(st): # thân nguyên hình: ngực - hông - hai chân, đuôi có xương riêng
        mid=LMID[st]
        def f(x,y):
            t=0
            if LT and st=='idle':t=ss(-31,-39,x)*ss(-72,-62,y)
            if LT and st=='res':t=ss(-29,-35,x)
            W=[]
            if t>0:
                if st=='idle':u=ss(-44,-64,x);W+=[('ti1',t*(1-u)),('ti2',t*u)]
                else:u=ss(-40,-54,x);v=ss(-86,-102,y)*u;W+=[('tr1',t*(1-u)),('tr2',t*(u-v)),('tr3',t*v)]
            r=1-t;c=ss(-90,-66,y);l=ss(-62,-46,y);f_=ss(-6,6,x-mid);kn=ss(-45,-27,y);an=ss(-17,-9,y) if st=='res' else 0
            W+=[('chest',r*(1-c)),('hips',r*c*(1-l))]
            for s,q in(('n',1-f_),('f',f_)):W+=[('thigh_'+s,r*l*q*(1-kn)),('shin_'+s,r*l*q*kn*(1-an)),('foot_'+s,r*l*q*kn*an)]
            return W
        return f
    def tailw(x,y):
        if not LT:return[('tail1',1)]
        a=ss(-38,-54,x);c=ss(-60,-75,x);return[('tail1',1-a),('tail2',a*(1-c)),('tail3',a*c)]
    def torsow(x,y):k=ss(-88,-66,y);return[('chest',1-k),('hips',k)]
    one=lambda n:(lambda x,y:[(n,1)]);wb={'body_bound':whole('idle'),'body_pray':whole('res')}
    SL=[('tail',['tail'],tailw,(8,5)),('arm_f',['arm_f'],limb('arm_','f'),(6,6)),('run_f',['run_f'],limb('run_','f'),(6,5)),('leg_f',['leg_f'],legw('f'),(3,9)),('torso',['torso'],torsow,(3,8)),('leg_n',['leg_n'],legw('n'),(3,9)),('body',['body_bound','body_pray'],wb,(16,16)),('arm_n',['arm_n'],limb('arm_','n'),(6,7)),('run_n',['run_n'],limb('run_','n'),(6,5)),('head',['head_cry','head_smile','head_grin','head_happy'],one('head'),(1,1))]
    def ik(h,t,L1,L2):
        dx,dy=t[0]-h[0],t[1]-h[1];d=min(L1+L2-.05,max(6,math.hypot(dx,dy)));a=math.degrees(math.atan2(-dx,dy));k=math.degrees(math.acos((L1*L1+d*d-L2*L2)/(2*L1*d)));m=math.degrees(math.acos((L1*L1+L2*L2-d*d)/(2*L1*L2)));return a-k,180-m
    def foot(ph,st,stride,lift,off):
        ph%=1
        if ph<st:u=ph/st;return(off+stride*(1-2*u),0,(-14*(1-u/.12) if u<.12 else 0)+34*ss(.68,1,u))
        u=(ph-st)/(1-st);return(off-stride*cos(pi*u),-lift*sin(pi*u)*(1.25-.5*u),34*(1-ss(0,.6,u))-14*ss(.55,1,u))
    def pose(A,t):
        w=lambda k=1,p=0:sin(2*pi*(k*t+p));a={};d=[0,0];ft={}
        if A=='idle':
            d=[.8*w(2),.6*w(2,.2)];a.update(hips=-1.8*w(2),chest=2.4*w(2,.05),head=3.2*w(2,.18)+1.1*w(6))
            g=0 if kind=='tiger' else .07
            for s,p in(('n',0),('f',g)):a['thigh_'+s]=6.5*w(2,p)-1;a['shin_'+s]=(5+6*w(2,p-.14))*(.35 if kind=='tiger' else 1)
            a.update(ti1=6*w(2,-.1),ti2=9*w(2,-.25))
        if A in('walk','run'):
            R=A=='run';st,sr,lf=(.40,30,25) if R else (.60,21,9)
            d=[0,(-3.2*w(2,-.02)-3.2 if R else -1.1*w(2,-.08)-.2)];a.update(hips=(6 if R else 1.5)+1.2*w(2),chest=(6 if R else 2)+1.5*w(1,.25),head=(-6 if R else -2)+2*w(2,.3))
            for s,p in(('n',0),('f',.5)):ft[s]=foot(t+p,st,sr,lf,2)
            q=cos(2*pi*(t+.02))
            if R:a.update(run_up_n=-30+30*q,run_lo_n=-18+18*q,run_up_f=22+30*q,run_lo_f=8+12*q)
            else:a.update(arm_up_n=-24+24*q,arm_lo_n=-10+10*q,arm_up_f=11+15*q,arm_lo_f=5+7*q)
            k=1.5 if R else 1;a.update(tail1=(5 if R else 0)+(7 if LT else 9)*k*w(2 if not LT else 1,-.05),tail2=9*k*w(1,-.2),tail3=12*k*w(1,-.36))
        if A=='rescued':
            j=max(0,sin(4*pi*t));d=[0,-3.2*j+1*max(0,-sin(4*pi*t))];a.update(chest=1.6*w(1),head=4*w(1,-.06)+1.5)
            for s in'nf':ft[s]=(0,-3.2*j,7*j)
            a.update(tr1=5*w(2),tr2=8*w(2,-.14),tr3=11*w(2,-.28))
        return d,a,ft
    def world(A,t):
        d,a,ft=pose(A,t);W={}
        def fk(n):
            p,x,y=B[n]
            if not p:W[n]=(x,y,0);return
            px,py,pr=W[p];qx,qy=B[p][1:];v=rot((x-qx,y-qy),pr);o=d if n=='hips' else (0,0);W[n]=(px+v[0]+o[0],py+v[1]+o[1],pr+a.get(n,0))
        for n in names:
            if n[:5]=='thigh' and n[-1] in ft:
                s=n[-1];fk(n);h=W[n];fx,fy,fr=ft[s];hx=C['hipN' if s=='n' else 'hipF'][0];tx=hx*(.35 if A!='rescued' else 1)+fx;r=math.radians(fr);ty=C['ank']+fy-(abs(sin(r))*7 if fr>0 else 0)
                u,k=ik((h[0],h[1]),(tx,ty),C['L1'],C['L2']);base=W['hips'][2]
                if A=='rescued':u0,k0=ik(C['hipN'],(C['hipN'][0],C['ank']),C['L1'],C['L2']);u-=u0;k-=k0;u+=0
                a[n]=u-base;a['shin_'+s]=k;a['foot_'+s]=fr-u-k
            fk(n)
        return W
    loc=dict(head='head_smile',torso='torso',leg_n='leg_n',leg_f='leg_f',tail='tail')
    AN={'idle':(60,dict(head='head_cry',body='body_bound')),'walk':(26,dict(loc,arm_n='arm_n',arm_f='arm_f')),'run':(17,dict(loc,head='head_grin',run_n='run_n',run_f='run_f')),'rescued':(60,dict(head='head_happy',body='body_pray'))}
    pcs=sorted(P,key=lambda k:-P[k][0].shape[0]);WD=1024;x=y=2;rh=0;pos={}
    for k in pcs:
        h,w=P[k][0].shape[:2]
        if x+w+2>WD:x=2;y+=rh+3;rh=0
        pos[k]=(x,y,w,h);x+=w+3;rh=max(rh,h)
    HT=y+rh+2;at=np.zeros((HT,WD,4),np.uint8)
    for k,(X,Y,w,h) in pos.items():at[Y:Y+h,X:X+w]=P[k][0]
    m=(at[...,3]<8).astype(np.uint8);bl=cv2.dilate(at[...,:3]*(1-m)[...,None],np.ones((5,5)));at[...,:3]=np.where(m[...,None]>0,bl,at[...,:3])
    o=out+kind;cv2.imwrite(o+'.png',at,[cv2.IMWRITE_PNG_COMPRESSION,9])
    try: # bảng màu 256 cho nhẹ, giữ alpha
        from PIL import Image
        Image.fromarray(cv2.cvtColor(at,cv2.COLOR_BGRA2RGBA)).save(o+'.png',optimize=True)
    except Exception as e:print(e)
    json.dump(dict(image=kind+'.png',width=WD,height=HT,regions=[dict(path=k,x=a,y=b_,width=w,height=h) for k,(a,b_,w,h) in pos.items()]),open(o+'.atlas.json','w'))
    bones=[dict(name=n,parent=B[n][0],x=round(B[n][1],2),y=round(B[n][2],2),rotation=0,scaleX=1,scaleY=1) for n in names]
    # lưới: bỏ ô trống hoàn toàn
    def grid(k,g):
        im=P[k][0];h,w=im.shape[:2];T=[]
        for j in range(g[1]):
            for i in range(g[0]):
                if im[int(j*h/g[1]):int(math.ceil((j+1)*h/g[1])),int(i*w/g[0]):int(math.ceil((i+1)*w/g[0])),3].max()>4:T.append((i,j))
        return T
    def mesh(k,wf,g):
        if isinstance(wf,dict):wf=wf[k]
        im,x0,y0=P[k];w,h=im.shape[1]/S,im.shape[0]/S;V=[];U=[];Wt=[];T=[];ix={}
        for i,j in grid(k,g):
            for q in((i,j),(i+1,j),(i+1,j+1),(i,j+1)):
                if q not in ix:
                    ix[q]=len(ix);u,v=q[0]/g[0],q[1]/g[1];X,Y=x0+w*u,y0+h*v;V+=[round(X,2),round(Y,2)];U+=[round(u,4),round(v,4)];W={}
                    for n,c in wf(X,Y):
                        if c>.004:W[n]=round(c,3)
                    Wt.append(W)
            a,b_,c,d=[ix[q] for q in((i,j),(i+1,j),(i+1,j+1),(i,j+1))];T+=[a,b_,c,a,c,d]
        return dict(path=k,x=0,y=0,mesh=dict(vertices=V,uvs=U,triangles=T,weights=Wt))
    slots=[dict(id=n,name=n,bone='root',displayIndex=0,attachments=[mesh(k,wf,g) for k in ks]) for n,ks,wf,g in SL]
    anims={};poses={}
    for A,(N,vis) in AN.items():
        kf={n:{} for n in names};poses[A]=[]
        for f in range(N+1):
            W=world(A,(f%N)/N);poses[A].append(W)
            for n in names:x_,y_,r=W[n];kf[n][str(f)]=dict(x=round(x_,2),y=round(y_,2),rotation=round(r,2))
        anims[A]=dict(length=N,fps=FPS,keyframes=kf,slotDisplayIndexKeyframes={'0':{n:(ks.index(vis[n]) if vis.get(n) else -1) for n,ks,_,_ in SL}})
    json.dump(dict(canvasSize=dict(width=100,height=180),bones=bones,slots=slots,skins=[],animations=anims),open(o+'.skel.json','w'),separators=(',',':'))
    return P,B,SL,AN,poses,slots
def draw(R,A,f,sc=1.4,bg=(236,222,190),W0=330,H0=370):
    P,B,SL,AN,poses,slots=R;im=np.full((H0,W0,3),bg,np.float32);W=poses[A][f];vis=AN[A][1]
    for (n,ks,_,_),sl in zip(SL,slots):
        k=vis.get(n)
        if not k:continue
        m=sl['attachments'][ks.index(k)]['mesh'];tx=P[k][0];h,w=tx.shape[:2];pts=[]
        for i,wt in enumerate(m['weights']):
            X,Y=m['vertices'][2*i:2*i+2];p=np.zeros(2);tt=0
            for b,c in wt.items():v=rot((X-B[b][1],Y-B[b][2]),W[b][2]);p+=c*np.array([W[b][0]+v[0],W[b][1]+v[1]]);tt+=c
            pts.append(p/tt*sc+[W0/2,H0-14])
        T=tx.astype(np.float32);al=T[...,3:]/255;T=np.dstack([T[...,:3]*al,T[...,3:]]);L=np.zeros((H0,W0,4),np.float32);uv=np.array(m['uvs']).reshape(-1,2)*[w,h]
        for q in range(0,len(m['triangles']),3):
            tr=m['triangles'][q:q+3];s_=np.float32(uv[tr]);d_=np.float32([pts[i] for i in tr]);M=cv2.getAffineTransform(s_,d_);x,y=np.floor(d_.min(0)).astype(int)-1;X,Y=np.ceil(d_.max(0)).astype(int)+2;x,y=max(x,0),max(y,0);X,Y=min(X,W0),min(Y,H0)
            if X<=x or Y<=y:continue
            M[:,2]-=[x,y];c=cv2.warpAffine(T,M,(int(X-x),int(Y-y)),flags=cv2.INTER_AREA);mk=np.zeros((Y-y,X-x),np.uint8);cv2.fillConvexPoly(mk,np.round((d_-[x,y])*16).astype(np.int32),1,8,4);r=L[y:Y,x:X];r[mk>0]=c[mk>0]
        im=im*(1-L[...,3:]/255)+L[...,:3]
    return im.astype(np.uint8)
if __name__=='__main__':
    os.makedirs('/tmp/cos',exist_ok=True)
    for k in KINDS:
        R=make(k);rows=[np.hstack([draw(R,A,int(R[3][A][0]*i/6)) for i in range(6)]) for A in R[3]];cv2.imwrite(f'/tmp/cos/{k}.jpg',np.vstack(rows))
        P=R[0];X=y=0;o=np.full((900,1500,3),(190,150,90),np.uint8);rh=0
        for n,(im,a,b) in P.items():
            h,w=im.shape[:2]
            if X+w>1500:X=0;y+=rh+6;rh=0
            al=im[...,3:]/255.
            if y+h<900:r=o[y:y+h,X:X+w];r[:]=r*(1-al)+im[...,:3]*al
            X+=w+8;rh=max(rh,h)
        cv2.imwrite(f'/tmp/cos/{k}_p.png',o);print(k,os.path.getsize(f'../game/assets/rig/{k}.skel.json'),os.path.getsize(f'../game/assets/rig/{k}.png'))
