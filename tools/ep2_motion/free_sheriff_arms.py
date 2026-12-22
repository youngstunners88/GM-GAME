"""Re-skin the Sheriff's arms in place: sleeve, cuff and hand follow the arm bones only, the coat stays on the body.
Only JOINTS_0/WEIGHTS_0 bytes change (same geometry, UVs, rest pose and file size).  python3 THIS in.glb out.glb"""
import json, struct, sys
import numpy as np
raw = bytearray(open(sys.argv[1], 'rb').read())
n = struct.unpack('<I', raw[12:16])[0]
j = json.loads(raw[20:20 + n]); base = 28 + n
names = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
B = {k: i for i, k in enumerate(names)}
pr = j['meshes'][0]['primitives'][0]
def view(i, comp, dt):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
    t = np.dtype(dt)
    return np.ndarray((a['count'], comp), t, raw, base + v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride', t.itemsize * comp), t.itemsize))
P0 = view(pr['attributes']['POSITION'], 3, '<f4').astype(float)
J = view(pr['attributes']['JOINTS_0'], 4, 'u1'); W = view(pr['attributes']['WEIGHTS_0'], 4, '<f4')
I = view(pr['indices'], 1, '<u2').astype(int).reshape(-1, 3)
P = P0 - [0, P0[:, 1].min(), 0]; P *= 1.78 / P[:, 1].max()                    # metres at his in-game height
full = np.zeros((len(P), len(names)))
for k in range(4): np.add.at(full, (np.arange(len(P)), J[:, k]), W[:, k])
full /= full.sum(1, keepdims=True)
sm = lambda k: (lambda c: c * c * (3 - 2 * c))(np.clip(k, 0, 1))
ax, y = np.abs(P[:, 0]), P[:, 1]
# the coat/sleeve boundary, bottom to top: the open gap under the arm, the armpit, the shoulder seam
edge = np.interp(y, [.75, .95, 1.10, 1.25, 1.46], [.43, .41, .325, .285, .275])
half = np.interp(y, [1.05, 1.15, 1.46], [.012, .05, .06])
arm = sm((ax - edge + half) / (2 * half)) * (y > .72) * (1 - sm((y - 1.45) / .05))
key = np.unique((P * 2000).round().astype(int), axis=0, return_inverse=True)[1].ravel()
T = key[I]; g = key.max() + 1
E = np.unique(np.sort(np.r_[T[:, :2], T[:, 1:], T[:, [0, 2]]], 1), axis=0); E = E[E[:, 0] != E[:, 1]]
deg = np.maximum(1, np.bincount(E.ravel(), minlength=g))
def smooth(f, passes, where=None):
    v = np.bincount(key, f, g) / np.bincount(key, minlength=g)
    hold = None if where is None else np.bincount(key, where, g) > 0
    for _ in range(passes):
        s = np.bincount(E[:, 0], v[E[:, 1]], g) + np.bincount(E[:, 1], v[E[:, 0]], g)
        nv = .5 * v + .5 * s / deg
        v = nv if hold is None else np.where(hold, nv, v)
    return v[key]
arm = smooth(arm, 6, (y > 1.1).astype(float))
# along the arm: elbow and wrist blends
S, Eb, H = np.array([.255, 1.43]), np.array([.45, 1.18]), np.array([.60, .97])
q = np.stack([ax, y], 1)
def past(joint, a, b, band): d = (b - a) / np.linalg.norm(b - a); return sm(((q - joint) @ d + band) / (2 * band))
fore = past(Eb, S, H, .07); hand = past(H, Eb, H, .035)
body = full.copy()
for s in ('Left', 'Right'):
    for part in ('Arm', 'ForeArm', 'Hand'): body[:, B[s + part]] = 0
# the shoulders and upper coat belong to the chest, not to the head
off_head = sm((ax - .12) / .08) * (1 - sm((y - 1.50) / .06))
moved = body[:, B['Head']] * off_head; body[:, B['Head']] -= moved; body[:, B['Spine']] += moved
none = body.sum(1) < 1e-4; body[none, B['Spine']] = 1
body /= body.sum(1, keepdims=True)
new = body * (1 - arm)[:, None]
for s, sgn in (('Left', 1), ('Right', -1)):
    a = arm * (P[:, 0] * sgn > 0)
    new[:, B[s + 'Arm']] += a * (1 - fore); new[:, B[s + 'ForeArm']] += a * fore * (1 - hand); new[:, B[s + 'Hand']] += a * fore * hand
top = np.argsort(-new, 1)[:, :4]; w = np.take_along_axis(new, top, 1); w[w < 1e-3] = 0; w /= w.sum(1, keepdims=True)
J[:] = np.where(w > 0, top, 0); W[:] = w
open(sys.argv[2], 'wb').write(raw)
print('SHERIFF_ARMS verts', len(P), 'arm', int((arm > .5).sum()))
