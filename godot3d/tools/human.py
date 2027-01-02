# The hunter on a real body: MakeHuman (CC0) for the man, Quaternius' Universal Animation Library (CC0) for the bones and how he moves,
# and clothes that were let fall on him by a cloth simulation. from godot3d/: python3 tools/human.py   -> assets/hunter.glb
import sys,os,math,json,re; sys.path.insert(0,'tools'); import numpy as np,bpy,bmesh
from glbw import write,hexc; from mathutils import Vector; from mathutils.bvhtree import BVHTree
LIB='/home/claude/lib/'; D=LIB+'mh/makehuman/data/'; V=lambda *a:np.array(a,float); rng=np.random.default_rng(3); TEST='--test' in sys.argv
# ---- the man
co=[];faces=[];grp=[];cur='';vt=[];fuv=[]
for l in open(D+'3dobjs/base.obj'):
    if l.startswith('v '): co.append([float(x) for x in l.split()[1:4]])
    elif l.startswith('vt '): vt.append([float(x) for x in l.split()[1:3]])
    elif l.startswith('g '): cur=l.split()[1]
    elif l.startswith('f '): faces.append([int(t.split('/')[0])-1 for t in l.split()[1:]]); fuv.append([int(t.split('/')[1])-1 for t in l.split()[1:]]); grp.append(cur)
co=np.array(co); T=lambda n,w:[co.__setitem__(int(a),co[int(a)]+w*np.array([float(x),float(y),float(z)])) for a,x,y,z in (l.split()[:4] for l in open(D+'targets/'+n+'.target') if l.strip() and l[0]!='#')]
# who: the hunter, or somebody of the town (python3 tools/human.py old_man)
LR=lambda n,w:[('cheek/l-cheek-'+n,w),('cheek/r-cheek-'+n,w)]
PEOPLE=dict(
 hunter=dict(sex='male',young=.50,fat=0.,h=1.77,face=[('head/head-square',.45),('chin/chin-width-incr',.4),('chin/chin-prominent-incr',.4),('nose/nose-hump-incr',.55),('nose/nose-scale-vert-incr',.25)]+LR('bones-incr',.7)+LR('volume-decr',.45),vest=1,head='cap',beard='mus',hair='#1b1512',vestc='#9b9080',woolc='#1d1917',legc='#4a4239',stitch='red'),
 old_man=dict(sex='male',young=.12,fat=.10,h=1.69,face=[('nose/nose-hump-incr',.8),('nose/nose-scale-vert-incr',.5),('head/head-rectangular',.5),('chin/chin-prominent-incr',.4)]+LR('volume-decr',.7),vest=1,head='none',beard='full',hair='#8d867b',vestc='#4f4638',shirtc='#9c9078',legc='#4a4238'),
 stout_man=dict(sex='male',young=.55,fat=.62,h=1.74,face=[('head/head-round',.7),('head/head-fat-incr',.6),('nose/nose-volume-incr',.8),('chin/chin-width-incr',.5),('neck/neck-double-incr',.6)]+LR('volume-incr',.5),vest=0,head='felt',beard='mus',hair='#5b3d24',shirtc='#a89a7c',legc='#3f4248'),
 young_man=dict(sex='male',young=1.,fat=0.,h=1.80,face=[('head/head-triangular',.5),('nose/nose-point-up',.5),('nose/nose-scale-horiz-decr',.5),('mouth/mouth-scale-horiz-incr',.4)],vest=1,head='none',beard='none',hair='#6b4a2a',vestc='#5b5a4a',shirtc='#8f8a7c',legc='#5a4632'),
 woman=dict(sex='female',young=.85,fat=.08,h=1.64,face=[('head/head-oval',.5),('nose/nose-point-up',.3)]+LR('bones-incr',.5),vest=0,head='scarf',beard='none',hair='#4a3322',gown='#5a2f2c',apron='#a39779',scarf='#a89d84',shirtc='#aba087'),
 old_woman=dict(sex='female',young=.08,fat=.22,h=1.57,face=[('nose/nose-hump-incr',.6),('head/head-round',.5),('mouth/mouth-angles-down',.6)],vest=1,head='scarf',beard='none',hair='#8d867b',gown='#33363d',apron='#6d6250',scarf='#3b2f2c',vestc='#57493a',shirtc='#9c927c'),
 # the dead: a strigoi in the torn shirt he was buried in, and the strigoi mort, who was a lord
 strigoi=dict(sex='male',young=.25,fat=0.,thin=.85,mu=(('minmuscle',.7),('averagemuscle',.3)),h=1.80,face=[('head/head-rectangular',.6),('nose/nose-hump-incr',.5),('nose/nose-scale-vert-incr',.4),('mouth/mouth-angles-down',.8)]+LR('volume-decr',1.),vest=0,head='long',beard='none',hair='#1d1916',gown='#8b8069',ears=1,rag=.44,shirtc='#8b8069',bare=1,skin='skin_z',sash='#651b17',locks=420,lock=.40),
 mort=dict(sex='male',young=.45,fat=0.,h=2.02,face=[('head/head-rectangular',.9),('chin/chin-prominent-incr',.8),('nose/nose-hump-incr',.8),('mouth/mouth-angles-down',.8)]+LR('volume-decr',.9)+LR('bones-incr',.8),vest=1,head='long',beard='none',hair='#b9bbb8',gown='#26231f',rag=.26,ears=1,stitch='gold',woolc='#15130f',shirtc='#3b352e',vestc='#231f1c',legc='#1f1d1a',skin='skin_m',sash='#3c2a18',locks=520,lock=.46))
DEAD=('strigoi','mort')
WHO=next((a_ for a_ in sys.argv[1:] if a_ in PEOPLE),'hunter'); ME=PEOPLE[WHO]; GOWN='gown' in ME; SKIP=set()
if WHO!='hunter': SKIP|={'m_strap','m_bag','m_flap'}
if not ME['vest']: SKIP|={'m_vest','m_wool','m_lining'}
if 'rag' in ME: SKIP|={'m_apron'}|({'m_breeches','m_wrapL','m_wrapR','m_wrap','m_shoeL','m_shoeR','m_shoe'} if ME.get('bare') else set())
elif GOWN: SKIP|={'m_breeches','m_wrapL','m_wrapR','m_wrap'}
if ME['head']=='scarf': SKIP|={'m_hair'}
if ME['head']!='cap': SKIP|={'m_cap','m_capin'}
SX=ME['sex']; YO=ME['young']; M_='macrodetails/'
for age,w in(('young',YO),('old',1-YO)):
    T(M_+f'caucasian-{SX}-{age}',w)
    for mu,q in(ME['mu'] if 'mu' in ME else (('maxmuscle',.62),('averagemuscle',.38)) if SX=='male' else (('averagemuscle',.7),('minmuscle',.3))):
        for we,f_ in(('averageweight',1-ME['fat']-ME.get('thin',0)),('maxweight',ME['fat']),('minweight',ME.get('thin',0))):
            if f_>0: T(M_+f'universal-{SX}-{age}-{mu}-{we}',w*q*f_); T(M_+f'proportions/{SX}-{age}-{mu}-{we}-idealproportions',w*q*.6*f_)
for n_,w_ in ME['face']+([('ears/l-ear-shape-pointed',1.),('ears/r-ear-shape-pointed',1.)] if 'ears' in ME else []): T(n_,w_)
co=np.c_[co[:,0],-co[:,2],co[:,1]]*.1; nb=max(max(f) for f,g_ in zip(faces,grp) if g_=='body')+1; co[:,2]-=co[:nb,2].min(); H=co[:nb,2].max(); co*=ME['h']/H
sk=json.load(open(D+'rigs/default.mhskel')); J=lambda n:co[sk['joints'][n]].mean(0); mh=lambda b,e='head':J(sk['bones'][b][e]); wt=json.load(open(D+'rigs/default_weights.mhw'))['weights']; print('man',nb,'weights up to',max(v[0] for L in wt.values() for v in L),'height',co[:nb,2].max())
# ---- the bones of the animation library
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=LIB+'ual/glTF/AnimationLibrary_Godot_Standard.gltf'); arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; U={b.name:(np.array(b.head_local),np.array(b.tail_local)) for b in arm.data.bones}; BN=[b.name for b in arm.data.bones]; PAR={b.name:b.parent.name if b.parent else None for b in arm.data.bones}
def to(n):
    s=n[-2:] if n[-2:] in('.L','.R') else ''; q=n[:-2] if s else n
    for k,v in(('clavicle','DEF-shoulder'),('shoulder01','DEF-shoulder'),('upperarm','DEF-upper_arm'),('lowerarm','DEF-forearm'),('wrist','DEF-hand'),('metacarpal','DEF-hand'),('upperleg','DEF-thigh'),('lowerleg','DEF-shin'),('foot','DEF-foot'),('toe','DEF-toe')):
        if q.startswith(k): return v+s
    m=re.match(r'finger(\d)-(\d)',q)
    if m: return 'DEF-'+['thumb','f_index','f_middle','f_ring','f_pinky'][int(m[1])-1]+'.0'+m[2]+s
    if q=='breast' or q in('spine01','spine02'): return 'DEF-spine.003'
    if q in('spine03',): return 'DEF-spine.002'
    if q in('spine04',): return 'DEF-spine.001'
    if q in('root','spine05','pelvis'): return 'DEF-hips'
    if q.startswith('neck'): return 'DEF-neck'
    return 'DEF-head'
NB=len(BN); IX={n:i for i,n in enumerate(BN)}; WT=np.zeros((len(co),NB))
for b,L in wt.items():
    for i,w in L: WT[i,IX[to(b)]]+=w
WT/=np.maximum(WT.sum(1,keepdims=True),1e-9); nov=WT.sum(1)<.5
if nov.any():   # helpers without weights take those of the nearest skin
    from scipy.spatial import cKDTree; t=cKDTree(co[:nb]); _,k=t.query(co[nov]); WT[nov]=WT[k]
def rot(a,b): a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def frame(d,a): d=d/np.linalg.norm(d); a=a-d*(a@d); a/=np.linalg.norm(a); return np.stack([d,a,np.cross(d,a)],1)
A=np.tile(np.eye(4),(NB,1,1)); aff=lambda R,p0,p1:np.block([[R,(p1-R@p0)[:,None]],[np.zeros((1,3)),np.ones((1,1))]]); ap=lambda M,p:M[:3,:3]@p+M[:3,3]; NEW={}
for s in('.L','.R'):
    sh=mh('upperarm01'+s); el=mh('lowerarm01'+s); wr=mh('wrist'+s); mb=mh('finger3-1'+s); ib,pb=mh('finger2-1'+s),mh('finger5-1'+s); u=lambda b:U['DEF-'+b+s]; dr=lambda b:u(b)[1]-u(b)[0]
    R=rot(el-sh,dr('upper_arm')); M=aff(R,sh,sh); A[IX['DEF-upper_arm'+s]]=M; NEW['DEF-upper_arm'+s]=sh; el2=ap(M,el); R=rot(wr-el,dr('forearm')); M=aff(R,el,el2); A[IX['DEF-forearm'+s]]=M; NEW['DEF-forearm'+s]=el2; wr2=ap(M,wr)
    R=frame(u('f_middle.01')[0]-u('hand')[0],u('f_pinky.01')[0]-u('f_index.01')[0])@frame(mb-wr,pb-ib).T; M=aff(R,wr,wr2); A[IX['DEF-hand'+s]]=M; NEW['DEF-hand'+s]=wr2; MH=M
    for k,f in enumerate(('thumb','f_index','f_middle','f_ring','f_pinky')):
        prev=MH; 
        for j in(1,2,3):
            b=f'finger{k+1}-{j}{s}'; h,tl=mh(b),mh(b,'tail'); h2=ap(prev,h); n=f'DEF-{f}.0{j}{s}'; R=rot(MH[:3,:3]@(tl-h),U[n][1]-U[n][0])@MH[:3,:3]; M=aff(R,h,h2); A[IX[n]]=M; NEW[n]=h2; prev=M
    hp=mh('upperleg01'+s); kn=mh('lowerleg01'+s); an=mh('foot'+s); R=rot(kn-hp,dr('thigh')); M=aff(R,hp,hp); A[IX['DEF-thigh'+s]]=M; NEW['DEF-thigh'+s]=hp; kn2=ap(M,kn); R=rot(an-kn,dr('shin')); M=aff(R,kn,kn2); A[IX['DEF-shin'+s]]=M; NEW['DEF-shin'+s]=kn2; an2=ap(M,an); ft=mh('toe2-1'+s)-an; yaw=rot(V(ft[0],ft[1],0),V(0,-1,0)); M=aff(yaw,an,an2); A[IX['DEF-foot'+s]]=M; A[IX['DEF-toe'+s]]=M; NEW['DEF-foot'+s]=an2; t_=ap(M,mh('toe2-1'+s)); NEW['DEF-toe'+s]=V(an2[0],t_[1]+.01,.015)
skin_=lambda P,W_,Ms:np.einsum('ij,jab,ib->ia',W_,Ms[:,:3,:],np.c_[P,np.ones(len(P))])
rest=skin_(co,WT,A); dz=rest[:nb,2].min(); rest[:,2]-=dz
for k in NEW: NEW[k]=NEW[k]-V(0,0,dz) if 'toe' not in k else NEW[k]
um=(U['DEF-thigh.L'][0]+U['DEF-thigh.R'][0])/2; nm=(NEW['DEF-thigh.L']+NEW['DEF-thigh.R'])/2; s1=nm[2]/um[2]; neck=mh('neck01')-V(0,0,dz); tk=(neck[2]-nm[2])/(U['DEF-neck'][0][2]-um[2]); NEW['root']=V(0,0,0)
for n in('DEF-hips','DEF-spine.001','DEF-spine.002','DEF-spine.003','DEF-neck','DEF-head','DEF-shoulder.L','DEF-shoulder.R'): NEW[n]=nm+(U[n][0]-um)*V(1,1,tk)
NEW['DEF-head']=mh('head')-V(0,0,dz)
# ---- the pose in which he is dressed: arms hanging, a little out
def pose(deg):   # deg: bone -> rotation matrix about its head
    G={}
    for n in BN:
        p=NEW[n]; L=np.eye(4); L[:3,:3]=deg.get(n,np.eye(3)); L[:3,3]=p-L[:3,:3]@p; G[n]=(G[PAR[n]] if PAR[n] else np.eye(4))@L
    return np.array([G[n] for n in BN])
def ax(a,d): c,s=math.cos(math.radians(d)),math.sin(math.radians(d)); return {'x':np.array([[1,0,0],[0,c,-s],[0,s,c]]),'y':np.array([[c,0,s],[0,1,0],[-s,0,c]]),'z':np.array([[c,-s,0],[s,c,0],[0,0,1]])}[a]
DP=pose({'DEF-upper_arm.L':ax('y',46),'DEF-upper_arm.R':ax('y',-46),'DEF-shoulder.L':ax('y',6),'DEF-shoulder.R':ax('y',-6),'DEF-forearm.L':ax('z',-14),'DEF-forearm.R':ax('z',14),'DEF-thigh.L':ax('y',-5),'DEF-thigh.R':ax('y',5)})
B=skin_(rest,WT,DP); body=[f for f,g_ in zip(faces,grp) if g_=='body']; tri=lambda F:np.array([t for f in F for t in([f[0],f[1],f[2]],[f[0],f[2],f[3]])[:len(f)-2]])
bvh=BVHTree.FromPolygons([tuple(p) for p in B[:nb]],body); from scipy.spatial import cKDTree; kd=cKDTree(B[:nb]); S=bpy.context.scene
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def obj(name,P,F):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,p)) for p in P],[],[list(map(int,f)) for f in F]); me.update(); o=bpy.data.objects.new(name,me); S.collection.objects.link(o); return o
def act(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
def mod(o,t,**k): m=o.modifiers.new(t,t); [setattr(m,a,b) for a,b in k.items()]; act(o); bpy.ops.object.modifier_apply(modifier=m.name)
P_=lambda o:np.array([v.co[:] for v in o.data.vertices]); F_=lambda o:[list(p.vertices) for p in o.data.polygons]
def nrm(P,F): t=tri(F); N=np.zeros_like(P); fn=np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]); [np.add.at(N,t[:,k],fn) for k in range(3)]; return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
bn=nrm(B[:nb],body); dom=WT[:nb].argmax(1); isb=lambda *k:np.isin(dom,[IX[n] for n in BN if any(q in n for q in k)]); jz=lambda n:ap(DP[IX[n]],NEW[n]); WA=jz('DEF-spine.001')[2]-.02   # the waist
def part(mask,off,name): keep=[f for f in body if all(mask[i] for i in f)]; u=sorted({i for f in keep for i in f}); m={a:b for b,a in enumerate(u)}; o=obj(name,(B[:nb]+bn*(off[:,None] if np.ndim(off) else off))[u],[[m[i] for i in f] for f in keep]); act(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.mesh.select_non_manifold(); 
def fillholes(o): act(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.fill_holes(sides=0); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
def piece(mask,off,name): part(mask,off,name); bpy.ops.object.mode_set(mode='OBJECT'); o=bpy.data.objects[name]; fillholes(o); return o
def lath(rings,n=40):   # closed tube of ellipses (cx,cy,z,rx,ry)
    P=[];F=[]
    for cx,cy,z,a,b in rings: P+=[(cx+a*math.cos(2*math.pi*i/n),cy+b*math.sin(2*math.pi*i/n),z) for i in range(n)]
    for r in range(len(rings)-1): F+=[[r*n+i,r*n+(i+1)%n,(r+1)*n+(i+1)%n,(r+1)*n+i] for i in range(n)]
    F+=[list(range(n))[::-1],[(len(rings)-1)*n+i for i in range(n)]]; return P,F
def join(L,name,vox): act(L[0]); [o.select_set(True) for o in L]; bpy.ops.object.join(); o=bpy.context.view_layer.objects.active; o.name=name; mod(o,'REMESH',mode='VOXEL',voxel_size=vox); return o
def cut(o,keep):
    P=P_(o); k=keep(P); bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not k[v.index]],context='VERTS'); bm.to_mesh(o.data); bm.free(); o.data.update()
col=obj('body',B[:nb],body); col.modifiers.new('c','COLLISION'); col.collision.thickness_outer=.004; col.collision.cloth_friction=12
def drape(o,pin,frames=70,quality=7,bend=.35,tens=14,shr=0.,mass=.28,selfc=True):
    g=o.vertex_groups.new(name='pin'); [g.add([i],float(w),'REPLACE') for i,w in enumerate(pin) if w>0]
    m=o.modifiers.new('cl','CLOTH'); s=m.settings; s.quality=quality; s.mass=mass; s.tension_stiffness=s.compression_stiffness=tens; s.shear_stiffness=5; s.bending_stiffness=bend; s.air_damping=2.; s.vertex_group_mass='pin'; s.pin_stiffness=1.; s.shrink_min=shr; c=m.collision_settings; c.collision_quality=3; c.distance_min=.005; c.use_self_collision=selfc; c.self_distance_min=.004
    m.point_cache.frame_start=1; m.point_cache.frame_end=frames; S.frame_start=1; S.frame_end=frames
    for f in range(1,frames+1): S.frame_set(f)
    dg=bpy.context.evaluated_depsgraph_get(); me=o.evaluated_get(dg).to_mesh(); P=np.array([v.co[:] for v in me.vertices]); return P
def near(P): q=[bvh.find_nearest(Vector(p)) for p in P]; return np.array([x[0] for x in q]),np.array([x[1] for x in q])
# ---- breeches
lg=isb('thigh','shin','hips')&(B[:nb,2]<WA-.01); kz=jz('DEF-shin.L')[2]; br=piece(lg&(B[:nb,2]>kz-.13),.020+.008*np.exp(-((B[:nb,2]-kz-.16)/.12)**2),'br'); mod(br,'REMESH',mode='VOXEL',voxel_size=.013); cut(br,lambda P:(P[:,2]<WA-.035)&(P[:,2]>kz-.10)); P=P_(br); cp,cn=near(P); e=np.exp(-((P[:,2]-kz+.085)/.022)**2); t=np.clip((P[:,2]-WA+.075)/.03,0,1); w=np.maximum(e,t); P=P*(1-w[:,None])+(cp+cn*.007)*w[:,None]; [setattr(v,'co',Vector(p)) for v,p in zip(br.data.vertices,P)]; BP=drape(br,np.where(w>.45,1.,0.),60,bend=.6); BF=F_(br); print('breeches',len(BP)); act(br); bpy.ops.object.modifier_apply(modifier='cl') if 0 else br.modifiers.clear(); [setattr(v,'co',Vector(p)) for v,p in zip(br.data.vertices,BP)]; br.modifiers.new('c','COLLISION'); br.collision.thickness_outer=.006; br.collision.cloth_friction=8
# ---- shirt: body and sleeves cut wide, a skirt to half thigh, tied in at the waist and the wrists
wrL,wrR=jz('DEF-hand.L'),jz('DEF-hand.R'); tor=isb('spine','shoulder','upper_arm','forearm','hips','neck'); nk=jz('DEF-neck')[2]; loose=np.where(isb('upper_arm','forearm'),.030,.026); okm=tor&~((B[:nb,2]>nk+.03)&(np.abs(B[:nb,0])<.1)); a=piece(okm,loose,'s1'); cy=B[:nb][isb('hips')][:,1].mean()
hipr=np.abs(B[:nb][isb('hips')&(B[:nb,2]>WA-.16)]-V(0,cy,0)).max(0); P,F=lath([(0,cy,WA+.05,hipr[0]*.86,hipr[1]*.95),(0,cy,WA-.06,hipr[0]*1.05,hipr[1]*1.16),(0,cy,WA-.20,hipr[0]*1.22,hipr[1]*1.42),(0,cy,WA-.36,hipr[0]*1.34,hipr[1]*1.62)],64); b=obj('s2',P,F); sh=join([a,b],'shirt',.0125); dr_=lambda P:np.minimum((P-wrL)@(jz('DEF-forearm.L')-wrL)/np.linalg.norm(jz('DEF-forearm.L')-wrL),(1e9))
lo=lambda P,s:((P-jz('DEF-hand'+s))@(jz('DEF-forearm'+s)-jz('DEF-hand'+s)))/np.linalg.norm(jz('DEF-forearm'+s)-jz('DEF-hand'+s))
cut(sh,lambda P:(P[:,2]>WA-.345)&~((P[:,2]>nk+.010)&(np.abs(P[:,0])<.11))&((P[:,0]<.25)|(lo(P,'.L')>.055))&((P[:,0]>-.25)|(lo(P,'.R')>.055)))
P=P_(sh); tors=np.abs(P[:,0])<.235; w=np.exp(-((P[:,2]-WA)/.028)**2)*tors; cp,cn=near(P); tgt=cp+cn*.007; P=P*(1-w[:,None])+tgt*w[:,None]; bl=np.clip((P[:,2]-WA-.03)/.12,0,1)*np.clip((WA+.34-P[:,2])/.15,0,1)*tors; P+=cn*(bl*.010)[:,None]
for s in('.L','.R'): d=lo(P,s); e=np.exp(-((d-.065)/.022)**2)*(np.abs(P[:,0])>.25)*(np.sign(P[:,0])==(1 if s=='.L' else -1)); P=P*(1-e[:,None])+(cp+cn*.008)*e[:,None]; w=np.maximum(w,e)
w=np.maximum(w,np.clip((P[:,2]-nk+.03)/.03,0,1)*(np.abs(P[:,0])<.12)); [setattr(v,'co',Vector(p)) for v,p in zip(sh.data.vertices,P)]; print('shirt',len(P))
SP=drape(sh,np.where(w>.45,1.,0.),80,selfc=WHO!='old_woman'); SF=F_(sh); print('shirt fell')
def iron(P,F,n,k=.5):   # takes out the grain of the cloth and leaves the folds
    t=np.array([(f[i],f[(i+1)%len(f)]) for f in F for i in range(len(f))]); 
    for j in range(2*n):
        A_=np.zeros_like(P); c=np.zeros(len(P)); np.add.at(A_,t[:,0],P[t[:,1]]); np.add.at(c,t[:,0],1); np.add.at(A_,t[:,1],P[t[:,0]]); np.add.at(c,t[:,1],1); P=P+(A_/np.maximum(c,1)[:,None]-P)*(k if j%2==0 else -k*1.04)
    return P
SP=iron(SP,SF,9); BP=iron(BP,BF,7)
# ---- the sheepskin: shaped over the shirt, stiff, open in front
ob=obj('sv',SP,SF); mod(ob,'SMOOTH',factor=.6,iterations=9); P=P_(ob); N=nrm(P,SF); P=P+N*.016; shx=abs(jz('DEF-upper_arm.L')[0]); az=jz('DEF-upper_arm.L')[2]
front=(P[:,1]<cy-.02); arm_=np.minimum(np.abs(np.abs(P[:,0])-shx-.012+.0*P[:,1]),9); keep=(P[:,2]>WA-.075+.012*np.sin(P[:,0]*30))&(np.abs(P[:,0])<shx+.012+np.clip((P[:,2]-az+.02),0,.1)*.25-np.clip(az-.16-P[:,2],0,.2)*0.)&~(front&(np.abs(P[:,0])<.038+np.clip(P[:,2]-WA,0,.5)*.11))&(P[:,2]<nk+.004)
hole=(np.abs(np.abs(P[:,0])-shx)<.05)&(P[:,2]<az-.02)&(P[:,2]>az-.17)&(np.abs(P[:,0])>shx-.018); [setattr(v,'co',Vector(p)) for v,p in zip(ob.data.vertices,P)]; kk=keep&~hole; cut(ob,lambda Q:kk); act(ob); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT'); L=[o for o in S.objects if o.name.startswith('sv')]; ob=max(L,key=lambda o:len(o.data.vertices)); [bpy.data.objects.remove(o) for o in L if o is not ob]
bm=bmesh.new(); bm.from_mesh(ob.data)   # an even edge
for _ in range(26):
    E={v:[e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in bm.verts if v.is_boundary}; n={v:(v.co*.4+sum((q.co for q in L2),Vector())/len(L2)*.6) for v,L2 in E.items() if len(L2)==2}; [setattr(v,'co',c) for v,c in n.items()]
bm.to_mesh(ob.data); bm.free(); VP,VF=P_(ob),F_(ob); be=set(); cnt={}
for f in VF:
    for i in range(len(f)): k=tuple(sorted((f[i],f[(i+1)%len(f)]))); cnt[k]=cnt.get(k,0)+1
edge=[k for k,c in cnt.items() if c==1]; print('vest',len(VP),'edge',len(edge))
if not ME['vest']: VP=VP-V(0,0,90)   # no sheepskin: far out of the way of every ray
# ---- the gown: wide, in folds from the waist, and the apron over it
if GOWN:
    n_=132; zs=np.arange(WA+.035,ME.get('rag',.075),-.026); G0=[]
    for z_ in zs:
        t_=np.clip((WA-z_)/(WA-.07),0,1); k_=np.clip((WA-z_)/.14,0,1); rx=hipr[0]*(.80+.34*k_+.62*t_); ry=hipr[1]*(.93+.34*k_+.85*t_)
        for i in range(n_): a_=2*math.pi*i/n_; f_=1+(.045*math.sin(a_*17+.6*math.sin(a_*3))+.03*math.sin(a_*29+1))*min(1,k_*1.5); G0.append((rx*f_*math.cos(a_),cy+ry*f_*math.sin(a_),z_))
    G0=np.array(G0); g_w=.5 if 'rag' in ME else 1.; G0[:,0]*=1-.22*(1-g_w)*np.clip((WA-G0[:,2])/.4,0,1); GF=[[j*n_+i,j*n_+(i+1)%n_,(j+1)*n_+(i+1)%n_,(j+1)*n_+i][::-1] for j in range(len(zs)-1) for i in range(n_)]; go=obj('gown',G0,GF); GP=drape(go,np.where(G0[:,2]>WA-.005,1.,0.),55,bend=.5); GP=iron(GP,GF,3); print('gown',len(GP))
    if 'rag' in ME:   # torn: tongues of cloth of every length, and a hole or two
        a_=np.arctan2(G0[:,1]-cy,G0[:,0]); dn=G0[:,2]-zs[-1]; tr_=.07+.09*np.abs(np.sin(a_*4.3+1))*np.abs(np.sin(a_*11.7))+.10*np.clip(np.sin(a_*2.1+2),0,1)**3+.05*(np.sin(a_*37)>.3); ok=(dn>tr_)&~((np.sin(a_*7+G0[:,2]*31)*np.sin(G0[:,2]*43+a_*3)>.90)&(dn<.3)); GF=[f for f in GF if all(ok[i] for i in f)]
        for _ in range(7):   # no square corners where it tore
            c_={}
            for f in GF:
                for i in range(4): k=tuple(sorted((f[i],f[(i+1)%4]))); c_[k]=c_.get(k,0)+1
            nb_={}; [(nb_.setdefault(a,[]).append(b),nb_.setdefault(b,[]).append(a)) for (a,b),n in c_.items() if n==1]; Q=GP.copy()
            for a,L2 in nb_.items():
                if GP[a][2]<WA-.03: Q[a]=GP[a]*.45+GP[L2].mean(0)*.55
            GP=Q
# ---- shoes and wraps
def shoe(s):
    m=isb('foot'+s,'toe'+s)|(isb('shin'+s)&(B[:nb,2]<.125)); o=piece(m&(B[:nb,2]<.14),.007,'sh'+s); mod(o,'REMESH',mode='VOXEL',voxel_size=.009); mod(o,'SMOOTH',factor=.7,iterations=14); P=P_(o); f=jz('DEF-foot'+s); tp=np.clip((f[1]-.10-P[:,1])/.10,0,1); P[:,2]+=.016*tp**2; P[:,2]=np.maximum(P[:,2],.002+.016*tp**2); cut2=P[:,2]<.085+.03*np.clip((P[:,1]-f[1]+.06)/.10,0,1); [setattr(v,'co',Vector(p)) for v,p in zip(o.data.vertices,P)]; cut(o,lambda Q:cut2); return P_(o),F_(o)
SHOE=[shoe(s) for s in('.L','.R')]
def limb(s,z0,z1,off): m=isb('shin'+s,'foot'+s); k=[f for f in body if all(m[i] and z0<B[i][2]<z1 for i in f)]; u=sorted({i for f in k for i in f}); q={a_:b_ for b_,a_ in enumerate(u)}; o=obj('wr'+s,(B[:nb]+bn*off)[u],[[q[i] for i in f] for f in k]); mod(o,'SUBSURF',levels=3 if WHO=='hunter' else 2,render_levels=3 if WHO=='hunter' else 2); return P_(o),F_(o)
WRAP=[limb(s,.06,kz-.035,.006) for s in('.L','.R')]
# ---- putting it all into the glb: weights from the skin underneath, back to the rest pose, daylight in the folds
if ME.get('bare'): BP=BP-V(0,0,90); SHOE=[(P-V(0,0,90),F) for P,F in SHOE]
INV=lambda W_:np.linalg.inv(np.einsum('ij,jab->iab',W_,DP)); allP=[B[:nb],SP,BP,VP]+[x[0] for x in SHOE]+([GP] if GOWN else []); allF=[body,SF,BF,VF]+[x[1] for x in SHOE]+([GF] if GOWN else []); off=np.cumsum([0]+[len(p) for p in allP]); big=BVHTree.FromPolygons([tuple(p) for p in np.concatenate(allP)],[[i+o for i in f] for o,F in zip(off,allF) for f in F])
DIR=[]; 
for i in range(26): z=(i+.5)/26; a_=i*2.399963; s_=math.sqrt(1-z*z); DIR.append((s_*math.cos(a_),s_*math.sin(a_),z))
def ao(P,N,R=.16):
    o=np.zeros(len(P))
    for i,(p,n) in enumerate(zip(P,N)):
        t=np.cross(n,V(0,0,1) if abs(n[2])<.9 else V(1,0,0)); t/=np.linalg.norm(t)+1e-9; b_=np.cross(n,t); h=0
        for d in DIR:
            r=big.ray_cast(Vector(p+n*.004),Vector(t*d[0]+b_*d[1]+n*d[2]),R)
            if r[3] is not None: h+=1-.7*r[3]/R
        o[i]=1-h/len(DIR)
    return o
def smooth_w(W_,F,n):
    t=tri(F); 
    for _ in range(n):
        A_=W_.copy(); c=np.ones(len(W_)); 
        for a_,b_ in((0,1),(1,2),(2,0)): np.add.at(A_,t[:,a_],W_[t[:,b_]]); np.add.at(A_,t[:,b_],W_[t[:,a_]]); np.add.at(c,t[:,a_],1); np.add.at(c,t[:,b_],1)
        W_=A_/c[:,None]
    return W_
ti=np.where(isb('spine','hips','neck','shoulder','thigh'))[0]; ai=np.where(isb('upper_arm','forearm','hand','f_','thumb'))[0]; kdT,kdA=cKDTree(B[ti]),cKDTree(B[ai])
def weights(P,F,kind):
    d,k=kd.query(P,k=6); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); W_=(WT[k]*w[...,None]).sum(1)
    if kind=='gown':
        t=np.clip((WA-P[:,2])/(WA-.07),0,1); sd=np.clip(P[:,0]/.24+.5,0,1); sd=sd*sd*(3-2*sd); W_=np.zeros((len(P),NB)); th_=.45*np.clip(t*2,0,1); sh_=.30*np.clip(t*2-1,0,1); W_[:,IX['DEF-hips']]=1-th_; th_=th_-sh_
        for s_,q_ in(('.L',sd),('.R',1-sd)): W_[:,IX['DEF-thigh'+s_]]=th_*q_; W_[:,IX['DEF-shin'+s_]]=sh_*q_
        return W_
    if kind=='skirt':   # the skirt hangs from the hips and only leans on the thighs
        T_in=(kdT.query(P)[0]<kdA.query(P)[0]*1.15); t=np.clip((WA-.04-P[:,2])/.28,0,1)*T_in; leg=np.zeros_like(W_); sd=np.clip(P[:,0]/.20+.5,0,1); sd=sd*sd*(3-2*sd); leg[:,IX['DEF-hips']]=1-.55*t; leg[:,IX['DEF-thigh.L']]=.55*t*sd; leg[:,IX['DEF-thigh.R']]=.55*t*(1-sd); m=np.clip((WA-.02-P[:,2])/.05,0,1)[:,None]*T_in[:,None]; W_=W_*(1-m)+leg*m
    if kind in('skirt','vest'):   # what lies nearer the trunk than the arm belongs to the trunk
        da,_=kdA.query(P); dt,kt=kdT.query(P); on=(dt<da*1.15) if kind=='skirt' else np.ones(len(P),bool); arm=[i for i,n in enumerate(BN) if any(q in n for q in('upper_arm','forearm','hand','f_','thumb'))]; keep=.30*np.clip((P[:,2]-jz('DEF-upper_arm.L')[2]+.03)/.05,0,1) if kind=='vest' else 0.; W2=W_.copy(); W2[:,arm]*=np.reshape(keep,(-1,1)) if kind=='vest' else 0.; miss=1-W2.sum(1); tw=WT[ti[kt]].copy(); tw[:,arm]=0; tw/=np.maximum(tw.sum(1,keepdims=True),1e-9); W2+=tw*miss[:,None]; W_=np.where(on[:,None],W2,W_)
    return smooth_w(W_,F,5 if kind!='skirt' else 7)
OUT=[]; conv=lambda p:np.c_[p[:,0],p[:,2],-p[:,1]]
def emit(name,mat,P,F,colr,W_=None,uv=None,kind='',mark=None,shells=None,N=None,sub=False,extra=None):
    if name in SKIP or name[:-1] in SKIP or len(P)==0: return
    if shells and WHO!='hunter': shells=(3,shells[1])
    N=nrm(P,F) if N is None else N; W_=weights(P,F,kind) if W_ is None else W_; a_=ao(P,N) if P is not None else None; c=colr(P,N,a_) if callable(colr) else np.tile(hexc(colr),(len(P),1)); c=c*((.35+.65*a_[:,None]) if name!='m_eye' and mat not in('hairs',) else 1)
    top=np.argsort(-W_,1)[:,:4]; w4=np.take_along_axis(W_,top,1); w4/=w4.sum(1,keepdims=True); full=np.zeros_like(W_); np.put_along_axis(full,top,w4,1); I4=INV(full); uvs=uv(P,N) if uv else np.c_[np.arctan2(P[:,0],-(P[:,1]-cy))*.18,-P[:,2]]
    for k in range(shells[0] if shells else 1):
        q=P+N*(shells[1]*(k+1)/shells[0] if shells else 0)+(V(0,0,-1)*(shells[1]*.5*((k+1)/shells[0])**2) if shells else 0); r=np.einsum('iab,ib->ia',I4,np.c_[q,np.ones(len(q))])[:,:3]; n=np.einsum('iab,ib->ia',I4[:,:3,:3],N); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); al=np.full(len(P),(k+1)/shells[0] if shells else 1.) if mark is None else mark
        OUT.append(dict(name=name+(f'_{k}' if shells else ''),mat=mat,P=conv(r),N=conv(n),UV=uvs,C=np.c_[c*((.55+.45*(k+1)/shells[0]) if shells else 1),al],idx=tri(F),J=top,W=w4))
def sub_(P,F,l=1): o=obj('t',P,F); mod(o,'SUBSURF',levels=l,render_levels=l); return P_(o),F_(o)
RED=hexc('#7c1d1a'); LIN=hexc(ME.get('shirtc','#b3a78e'))
def shirtc(P,N,a_):
    c=np.tile(LIN,(len(P),1)); g=np.sin(P[:,0]*31+P[:,2]*17)*np.sin(P[:,2]*43)*.03; return c*(1+g[:,None])
# how far each bit of linen is from the hem or from the cuff, in metres*2: the stitching is drawn from it
arms=~(kdT.query(SP)[0]<kdA.query(SP)[0]*1.15)&(np.abs(SP[:,0])>.2); hem=SP[~arms][:,2].min(); am=np.where(SP[:,0]>0,lo(SP,'.L'),lo(SP,'.R')); mk=np.where(arms,np.clip(am-.05,0,.5),np.clip(SP[:,2]-hem,0,.5))*2
def suv(P,N):
    u=np.arctan2(P[:,0],-(P[:,1]-cy))*.18; v=-P[:,2]
    for s,g in(('.L',1),('.R',-1)):
        w_=jz('DEF-hand'+s); d=jz('DEF-forearm'+s)-w_; d/=np.linalg.norm(d); e1=np.cross(d,V(0,1,0)); e1/=np.linalg.norm(e1); e2=np.cross(d,e1); k=arms&(P[:,0]*g>0); q=P-w_; u[k]=(np.arctan2(q@e1,q@e2)*.055)[k]; v[k]=(q@d)[k]
    return np.c_[u,v]
SN,SW,SU=nrm(SP,SF),weights(SP,SF,'skirt'),suv(SP,None); far_=(np.abs(SP[:,0])>.185)&(SP[:,2]>WA+.16)|arms
for nm_,ks in(('m_sleeves',[f for f in SF if any(far_[i] for i in f)]),('m_shirt',[f for f in SF if not any(far_[i] for i in f) and not(GOWN and min(SP[i][2] for i in f)<WA-(.03 if 'rag' not in ME else .05))])):   # apart, for the same reason as the face
    u=np.array(sorted({i for f in ks for i in f})); q={a_:b_ for b_,a_ in enumerate(u)}; emit(nm_,('rag' if WHO in DEAD else 'linen_s' if WHO=='hunter' and nm_=='m_sleeves' else 'linen'),SP[u],[[q[i] for i in f] for f in ks],shirtc,W_=SW[u],N=SN[u],uv=lambda P,N,u=u:SU[u],mark=mk[u])
if GOWN:
    emit('m_gown','rag' if 'rag' in ME else 'cloth',GP,GF,ME['gown'],kind='gown',uv=lambda P,N:np.c_[np.arctan2(P[:,0],-(P[:,1]-cy))*.28,-P[:,2]])
    an=np.arctan2(GP[:,0],-(GP[:,1]-cy)); am_=(np.abs(an)<.62)&(GP[:,2]>.24); ks=[f for f in GF if all(am_[i] for i in f)]; u=np.array(sorted({i for f in ks for i in f})); q={a_:b_ for b_,a_ in enumerate(u)}; emit('m_apron','cloth',(GP+nrm(GP,GF)*.009)[u],[[q[i] for i in f] for f in ks],ME.get('apron','#a39779'),kind='gown',uv=lambda P,N:np.c_[P[:,0],-P[:,2]])
emit('m_breeches','cloth',BP,BF,ME.get('legc','#64543f'))
emit('m_vest','hide',VP,VF,lambda P,N,a_:hexc(ME.get('vestc','#6b5440'))*(1+.10*np.sin(P[:,2]*23+P[:,0]*9)[:,None]),kind='vest')
if 'stitch' in ME:   # the embroidery lies on the hide as a layer of its own: a strip that follows every edge, and the sun and tree on his back
    lp=[]; left={}; [(left.setdefault(a_,[]).append(b_),left.setdefault(b_,[]).append(a_)) for a_,b_ in edge]; seen=set()
    for st_ in left:
        if st_ in seen: continue
        q=[st_]; seen.add(st_)
        while True:
            nx=[v for v in left[q[-1]] if v not in seen]
            if not nx: break
            q.append(nx[0]); seen.add(nx[0])
        if len(q)>30: lp.append(q)
    EP=np.concatenate([VP[q] for q in lp]); EA=np.concatenate([np.r_[0,np.cumsum(np.linalg.norm(np.diff(VP[q],axis=0),axis=1))] for q in lp]); EI=np.concatenate([np.full(len(q),i) for i,q in enumerate(lp)]); VN=nrm(VP,VF)
    mid=(VP[:,1]>cy)&(np.abs(VP[:,0])<.2); od=obj('dec',VP+VN*.0022,VF); mod(od,'SUBSURF',levels=1,render_levels=1); DQ,DF=P_(od),F_(od); DN=nrm(DQ,DF); dd,di=cKDTree(EP).query(DQ,k=5); wj=1/(dd+.002)**2; same=(np.abs(EA[di]-EA[di[:,:1]])<.1)&(EI[di]==EI[di[:,:1]]); wj=wj*same; al=(EA[di]*wj).sum(1)/wj.sum(1); dm=dd[:,0]
    ks=[f for f in DF if max(dm[i] for i in f)<.062 and max(al[i] for i in f)-min(al[i] for i in f)<.03 and len({int(EI[di[i,0]]) for i in f})==1]; u=np.array(sorted({i for f in ks for i in f})); q={a_:b_ for b_,a_ in enumerate(u)}; emit('m_trim','strip_'+ME['stitch'],DQ[u],[[q[i] for i in f] for f in ks],'#ffffff',kind='vest',N=DN[u],uv=lambda P,N,u=u:np.c_[al[u]/.088,dm[u]/.0625])
    bz0=jz('DEF-upper_arm.L')[2]-.075; U_=DQ[:,0]/.30+.5; W_v=(bz0+.09-DQ[:,2])/.36; ok_=(DQ[:,1]>cy)&(DN[:,1]>.25)&(U_>0)&(U_<1)&(W_v>0)&(W_v<1); ks=[f for f in DF if all(ok_[i] for i in f)]; u=np.array(sorted({i for f in ks for i in f})); q={a_:b_ for b_,a_ in enumerate(u)}; emit('m_motif','back_'+ME['stitch'],DQ[u],[[q[i] for i in f] for f in ks],'#ffffff',kind='vest',N=DN[u],uv=lambda P,N,u=u:np.c_[1-U_[u],W_v[u]])
inner=VP-nrm(VP,VF)*.011; ring=[]; m2={}   # the wool: inside, and standing out round every edge
RN=nrm(VP,VF); cen={}; 
for a_,b_ in edge: cen.setdefault(a_,[]).append(b_); cen.setdefault(b_,[]).append(a_)
ev=sorted(cen); ei={v:i for i,v in enumerate(ev)}; adj={}; 
for f in VF:
    for v in f:
        if v in ei: adj.setdefault(v,[]).append(VP[f].mean(0))
outd=np.array([VP[v]-np.mean(adj[v],0) for v in ev]); outd/=np.linalg.norm(outd,axis=1,keepdims=True); K_=7; RP=[]; 
for k in range(K_): t=math.pi*(k/(K_-1)); RP.append(VP[ev]+RN[ev]*(.0095*math.cos(t)-.006)+outd*(.011*math.sin(t)-.001))
RP=np.concatenate(RP); ne=len(ev); RF=[]
for a_,b_ in edge:
    i,j=ei[a_],ei[b_]
    for k in range(K_-1): RF.append([k*ne+i,k*ne+j,(k+1)*ne+j,(k+1)*ne+i])
# make the roll face outward everywhere
t=np.array(RF); fn=np.cross(RP[t[:,1]]-RP[t[:,0]],RP[t[:,3]]-RP[t[:,0]]); fc=RP[t].mean(1); base=np.tile(VP[ev]-RN[ev]*.006,(K_,1))[t].mean(1); fl=(fn*(fc-base)).sum(1)<0; RF=[f[::-1] if x else f for f,x in zip(RF,fl)]
emit('m_wool','fur',RP,RF,ME.get('woolc','#a2957b'),uv=lambda P,N:np.c_[np.tile(np.cumsum(np.full(ne,.013)),K_),np.repeat(np.linspace(0,.05,K_),ne)],shells=(5,.013),kind='vest'); emit('m_lining','wool',inner,[f[::-1] for f in VF],'#9c9078',kind='vest')
for (P,F),s in zip(SHOE,('.L','.R')): emit('m_shoe'+s[1],'leather',P,F,lambda P,N,a_:np.where((P[:,2]<.012)[:,None],hexc('#2c1a10'),hexc('#5a3a22')),W_=np.eye(NB)[[IX['DEF-foot'+s] if p[1]>jz('DEF-toe'+s)[1] else IX['DEF-toe'+s] for p in P]]*.999+.001/NB if False else None)
for (P,F),s in zip(WRAP,('.L','.R')):
    N=nrm(P,F); cx=P[:,0].mean(); hel=(P[:,2]*17+np.arctan2(P[:,1]-P[:,1].mean(),P[:,0]-cx)/6.2832)%1.; P=P+N*(.0035*(1-hel)**.6)[:,None]; emit('m_wrap'+s[1],'shirt',P,F,lambda P,N,a_,h=hel:np.tile(hexc('#3a342b' if WHO=='mort' else '#a59a82'),(len(P),1))*(np.where(h>.90,.5,1.)*(.86+.14*(1-h)))[:,None])
# straps of the shoes, belt, strap, bag
def band(C,UP,w,th,name,mat,colr,**k):   # a flat belt along a closed or open line: C centres, UP across, outward by the skin
    C,UP=np.array(C),np.array(UP); T_=np.gradient(C,axis=0); T_/=np.linalg.norm(T_,axis=1,keepdims=True); O=np.cross(UP,T_); O/=np.linalg.norm(O,axis=1,keepdims=True); pr=[(-.5,0),(-.47,1),(-.2,1.12),(.2,1.12),(.47,1),(.5,0)]; P=np.concatenate([C+UP*w*a_+O*th*b_ for a_,b_ in pr]); n=len(C); F=[[k_*n+i,k_*n+i+1,(k_+1)*n+i+1,(k_+1)*n+i] for k_ in range(len(pr)-1) for i in range(n-1)]; c0=C.mean(0); N=nrm(P,F); 
    if ((P-c0)*N).sum()<0: F=[f[::-1] for f in F]
    L_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))]; emit(name,mat,P,F,colr,uv=lambda P,N:np.c_[np.concatenate([np.full(n,a_*w) for a_,_ in pr]),np.tile(L_,len(pr))],**k)
sdom=lambda P:(lambda a,b:a<b)(kdA.query(P)[0],kdT.query(P)[0]*.95)|((np.abs(P[:,0])>.215)&(P[:,2]>WA-.02)); SA=sdom(SP); SFt=[f for f in SF if not any(SA[i] for i in f)]
clo=BVHTree.FromPolygons([tuple(p) for p in np.concatenate([SP,VP+nrm(VP,VF)*.002])],SFt+[[i+len(SP) for i in f] for f in VF]); shirtb=BVHTree.FromPolygons([tuple(p) for p in np.concatenate([SP,BP])],SF+[[i+len(SP) for i in f] for f in BF])
def round_(z,n=72,tilt=0.,bv=clo,sm=5,g_=.002):
    C=[]
    for i in range(n+1):
        a_=2*math.pi*i/n; d=V(math.cos(a_),math.sin(a_),0); zz=z+tilt*math.cos(a_); r=bv.ray_cast(Vector((d*.6+V(0,cy,zz)).tolist()),Vector((-d).tolist())); C.append(np.array(r[0])+d*g_ if r[0] and np.linalg.norm(np.array(r[0])[:2]-V(0,cy))<.27 else V(0,cy,zz)+d*.17)
    C=np.array(C); r_=np.linalg.norm((C-V(0,cy,0))[:,:2],axis=1)
    for _ in range(sm): r_=np.maximum(r_,(np.roll(r_[:-1],1)+np.roll(r_[:-1],-1))[np.r_[0:n,0]]/2)*.5+.5*(np.roll(r_[:-1],1)+np.roll(r_[:-1],-1))[np.r_[0:n,0]]/2
    a_=np.linspace(0,2*np.pi,n+1); return np.c_[np.cos(a_)*r_,np.sin(a_)*r_+cy,C[:,2]]
C=round_(WA,bv=clo,g_=.020 if 'rag' in ME else .010 if WHO=='hunter' else .002 if ME['vest'] else .008); band(C,np.tile(V(0,0,1),(len(C),1)),.085,.005,'m_belt','cloth' if 'sash' in ME else 'leather',ME.get('sash','#41281a'))
for dz_ in(-.026,0.,.026) if 'sash' not in ME else (): C2=C+V(0,0,dz_); d=(C-V(0,cy,0))*V(1,1,0); d/=np.linalg.norm(d,axis=1,keepdims=True); band(C2+d*.0052,np.tile(V(0,0,1),(len(C),1)),.009,.0022,f'm_belt{dz_}','leather','#2a180e')
def tube(P,rad,name,mat,colr,n=7,closed=False,**k):   # a cord, a wire, a stick: along a line, thick as said (one number or one for each point)
    P=np.array(P,float); rad=np.broadcast_to(np.array(rad,float),(len(P),)); T_=np.gradient(P,axis=0) if not closed else np.roll(P,-1,0)-np.roll(P,1,0); T_/=np.linalg.norm(T_,axis=1,keepdims=True)+1e-9; a_=V(.31,.52,.79); X=np.cross(T_,a_); X/=np.linalg.norm(X,axis=1,keepdims=True); Y=np.cross(T_,X); m=len(P); Q=np.concatenate([P+(X*math.cos(t)+Y*math.sin(t))*rad[:,None] for t in np.linspace(0,2*math.pi,n,endpoint=False)]); rg=range(m if closed else m-1); F=[[j*m+i,((j+1)%n)*m+i,((j+1)%n)*m+(i+1)%m,j*m+(i+1)%m] for j in range(n) for i in rg]
    if not closed: F+=[[j*m for j in range(n)],[j*m+m-1 for j in range(n)][::-1]]
    N=nrm(Q,F); 
    if ((Q-np.tile(P,(n,1)))*N).sum()<0: F=[f[::-1] for f in F]; N=-N
    emit(name,mat,Q,F,colr,N=N,uv=lambda Q_,N_:np.c_[np.repeat(np.arange(n)/n*rad.max()*6.3,m),np.tile(np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))],n)],**k)
WH=lambda a=1.,s_='.L',b=0.: (lambda w:(w.__setitem__((0,IX['DEF-hips']),a),w.__setitem__((0,IX['DEF-thigh'+s_]),1-a),w)[2])(np.zeros((1,NB)))
at=lambda deg,dz=0.,out=0.:(lambda i:(lambda c,o:(c+V(0,0,dz)+o*out,o,np.cross(V(0,0,1),o)))(C[i],(lambda o:o/np.linalg.norm(o))((C[i]-V(0,cy,0))*V(1,1,0))))(int(round((deg%360)/5)))   # a place on the belt: 270 is in front, 90 behind, 0 his left
if WHO in('hunter','mort'):
    brass='#8a6a34' if WHO=='hunter' else '#6f6a62'
    for k_,dz_ in enumerate((-.027,.001,.029) if WHO=='hunter' else(0.,)):   # buckles, their tongues, the loose ends of the straps
        c,o,t_=at(272+4*k_,dz_,.0105); w_,h_=(.019,.0135) if WHO=='hunter' else(.034,.03); f_=[c+t_*x*w_+V(0,0,z*h_)+o*.0015*(1-x*x) for x,z in((-1,-.8),(-.8,-1),(0,-1),(.8,-1),(1,-.8),(1,0),(1,.8),(.8,1),(0,1),(-.8,1),(-1,.8),(-1,0))]; tube(f_,.0026,f'm_buckle{k_}','brass',brass,closed=True,W_=np.repeat(WH(),12*7,0)); tube([c-t_*w_*.9+o*.003,c+o*.0045,c+t_*w_*1.05+o*.0028],.0017,f'm_tongue{k_}','brass',brass,W_=np.repeat(WH(),21,0))
        if WHO=='hunter': e0=[at(272+4*k_+d_,dz_-.0012*abs(d_)**.9*(1 if k_==0 else .3),.0085+.0002*abs(d_))[0] for d_ in range(-6,-44-6*k_,-4)]; band(e0,np.tile(V(0,0,1),(len(e0),1)),.0125,.0022,f'm_end{k_}','leather','#33200f')
    for d_ in range(0,360,12 if WHO=='hunter' else 10):   # studs along both borders of the belt
        if 255<d_<290: continue
        for z_ in(-.037,.038) if WHO=='hunter' else(-.030,.031): c,o,t_=at(d_,z_,.0055); tube([c,c+o*.0022,c+o*.0032],[.0036,.0031,.0008],'m_stud','brass',brass,n=6,W_=np.repeat(WH(),18,0))
if WHO=='hunter':
    # garlic on a plaited string, in front on his left
    c,o,t_=at(312,-.045,.014); ln=np.linspace(0,1,26)
    for ph in(0,2.09,4.19): tube([c+V(0,0,-.235*a_)+t_*.0045*math.sin(a_*40+ph)+o*(.0045*math.cos(a_*40+ph)+.012*a_) for a_ in ln],.0026,f'm_cord{int(ph)}','cloth','#7d6a45',n=5,W_=np.repeat(WH(.62),130,0))
    for i_,(a_,sd_2) in enumerate(((.30,-1),(.42,1),(.58,-1),(.70,1),(.86,-1),(1.,.2))):
        R0=.0215-.0015*(i_%3); g_=c+V(0,0,-.235*a_-.010)+t_*sd_2*.021+o*(.016+.006*(i_%2)); n_=40; rz=[(0,.34),(.10,.72),(.3,.98),(.5,1.),(.7,.80),(.85,.42),(.95,.20),(1.25,.12),(1.45,.10)]; Q=[];F=[]
        for zq,rq in rz:
            for j in range(n_): th_=2*math.pi*j/n_; rr=R0*rq*(1+.085*min(1,rq*1.4)*(abs(math.cos(th_*3.5))-.5)); Q.append(g_+t_*rr*math.cos(th_)+o*rr*math.sin(th_)+V(0,0,(zq-.5)*R0*1.75)+(-t_*sd_2*.010*max(0,zq-.9)))
        for a2 in range(len(rz)-1): F+=[[a2*n_+j,a2*n_+(j+1)%n_,(a2+1)*n_+(j+1)%n_,(a2+1)*n_+j] for j in range(n_)]
        Q=np.array(Q); emit(f'm_garlic{i_}x','skinny',Q,F,lambda P,N,a__,g_=g_,R0=R0:np.where(((P[:,2]-g_[2])>R0*.75)[:,None],hexc('#9c8a63'),hexc('#cfc4ab'))*(1-.16*np.abs(np.sin(np.arctan2((P-g_)@o,(P-g_)@t_)*7))[:,None]),W_=np.repeat(WH(.62),len(Q),0))
    # three ash stakes in a leather loop behind, where his hand finds them
    for i_ in range(3):
        c,o,t_=at(112+13*i_,.0,.020+.004*(i_%2)); ax_=V(0,0,1)*.93+t_*(.30-.05*i_)+o*.05; ax_/=np.linalg.norm(ax_); L_=.30+.02*(i_%2); tt=np.array([0,.02,.03,.35,.7,.80,.93,1.]); rr=np.array([.006,.0115,.0122,.0118,.0118,.0112,.0050,.0006]); tube([c+ax_*(.125-L_*x) for x in tt],rr,f'm_stake{i_}x','wood','#8a6b47',n=8,W_=np.repeat(WH(),64,0))
    lp_=[at(d_,-.005,.0355)[0] for d_ in range(100,150,5)]; lp_=[at(98,-.005,.006)[0]]+lp_+[at(152,-.005,.006)[0]]; band(lp_,np.tile(V(0,0,1),(len(lp_),1)),.045,.003,'m_loop','leather','#39220f')
    # a small linen pouch in front on his right
    c,o,t_=at(232,-.088,.026); Q,F=lath([(0,0,-.056,.022,.010),(0,0,-.052,.040,.020),(0,0,-.025,.049,.027),(0,0,.005,.044,.024),(0,0,.026,.026,.014),(0,0,.032,.022,.012),(0,0,.040,.030,.018),(0,0,.050,.034,.021)],36); Q=np.array(Q); th_=np.arctan2(Q[:,1],Q[:,0]); Q[:,:2]*=(1+.07*np.sin(th_*9)*np.clip((Q[:,2]+.02)/.05,0,1))[:,None]; Q=c+t_*Q[:,:1]+o*Q[:,1:2]+V(0,0,1)*Q[:,2:]; o_=obj('pou',Q,F[:-1]); mod(o_,'SUBSURF',levels=1,render_levels=1); Q=P_(o_); emit('m_pouch','shirt',Q,F_(o_),'#97876a',W_=np.repeat(WH(.8,'.R'),len(Q),0)); tube([c+t_*.025*math.cos(x)+o*.0145*math.sin(x)+V(0,0,.030) for x in np.linspace(0,6.283,20)[:-1]],.0022,'m_drawx','leather','#3a2413',closed=True,W_=np.repeat(WH(.8,'.R'),133,0))
if 'bare' not in ME and not GOWN or WHO=='hunter':   # cords of the shoes, crossed up the leg
    for (P,F),s_ in zip(WRAP,('.L','.R')):
        bw=BVHTree.FromPolygons([tuple(x) for x in P],F); z0,z1=P[:,2].min()+.012,P[:,2].max()-.02
        for sg in(-1,1):
            L=[]
            for a_ in np.linspace(0,1,64):
                z_=z0+(z1-z0)*a_; k=np.abs(P[:,2]-z_)<.02; cc=V(P[k][:,0].mean(),P[k][:,1].mean(),z_); th_=-math.pi/2+sg*a_*math.pi*5; d=V(math.cos(th_),math.sin(th_),0); h=bw.ray_cast(Vector(cc+d*.16),Vector(-d)); L.append(np.array(h[0])+d*.0045 if h[0] else cc+d*.05)
            tube(L,.0026,'m_lace'+s_[1]+('a' if sg>0 else 'b'),'leather','#2e1c0f',n=5)
# the strap over the left shoulder to the bag on his right hip
SC=[]; c0=V(0,cy,(WA+nk)/2+.01); up=V(math.sin(.74),0,math.cos(.74)); sd_=V(up[2],0,-up[0]); 
for i in range(97):
    a_=2*math.pi*i/96; d=sd_*math.cos(a_)+V(0,1,0)*math.sin(a_); d=V(-d[0],d[1],d[2]) ; r=clo.ray_cast(Vector((c0+d*.7).tolist()),Vector((-d).tolist())); SC.append(np.array(r[0])+d*.003 if r[0] and abs(r[0][0])<.205 else c0+d*.17)
SC=np.array(SC); 
for _ in range(7): SC[1:-1]=SC[1:-1]*.5+.25*(SC[:-2]+SC[2:]); SC[0]=SC[-1]=(SC[1]+SC[-2])/2
nr_=V(-up[0],0,up[2]); d=SC-c0; d/=np.linalg.norm(d,axis=1,keepdims=True); SC+=d*.011; band(SC,np.tile(nr_,(97,1)),.036,.0035,'m_strap','leather','#4c2f1e')
bx=-(abs(C[:,0]).max()+.030); bz=WA-.12; o=obj('bag',*lath([(0,0,-.085,.060,.018),(0,0,-.08,.080,.032),(0,0,-.02,.084,.036),(0,0,.045,.078,.030),(0,0,.062,.070,.020)],28)); mod(o,'SUBSURF',levels=1,render_levels=1); Q=P_(o); fl_=Q.copy(); R_=ax('z',90); Q=Q@R_.T*V(1,1,1)+V(bx,cy+.01,bz); hipw=np.zeros((1,NB)); hipw[0,IX['DEF-hips']]=.8; hipw[0,IX['DEF-thigh.R']]=.2; emit('m_bag','leather',Q,F_(o),'#5c3c25',W_=np.repeat(hipw,len(Q),0))
k=fl_[:,2]>-.022; o2=obj('flap',fl_*V(1.05,1.18,1.)+V(0,0,.004),F_(o)); cut(o2,lambda P:(P[:,2]>-.03-.02*np.cos(P[:,0]*22)+.0)); Q=P_(o2)@R_.T+V(bx,cy+.01,bz); emit('m_flap','leather',Q,F_(o2),'#472c1a',W_=np.repeat(hipw,len(Q),0))
# ---- skin: only what shows; the face with a beard of real thickness
see=np.array([isb('head','neck','hand','f_','thumb',*(('shin','foot','toe','thigh') if ME.get('bare') else ()))[i] or (isb('forearm')[i] and min(abs(lo(B[i:i+1],'.L')[0]),abs(lo(B[i:i+1],'.R')[0]))<.12) for i in range(nb)]); hd=jz('DEF-head'); eyeL=(mh('eye.L')); face_=[f for f in body if all(see[i] for i in f)]; u=sorted({i for f in face_ for i in f}); q={a_:b_ for b_,a_ in enumerate(u)}; FP,FF=sub_(B[u],[[q[i] for i in f] for f in face_],1)
E_=[skin_((mh('eye'+s)[None]-0),np.eye(NB)[[IX['DEF-head']]],A)[0]-V(0,0,dz) for s in('.L','.R')]; ez=E_[0][2]; top=FP[:,2].max(); 
def facec(P,N,a_):
    c=np.tile(hexc('#a8744f'),(len(P),1)); h=P[:,2]>nk; x,y,z=P[:,0],P[:,1],P[:,2]-ez; fr=np.clip((-y+hd[1]-.02)/.05,0,1)*h
    ck=np.exp(-((np.abs(x)-.040)**2/.0005+(z+.040)**2/.0006))*fr; no=np.exp(-(x**2/.0002+(z+.045)**2/.0004))*fr; sk_=np.exp(-((np.abs(x)-.033)**2/.0003+(z+.002)**2/.00012))*fr; lip=np.exp(-(x**2/.0005+(z+.082)**2/.00005))*fr
    c=c*(1+(ck+no)[:,None]*V(.10,-.14,-.12)-sk_[:,None]*V(.28,.30,.24)+lip[:,None]*V(.05,-.28,-.22)); br=np.exp(-((np.abs(x)-.034)/.021)**4)*np.exp(-((z-.021+np.abs(np.abs(x)-.03)*.18)/.0055)**2)*fr; c=c*(1-br[:,None]*.86)
    return c*(1+.05*np.sin(P[:,2:3]*900+P[:,0:1]*700))
HW=np.zeros((1,NB)); HW[0,IX['DEF-head']]=1
bu=[t for t,g_ in zip(fuv,grp) if g_=='body']; fu=[t for t,f in zip(bu,body) if all(see[i] for i in f)]; o=obj('t2',B[u],[[q[i] for i in f] for f in face_]); ly=o.data.uv_layers.new(name='u'); k_=0
for f in fu:
    for t in f: ly.data[k_].uv=vt[t]; k_+=1
mod(o,'SUBSURF',levels=1,render_levels=1); ud=o.data.uv_layers[0].data; FT=[[tuple(ud[l].uv) for l in p.loop_indices] for p in o.data.polygons]; assert len(FT)==len(FF); FN=nrm(FP,FF); FW=weights(FP,FF,'')
def facepaint(P):   # over the photograph: shaved cheeks, tired eyes, wind; for the dead, sockets and a stained mouth
    x,y,z=P[:,0],P[:,1],P[:,2]-ez; fr=np.clip((-y+hd[1]-.02)/.05,0,1)*(P[:,2]>nk); g=lambda a,b,c_,sx,sz:np.exp(-((a-b[0])/sx)**2-((c_-b[1])/sz)**2); sock=g(np.abs(x),(.033,-.004),z,.020,.014)*fr; c=np.ones((len(P),3)); ck=g(np.abs(x),(.048,-.040),z,.022,.020)*fr
    if WHO=='hunter':
        jw=np.clip((-.050-z)/.02,0,1)*np.clip((z+.155)/.03,0,1)*np.clip((-y+hd[1]+.01)/.03,0,1); c*=1-jw[:,None]*V(.34,.28,.20); c*=1+(ck+g(x,(0,-.045),z,.014,.014)*fr)[:,None]*V(.10,-.10,-.10); c*=1-sock[:,None]*V(.20,.24,.20)
    if WHO in DEAD:
        mo=g(x,(0,-.086),z,.030,.014)*fr; dr=g(np.abs(x),(.010,-.125),z,.007,.035)*fr*(x>0); c*=1-sock[:,None]*V(.72,.80,.78); c*=1-ck[:,None]*.35; c*=1-np.clip(mo+dr*.9,0,1)[:,None]*V(.55,.93,.93)
        if WHO=='strigoi': tips=(WT[kd.query(P)[1]][:,[i for i,n in enumerate(BN) if 'f_' in n or 'thumb' in n or 'toe' in n]].sum(1)); c*=1-np.clip(tips,0,1)[:,None]*V(.55,.60,.60)
    return np.clip(c,0,1.2)
for nm_,m in(('m_face',FP[:,2]>nk-.06),('m_hands',FP[:,2]<=nk-.06)):   # apart, so that his own head is not in the way at the table
    ky={}; F2=[]   # every corner with the place it has on the photograph of skin
    for f,t in zip(FF,FT):
        if all(m[i] for i in f): F2.append([ky.setdefault((i,round(a_[0]*8192),round(a_[1]*8192)),len(ky)) for i,a_ in zip(f,t)])
    ks=list(ky); u=np.array([k[0] for k in ks]); tu=np.array([[k[1]/8192,1-k[2]/8192] for k in ks]); emit(nm_,ME.get('skin') or ({'male':'skin','female':'skin_f'}[SX] if YO>.3 else 'skin_o'),FP[u],F2,lambda P,N,a_:facepaint(P)*np.clip(.55+.6*a_,0,1)[:,None],W_=FW[u],N=FN[u],uv=lambda P,N,tu=tu:tu)
N=nrm(FP,FF); x,y,z=FP[:,0],FP[:,1],FP[:,2]-ez; f_=(-y+hd[1]); jaw=((z<-.060-.014*np.clip(1-np.abs(x)/.03,0,1)+.030*np.clip((np.abs(x)-.035)/.03,0,1)+.06*np.clip((np.abs(x)-.062)/.01,0,1))&(z>-.155)&(f_>.004)); dr_x=np.maximum(0,np.abs(x)-.020); mus=(np.abs(x)<(.036 if WHO=='hunter' else .050))&(z<-.058-.35*dr_x)&(z>-.080-.9*dr_x)&(f_>.045); lips=(np.abs(x)<.024)&(z<-.0765)&(z>-.092)&(f_>.05); beard=(jaw if ME['beard']=='full' else mus if ME['beard']=='mus' else jaw&False)|(mus&(ME['beard']!='none')); beard=beard&~lips&(FP[:,2]>nk+.01); hair=(FP[:,2]>nk+.03)&((z>.045)|((f_<-.012)&(z>-.085))|((np.abs(x)>.062)&(z>-.01)&(f_<.03)))
def sel(m):
    k=[f for f in FF if all(m[i] for i in f)]
    if not k: return np.zeros((0,3)),[],np.zeros((0,3))
    u=sorted({i for f in k for i in f}); q={a_:b_ for b_,a_ in enumerate(u)}; return FP[u],[[q[i] for i in f] for f in k],FN[u]
for nm_,m,ln in(('m_beard',beard,.024),('m_hair',hair,.014)):
    P,F,n_=sel(m)
    if len(F): emit(nm_,'fur',P,F,ME['hair'],N=n_,shells=(6,ln),uv=lambda P,N:np.c_[np.arctan2(P[:,0],-(P[:,1]-hd[1]))*.09,-P[:,2]],W_=np.repeat(HW,len(P),0))
def hairs(roots,nn,way,L_,w_,K,cols,name,lift=.0012,droop=0.,wgt=None):   # single hairs in tufts: flat, tapering, each bent its own way
    rg=np.random.default_rng(len(roots)); LP,LF,LC=[],[],[]; 
    for p,n0 in zip(roots,nn):
        d=way(p,n0)+rg.normal(0,.16,3); d/=np.linalg.norm(d); l=L_(p)*rg.uniform(.7,1.15); q=p+n0*lift*rg.uniform(.4,1.6); pts=[q]
        for k in range(K): d=d+V(0,0,-droop/K)+n0*.05*(1-k/K); d/=np.linalg.norm(d); q=q+d*l/K; pts.append(q)
        pts=np.array(pts); wd=np.cross(d,n0); wd/=np.linalg.norm(wd)+1e-9; ww=w_*rg.uniform(.7,1.2)*np.linspace(1,.12,K+1)[:,None]; b0=len(LP); LP+=list(pts-wd*ww)+list(pts+wd*ww); c_=hexc(cols)*rg.uniform(.6,1.7); LC+=[c_]*(2*K+2); LF+=[[b0+k,b0+k+1,b0+K+2+k,b0+K+1+k] for k in range(K)]
    LP,LC=np.array(LP),np.array(LC); LN=np.repeat(np.array(nn),2*K+2,0); emit(name,'hairs',LP,LF,lambda P,N,a_:LC,W_=np.repeat(HW,len(LP),0),N=LN,uv=lambda P,N:np.zeros((len(P),2)))
def roots(mask,n,seed=1):
    k=[f for f in FF if all(mask[i] for i in f)]; rg=np.random.default_rng(seed); k=[k[i] for i in rg.integers(0,len(k),n)]; w=rg.dirichlet((1,1,1,1),n); return np.array([(FP[f]*x[:len(f),None]).sum(0) for f,x in zip(k,w)]),np.array([FN[f].mean(0) for f in k])
if WHO in('hunter','strigoi','mort'):
    bz_=lambda x_:.019-.10*np.abs(np.abs(x_)-.030); bm_=(np.abs(np.abs(x)-.033)<.023)&(np.abs(z-bz_(x))<.0065)&(f_>.03); R0,N0=roots(bm_,420,2); hairs(R0,N0,lambda p,n0:V(math.copysign(1,p[0]),0,.45-9*abs(abs(p[0])-.02)),lambda p:.011,.00042,3,ME['hair'],'m_browx')
if WHO=='hunter':
    mm=(np.abs(x)<.034)&(z<-.058-.35*dr_x)&(z>-.077-.9*dr_x)&(f_>.05); R0,N0=roots(mm,2600,3); hairs(R0,N0,lambda p,n0:V(math.copysign(1.,p[0])*(.35+abs(p[0])*26),-.28,-.62+abs(p[0])*9),lambda p:.013+abs(p[0])*.62,.00050,6,ME['hair'],'m_mousx',lift=.003,droop=.25)
    sb=(jaw|(np.abs(x)<.05)&(z<-.05)&(z>-.15))&(f_>0)&(FP[:,2]>nk+.01)&~lips; R0,N0=roots(sb,5200,4); hairs(R0,N0,lambda p,n0:n0*.5+V(0,-.2,-1),lambda p:.0045,.00022,1,'#1b1512','m_stubx',lift=.0002)
    hh=(z<.05)&(z>-.045)&(f_<.03)&hair|(z<-.005)&(z>-.075)&(f_<-.015)&(FP[:,2]>nk+.02); R0,N0=roots(hh,3000,5); hairs(R0,N0,lambda p,n0:V(n0[0]*.25,.5 if p[1]<hd[1]+.03 else .1,-1.1),lambda p:.040,.00060,4,ME['hair'],'m_napex',lift=.003,droop=.2)
if 'ears' in ME:   # claws: where a nail was, longer every night
    for s_ in('.L','.R'):
        for fn in('thumb','f_index','f_middle','f_ring','f_pinky'):
            b_=f'DEF-{fn}.03{s_}'; k=np.where(dom==IX[b_])[0]
            if not len(k): continue
            h0=jz(b_); d=B[k].mean(0)-h0; d/=np.linalg.norm(d); tip=B[k][((B[k]-h0)@d).argmax()]; pd=V(-np.sign(tip[0])*.6,0,-.25); l=.030 if fn!='thumb' else .022; tube([tip-d*.010+d*l*1.3*a_+pd*l*.55*a_*a_ for a_ in np.linspace(0,1,7)],[.0042,.0044,.0040,.0032,.0023,.0013,.0003],f'm_claw{fn}{s_[1]}x','claw','#3a3226',n=6,W_=np.repeat(np.eye(NB)[[IX[b_]]],42,0))
for e in E_:   # eyes
    P,F=lath([(0,0,.0118*math.sin(t),.0118*math.cos(t),.0118*math.cos(t)) for t in np.linspace(-1.5,1.5,21)],32); P=np.array(P); bulge=np.exp(-((P[:,0]**2+P[:,2]**2)/.0052**2)**2)*(P[:,1]<0); P[:,1]-=bulge*.0009; uq=np.c_[.311+P[:,0]/.0118*.285,.711-P[:,2]/.0118*.285]; uq[P[:,1]>.002]=(.06,.3); P=P+e; emit('m_eye','eye',P,F,lambda P,N,a_:np.ones((len(P),3))*np.clip(.80+.4*a_,0,1)[:,None],W_=np.repeat(HW,len(P),0),uv=lambda P,N,uq=uq:uq)
# ---- the lambskin hat: soft, a little fallen to one side
top=FP[:,2].max(); hw=np.abs(FP[FP[:,2]>ez+.05][:,0]).max(); hy=FP[FP[:,2]>ez+.05][:,1]; hc=(hy.max()+hy.min())/2; hl=(hy.max()-hy.min())/2; R_=[]
for t,(dz_,k) in enumerate(((-.062,1.03),(-.066,1.13),(-.045,1.17),(-.015,1.17),(.006,1.10),(.010,1.05),(.045,1.06),(.085,1.05),(.118,1.00),(.140,.86),(.150,.62),(.153,.3))): R_.append((.016*max(0,dz_)/.1,hc+.10*max(0,dz_)*1.2,top-(.045 if WHO!='hunter' else .030)+dz_*(.80 if dz_>0 else .92),hw*k,hl*k))
P,F=lath(R_,56); o=obj('hat',P,F[:-2]+[F[-1]]); P=P_(o); F=F_(o); N=nrm(P,F); g_=np.sin(P[:,0]*55+P[:,2]*30)*np.sin(P[:,1]*48-P[:,2]*41); P=P+N*(.0055*g_)[:,None]; P[:,2]+=.006*np.sin(P[:,0]*25+1); emit('m_cap','fur',P,F,'#4d443b',W_=np.repeat(HW,len(P),0),shells=(8,.017),uv=lambda P,N:np.c_[np.arctan2(P[:,0],-(P[:,1]-hc))*.11,-P[:,2]-np.where(N[:,2]>.7,np.hypot(P[:,0],P[:,1]-hc),0)]); emit('m_capin','wool',P,F,'#2c2620',W_=np.repeat(HW,len(P),0))
if ME['head']=='scarf':   # a kerchief: the shape of the head, loosened, open round the face
    m_=FP[:,2]>nk-.01; P,F,n_=sel(m_); o=obj('scarf',P+n_*.013,F); fillholes(o); mod(o,'REMESH',mode='VOXEL',voxel_size=.0075); mod(o,'SMOOTH',factor=.6,iterations=16); Q=P_(o); z_=Q[:,2]-ez; f2=-Q[:,1]+hd[1]
    Q=Q+nrm(Q,F_(o))*(.006+.006*np.clip((-.05-z_)/.05,0,1)+.0035*np.sin(z_*75+np.abs(Q[:,0])*50))[:,None]; [setattr(v,'co',Vector(p)) for v,p in zip(o.data.vertices,Q)]
    face_o=(f2>.015)&((Q[:,0]/.060)**2+((z_+.026)/np.where(z_>-.026,.072,.092))**2<1); cut(o,lambda P:~face_o&(P[:,2]>nk+.004)); bm=bmesh.new(); bm.from_mesh(o.data)
    for _ in range(8):
        E2={v:[e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in bm.verts if v.is_boundary}; nn_={v:(v.co*.4+sum((q.co for q in L2),Vector())/len(L2)*.6) for v,L2 in E2.items() if len(L2)==2}; [setattr(v,'co',c) for v,c in nn_.items()]
    bm.to_mesh(o.data); bm.free(); Q=P_(o); emit('m_scarf','cloth',Q,F_(o),ME['scarf'],kind='')
if ME['head']=='felt':   # a felt hat with a brim, pushed a little back
    R_=[(0,hc,top-.046,hw*1.06,hl*1.06),(0,hc,top-.044,hw*1.6,hl*1.5),(0,hc,top-.056,hw*2.25,hl*2.0),(0,hc,top-.050,hw*2.27,hl*2.02),(0,hc,top-.036,hw*1.6,hl*1.5),(0,hc,top-.028,hw*1.12,hl*1.12),(0,hc,top-.005,hw*1.07,hl*1.08),(0,hc,top+.022,hw*.98,hl*1.0),(0,hc,top+.040,hw*.78,hl*.84),(.004,hc,top+.043,hw*.45,hl*.5)]
    P,F=lath(R_,48); P=np.array(P); a_=np.arctan2(P[:,1]-hc,P[:,0]); br_=np.hypot((P[:,0])/hw,(P[:,1]-hc)/hl)>1.3; P[:,2]+=np.where(br_,.020*np.sin(a_*2+.7)+.009*np.sin(a_*5+1)+.007*np.sin(a_*3),0)-(P[:,1]-hc)*.10+.004*np.sin(P[:,0]*40); o=obj('felt',P,F[:-2]+[F[-1]]); mod(o,'SUBSURF',levels=1,render_levels=1); P=P_(o); emit('m_felt','wool',P,F_(o),'#4a4032',W_=np.repeat(HW,len(P),0))
if ME['head']=='long':   # hair to the shoulders and below: ribbons that fall from the scalp and lie on whatever they meet
    pick=np.where(hair&(FP[:,2]>ez-.04))[0]; rg=np.random.default_rng(8); LP,LF,LC,LU=[],[],[],[]; col_=hexc(ME['hair'])
    for j in range(int(ME['locks']*1.7)):
        i=int(rg.choice(pick)); p=FP[i]+FN[i]*.003; side=V(FP[i][0],FP[i][1]-hd[1],0); side/=np.linalg.norm(side)+1e-6; d=FN[i]*.35+side*.7+V(0,0,-.2); L_=ME['lock']*rg.uniform(.55,1.1); K=12; w0=rg.uniform(.006,.012); pts=[p]
        for k in range(K):
            d=d*.55+V(0,0,-1)*.45+V(*rg.normal(0,.10,3)); d/=np.linalg.norm(d); p=p+d*L_/K; lc,ln,_,ds=big.find_nearest(Vector(p))
            lc,ln=np.array(lc),np.array(ln); g_=(p-lc)@ln
            if g_<.012: p=p+ln*(.012-g_)
            f_=-(p[1]-hd[1])
            if f_>.055 and abs(p[0])<.058: p[0]=math.copysign(.058+.02*rg.random(),p[0] if p[0] else 1)
            pts.append(p)
        pts=np.array(pts); tn=np.gradient(pts,axis=0); o_=pts-V(hd[0],hd[1],0); o_[:,2]=0; wd=np.cross(tn,o_); wd/=np.linalg.norm(wd,axis=1,keepdims=True)+1e-9; w_=w0*np.linspace(1,.15,K+1)[:,None]; b0=len(LP); sh_=rg.uniform(.6,1.35)
        LP+=list(pts-wd*w_)+list(pts+wd*w_); LC+=[col_*sh_*(.75+.35*k/K) for k in range(K+1)]*2; LF+=[[b0+k,b0+k+1,b0+K+2+k,b0+K+1+k] for k in range(K)]
    LP=np.array(LP); LC=np.array(LC); h_=np.clip((LP[:,2]-nk)/.10,0,1)[:,None]; LW=np.zeros((len(LP),NB)); LW[:,IX['DEF-head']]=h_[:,0]; LW[:,IX['DEF-spine.003']]=1-h_[:,0]; LN=LP-V(hd[0],hd[1],ez-.05); LN/=np.linalg.norm(LN,axis=1,keepdims=True); emit('m_locks','strand',LP,LF,lambda P,N,a_:LC,W_=LW,N=LN,uv=lambda P,N:np.c_[np.tile(np.r_[np.zeros(13),np.ones(13)],len(P)//26),np.tile(np.linspace(0,1,13),len(P)//13)])
# ---- bones and how he moves, straight from the library's file, with this man's lengths
import struct
G=json.load(open(LIB+'ual/glTF/AnimationLibrary_Godot_Standard.gltf')); RAW=open(LIB+'ual/glTF/AnimationLibrary_Godot_Standard.bin','rb').read(); CT={5126:np.float32,5123:np.uint16,5121:np.uint8,5125:np.uint32}; NC={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}
def rd(i): a_=G['accessors'][i]; bv_=G['bufferViews'][a_['bufferView']]; n=NC[a_['type']]; return np.frombuffer(RAW,CT[a_['componentType']],a_['count']*n,bv_.get('byteOffset',0)+a_.get('byteOffset',0)).reshape(-1,n).astype(np.float64)
def qm(q): x,y,z,w=q; return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
ndx={n['name']:i for i,n in enumerate(G['nodes'])}; GR={}; LT={}; nw={n:V(NEW[n][0],NEW[n][2],-NEW[n][1]) for n in BN}; bones=[]; rots=[]
for n in BN:
    nd=G['nodes'][ndx[n]]; q=nd.get('rotation',[0,0,0,1]); p=PAR[n]; GR[n]=(GR[p] if p else np.eye(3))@qm(q); LT[n]=(GR[p].T@(nw[n]-nw[p])) if p else nw[n]; bones.append((n,IX[p] if p else -1,LT[n],q,GR[n],nw[n]))
AN=[]
for a_ in G['animations']:
    if a_['name'] not in('Idle_Loop','Walk_Loop','Jog_Fwd_Loop','Sprint_Loop','Idle_Talking_Loop','Interact','PickUp_Table','Walk_Formal_Loop','Crouch_Fwd_Loop','Crouch_Idle_Loop','Sword_Attack','Sword_Idle','Roll','Punch_Cross','Hit_Chest','Hit_Head','Death01','Jump_Start','Jump_Loop','Jump_Land'): continue
    if WHO!='hunter' and a_['name'] not in('Idle_Loop','Walk_Loop','Idle_Talking_Loop') and not(WHO in DEAD and a_['name'] in('Crouch_Fwd_Loop','Crouch_Idle_Loop','Sprint_Loop','Sword_Attack','Punch_Cross','Hit_Chest','Hit_Head','Death01','Jump_Start','Jump_Loop','Jump_Land','Roll','Punch_Jab')): continue
    tr=[]
    for c in a_['channels']:
        n=G['nodes'][c['target']['node']]['name']; pa=c['target']['path']; sp_=a_['samplers'][c['sampler']]
        if n not in IX or pa=='scale' or (pa=='translation' and n!='DEF-hips'): continue
        t_,v_=rd(sp_['input']),rd(sp_['output'])
        if pa=='translation': o_=np.array(G['nodes'][ndx[n]]['translation']); v_=LT[n]+(v_-o_)*s1
        tr.append((IX[n],pa,t_.astype(np.float32),v_.astype(np.float32),sp_.get('interpolation','LINEAR')))
    AN.append((a_['name'],tr))
write(f'assets/{WHO}.glb',OUT,bones,AN); print('leg scale',s1)
# ---- bones as in the library (turned the same way), with this man's lengths
np.savez('/tmp/w/human.npz',names=BN,new=np.array([NEW[n] for n in BN]),old=np.array([U[n][0] for n in BN]),s=s1); import pickle; pickle.dump(OUT,open(f'/tmp/w/{WHO}.pkl','wb')); print('things',len(OUT),'triangles',sum(len(m['idx']) for m in OUT))
