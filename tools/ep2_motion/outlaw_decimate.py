"""Reduce the founder outlaw GLB (4.9 M triangles) to 20k with a dense head; writes <out.npz> (P, N, U, I) for outlaw_cloth.py.
  python3 outlaw_decimate.py <Hammer men.glb> <out.npz>      needs: pip install numpy pillow meshoptimizer"""
import ctypes, numpy as np, json, struct, sys, meshoptimizer as mo, time
Z=ctypes.c_size_t
src,out=sys.argv[1:3]
d=open(src,'rb').read(); n,=struct.unpack_from('<I',d,12); j=json.loads(d[20:20+n]); b=memoryview(d)[28+n:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0)
    t={5126:np.float32,5125:np.uint32,5123:np.uint16}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    r=np.frombuffer(b,t,a['count']*c,o); return r.reshape(-1,c) if c>1 else r
p=j['meshes'][0]['primitives'][0]; A=p['attributes']
P=acc(A['POSITION']).astype(np.float32).copy();N=acc(A['NORMAL']).astype(np.float32).copy();U=acc(A['TEXCOORD_0']).astype(np.float32).copy();I=acc(p['indices']).astype(np.uint32).copy()
def simp(I,target,lock,err=0.05):
    dst=np.zeros_like(I); e=np.zeros(1,np.float32)
    att=np.hstack([N,U]).astype(np.float32); w=np.array([.4,.4,.4,.6,.6],np.float32)
    c=mo.simplify_with_attributes(dst,I,P,att,w,vertex_lock=lock,target_index_count=Z(target*3),target_error=ctypes.c_float(err),index_count=Z(len(I)),vertex_count=Z(len(P)),vertex_positions_stride=Z(12),vertex_attributes_stride=Z(20),attribute_count=Z(5),options=ctypes.c_uint(0),result_error=e)
    print('->',c//3,'err',e); return dst[:c]
t=time.time(); T=I.reshape(-1,3)
I1=simp(I,200000,None,.02); T=I1.reshape(-1,3)
zc=P[T][:,:,1].mean(1); head=zc>0.80
hv=np.unique(T[head]); bv=np.unique(T[~head]); lk=np.zeros(len(P),np.uint8); 
# lock by position on the seam between the two halves
kh={tuple(x) for x in np.round(P[hv],6)}; 
for v in bv:
    if tuple(np.round(P[v],6)) in kh: lk[v]=1
lkpos={tuple(np.round(P[v],6)) for v in np.nonzero(lk)[0]}
for v in hv:
    if tuple(np.round(P[v],6)) in lkpos: lk[v]=1
h=simp(T[head].ravel().copy(),7500,lk); bo=simp(T[~head].ravel().copy(),12500,lk)
T=np.concatenate([h,bo]).reshape(-1,3); u,inv=np.unique(T,return_inverse=True)
np.savez(out,P=P[u],N=N[u],U=U[u],I=inv.reshape(-1,3)); print('verts',len(u),'tris',len(T),time.time()-t)
