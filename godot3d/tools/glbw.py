# A small glb writer: plain meshes, and one skeleton whose bones are all unturned at rest (so a pose is just a turn in the model's own axes).
import numpy as np,json,struct
def write(path,meshes,bones=None,anims=None):
    """meshes: dict(name,mat,P,N,UV,C,idx[,J,W]); bones: list of (name,parent index or -1,(x,y,z) in the model)"""
    b=bytearray(); J=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[])],nodes=[],meshes=[],accessors=[],bufferViews=[],materials=[],buffers=[]); mats={}
    def acc(a,ty,ct=5126,target=34962,mm=False,norm=False):
        while len(b)%4: b.append(0)
        J['bufferViews'].append({**dict(buffer=0,byteOffset=len(b),byteLength=a.nbytes),**({'target':target} if target else {})}); b.extend(a.tobytes()); d=dict(bufferView=len(J['bufferViews'])-1,componentType=ct,count=len(a),type=ty)
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        if norm: d['normalized']=True
        J['accessors'].append(d); return len(J['accessors'])-1
    if bones and len(bones[0])>3:   # (name, parent, local place, local turn xyzw, whole turn 3x3, place in the model)
        for n,p,t,q,_,_ in bones: J['nodes'].append(dict(name=n,translation=[float(x) for x in t],rotation=[float(x) for x in q]))
        for i,b_ in enumerate(bones):
            if b_[1]>=0: J['nodes'][b_[1]].setdefault('children',[]).append(i)
        ib=[]
        for _,_,_,_,R,o in bones: m=np.eye(4); m[:3,:3]=R.T; m[:3,3]=-R.T@o; ib.append(m.T.ravel())
        J['skins']=[dict(joints=list(range(len(bones))),inverseBindMatrices=acc(np.array(ib,np.float32),'MAT4',target=None),skeleton=0)]; J['scenes'][0]['nodes'].append(0)
        J['animations']=[]
        for n,tr in anims or []:
            A=dict(name=n,channels=[],samplers=[])
            for bi,pa,t,v,ip in tr: A['samplers'].append(dict(input=acc(t,'SCALAR',target=None,mm=True),output=acc(v,'VEC4' if pa=='rotation' else 'VEC3',target=None),interpolation=ip)); A['channels'].append(dict(sampler=len(A['samplers'])-1,target=dict(node=bi,path=pa)))
            J['animations'].append(A)
    elif bones:
        for n,p,c in bones: J['nodes'].append(dict(name=n,translation=[float(x) for x in(np.array(c)-(np.array(bones[p][2]) if p>=0 else 0))]))
        for i,(n,p,c) in enumerate(bones):
            if p>=0: J['nodes'][p].setdefault('children',[]).append(i)
        ib=np.array([[1,0,0,0,0,1,0,0,0,0,1,0,-c[0],-c[1],-c[2],1] for _,_,c in bones],np.float32); J['skins']=[dict(joints=list(range(len(bones))),inverseBindMatrices=acc(ib,'MAT4',target=None),skeleton=0)]; J['scenes'][0]['nodes'].append(0)
    for m in meshes:
        if m['mat'] not in mats: mats[m['mat']]=len(J['materials']); J['materials'].append(dict(name=m['mat'],doubleSided=True))
        f=lambda k:np.asarray(m[k],np.float32); C=np.asarray(m['C'],float); C=C if C.shape[1]==4 else np.c_[C,np.ones(len(C))]
        at=dict(POSITION=acc(f('P'),'VEC3',mm=True),NORMAL=acc(f('N'),'VEC3'),TEXCOORD_0=acc(f('UV'),'VEC2'),COLOR_0=acc((np.clip(C,0,1)*65535).astype(np.uint16),'VEC4',ct=5123,norm=True))
        if bones and 'J' in m: at['JOINTS_0']=acc(np.asarray(m['J'],np.uint8),'VEC4',ct=5121); at['WEIGHTS_0']=acc(f('W'),'VEC4')
        J['meshes'].append(dict(name=m['name'],primitives=[dict(attributes=at,indices=acc(np.asarray(m['idx'],np.uint32).ravel(),'SCALAR',ct=5125,target=34963),material=mats[m['mat']])])); nd=dict(name=m['name'],mesh=len(J['meshes'])-1)
        if 'JOINTS_0' in at: nd['skin']=0
        J['nodes'].append(nd); J['scenes'][0]['nodes'].append(len(J['nodes'])-1)
    while len(b)%4: b.append(0)
    J['buffers']=[dict(byteLength=len(b))]; js=json.dumps(J).encode(); js+=b' '*(-len(js)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(b))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(b),b'BIN\0')+bytes(b))
    print(path,sum(len(np.ravel(m['idx']))//3 for m in meshes),'triangles')
def hexc(s): c=np.array([int(s[i:i+2],16) for i in(1,3,5)])/255.; return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
class M:   # gathers surfaces of one material
    def __init__(s,name,mat): s.name,s.mat=name,mat; s.P,s.UV,s.C,s.I,s.J,s.W,s.N=[],[],[],[],[],[],[]; s.n=0
    def grid(s,P,UV,C,wrap=False,flip=False,W=None):   # P: rows x cols x 3
        R,K=P.shape[:2]; i=np.arange(R*K).reshape(R,K); a,b_,c,d=i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]; t=np.stack([a,b_,c,a,c,d],-1).reshape(-1,3); t=t[:,::-1] if flip else t
        # smooth normals; a seam that meets itself is made whole
        Q=P.reshape(-1,3); N=np.zeros_like(Q); fn=np.cross(Q[t[:,1]]-Q[t[:,0]],Q[t[:,2]]-Q[t[:,0]])
        for k in range(3): np.add.at(N,t[:,k],fn)
        N=N.reshape(R,K,3)
        if wrap: N[:,0]+=N[:,-1]; N[:,-1]=N[:,0]
        N=N.reshape(-1,3); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); s.add(Q,N,UV.reshape(-1,2),C.reshape(-1,C.shape[-1]),t,W)
    def add(s,P,N,UV,C,t,W=None):
        k=len(P); C=np.broadcast_to(C,(k,np.shape(C)[-1])); s.P.append(P); s.N.append(N); s.UV.append(UV); s.C.append(C); s.I.append(np.asarray(t)+s.n); s.n+=k
        if W is not None: s.J.append(W[0]); s.W.append(W[1])
    def loft(s,rings,col,n=22,uv=(1.,1.),cap=(False,False),W=None,bump=0.,seed=0,tint=None):
        """rings: (centre, u axis*radius, v axis*radius[, squareness]); W(centre fraction index, points)->joints,weights"""
        th=np.linspace(0,2*np.pi,n+1); rows=[]; 
        R=list(rings)
        if cap[0]: c,u,v=R[0][:3]; R=[(np.array(c),np.array(u)*.001,np.array(v)*.001)]+R
        if cap[1]: c,u,v=R[-1][:3]; R=R+[(np.array(c),np.array(u)*.001,np.array(v)*.001)]
        g=np.random.default_rng(seed); L=[0.]
        for r in R:
            c,u,v=[np.array(q,float) for q in r[:3]]; p=r[3] if len(r)>3 else 2.; cs,sn=np.cos(th),np.sin(th); f=(np.abs(cs)**p+np.abs(sn)**p)**(-1/p); k=f*(1+bump*(np.sin(th*5+g.uniform(0,6))*.5+np.sin(th*9+g.uniform(0,6))*.5)); rows.append(c+np.outer(cs*k,u)+np.outer(sn*k,v))
        P=np.array(rows); 
        for a,b_ in zip(P,P[1:]): L.append(L[-1]+np.linalg.norm(b_-a,axis=1).mean())
        L=np.array(L); UV=np.stack(np.broadcast_arrays((th/(2*np.pi)*uv[0])[None],(L/max(L[-1],1e-6)*uv[1])[:,None]),-1)
        C=np.broadcast_to(np.array(hexc(col) if isinstance(col,str) else col),P.shape).copy()
        if tint is not None: C=tint(P,UV,C)
        ax=np.array(R[-1][0],float)-np.array(R[0][0],float); fl=np.dot(np.cross(R[len(R)//2][1],R[len(R)//2][2]),ax)<0
        s.grid(P,UV,C,True,flip=fl,W=W(P.reshape(-1,3)) if W else None); return P
    def lathe(s,c,prof,col,n=24,uv=(1.,1.),W=None,tint=None,bump=0.): c=np.array(c,float); return s.loft([(c+[0,y,0],[max(r,1e-4),0,0],[0,0,-max(r,1e-4)]) for r,y in prof],col,n,uv,W=W,tint=tint,bump=bump)
    def box(s,lo,hi,col,rot=None,o=(0,0,0),W=None,uvs=1.,bev=0.):
        lo,hi=np.array(lo,float),np.array(hi,float); R=np.eye(3) if rot is None else rot; o=np.array(o,float)
        for ax in range(3):
            for sg in(0,1):
                a,b_=[(1,2),(2,0),(0,1)][ax]; q=[]
                for x,y in((0,0),(1,0),(1,1),(0,1)): p=np.zeros(3); p[ax]=(lo,hi)[sg][ax]; p[a]=(lo,hi)[x][a]; p[b_]=(lo,hi)[y][b_]; q.append(p)
                q=np.array(q); nn=np.zeros(3); nn[ax]=1 if sg else -1; lg=a if hi[a]-lo[a]>=hi[b_]-lo[b_] else b_; sh=b_ if lg==a else a; t=[[0,1,2],[0,2,3]] if sg else [[0,2,1],[0,3,2]]; P=q@R.T+o; s.add(P,np.repeat((R@nn)[None],4,0),np.c_[q[:,sh],q[:,lg]]*uvs,np.repeat((hexc(col) if isinstance(col,str) else col)[None],4,0),t,W(P) if W else None)
    def done(s):
        d=dict(name=s.name,mat=s.mat,P=np.concatenate(s.P),N=np.concatenate(s.N),UV=np.concatenate(s.UV),C=np.concatenate(s.C),idx=np.concatenate(s.I))
        if s.J: d['J']=np.concatenate(s.J); d['W']=np.concatenate(s.W)
        return d
