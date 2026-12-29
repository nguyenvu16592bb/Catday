import numpy as np,wave
D='/home/claude/cuu/game/assets/sounds';R=22050;rg=np.random.default_rng(9)
def save(n,a,v=.9,R=R):
    a=np.asarray(a,float);a=a/np.abs(a).max()*v;w=wave.open(f'{D}/{n}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((a*32700).astype('<i2').tobytes());w.close();open(f'{D}/{n}.wav.meta','w').write(f'id: sfx_{n}\nkind: audio\nversion: 1\n')
T=lambda s,R=R:np.arange(int(s*R))/R;hz=lambda m:440*2**((m-69)/12)
t=T(.45);save('clang',sum(np.sin(2*np.pi*f*t)*np.exp(-d*t) for f,d in((1180,12),(1790,16),(2630,20),(3570,26)))*np.minimum(1,t*900),.55)
t=T(.42);save('flower',np.sin(2*np.pi*hz(88)*t)*np.exp(-9*t)*np.minimum(1,t*500)+(t>.07)*np.sin(2*np.pi*hz(93)*t)*np.exp(-8*np.maximum(0,t-.07)),.5)
t=T(.6);n=rg.normal(size=t.size);F=np.fft.rfft(n);f=np.fft.rfftfreq(n.size,1/R);F*=(f>200)&(f<2600);save('fire',np.fft.irfft(F,n.size)*np.exp(-6*t)*np.minimum(1,t*40),.6)
Q=16000
def pl(m,s,d,soft):t=T(s,Q);f=hz(m);return sum(np.sin(2*np.pi*f*k*t)*np.exp(-(d+2.2*k)*t)/k**(1.3+soft) for k in range(1,5))*np.minimum(1,t*(400 if soft<1 else 60))*np.minimum(1,(s-t)*40)
def song(name,bpm,pen,roots,arp,seed,d,soft,oct):
    b=60/bpm;N=16;r=np.random.default_rng(seed);L=[];mo=[]
    for _ in range(4):
        q=5;m=[]
        for h in r.choice([0,1],size=8,p=[.42,.58]):q=int(np.clip(q+r.choice([-2,-1,1,1,2]),1,9));m.append(q if h else None)
        m[0]=5;mo.append(m)
    for k in range(N):
        q=roots[k%4]
        for i in(0,1):L.append(((k*2+i)*b,q,1.1,.5))
        for i in range(4):L.append(((k*2+i*.5)*b,q+arp[i],.9,.26))
        for i,x in enumerate(mo[[0,1,0,2,0,1,3,2][k%8]]):
            if x is not None:L.append(((k*2+i*.25)*b,pen[x]+oct,1.1,.42))
    tot=N*2*b;n=int(tot*Q);o=np.zeros(n+2*Q)
    for s,m,l,v in L:a=pl(m,l,d,soft)*v;i=int(s*Q);o[i:i+a.size]+=a[:o.size-i]
    o[:2*Q]+=o[n:n+2*Q];save(name,np.tanh(o[:n]*.8),.6,Q)
song('music2',112,[57,60,62,64,67,69,72,74,76,79],[45,41,48,43],[12,19,24,19],21,3,0,0)
song('music3',78,[57,59,60,64,65,69,71,72,76,77],[45,41,38,40],[12,19,15,24],33,2,1,0)
