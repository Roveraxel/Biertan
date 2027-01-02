# Sighisoara as a place to walk in: the same town the 2D map was rendered from (godot/tools/blender/town), as meshes for Godot.
# from godot3d/: python3 tools/town3d.py      needs the work folder /tmp/w/town (class.png, slots)
import sys,os,re,math,json,struct,time
T2='/tmp/w/town'; os.chdir(T2); sys.path.insert(0,T2); OUT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))) if os.path.isabs(__file__) else '/home/claude/biertan-2026-10-17_12-50-44/godot3d'
import numpy as np,types
src=open('lib.py').read()
def sub(a,b,n=1):
    global src; assert a in src,a[:70]; src=src.replace(a,b) if n==0 else src.replace(a,b,n)
# glass knows it is glass
sub("elif t in('win','lancet','slit','dark'): bk(FLAT,1)","elif t in('win','lancet'): bk(GLASS,0 if t=='win' else 1)\n        elif t in('slit','dark'): bk(FLAT,1)")
sub("ROCK,BRICK=range(1,19)","ROCK,BRICK,GLASS=range(1,20)")
# the sides and the backs of the houses were never seen from the south: they get windows too
sub("if (sides is None or sides[s]) and D>4 and nn[1]<.25:","if (sides is None or sides[s]) and D>4:")
sub("    m.poly([A+ey*D+ex*L,A+ey*D,A+ey*D+Z*h,A+ey*D+ex*L+Z*h],wall,ramp)\n    o=over;","""    gb=np.random.default_rng(seed+900); hb_=[]; nb=max(1,int(round((L-1.)/2.6)))
    for i in range(nb):
        c=(i+.5)/nb*L+gb.uniform(-.2,.2)
        if fl==2 and gb.random()<.85: w=gb.uniform(.38,.46); hb_.append((c-w,zu,c+w,zu+1.2,'win',0.))
        if i==nb//2 and wall!=PLANKV: hb_.append((c-.5,0.,c+.5,min(2.05,h-.25),'door',.25))
        elif gb.random()<.5: hb_.append((c-.32,1.,c+.32,1.7,'win',0.))
    face(m,A+ey*D+ex*L,-ex,ey,L,h,hb_,wall,ramp,sd+313)
    o=over;""")
lib=types.ModuleType('lib'); sys.modules['lib']=lib
REC=[]; exec(compile(src,'lib3d','exec'),lib.__dict__)
def out(s,index=None): 
    if len(s.V): REC.append((s.n,lib.GRP[0] or s.n,np.array(s.V,np.float32),np.array(s.T,np.float32),s.F,s.smooth))
lib.Mesh.out=out
town=open('town.py').read(); main=town[town.index("    ZH=5.\n"):]; main=main[:main.index("    # ---- the ground, and river stones")]
# trees and bushes are planted in Godot: only their places are kept
i,j=main.index("    @grp\n    def tree("),main.index("    for q in((1700,772"); main=main[:i]+"    TREES=[]\n    def tree(x,y,s=1.,ramp=0,z=0.): TREES.append(('tree',*W(x,y,z),s,ramp))\n    def bush(x,y,s=1.,ramp=2,z=0.): TREES.append(('bush',*W(x,y,z),s,ramp))\n"+main[j:]
i=main.index("        for i in range(7): m.box(q(-w+.2"); j=main.index("\n",i); main=main[:i]+'''        gd=Mesh('goods'); gd.smooth=True; gl=Mesh('loaf'); gl.smooth=True
        for i in range(7):   # baskets of apples and onions, loaves, a crock or two
            o=q(-w+.28+i*.47,-.52+g.uniform(-.06,.06),.93); t_=g.random()
            if t_<.5:
                m.lathe(o,[(.13,0),(.19,.15),(.20,.15),(.17,.13)],FLAT,22,12); fk=int(g.choice([12,14,15,10])); n_=12
                for k in range(n_): a=k*2.4; r=.125*math.sqrt(k/n_); gd.lathe(o+np.array([math.cos(a)*r,math.sin(a)*r,.12+.07*(1-k/n_)]),[(0,0),(.034,.02),(.040,.042),(.03,.07),(0,.08)],FLAT,fk,7)
            elif t_<.75: [gl.lathe(o+np.array([u,v,z_]),[(0,0),(.09,.004),(.122,.03),(.125,.05),(.108,.085),(.07,.108),(.03,.117),(0,.119)],FLAT,14,18) for u,v,z_ in((-.1,0,0),(.12,.06,0),(.01,.03,.10))]
            else: gd.lathe(o,[(.09,0),(.15,.10),(.16,.20),(.09,.32),(.11,.36),(.08,.35)],FLAT,int(g.choice([9,6,5])),16)
        gd.out(); gl.out()'''+main[j:]
ns={'__name__':'town3d'}; exec(compile(town[:town.index("# ---------------- the town\n")],'town','exec'),ns); t0=time.time(); exec(compile("if True:\n"+main,'main','exec'),ns); W=lib.W; print('built',len(REC),'things',round(time.time()-t0),'s')
# ------- the market and what people leave by their walls
g2=np.random.default_rng(21); from mathutils.bvhtree import BVHTree as _B; from mathutils import Vector as _V; import cv2 as _c
SRC='/home/claude/biertan-2026-10-17_12-50-44/godot/tools/blender/town/'
def grab(f,names):
    s=open(SRC+f).read().split('\n'); o=[]
    for n in names: i=next(k for k,l in enumerate(s) if l.startswith('def '+n+'(')); j=i+1; o+=(['@grp'] if s[i-1]=='@grp' else [])+[s[i]]+[l for l in s[j:next((k for k in range(j,len(s)) if s[k] and s[k][0] not in ' ') ,len(s))]]
    return '\n'.join(o)
bx={k:getattr(lib,k) for k in dir(lib) if not k.startswith('__')}; bx.update(V3=lambda x,y,z=0.:np.array([x,y,z],float),V=lambda x,y,z=0.:np.array([x,y,z],float),X_=np.array([1.,0,0]),Y_=np.array([0,1.,0]),math=math,np=np)
exec(grab('clib.py.txt',['cy','crate','sack'])+'\n'+grab('vkit.py.txt',['cart','pot']),bx); w2=lambda x,y:W(x,y)[:2]
for x,y,a,l in((1530,800,.55,1),(1868,985,2.7,2),(1905,770,-.5,0),(1120,905,.2,1)): bx['cart'](x,y,a,l)
for q in((1655,985,True,.06),(1838,868,True,-.22),(1760,1010,False,.12)): ns['stall'](*q)
def heap(x,y,k):
    for i in range(k):
        a,b=w2(x,y); u,v=a+g2.uniform(-.8,.8),b+g2.uniform(-.5,.5); t=g2.random()
        if t<.4: bx['crate']('c',u,v,g2.uniform(.45,.75),g2.uniform(0,3))
        elif t<.8: bx['sack']('s',u,v,g2.uniform(.75,1.05),int(g2.choice([60,6,5])),int(g2.choice([14,15,10])) if g2.random()<.5 else None)
        else: ns['barrel'](1360+u*19.8,765-v*9.9,g2.uniform(.8,1.))
for x,y,k in((1618,975,3),(1700,992,4),(1800,852,3),(1880,880,3),(1310,905,3),(1775,945,3),(1560,830,2)): heap(x,y,k)
_cv,_cf,_ck=[],[],[]
for n,grp,V,T,F,sm in REC:
    o=len(_cv); _cv+=[tuple(map(float,v)) for v in V]; _cf+=[[i+o for i in f] for f in F]; _ck+=[int(round(float(T[f[0]][2])))%64 for f in F]
_bv=_B.FromPolygons(_cv,_cf); _cl=_c.imread('class.png',0); put=[]
for _ in range(60000):
    px_,py_=g2.uniform(180,2560),g2.uniform(180,1480)
    if _cl[int(py_*2),int(px_*2)] not in(1,2): continue
    p=W(px_,py_); a=g2.uniform(0,6.283); d=np.array([math.cos(a),math.sin(a),0]); h=_bv.ray_cast(_V(p+[0,0,.6]),_V(d),1.3)
    if h[0] is None or _ck[h[2]] not in(1,3,9) or abs(h[1].z)>.1: continue
    n=np.array(h[1]); n=n if n@d<0 else -n; s=np.array([-n[1],n[0],0]); q=np.array(h[0])+n*.5
    if any(np.linalg.norm(q-b)<4.2 for b in put) or _bv.ray_cast(_V(q+[0,0,6.]),_V((0,0,-1)),7.)[0] is not None and _bv.ray_cast(_V(q+[0,0,2.2]),_V((0,0,-1)),3.)[0] is not None: continue
    ok=all((lambda r:r[0] is not None and _ck[r[2]] in(1,3,9))(_bv.ray_cast(_V(q+s*u+[0,0,z-.6]),_V(-n),.75)) for u in(-1.3,-.7,0,.7,1.3) for z in(.5,1.4))
    if not ok: continue
    put.append(q); t=g2.random(); mx=lambda v:(1360+v[0]*19.8,765-v[1]*9.9)
    if t<.3:
        for u in(-.4,.42)[:int(g2.integers(1,3))]: ns['barrel'](*mx(q+s*u),g2.uniform(.8,1.))
    elif t<.5: bx['crate']('c',q[0],q[1],.7,math.atan2(s[1],s[0])); bx['sack']('s',*(q+s*.75)[:2],.9)
    elif t<.65:
        for u in(-.5,.1,.62): bx['sack']('s',*(q+s*u+n*g2.uniform(-.1,.15))[:2],g2.uniform(.8,1.05))
    else:   # firewood, split and stacked against the wall
        m=lib.Mesh('logs'); w=g2.uniform(1.,2.); 
        for j in range(int(g2.integers(4,8))):
            for i in range(int(w/.17)): c=np.array([q[0],q[1],0])+s*(i*.17-w/2+(j%2)*.08)+np.array([0,0,.09+j*.15])+n*g2.uniform(-.05,.05); m.cyl(c-n*.3,c+n*.22,g2.uniform(.065,.088),lib.FLAT,int(g2.choice([21,22,24])),6); e=c+n*.225; m.poly([e+(s*math.cos(t_)+np.array([0,0,1.])*math.sin(t_))*.06 for t_ in np.linspace(0,6.283,7)[:-1]],lib.FLAT,15)
        m.out()
print('by the walls',len(put))
# ------- boulders: rounded, split and rough
def rocks(V,T,F,lv=2,sink=.35,sq=.55):
    par=list(range(len(V)))
    def fd(i):
        while par[i]!=i: par[i]=par[par[i]]; i=par[i]
        return i
    for f in F:
        for a in f[1:]: par[fd(a)]=fd(f[0])
    gr={}; 
    for f in F: gr.setdefault(fd(f[0]),[]).append(f)
    nz=lambda p,f,s:np.sin(p[:,0]*f+s)*np.cos(p[:,1]*f*1.13+s*2.1)+np.sin(p[:,2]*f*1.07+s*.7+p[:,0]*f*.4)
    PO,FO=[],[]; t0=T[F[0][0]]
    for gi,(k,fs) in enumerate(gr.items()):
        ix=sorted({i for f in fs for i in f}); c=V[ix].mean(0); R=np.linalg.norm(V[ix]-c,axis=1).mean(); tr=[V[[f[0],f[i],f[i+1]]] for f in fs for i in range(1,len(f)-1)]
        for _ in range(lv): tr=[x for t in tr for m in[((t[0]+t[1])/2,(t[1]+t[2])/2,(t[2]+t[0])/2)] for x in(np.array([t[0],m[0],m[2]]),np.array([m[0],t[1],m[1]]),np.array([m[2],m[1],t[2]]),np.array([m[0],m[1],m[2]]))]
        P=np.round(np.concatenate(tr),4); U,inv=np.unique(P,axis=0,return_inverse=True); inv=inv.ravel(); d=U-c; r=np.linalg.norm(d,axis=1); dn=d/np.maximum(r,1e-6)[:,None]; r2=r*(1-sq)+R*sq; w=(U+gi*3.7)
        r2=r2*(1+.10*nz(w,1.7,gi)+.05*nz(w,4.3,gi+1)+.022*nz(w,11.,gi+2)); cr=np.abs(nz(w,2.3,gi+5)); r2-=R*.10*np.exp(-(cr/.10)**2); U=c+dn*r2[:,None]*([1.12,1.12,.95] if sink>.2 else [1,1,1])-[0,0,sink]; o=len(PO); PO+=list(U); FO+=[[int(a)+o for a in t] for t in inv.reshape(-1,3)]
    return np.array(PO,np.float32),np.repeat(t0[None],len(PO),0),FO
for i,(n,grp,V,T,F,sm) in enumerate(REC):
    if n=='rock': V,T,F=rocks(V.astype(float),T,F); REC[i]=(n,grp,V,T,F,True)
    if n=='sack': V,T,F=rocks(V.astype(float),T,F,2,0.,.10); REC[i]=(n,grp,V,T,F,True)
    if n=='hay_load_roof': V,T,F=rocks(V.astype(float),T,F,3,.12,.25); REC[i]=(n,grp,V,T,F,True)
K_=dict(PLASTER=1,TILES=2,STONE=3,WOOD=4,SHINGLE=5,SLATE=6,LEAF=7,FLAT=8,RUBBLE=9,GLAZED=10,METAL=11,THATCH=12,SHUTTER=13,PLANKV=14,GROUND=15,COBBLE=16,ROCK=17,BRICK=18,GLASS=19); KN={v:k.lower() for k,v in K_.items()}
hx=lambda s:np.array([int(s[i:i+2],16) for i in(1,3,5)])/255.
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
ds=open('dress.py').read(); FL={int(a):hx(b) for a,b in re.findall(r"(\d+):'(#[0-9a-f]{6})'",ds[ds.index('FL={'):ds.index('\n',ds.index('FL={'))])}
PL=['#8fa67c','#c08a74','#c49c5e','#8fa3b0','#d2c6aa','#bd8763','#b3a98a','#c67e66']; TI={0:'#9a5038',1:'#8a4731',2:'#7f4a38',3:'#a8664a',4:'#86453a'}
WD={'wood':'#5c4434','plankv':'#6b523e','stone':'#a59a86','rubble':'#a89c86','rock':'#756c60','brick':'#96604a','shingle':'#6a5848','slate':'#565c66','glazed':'#8a7a50','metal':'#7d8480','thatch':'#8a744a','shutter':'#7a452e','ground':'#66703e','cobble':'#80776a','leaf':'#4d6132','glass':'#ffffff'}
V_=[.92,.94,.95,.92,.98,.90,.93,.90]
def tint(k,r):
    n=KN[k]
    if n=='plaster': c=hx(PL[r%8]); return (c*.62+c.mean()*.38)*V_[r%8]
    if n=='tiles': c=hx(TI.get(r,TI[0])); return c*.62+c.mean()*.34
    if n=='flat' and r in(18,19): return hx('#8a7d64' if r==18 else '#5a2f27')
    if n=='flat': c=FL.get(r,hx('#8c8069')); return c*.66+c.mean()*.34*np.array([1.04,1.,.94])
    if n=='plankv' and r==1: return hx('#7d6650')
    if n=='leaf': return hx(['#4f6430','#5c6a34','#48603a','#7a6530'][r%4])
    return hx(WD[n])
COLK={1,2,3,4,5,6,9,10,13,14,15,17,18}; SOLID=('steps','stair','stall','well','bench','hearth','hearth_pot','salt','grating','barrel','logs','grave','fence','garden_wall','garden_cap','yard_leaves','clock_wall','clock_parts','crate','sack','chopping','hay_load_roof')
from mathutils.bvhtree import BVHTree; from mathutils import Vector
bv,bf,colt=[],[],[]; B={}; CELL=36.; g=np.random.default_rng(1)
def add(kind,cell,P3,N,UV,C,smooth): B.setdefault((cell,kind),[]).append((P3,N,UV,C))
faces=[]
for n,grp,V,T,F,sm in REC:
    low=n.split('_')[0]; isleaf='ivy' in n or n in('beds','steps_moss')
    nv=None
    if sm or isleaf and n!='hill_ivy':
        nv=np.zeros_like(V)
        for f in F:
            a=V[f]; c=np.cross(a[1]-a[0],a[2]-a[0]); nv[f]+=c
        nv/=np.maximum(np.linalg.norm(nv,axis=1,keepdims=True),1e-9)
    for f in F:
        q=V[f].astype(float); kr=int(round(float(T[f[0]][2]))); k,r=kr%64,kr//64
        if k in(1,9) and r>=8: continue      # painted rain streaks lie a finger off the wall: they would flicker
        nn=np.zeros(3)
        for i in range(len(q)): nn+=np.cross(q[i],q[(i+1)%len(q)])
        L=np.linalg.norm(nn)
        if L<1e-7 or k not in KN: continue
        nn/=L; faces.append((q,nn,k,r,sm and nv is not None,nv[f] if sm and nv is not None else None,n,isleaf))
        if not isleaf:
            if (k in COLK and L*.5>.9) or n in SOLID or n=='rock': b0=len(bv); bv.extend(map(tuple,q)); bf.append(list(range(b0,b0+len(q))))
            big=L*.5>.35
            if n not in('steps','stair','rock') and ((k in COLK and big) or n in SOLID and L*.5>.05):
                for i in range(1,len(q)-1): colt.append((q[0],q[i],q[i+1]))
print('faces',len(faces)); bvh=BVHTree.FromPolygons(bv,bf)
# slopes to walk on, where there are steps
def quad(a,b,c,d): colt.extend([(a,b,c),(a,c,d)])
top,bot=W(800,776,1.7),W(884,872); hd=(bot-top)*[1,1,0]; hd/=np.linalg.norm(hd); nr=np.array([-hd[1],hd[0],0]); quad(top-nr*2.-hd*1.2,top+nr*2.-hd*1.2,top+nr*2.,top-nr*2.); quad(top-nr*2.,top+nr*2.,bot+nr*2.8+hd*.3,bot-nr*2.8+hd*.3)
a,b=W(628,556,4.8),W(800,776,1.7); hd=(b-a)*[1,1,0]; hd/=np.linalg.norm(hd); nr=np.array([-hd[1],hd[0],0]); up=np.array([0,0,.05]); quad(a-nr*1.2+up-hd*.5,a+nr*1.2+up-hd*.5,b+nr*1.2+up,b-nr*1.2+up)
for s in(-1,1): quad(a+nr*1.25*s-[0,0,1.],b+nr*1.25*s-[0,0,1.],b+nr*1.25*s+[0,0,1.2],a+nr*1.25*s+[0,0,1.2])
# daylight that reaches each corner
H=[]; 
for i in range(18): z=(i+.5)/18; a_=i*2.399963; s_=math.sqrt(1-z*z); H.append((s_*math.cos(a_),s_*math.sin(a_),z))
H=np.array(H); cache={}
def ao(p,n,ce):
    key=(round(p[0]*8),round(p[1]*8),round(p[2]*8),round(n[0]*3),round(n[1]*3),round(n[2]*3))
    if key in cache: return cache[key]
    t=np.cross(n,[0,0,1.] if abs(n[2])<.9 else [1.,0,0]); t/=np.linalg.norm(t); b_=np.cross(n,t); o=Vector(p+(ce-p)*.05+n*.04); hit=0.
    for h in H:
        d=t*h[0]+b_*h[1]+n*h[2]
        if d[2]<-.02 and o.z<.9 : hit+=.35 if o.z/-d[2]<2 else 0
        r_=bvh.ray_cast(o,Vector(d),5.)
        if r_[0] is not None: hit+=1-.75*(r_[3]/5.)
    v=1-.62*min(1.,hit/len(H)); cache[key]=v; return v
def uvof(q,nn):
    if abs(nn[2])>.97: return np.c_[q[:,0],-q[:,1]]
    h=np.cross([0,0,1.],nn); h/=np.linalg.norm(h); sl=np.cross(nn,h); return np.c_[q@h,-(q@sl)]
# nothing in an old town is straight: walls lean and belly, ridges sag. One slow wave for the whole town, so that no seam opens
def crook(p):
    x,y,z=p[:,0],p[:,1],p[:,2]; h_=np.clip(z/5.,0,1.6)
    dx=h_*(.10*np.sin(x*.31+1.7*np.sin(y*.23))+.05*np.sin(y*.83+z*.9+x*.4)+.03*np.sin(y*1.7+z*1.9)); dy=h_*(.10*np.sin(y*.29+1.3*np.sin(x*.27)+2.)+.05*np.sin(x*.79+z*.8+1.)+.03*np.sin(x*1.6+z*2.1+.5))
    dz=np.clip((z-2.2)/4.,0,1)*(.13*np.sin(x*.62+y*.51+.8)+.06*np.sin(x*1.35-y*1.1)); return p+np.c_[dx,dy,dz]
t0=time.time(); SPL=1.05
for q,nn,k,r,sm,nv,n,isleaf in faces:
    name=KN[k]; c=lin(tint(k,r)) if n!='loaf' else lin(hx('#6e4a2a')); name='wood' if name=='flat' and r in(8,9,21,22,24) else name; ce=q.mean(0); cell=(int(ce[0]//CELL),int(ce[1]//CELL)); m=len(q)
    if m==4:
        e=[np.linalg.norm(q[(i+1)%4]-q[i]) for i in range(4)]; nu=max(1,min(24,math.ceil(max(e[0],e[2])/SPL))); nw=max(1,min(24,math.ceil(max(e[1],e[3])/SPL)))
        uu,vv=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nw+1)); uu,vv=uu.ravel()[:,None],vv.ravel()[:,None]; pts=(q[0]*(1-uu)+q[1]*uu)*(1-vv)+(q[3]*(1-uu)+q[2]*uu)*vv
        w=nu+1; idx=[t for j in range(nw) for i in range(nu) for t in(j*w+i,j*w+i+1,(j+1)*w+i+1,j*w+i,(j+1)*w+i+1,(j+1)*w+i)]
        nrm=np.repeat(nn[None],len(pts),0) if not sm else (nv[0]*(1-uu)+nv[1]*uu)*(1-vv)+(nv[3]*(1-uu)+nv[2]*uu)*vv
    else: pts=q; idx=[t for i in range(1,m-1) for t in(0,i,i+1)]; nrm=np.repeat(nn[None],m,0) if not sm else nv
    uv=uvof(pts,nn); A=np.array([ao(p,nn,ce) for p in pts]) if not isleaf else np.full(len(pts),.85)
    var=1.
    if n=='stall_cloth': name='cloth'
    if not isleaf:
        T1=np.cross(nrm,[.31,.52,.79]); T1/=np.maximum(np.linalg.norm(T1,axis=1,keepdims=True),1e-9); T2=np.cross(nrm,T1); p0=crook(pts); nrm=np.cross(crook(pts+T1*.05)-p0,crook(pts+T2*.05)-p0); nrm/=np.linalg.norm(nrm,axis=1,keepdims=True); pts=p0
    if name=='glass': cc=np.array([g.random()<.33,0.,0.]) if r==0 else np.array([.5,1.,0.]); col=np.repeat(cc[None],len(pts),0); uv=(pts-q.min(0))@np.c_[np.cross([0,0,1.],nn),[0,0,1.]]; col[:,2]=g.random()
    else: col=c[None]*A[:,None]
    add(name,cell,pts[idx],nrm[idx],uv[idx],np.c_[col,A][idx],sm)
print('light',round(time.time()-t0),'s',len(cache))
# ------- one glb by hand: a mesh for every square of town and every material
bin_=bytearray(); J=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],accessors=[],bufferViews=[],materials=[],buffers=[]); mats={}
def acc(a,ty,mm=False,ct=5126,target=34962):
    while len(bin_)%4: bin_.append(0)
    J['bufferViews'].append(dict(buffer=0,byteOffset=len(bin_),byteLength=a.nbytes,target=target)); bin_.extend(a.tobytes()); d=dict(bufferView=len(J['bufferViews'])-1,componentType=ct,count=len(a),type=ty)
    if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
    if ct==5121: d['normalized']=True
    J['accessors'].append(d); return len(J['accessors'])-1
tri=0
for (cell,name),L in sorted(B.items()):
    P3,N,UV,C=[np.concatenate([x[i] for x in L]).astype(np.float32) for i in range(4)]; P3=P3[:,[0,2,1]]*[1,1,-1]; N=N[:,[0,2,1]]*[1,1,-1]
    key=np.round(np.c_[P3*500,N*50,UV*200,C*200]).astype(np.int64); _,ui,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
    if name not in mats: mats[name]=len(J['materials']); J['materials'].append(dict(name=name))
    at=dict(POSITION=acc(P3[ui].astype(np.float32),'VEC3',True),NORMAL=acc(N[ui].astype(np.float32),'VEC3'),TEXCOORD_0=acc(UV[ui].astype(np.float32),'VEC2'),COLOR_0=acc((np.clip(C[ui],0,1)*65535).astype(np.uint16),'VEC4',ct=5123)); J['accessors'][-1]['normalized']=True
    J['meshes'].append(dict(name=f'{name}_{cell[0]}_{cell[1]}',primitives=[dict(attributes=at,indices=acc(inv.ravel().astype(np.uint32),'SCALAR',ct=5125,target=34963),material=mats[name])])); J['nodes'].append(dict(name=J['meshes'][-1]['name'],mesh=len(J['meshes'])-1)); J['scenes'][0]['nodes'].append(len(J['nodes'])-1); tri+=len(inv)//3
while len(bin_)%4: bin_.append(0)
J['buffers']=[dict(byteLength=len(bin_))]; js=json.dumps(J).encode(); js+=b' '*(-len(js)%4); open(OUT+'/assets/town.glb','wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(bin_))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bin_),b'BIN\0')+bytes(bin_))
c=np.array(colt,np.float32); c=c[:,:,[0,2,1]]*np.array([1,1,-1],np.float32); c.tofile(OUT+'/assets/town_col.bin'); print('triangles',tri,'collision',len(c),'glb MB',(len(bin_))/1e6)
pt=lambda x,y,z=0.:[float(v) for v in(W(x,y,z)[[0,2,1]]*[1,1,-1])]
json.dump(dict(trees=[[t[0],round(float(t[1]),2),round(float(t[3]),2),round(float(-t[2]),2),round(float(t[4]),2),int(t[5])] for t in ns['TREES']],spots={k:pt(*v) for k,v in dict(start=(1560,905),well=(1420,725),yard=(265,757),yard_in=(265,830),tower=(1560,1180),stall=(1345,900),church=(560,520,5.),chestnut=(1700,772)).items()}),open(OUT+'/assets/town.json','w')); print('trees',len(ns['TREES']))
# ------- where grass stands: on the open ground and on the church hill, never under a roof
import cv2
cl=cv2.imread('class.png',0); gs=np.random.default_rng(8); GR=[]; x0,y0=W(0,1530)[:2]; x1,y1=W(2720,0)[:2]
for _ in range(90000):
    x,y=gs.uniform(x0,x1),gs.uniform(y0,y1); r_=bvh.ray_cast(Vector((x,y,60.)),Vector((0,0,-1.)),80.); z=r_[0].z if r_[0] is not None else 0.
    if z>.05 and abs(z-4.98)>.06: continue
    if z<.05:
        px_,py_=x*19.8+1360,765-y*.5*19.8; c=cl[min(3059,max(0,int(py_*2))),min(5439,max(0,int(px_*2)))]
        if c!=0 and not (c==1 and gs.random()<.10): continue
    GR.append((x,max(z,0.),-y,gs.uniform(.7,1.35)))
np.array(GR,np.float32).tofile(OUT+'/assets/grass.bin'); print('grass',len(GR))
# ------- the ground: what lies where (r street, g earth, b garden bed), a: daylight
import cv2
cl=cv2.imread('class.png',0); w=lambda k:cv2.GaussianBlur((cl==k).astype(np.float32),(0,0),5)
M=np.dstack([w(3),w(1),w(2)]); x0,y0=W(0,1530)[:2]; x1,y1=W(2720,0)[:2]; hh=int((y1-y0)/.22); ww=int((x1-x0)/.22); M=cv2.resize(M,(ww,hh),interpolation=cv2.INTER_AREA); Ag=np.ones((hh,ww),np.float32); up=np.array([0,0,1.])
for j in range(0,hh,2):
    for i in range(0,ww,2):
        o=Vector((x0+(i+1)*.22,y1-(j+1)*.22,.05)); hit=0.
        for h in H[::1]:
            r_=bvh.ray_cast(o,Vector(h),6.)
            if r_[0] is not None: hit+=1-.75*(r_[3]/6.)
        Ag[j:j+2,i:i+2]=1-.85*hit/len(H)
Ag=cv2.GaussianBlur(Ag,(0,0),1.2); cv2.imwrite(OUT+'/assets/ground_mask.png',np.dstack([np.clip(M,0,1),np.clip(Ag,0,1)])*255); print('ground',ww,hh,'rect',x0,y0,x1,y1)
