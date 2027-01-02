# The hunter, the trees and the herb table. from godot3d/: python3 tools/models3d.py
import sys,os,math; sys.path.insert(0,'tools'); from glbw import *; import cv2
g=np.random.default_rng(4); V=lambda *a:np.array(a,float); X,Y,Zv=V(1,0,0),V(0,1,0),V(0,0,1)
# ---------------------------------------------------------------- the hunter: 1.78 m and his hat; he looks towards -z, his right hand is at +x
B=[('hips',-1,(0,.95,0)),('spine',0,(0,1.06,0)),('chest',1,(0,1.24,0)),('head',2,(0,1.53,-.005)),
 ('arm_r',2,(.185,1.44,0)),('fore_r',4,(.265,1.17,.01)),('hand_r',5,(.325,.925,-.01)),('fing_r',6,(.345,.845,-.018)),
 ('arm_l',2,(-.185,1.44,0)),('fore_l',8,(-.265,1.17,.01)),('hand_l',9,(-.325,.925,-.01)),('fing_l',10,(-.345,.845,-.018)),
 ('leg_r',0,(.095,.91,0)),('shin_r',12,(.105,.50,0)),('foot_r',13,(.11,.085,.02)),
 ('leg_l',0,(-.095,.91,0)),('shin_l',15,(-.105,.50,0)),('foot_l',16,(-.11,.085,.02)),('hat',3,(0,1.68,0))]
BI={n:i for i,(n,_,_) in enumerate(B)}; BP={n:np.array(c,float) for n,_,c in B}
def weigh(*keys):   # keys: (bone, height along an axis where it is whole); blends between neighbours. axis = (origin, direction)
    def f(org,dr):
        ts=np.array([k[1] for k in keys],float); ids=[BI[k[0]] for k in keys]
        def w(P):
            t=(P-org)@dr; J=np.zeros((len(P),4),int); W=np.zeros((len(P),4)); i=np.clip(np.searchsorted(ts,t)-1,0,len(ts)-2); a=np.clip((t-ts[i])/(ts[i+1]-ts[i]),0,1); a=a*a*(3-2*a); J[:,0]=np.array(ids)[i]; J[:,1]=np.array(ids)[i+1]; W[:,0]=1-a; W[:,1]=a; return J,W
        return w
    return f
one=lambda b:(lambda P:(np.tile([BI[b],0,0,0],(len(P),1)),np.tile([1.,0,0,0],(len(P),1))))
up=weigh(('hips',.95),('spine',1.10),('chest',1.27))(V(0,0,0),Y); E=lambda c,rx,rz,p=2.:(np.array(c,float),X*rx,-Zv*rz,p)
skin,cloth,shirt,leath,fur,hair=M('skin','skin'),M('cloth','cloth'),M('shirt','shirt'),M('leather','leather'),M('fur','fur'),M('hair','hair')
RED,CREAM='#8f1f1c','#d9cfb6'
# breeches, wraps, opinci
for s,S in((1,'r'),(-1,'l')):
    hx,kx,ax=.095*s,.105*s,.11*s; w=weigh(('hips',0.),('leg_'+S,.09),('leg_'+S,.40),('shin_'+S,.52),('shin_'+S,.9))(V(0,.99,0),-Y)
    cloth.loft([E((hx*.9,1.0,.0),.105,.115),E((hx,.90,.0),.108,.118),E((hx*1.02,.78,.0),.098,.108),E((hx*1.05,.64,-.004),.084,.092),E((kx,.53,-.008),.075,.082),E((kx,.47,-.004),.073,.080),E((kx,.425,.0),.062,.068),E((kx,.40,.002),.050,.055)],'#2c3138',20,(1,1),W=w,bump=.012,seed=s+3)
    w=one('shin_'+S); pr=[(.43,.049,.055,.004),(.37,.055,.063,.012),(.30,.055,.064,.016),(.22,.048,.054,.014),(.15,.041,.046,.012),(.095,.041,.050,.008)]
    def wrap(P,UV,C,ax=kx): k=((P[...,1]*26+np.arctan2(P[...,2],P[...,0]-ax)/6.283*1.)%1.); return C*np.where(k<.16,.55,np.where(k<.3,.9,1.))[...,None]
    shirt.loft([E((kx+(ax-kx)*(1-(y-.095)/.34),y,z),rx,rz) for y,rx,rz,z in np.array([[np.interp(t,np.linspace(0,1,6),[q[i] for q in pr]) for i in range(4)] for t in np.linspace(0,1,26)])],'#cfc6b0',20,(6,5),W=w,tint=wrap)
    for h in(.14,.19,.245,.30,.355): r=np.interp(h,[q[0] for q in pr][::-1],[q[1] for q in pr][::-1])+.004; z0=np.interp(h,[q[0] for q in pr][::-1],[q[3] for q in pr][::-1]); rz=np.interp(h,[q[0] for q in pr][::-1],[q[2] for q in pr][::-1])+.004; leath.loft([(V(kx+(ax-kx)*.6,h-.006,z0),X*r+Y*.018*s,-Zv*rz),(V(kx+(ax-kx)*.6,h+.001,z0),X*(r+.004)+Y*.018*s,-Zv*(rz+.004)),(V(kx+(ax-kx)*.6,h+.008,z0),X*r+Y*.018*s,-Zv*rz)],'#3c2517',16,W=w)
    f=weigh(('foot_'+S,-.05),('foot_'+S,1.))(V(0,0,0),Y); sole=[]
    for z,rx,hh,y0 in((.085,.020,.030,.040),(.075,.036,.045,.046),(.04,.043,.055,.052),(-.01,.043,.052,.050),(-.07,.047,.038,.040),(-.125,.050,.031,.036),(-.165,.042,.027,.036),(-.192,.024,.021,.043),(-.205,.006,.008,.056)): sole.append((V(ax+.012*s*(z<-.05),y0,z),X*rx,Y*hh,2.6))
    leath.loft(sole,'#54341f',18,(1,1),cap=(True,True),W=f); leath.loft([E((ax,.075,.02),.047,.056),E((ax,.105,.016),.046,.053),E((ax,.115,.014),.043,.050)],'#4a2d1b',18,W=f)
# the long shirt: body, skirt, sleeves
shirt.loft([E((0,.98,0),.168,.125),E((0,1.06,0),.158,.118),E((0,1.16,-.002),.166,.122),E((0,1.28,-.004),.184,.130,2.2),E((0,1.38,-.002),.186,.122,2.3),E((0,1.45,.0),.150,.095),E((0,1.485,.002),.085,.075),E((0,1.515,0),.066,.064)],CREAM,28,(8,5),W=up,bump=.006)
def skw(P):   # the skirt follows the thighs a little
    J=np.zeros((len(P),4),int); W=np.zeros((len(P),4)); k=np.clip((.93-P[:,1])/.30,0,1)*.62; sd=np.clip(P[:,0]/.24+.5,0,1); J[:,0]=BI['hips']; J[:,1]=BI['leg_r']; J[:,2]=BI['leg_l']; W[:,0]=1-k; W[:,1]=k*sd; W[:,2]=k*(1-sd); return J,W
def hem(P,UV,C):   # cross stitch in red along the hem
    a=np.arctan2(P[...,2],P[...,0]); y=P[...,1]; u=((a/6.2832*26)%1.); bnd=(y<.735)&(y>.70); pat=(np.abs(u-.5)*2+np.abs((y-.7175)/.0175))<1.; ln=((y<.70)&(y>.692))|((y>.737)&(y<.745)); return np.where(((bnd&pat)|ln)[...,None],hexc(RED),C)
yy=np.r_[np.linspace(1.0,.75,8),np.linspace(.745,.685,13)]; shirt.loft([E((0,y,0),np.interp(y,[.68,.85,1.0],[.232,.195,.168]),np.interp(y,[.68,.85,1.0],[.185,.152,.126])) for y in yy],CREAM,110,(9,3),W=skw,bump=.022,seed=8,tint=hem)
for s,S in((1,'r'),(-1,'l')):
    a,b,c,d=[BP[n+S] for n in('arm_','fore_','hand_','fing_')]; dr=b-a; dr/=np.linalg.norm(dr); d2=c-b; d2/=np.linalg.norm(d2); L1,L2=np.linalg.norm(b-a),np.linalg.norm(c-b)
    w=weigh(('chest',-.07),('arm_'+S,.07),('arm_'+S,L1-.05),('fore_'+S,L1+.05),('fore_'+S,L1+.9))(a,dr)
    def fr(p,ax,rx,rz): u=np.cross(ax,Zv); u/=np.linalg.norm(u); v=np.cross(u,ax); return (p,u*rx,v*rz)
    def emb(P,UV,C,a=a,dr=dr):   # the red cloth flower on the sleeve
        t=(P-a)@dr; q=P-a-t[...,None]*dr; an=np.arctan2(q[...,2],q[...,0]*s); u=an/.5; v=(t-.115)/.055; r=np.abs(u)+np.abs(v); ck=(np.floor(u*4)+np.floor(v*4))%2==0; ring=(np.abs(t-.205)<.006)|((np.abs(t-.222)<.007)&(np.floor(an*9)%2==0)); return np.where((((r<1.)&(ck|(r<.35)))|ring)[...,None],hexc(RED),C)
    R=[fr(a+V(-.060*s,.010,0),dr,.040,.056),fr(a+V(-.018*s,-.002,0),dr,.054,.064)]+[fr(a+dr*t,dr,np.interp(t,[.03,.12,L1-.02],[.058,.058,.055]),np.interp(t,[.03,.12,L1-.02],[.066,.063,.058])) for t in np.linspace(.03,L1-.02,26)]+[fr(b+d2*.02,d2,.059,.062),fr(b+d2*.07,d2,.058,.060),fr(b+d2*.11,d2,.046,.048)]
    shirt.loft(R,CREAM,44,(3,5),W=w,bump=.018,seed=s+11,tint=emb); wf=one('fore_'+S)
    leath.loft([fr(b+d2*t,d2,r,r*.94) for t,r in((.095,.049),(.10,.052),(.15,.049),(.21,.042),(.235,.040),(.24,.037))],'#4b2b1a',20,(1,1),W=wf)   # bracers
    for t in(.125,.205): leath.loft([fr(b+d2*(t+q),d2,np.interp(t,[.1,.21],[.0525,.0435])+e,np.interp(t,[.1,.21],[.050,.0415])+e) for q,e in((-.008,0),(-.004,.003),(.004,.003),(.008,0))],'#2f1a10',18,W=wf)
    # the hand: palm towards the thigh, fingers a little bent
    wh=weigh(('fore_'+S,-.03),('hand_'+S,.01),('hand_'+S,.5))(c,d2); wfi=weigh(('hand_'+S,-.012),('fing_'+S,.012),('fing_'+S,.5))(d,d2); fw,sd=-Zv,np.cross(d2,-Zv)*s; sd/=np.linalg.norm(sd); wid=-Zv; thk=X*1.0
    skin.loft([(c-d2*.03,wid*.026,thk*.021),(c,wid*.027,thk*.020),(c+d2*.025,wid*.036,thk*.019,2.5),(c+d2*.06,wid*.041,thk*.017,2.8),(c+d2*.088,wid*.040,thk*.014,2.8),(c+d2*.096,wid*.034,thk*.009)],'#b98362',18,(1,1),cap=(False,True),W=wh)
    for i,(o,ln,r) in enumerate(((.031,.074,.0092),(.010,.083,.0098),(-.011,.077,.0094),(-.031,.060,.0082))):
        p=c+d2*.082+wid*o; inn=-X*s; q=[p]; 
        for k,(f_,an) in enumerate(((.42,.28),(.33,.62),(.25,.95))): q.append(q[-1]+(d2*math.cos(an)+inn*math.sin(an))*ln*f_)
        rr=[r*1.04,r,r*.96,r*.80]; ring=[]
        for k in range(4): ax=(q[min(k+1,3)]-q[max(k-1,0)]); ax/=np.linalg.norm(ax); v=np.cross(ax,wid); v/=np.linalg.norm(v); ring.append((q[k],wid*rr[k],v*rr[k]))
        ring.append((q[3]+(q[3]-q[2])*.28,wid*r*.45,ring[-1][2]*.45)); skin.loft(ring,'#b47d5d',10,(1,1),cap=(False,True),W=wfi)
    p=c+d2*.022+wid*.026; q=[p,p+wid*.022+d2*.026-X*s*.004,p+wid*.030+d2*.054-X*s*.012,p+wid*.028+d2*.074-X*s*.018]; skin.loft([(q[k],np.cross(d2,X)*r,X*r) for k,r in enumerate((.0135,.0125,.0105,.0065))],'#b47d5d',10,(1,1),cap=(False,True),W=wh)
# the sheepskin: hide outside, wool at every edge, open in front
def vest():
    n=40; th=np.linspace(-np.pi/2+.34,1.5*np.pi-.34,n); rows=[]; ys=[1.005,1.06,1.13,1.22,1.30,1.37,1.425,1.455]; rx=[.187,.180,.184,.198,.204,.198,.178,.140]; rz=[.145,.139,.142,.150,.150,.142,.122,.100]
    for y,a,b in zip(ys,rx,rz): rows.append(np.stack([a*np.cos(th)*(1+.012*np.sin(th*6+y*9)),np.full(n,y)+.0,b*np.sin(th)],-1))
    P=np.array(rows); P[...,2]*=1
    # arm holes: drop the cells there
    Q=P.reshape(-1,3); R,K=P.shape[:2]; i=np.arange(R*K).reshape(R,K); t=[]
    for r in range(R-1):
        for k in range(K-1):
            m=(P[r,k]+P[r+1,k+1])/2
            if abs(m[0])>.150 and m[1]>1.30 and abs(m[2])<.072: continue
            a,b,c,d=i[r,k],i[r,k+1],i[r+1,k+1],i[r+1,k]; t+=[[a,b,c],[a,c,d]]
    t=np.array(t); N=np.zeros_like(Q); fn=np.cross(Q[t[:,1]]-Q[t[:,0]],Q[t[:,2]]-Q[t[:,0]])
    for k in range(3): np.add.at(N,t[:,k],fn)
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); sg=np.sign((N*(Q-V(0,1.2,0))*[1,0,1]).sum(1).mean()); N*=sg; t=t if sg>0 else t[:,::-1]
    C=np.tile(hexc('#8a6337'),(len(Q),1)); leath.add(Q,N,np.c_[np.tile(np.linspace(0,3,K),R),np.repeat(np.linspace(0,1.6,R),K)],C,t,up(Q)); return P
VP=vest(); WOOL='#c8bb9c'
def tube(path,r,mat,col,W,n=9,bump=.22,seed=0):
    path=np.array(path,float); L=[]
    for k,p in enumerate(path):
        ax=path[min(k+1,len(path)-1)]-path[max(k-1,0)]; ax/=np.linalg.norm(ax)+1e-9; u=np.cross(ax,Y if abs(ax[1])<.9 else Zv); u/=np.linalg.norm(u); v=np.cross(ax,u); q=r*(1+.16*math.sin(k*2.3+seed)); L.append((p,u*q,v*q))
    mat.loft(L,col,n,(1,len(path)*.3),cap=(True,True),W=W,bump=bump,seed=seed)
tube([VP[0,k] for k in range(0,40,1)],.017,fur,WOOL,up,seed=1); tube([VP[r,0] for r in range(8)]+[V(-.075,1.475,-.05)*[np.sign(VP[7,0,0]),1,1]],.016,fur,WOOL,up,seed=2); tube([VP[r,-1] for r in range(8)]+[V(.075,1.475,-.05)*[np.sign(VP[7,-1,0]),1,1]],.016,fur,WOOL,up,seed=3)
tube([V(.092*math.cos(a),1.478+.014*math.sin(a),.085*math.sin(a)+.004) for a in np.linspace(-.5,np.pi+.5,18)],.026,fur,WOOL,up,seed=4)
for s in(1,-1): tube([V(s*(.172+.014*math.cos(a)),1.372+.085*math.sin(a),.082*math.cos(a)) for a in np.linspace(0,2*np.pi,20)],.014,fur,WOOL,up,seed=5+s)
# belt, buckle, strap, bag, flask
wb=one('hips'); leath.loft([E((0,y,0),.190+e,.149+e) for y,e in((.975,0),(.978,.006),(1.022,.006),(1.026,0))],'#3a2114',30,(4,.3),W=wb); metal=M('metal','metal')
metal.box((-.028,.970,-.168),(.028,1.030,-.158),'#9a7a3c',W=wb)
N_=60; st=[]
for k in range(N_+1):
    a=2*np.pi*k/N_; y=1.235+.205*math.cos(a+.0); rx=np.interp(y,[1.0,1.13,1.22,1.34,1.42,1.455],[.198,.194,.208,.214,.196,.165]); rz=np.interp(y,[1.0,1.13,1.22,1.34,1.42,1.455],[.158,.154,.162,.162,.142,.118]); x=-math.cos(a)*rx*.86; z=-math.sin(a)*math.sqrt(max(0,1-(x/rx)**2))*rz; st.append(V(x,y,z if k%N_ and k!=N_//2 else 0))
P=np.array(st); P[:,2]=np.convolve(np.r_[P[-4:-1,2],P[:,2],P[1:4,2]],np.ones(5)/5,'valid')[1:-1]; T_=np.gradient(P,axis=0); T_/=np.linalg.norm(T_,axis=1,keepdims=True); O=P*[1,0,1]; O/=np.maximum(np.linalg.norm(O,axis=1,keepdims=True),1e-6); wv=np.cross(T_,O); G=np.stack([P-wv*.021,P-wv*.019+O*.006,P+wv*.019+O*.006,P+wv*.021],1); leath.grid(G,np.stack(np.broadcast_arrays(np.array([0,.1,.4,.5])[None],np.linspace(0,8,N_+1)[:,None]),-1),np.tile(hexc('#462a1a'),(N_+1,4,1)),W=up(G.reshape(-1,3)))
c,s_=math.cos(.35),math.sin(.35); wb2=weigh(('hips',0.),('leg_r',2.))(V(0,1,0),-Y)
leath.loft([(V(.215,y,.015),Zv*rz,X*rx,3.2) for y,rz,rx in((.80,.070,.022),(.805,.082,.034),(.88,.084,.040),(.945,.078,.032),(.955,.070,.020))],'#5a3a24',20,(1,1),cap=(True,True),W=wb2); leath.loft([(V(.222,y,.015),Zv*rz,X*rx,3.2) for y,rz,rx in((.865,.070,.036),(.87,.086,.043),(.95,.084,.037),(.965,.075,.026))],'#4a2e1c',20,(1,1),cap=(False,True),W=wb2)
metal.box((.264,.868,.005),(.270,.888,.025),'#9a7a3c',W=wb2); leath.lathe((-.212,.86,-.03),[(0,0),(.030,.003),(.036,.03),(.034,.07),(.016,.095),(.014,.115),(0,.117)],'#7a5a34',14,W=wb2)
# head
def face(P,UV,C):
    d=P-V(0,1.62,-.005); a=np.arctan2(d[...,0],-d[...,2]); y=P[...,1]; br=(np.abs(a)<1.55)&(y<1.600-.030*np.cos(np.clip(a*1.5,-1.5,1.5)))&(y>1.50); mu=(np.abs(a)<.42)&(y<1.603)&(y>1.588-.012*np.abs(a)); eb=(np.abs(np.abs(a)-.38)<.20)&(np.abs(y-1.665+.01*np.abs(np.abs(a)-.3))<.0055); hr=(np.abs(a)>1.62)&(y>1.535); ey=(np.abs(np.abs(a)-.36)<.085)&(np.abs(y-1.645)<.0055); C=np.where((br|mu|eb|hr)[...,None],hexc('#1b1614'),C); C=np.where(ey[...,None],hexc('#241a14'),C); ck=np.exp(-((np.abs(a)-.62)**2/.06+(y-1.618)**2/.0006)); return C*(1+ck[...,None]*V(.12,-.10,-.10))
wh=weigh(('chest',-.04),('head',.03),('head',.5))(BP['head'],Y); hs=[(1.47,.060,.060,.006),(1.50,.056,.058,.004),(1.525,.055,.062,.0),(1.535,.060,.075,-.008),(1.55,.066,.086,-.014),(1.575,.072,.093,-.010),(1.60,.0765,.096,-.006),(1.63,.079,.099,-.002),(1.66,.081,.102,.002),(1.69,.081,.103,.004),(1.72,.077,.098,.006),(1.75,.062,.080,.008),(1.77,.030,.040,.008)]
ys=np.linspace(1.47,1.77,64); hd=M('m_face','skin'); R=[E((0,y,np.interp(y,[h[0] for h in hs],[h[3] for h in hs])),np.interp(y,[h[0] for h in hs],[h[1] for h in hs]),np.interp(y,[h[0] for h in hs],[h[2] for h in hs]),2.15) for y in ys]; hd.loft(R,'#bd8766',90,(1,1),W=wh,tint=face)
hd.loft([(V(0,1.655,-.100),X*.008,-Zv*.008),(V(0,1.635,-.108),X*.011,-Zv*.014),(V(0,1.615,-.113),X*.016,-Zv*.019),(V(0,1.605,-.106),X*.016,-Zv*.014)],'#b67c5c',12,(1,1),cap=(True,True),W=one('head'))
for s in(1,-1): hd.loft([(V(s*.080,1.60,.012),Zv*.010,X*.005),(V(s*.088,1.625,.012),Zv*.017,X*.007),(V(s*.090,1.648,.014),Zv*.019,X*.006),(V(s*.084,1.662,.014),Zv*.010,X*.004)],'#b27757',10,(1,1),cap=(True,True),W=one('head'))
for k in range(7): a=(k-3)*.34; tube([V(math.sin(a)*.066,1.575,-math.cos(a)*.094-.008),V(math.sin(a)*.060,1.545,-math.cos(a)*.100-.010),V(math.sin(a)*.044,1.512-.010*math.cos(a*2),-math.cos(a)*.096-.010)],.017,hd,'#1b1614',one('head'),8,.15,k)
tube([V(-.046,1.588,-.094),V(-.02,1.599,-.108),V(0,1.601,-.110),V(.02,1.599,-.108),V(.046,1.588,-.094)],.0085,hd,'#1b1614',one('head'),8,.1,1)
# the black lambskin hat
ht=M('m_cap','fur'); ht.loft([E((0,y,.004+.10*(y-1.68)),rx,rz) for y,rx,rz in((1.662,.083,.104),(1.656,.094,.115),(1.672,.101,.121),(1.700,.102,.122),(1.722,.096,.115),(1.727,.090,.108),(1.76,.092,.109),(1.81,.096,.110),(1.85,.097,.109),(1.873,.090,.101),(1.882,.064,.074),(1.880,.02,.02))],'#1d1f23',40,(5,3),cap=(False,True),W=one('hat'),bump=.03,seed=9)
write('assets/hunter.glb',[m.done() for m in(skin,cloth,shirt,leath,fur,metal,hd,ht)],B)
# ---------------------------------------------------------------- trees: a crown of leaf sprays round a real trunk
def leaftex(path,cols,n=150,long=1.9):
    S=1024; im=np.zeros((S,S,4),np.float32); q=np.random.default_rng(3)
    for c in cols[:1]: im[...,:3]=c
    for k in range(7): a=q.uniform(0,6.28); cv2.line(im,(S//2,S//2),(int(S/2+math.cos(a)*S*.36),int(S/2+math.sin(a)*S*.36)),(38,52,66,255),5,cv2.LINE_AA)
    for i in range(n):
        r=math.sqrt(q.random())*.40*S; a=q.uniform(0,6.28); c=V(S/2+math.cos(a)*r,S/2+math.sin(a)*r); d=a+q.normal(0,.7); L=q.uniform(40,62); W_=L/long/2; t=np.linspace(0,1,9); e=np.array([math.cos(d),math.sin(d)]); f=np.array([-e[1],e[0]]); up_=[c+e*L*(u-.3)+f*W_*math.sin(math.pi*u**.85) for u in t]; dn=[c+e*L*(u-.3)-f*W_*math.sin(math.pi*u**.85) for u in t]; col=np.array(cols[int(q.integers(len(cols)))])*q.uniform(.72,1.15)
        cv2.fillPoly(im,[np.int32(up_+dn[::-1])],(*col,255),cv2.LINE_AA); cv2.fillPoly(im,[np.int32(up_+[c+e*L*.7,c-e*L*.3])],(*(col*.86),255),cv2.LINE_AA); cv2.line(im,tuple(np.int32(c-e*L*.3)),tuple(np.int32(c+e*L*.66)),(*(col*1.25),255),1,cv2.LINE_AA)
    a=im[...,3].copy(); rgb=im[...,:3].copy(); m=(a>20).astype(np.uint8); 
    for _ in range(12): bl=cv2.blur(rgb*m[...,None],(9,9)); w=cv2.blur(m.astype(np.float32),(9,9)); rgb=np.where(m[...,None]>0,rgb,np.where(w[...,None]>0,bl/np.maximum(w,1e-4)[...,None],rgb)); m=(w>0).astype(np.uint8)|m
    cv2.imwrite(path,np.dstack([rgb,a]).clip(0,255).astype(np.uint8))
leaftex('assets/tex/leaves.png',[(52,104,92),(44,92,78),(60,120,112),(40,84,66)])
def tree(name,seed,h=3.0,cr=2.1,crown=True):
    q=np.random.default_rng(seed); bk=M(name+'_bark','bark'); lf=M(name+'_leaves','leaves'); tips=[]
    def limb(p,d,L,r,lv):
        n=5; P=[p]; 
        for k in range(n): d=d+q.normal(0,.13,3)+V(0,.07,0); d/=np.linalg.norm(d); P.append(P[-1]+d*L/n)
        R=[]; 
        for k in range(n+1):
            ax=P[min(k+1,n)]-P[max(k-1,0)]; ax/=np.linalg.norm(ax); u=np.cross(ax,Zv if abs(ax[2])<.9 else X); u/=np.linalg.norm(u); rr=r*(1-.55*k/n)*(1.35 if lv==0 and k==0 else 1); R.append((P[k],u*rr,np.cross(ax,u)*rr))
        bk.loft(R,'#6a5a4a',10 if lv==0 else 6,(max(1,round(r*9)),L*.9),bump=.05 if lv==0 else 0)
        if lv<2:
            for k in range(5 if lv==0 else 3): a=k*2.4+q.uniform(0,1); t=q.uniform(.55,1.) if lv==0 else q.uniform(.4,1.); i=int(t*n); nd=V(math.cos(a),q.uniform(.35,.9),math.sin(a)); limb(P[i],nd/np.linalg.norm(nd),L*q.uniform(.55,.72),r*.48,lv+1)
        else: tips.append(P[-1]); tips.append(P[3])
    if crown: limb(V(0,-.1,0),V(0,1.,0),h,.27,0); c0=np.mean(tips,0)
    else: c0=V(0,.5,0); tips=[V(math.cos(a)*q.uniform(.1,.75),q.uniform(.15,.95),math.sin(a)*q.uniform(.1,.75)) for a in q.uniform(0,6.28,26)]
    extra=[c0+(lambda v:v/np.linalg.norm(v)*q.uniform(.75,1.)*V(cr,cr*.82,cr))(q.normal(0,1,3)) for _ in range(95 if crown else 0)]; LB=[c0+V(q.normal(0,.55)*cr,q.uniform(-.25,.55)*cr,q.normal(0,.55)*cr) for _ in range(7)]; extra=[LB[i%7]+(e-c0)*q.uniform(.42,.62) for i,e in enumerate(extra)]; sz0=.80 if crown else .48
    for p in tips+extra:
        for _ in range(4):
            o=p+q.normal(0,.16 if crown else .08,3); nn=o-c0+q.normal(0,.5,3); nn/=np.linalg.norm(nn); u=np.cross(nn,q.normal(0,1,3)); u/=np.linalg.norm(u); v=np.cross(nn,u); s=sz0*q.uniform(.75,1.2); P=np.array([o-u*s-v*s,o+u*s-v*s,o+u*s+v*s,o-u*s+v*s])+[[0,0,0]]; NN=(P-c0)+V(0,.5,0); NN/=np.linalg.norm(NN,axis=1,keepdims=True); dep=np.clip(np.linalg.norm((o-c0)/V(cr,cr*.8,cr)),0,1); sh=(.38+.62*dep**1.5)*(.75+.25*np.clip((o[1]-c0[1])/cr+.5,0,1))*q.uniform(.9,1.1); lf.add(P,NN,np.array([[0,1],[1,1],[1,0],[0,0]],float),np.tile([sh,sh,sh,q.random()],(4,1)),[[0,1,2],[0,2,3]])
    L=[lf.done()]; return ([bk.done()] if crown else [])+L
write('assets/tree_a.glb',tree('a',5)); write('assets/tree_b.glb',tree('b',12,3.5,2.4)); write('assets/bush.glb',tree('c',3,1.,.9,False))
# ---------------------------------------------------------------- the herb table and what stands on it (top at 0.92 m)
T=.92; pr={}
def item(name): pr[name]=[]; return name
def mk(name,mat): m=M(name+'__'+mat,mat); pr.setdefault(name,[]).append(m); return m
w=mk('table','wood'); 
for i in range(5): z=-.42+i*.17; w.box((-1.05+g.uniform(-.02,.02),T-.055,z),(1.05+g.uniform(-.02,.02),T+g.uniform(-.004,0),z+.165),['#7d6148','#735840','#856a50','#6c523b','#7a5f45'][i])
for x in(-.92,.92):
    for z in(-.32,.32): w.box((x-.05,0,z-.05),(x+.05,T-.055,z+.05),'#5f4733')
    w.box((x-.035,.16,-.32),(x+.035,.24,.32),'#574130'); w.box((x-.03,T-.16,-.36),(x+.03,T-.055,.36),'#574130')
w.box((-.92,.17,-.03),(.92,.23,.03),'#574130')
m=mk('mortar','stone'); m.lathe((0,0,0),[(0,0),(.066,0),(.070,.012),(.056,.030),(.066,.050),(.092,.088),(.100,.125),(.101,.136),(.092,.137),(.084,.110),(.064,.070),(.034,.050),(0,.046)],'#8d8678',36,(4,2),bump=.006)
m=mk('pestle','wood'); m.lathe((0,0,0),[(0,-.002),(.022,.002),(.028,.018),(.024,.04),(.015,.075),(.0135,.13),(.017,.175),(.020,.192),(.012,.205),(0,.207)],'#9a7a58',18,(1,1))
m=mk('mash','herb'); m.lathe((0,0,0),[(0,.066),(.030,.064),(.052,.061),(.066,.056)],'#ffffff',24,(1,1),bump=.10)
def herb(name,stem,bloom,leaf,seed,kind):
    q=np.random.default_rng(seed); s=mk(name,'herb'); 
    for k in range(13):
        a=q.uniform(-.30,.30); o=V(q.normal(0,.010),.012+q.uniform(0,.022),.085); d=V(math.sin(a),q.uniform(-.02,.10),-math.cos(a)); L=q.uniform(.19,.26); P=[o+d*L*t+V(0,.012*math.sin(t*3),0) for t in np.linspace(0,1,6)]; tube(P,.0022,s,stem,None,5,0,k)
        for t in np.linspace(.35,.97,7):
            for sd in(-1,1): p=o+d*L*t; e=(np.cross(d,Y)*sd+d*.7+Y*q.uniform(-.2,.5)); e/=np.linalg.norm(e); l=q.uniform(.016,.026)*(1.5 if kind==1 else 1); wd=np.cross(e,Y)*l*(.34 if kind!=1 else .16); Q=np.array([p,p+e*l*.5+wd,p+e*l,p+e*l*.5-wd]); s.add(Q,np.tile(Y,(4,1)),np.zeros((4,2)),np.tile(hexc(leaf)*q.uniform(.75,1.2),(4,1)),[[0,1,2],[0,2,3]])
        e=P[-1]
        if kind==0:   # Saint John's wort: five yellow petals
            for b in range(3):
                c=e+q.normal(0,.010,3)+V(0,.006,0)
                for j in range(5): a2=j*1.2566+q.random()*.3; r=V(math.cos(a2),.25,math.sin(a2))*.013; wd=V(-math.sin(a2),0,math.cos(a2))*.0048; s.add(np.array([c,c+r*.6+wd,c+r,c+r*.6-wd]),np.tile(Y,(4,1)),np.zeros((4,2)),np.tile(hexc(bloom)*q.uniform(.85,1.1),(4,1)),[[0,1,2],[0,2,3]])
        else:
            for b in range(5): s.lathe(e+q.normal(0,.009,3),[(0,-.004),(.004,-.001),(.004,.002),(0,.005)],bloom,6)
    for a in(0,1): s.loft([(V(0,.022,.050+a*.006),X*.022,Y*.020),(V(0,.022,.056+a*.006),X*.022,Y*.020)],'#b9a67c',12)
herb('wort','#7a5a34','#e0b52c','#5f7a35',1,0); herb('worm','#8a9078','#c0b25a','#93a088',2,1); herb('mint','#5a4a3a','#8c6a9a','#47703c',3,2)
b_=mk('jug','clay'); b_.lathe((0,0,0),[(0,0),(.052,0),(.060,.01),(.082,.06),(.086,.10),(.072,.15),(.046,.185),(.040,.205),(.050,.232),(.046,.233),(.036,.205),(.03,.18)],'#8a5536',32,(3,2)); tube([V(.044,.215,0),V(.088,.205,0),V(.108,.165,0),V(.100,.12,0),V(.084,.09,0)],.009,b_,'#8a5536',None,10,0)
p_=mk('pot','iron'); p_.lathe((0,0,0),[(0,.0),(.06,.004),(.105,.035),(.122,.085),(.114,.13),(.118,.142),(.126,.146),(.126,.152),(.112,.150),(.106,.13),(.112,.085),(.095,.04),(.05,.014),(0,.012)],'#3b3a3c',36,(3,2))
for k in range(3): a=k*2.094+.5; tube([V(.07*math.cos(a),.02,.07*math.sin(a)),V(.085*math.cos(a),-.03,.085*math.sin(a))],.010,p_,'#343335',None,7,0)
l_=mk('brew','brew'); l_.lathe((0,0,0),[(0,.100),(.05,.100),(.1095,.100)],'#ffffff',32,(1,1))
h_=mk('hearth','brick'); 
for j in range(3):
    for k in range(9): a=(k+(j%2)*.5)*2*np.pi/9; c_,s_=math.cos(a),math.sin(a); R_=np.array([[c_,0,s_],[0,1,0],[-s_,0,c_]]); h_.box((-.026,0,-.062),(.026,.046,.062),['#8a5039','#7a4433','#955c42'][(j+k)%3],R_,(c_*.145,j*.049,-s_*.145),uvs=3.)
c_=mk('coals','coal')
for k in range(46): a=g.uniform(0,6.28); r=.115*math.sqrt(g.random()); z=g.uniform(.012,.022); c_.loft([(V(r*math.cos(a),.055-z*.7+g.uniform(0,.02),r*math.sin(a)),X*.004,Zv*.004),(V(r*math.cos(a),.062,r*math.sin(a)),X*z,Zv*z*.8),(V(r*math.cos(a),.062+z*.8,r*math.sin(a)),X*z*.5,Zv*z*.5)],[g.random()]*3,6,cap=(True,True),bump=.1,seed=k)
b_=mk('bottle','bottle'); b_.lathe((0,0,0),[(0,.004),(.030,.0),(.036,.006),(.037,.06),(.034,.085),(.016,.11),(.0125,.135),(.017,.142),(.017,.150),(.012,.151),(.011,.13),(.014,.11),(.031,.083),(.033,.06),(.032,.010),(0,.009)],'#9fb39a',28,(1,1)); k_=mk('cork','wood'); k_.lathe((0,0,0),[(0,.128),(.0095,.128),(.0125,.160),(0,.161)],'#a58255',14); f_=mk('fill','brew'); f_.lathe((0,0,0),[(0,.0),(.0315,.0),(.0325,.5),(.0325,1.),(0,1.)],'#ffffff',24)
b_=mk('bellows','leather'); wd_=mk('bellows','wood')
def leafsh(y0,y1,sc,mat,col): a=np.linspace(0,2*np.pi,30); S_=np.stack([.085*sc*np.sin(a)*(1+.25*np.cos(a)),np.zeros(30),.13*sc*np.cos(a)],-1); mat.grid(np.array([S_*.01+[0,y0,0],S_+[0,y0,0],S_+[0,y1,0],S_*.01+[0,y1,0]]),np.zeros((4,30,2)),np.tile(hexc(col),(4,30,1)),True)
leafsh(.0,.012,1.,wd_,'#7a5b3e'); leafsh(.012,.055,.94,b_,'#5b3a26'); leafsh(.055,.067,1.,wd_,'#7a5b3e'); tube([V(0,.033,-.12),V(0,.033,-.20),V(0,.033,-.26)],.011,wd_,'#3b3a3c',None,10,0); tube([V(0,.061,.12),V(0,.061,.22)],.013,wd_,'#6b4e35',None,10,0)
k_=mk('candle','wax'); k_.lathe((0,0,0),[(0,0),(.016,0),(.0155,.10),(.012,.107),(0,.104)],'#d9c9a0',16); k_.lathe((.0,.0,.0),[(.050,.0),(.052,.006),(.018,.010)],'#6a5a3a',20)
b_=mk('book','leather'); b_.box((-.165,0,-.115),(.165,.010,.115),'#5a2f22'); pg=mk('book','page')
for s in(-1,1): u=np.linspace(0,1,10); P=np.array([[V(s*.158*a,.010+.020*math.sin(math.pi*min(1,a*1.15))**.7*(1 if a<.87 else .6) if a>0 else .010,z) for a in u] for z in(-.108,.108)]); pg.grid(P,np.array([[[.5+s*a*.5,z] for a in u] for z in(0,1)]),np.ones((2,10,3)),flip=(s>0)); pg.box((min(0,s*.158),.0101,-.108),(max(0,s*.158),.020,.108),'#cbbd98')
for n in pr: pass
write('assets/props.glb',[m.done() for L in pr.values() for m in L]); print(list(pr))
