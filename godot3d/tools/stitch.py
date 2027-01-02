# The embroidery, thread by thread: strip_* runs along the edges of the sheepskin, back_* lies on his back. from godot3d/: python3 tools/stitch.py
import cv2,numpy as np,math
R=(38,32,128); K=(26,22,24); G=(48,82,72); O=(52,118,168); rng=np.random.default_rng(4)
class C:
    def __init__(s,w,h): s.w,s.h=w,h; s.c=np.zeros((h,w,3),np.float32); s.a=np.zeros((h,w),np.float32); s.z=np.zeros((h,w),np.float32); s.y,s.x=np.mgrid[0:h,0:w].astype(np.float32)
    def fill(s,mask,col,ang,p=7.):   # satin stitch: threads side by side, each a little round, a little different
        m=mask>127; t=s.x*math.cos(ang)+s.y*math.sin(ang); i=np.floor(t/p).astype(int); f=np.abs(t/p-i-.5)*2; r=np.sqrt(np.clip(1-f*f,0,1)); j=rng.uniform(.78,1.18,4096)[i%4096]; d=cv2.distanceTransform(m.astype(np.uint8),cv2.DIST_L2,5)
        rag=d>(1.2*rng.random(4096))[i%4096]*2; m&=rag; s.c[m]=(np.array(col)[None,None]*((.45+.65*r)*j)[...,None])[m]; s.a[m]=1; s.z[m]=(.45*r+.8*np.minimum(d/16,1))[m]
    def poly(s,P,col,ang): m=np.zeros((s.h,s.w),np.uint8); cv2.fillPoly(m,[np.round(np.array(P)*16).astype(np.int32)],255,cv2.LINE_AA,4); s.fill(m,col,ang)
    def line(s,P,col,w=9):   # chain stitch
        P=np.array(P,float); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; n=max(2,int(L[-1]/17)); q=np.linspace(0,L[-1],n); X=np.interp(q,L,P[:,0]); Y=np.interp(q,L,P[:,1])
        for k in range(n-1):
            a=math.atan2(Y[k+1]-Y[k],X[k+1]-X[k]); m=np.zeros((s.h,s.w),np.uint8); cv2.ellipse(m,(int((X[k]+X[k+1])/2),int((Y[k]+Y[k+1])/2)),(10,int(w*.62)),math.degrees(a),0,360,255,-1,cv2.LINE_AA); x0,x1,y0,y1=int(max(0,min(X[k],X[k+1])-22)),int(max(X[k],X[k+1])+22),int(max(0,min(Y[k],Y[k+1])-22)),int(max(Y[k],Y[k+1])+22)
            if x1<=x0+2 or y1<=y0+2 or x0>=s.w or y0>=s.h: continue
            b=m[y0:y1,x0:x1]>127; d=cv2.distanceTransform(b.astype(np.uint8),cv2.DIST_L2,3); s.c[y0:y1,x0:x1][b]=(np.array(col)*(.5+.6*np.minimum(d/5,1))[...,None]*rng.uniform(.85,1.1))[b]; s.a[y0:y1,x0:x1][b]=1; s.z[y0:y1,x0:x1][b]=(.3+.6*np.minimum(d/5,1))[b]
    def leaf(s,x,y,ang,l,w,col): t=np.linspace(0,1,14); up=w*np.sin(np.pi*t**.75); c_,s_=math.cos(ang),math.sin(ang); P=[(x+c_*l*a-s_*b,y+s_*l*a+c_*b) for a,b in zip(t,up)]+[(x+c_*l*a+s_*b,y+s_*l*a-c_*b) for a,b in zip(t[::-1],up[::-1])]; s.poly(P,col,ang+.9)
    def flower(s,x,y,r,n,col,mid=O,a0=0.):
        for k in range(n): s.leaf(x+math.cos(a0+6.2832*k/n)*r*.25,y+math.sin(a0+6.2832*k/n)*r*.25,a0+6.2832*k/n,r*.78,r*min(.30,2./n),col)
        m=np.zeros((s.h,s.w),np.uint8); cv2.circle(m,(int(x),int(y)),int(r*.27),255,-1,cv2.LINE_AA); s.fill(m,mid,.4,5.)
    def tulip(s,x,y,ang,r,col,mid): 
        for d,l in((-.62,.95),(.62,.95),(0,1.05)): s.leaf(x,y,ang+d,r*l,r*.27,mid if d==0 else col)
    def save(s,n):
        a=s.a.copy(); z=cv2.GaussianBlur(s.z*a,(0,0),.9); gx,gy=cv2.Sobel(z,5,1,0,ksize=3),cv2.Sobel(z,5,0,1,ksize=3); N=np.dstack([np.ones_like(z),gy*1.1,-gx*1.1]); N/=np.linalg.norm(N,axis=2,keepdims=True); cv2.imwrite(f'assets/tex/{n}_nor.png',((N*.5+.5)*255).astype(np.uint8))
        m=(a>0).astype(np.uint8); _,lab=cv2.distanceTransformWithLabels(1-m,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); ys,xs=np.where(m>0); lut=np.zeros((lab.max()+1,3),np.float32); lut[lab[ys,xs]]=s.c[ys,xs]; cv2.imwrite(f'assets/tex/{n}.png',np.dstack([np.clip(lut[lab],0,255),cv2.GaussianBlur(a,(0,0),.8)*255]).astype(np.uint8))
# strip: 12 cm along (1024 px), 8.5 cm in from the edge (725 px)
def strip(n,A,B,D,E_):
    s=C(1024,720); x=np.arange(-40,1065,8.); s.line(np.c_[x,np.full_like(x,150)],B,10); s.line(np.c_[x,np.full_like(x,172)],A,10)
    for k in range(17): s.leaf(64*k-32,205,math.pi*.5,34,11,A if k%2 else B)
    y=lambda x:400+72*np.sin(x/1024*4*np.pi); s.line(np.c_[x,y(x)],D,11)
    for k in range(4):
        cx=128+256*k; sg=1 if k%2==0 else -1; cy_=400+72*sg; s.tulip(cx,cy_-10*sg,-math.pi/2*sg,118,A,E_)
        for d in(-1,1): s.leaf(cx+d*18,cy_,(-math.pi/2*sg)+d*1.25,70,17,D); s.leaf(cx+d*64,y(cx+d*64),(math.pi/2*sg)+d*.5,50,13,B)
        s.flower(cx+128-256*(k==9),400,30,6,A,E_)
    s.line(np.c_[x,np.full_like(x,596)],A,10)
    for k in range(32): X=32*k+16; s.poly([(X-15,640),(X,618),(X+15,640),(X,662)],A if k%2 else B,.8)
    s.save(n)
# back: 30 x 36 cm
def back(n,A,B,D,E_):
    s=C(1280,1536); cx=640; t=np.linspace(0,1,80); s.line(np.c_[np.full(80,cx),1330-t*560],D,13)
    for sg in(-1,1):
        for y0,l,h in((1240,360,150),(1060,420,230),(880,300,210)):
            P=np.c_[cx+sg*l*np.sin(t*1.9)*1.0,y0-h*t-60*np.sin(t*3.1)]; s.line(P,D,11); ex,ey=P[-1]; a=math.atan2(P[-1][1]-P[-9][1],P[-1][0]-P[-9][0]); s.tulip(ex,ey,a,120,A,E_)
            for q in(.25,.45,.65,.82): i=int(q*79); b=math.atan2(P[i+1][1]-P[i][1],P[i+1][0]-P[i][0]); s.leaf(*P[i],b+.9,78,18,B if q in(.45,) else D); s.leaf(*P[i],b-.9,78,18,A if q in(.65,) else D)
        s.flower(cx+sg*330,1310,66,8,A,E_); s.flower(cx+sg*455,620,46,7,B,A)
    for r,c_,n_ in((235,B,20),(200,A,16)): s.flower(cx,500,r,n_,c_,E_)
    s.flower(cx,500,112,10,B,A); th=np.linspace(0,6.2832,140); s.line(np.c_[cx+262*np.cos(th),500+262*np.sin(th)],A,12)
    for k in range(24): a=6.2832*k/24; s.leaf(cx+276*math.cos(a),500+276*math.sin(a),a,44,12,B if k%2 else A)
    s.tulip(cx,214,-math.pi/2,130,A,E_); x=np.linspace(cx-210,cx+210,60)
    for k,(yy,c_) in enumerate(((1362,A),(1452,B))): s.line(np.c_[x*1.,np.full(60,yy)],c_,11)
    for k in range(13): X=cx-198+33*k; s.poly([(X-15,1407),(X,1378),(X+15,1407),(X,1436)],A if k%2 else E_,.8)
    s.save(n)
strip('strip_red',R,K,G,O); back('back_red',R,K,G,O)
GD=(70,120,158); DG=(44,70,96); SV=(120,126,128); strip('strip_gold',GD,DG,SV,GD); back('back_gold',GD,DG,SV,GD)
