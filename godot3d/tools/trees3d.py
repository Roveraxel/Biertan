# The trees: grown by ez-tree (Daniel Greenheck, MIT) with its photographed leaves and bark; here they are scaled to metres,
# given daylight (dark inside the crown) and round normals, and written as glb. from godot3d/: python3 tools/trees3d.py
import sys,json,numpy as np; sys.path.insert(0,'tools'); from glbw import write
for n,src,h in(('tree_a','oak_a',8.4),('tree_b','ash_a',7.8),('tree_c','oak_b',9.6),('shrub','bush_a',1.9)):
    o=json.load(open(f'/tmp/w/{src}.json')); M=[]; L=np.array(o['leaf']['P']).reshape(-1,3); k=h/L[:,1].max(); c=np.median(L,0)*k; R=np.percentile(np.linalg.norm(L*k-c,axis=1),92)
    for part,mat in(('bark','bark'),('leaf','ash' if src in('ash_a','bush_a') else 'oak')):
        g=o[part]; P=np.array(g['P']).reshape(-1,3)*k; N=np.array(g['N']).reshape(-1,3); U=np.array(g['U']).reshape(-1,2); d=np.linalg.norm(P-c,axis=1)/R; li=np.clip(.30+.72*d+.10*(P[:,1]-c[1])/R,.25,1.) if part=='leaf' else np.clip(1.05-.55*np.clip(1.15-d,0,1),.35,1.)
        if part=='leaf': N=(P-c)*[1,1.25,1]+np.array([0,.25*R,0]); N/=np.linalg.norm(N,axis=1,keepdims=True); U=np.c_[U[:,0],1-U[:,1]]
        if n=='shrub' and part=='bark': continue
        M.append(dict(name=part+'_'+mat,mat=mat,P=P,N=N,UV=U,C=np.repeat(li[:,None],3,1),idx=np.array(g['I']).reshape(-1,3)))
    write(f'assets/{n}.glb',M)
