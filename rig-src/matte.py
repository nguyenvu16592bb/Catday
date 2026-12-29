"""Tách nền trắng + bóng đất: loang từ ngoài vào, dừng ở nét viền sẫm; viền tính alpha theo độ tối."""
import cv2,numpy as np
from scipy import ndimage as nd
SRC={'deer':'8339ef34','tiger':'d88f35cd','cat':'a1734149'}
def matte(k):
    im=cv2.imread(f'/mnt/user-data/uploads/{SRC[k]}-image.png')[...,:3].astype(np.float32)
    mx,mn=im.max(2),im.min(2);L=im.mean(2)
    pas=((mx-mn)<16)&(L>168)            # trắng hoặc xám bóng đất
    lab,_=nd.label(pas);edge=set(np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]))-{0}
    bg=np.isin(lab,list(edge))
    # viền: 2 điểm sát nền
    near=nd.binary_dilation(bg,np.ones((3,3)),iterations=2)&~bg
    bgL=cv2.blur(np.where(bg,L,0),(7,7))/np.maximum(cv2.blur(bg.astype(np.float32),(7,7)),1e-3)
    inside=~bg;Lm=np.where(inside,L,999);dk=nd.minimum_filter(Lm,5)
    ys,xs=np.mgrid[:L.shape[0],:L.shape[1]]
    a=np.where(bg,0,1.).astype(np.float32);e=np.clip((bgL-L)/np.maximum(bgL-dk,20),0,1);a[near]=e[near]
    # màu viền: lấy màu thật sau khi trừ nền
    c=im.copy();A=np.maximum(a,.15)[...,None];un=(im-bgL[...,None]*(1-a[...,None]))/A;c[near]=np.clip(un,0,255)[near]
    return np.dstack([c,a*255]).astype(np.float32)
if __name__=='__main__':
    for k in SRC:
        M=matte(k);a=M[...,3:]/255;f=M[...,:3]*a+np.array([190,150,90])*(1-a);z=4
        for n,(x0,y0,x1,y1) in dict(a=(900,165,1100,430),b=(1110,165,1310,430),c=(900,455,1100,715),d=(1110,455,1310,715)).items():
            c=cv2.resize(f[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC);c=np.clip(c,0,255).astype(np.uint8)
            for X in range(x0,x1,20):cv2.line(c,((X-x0)*z,0),((X-x0)*z,c.shape[0]),(255,255,0) if X%100==0 else (210,190,150),1);cv2.putText(c,str(X),((X-x0)*z+2,10),0,.36,(0,0,255),1)
            for Y in range(y0+(-y0)%20,y1,20):cv2.line(c,(0,(Y-y0)*z),(c.shape[1],(Y-y0)*z),(255,255,0) if Y%100==0 else (210,190,150),1);cv2.putText(c,str(Y),(1,(Y-y0)*z-2),0,.36,(0,0,255),1)
            cv2.imwrite(f'/tmp/z_{k}_{n}.png',c)
        A,B,C,D=[cv2.imread(f'/tmp/z_{k}_{n}.png') for n in'abcd'];cv2.imwrite(f'/tmp/z_{k}.png',np.vstack([np.hstack([A,B]),np.hstack([C,D])]))
