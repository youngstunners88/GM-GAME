"""Fit Mike Dean's arm, neck and head joints to his own body and re-skin them, in place.
His rig came off a taller-necked man: shoulder joints at ear height, half of his head on the arm bones, his coat on his hands.
Rest rotations are kept, so every clip turns the same way about the right pivots. Geometry, UVs, file size unchanged.
  python3 THIS in.glb out.glb"""
import json, struct, sys
import numpy as np
raw = bytearray(open(sys.argv[1], 'rb').read())
n = struct.unpack('<I', raw[12:16])[0]
j = json.loads(raw[20:20 + n]); base = 28 + n; N = j['nodes']
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
def view(i, dt):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(dt); c = NC[a['type']]
    return np.ndarray((a['count'], c), t, raw, base + v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride', t.itemsize * c), t.itemsize))
skin = j['skins'][0]; names = [N[k]['name'] for k in skin['joints']]; B = {k: i for i, k in enumerate(names)}
node = {x['name']: i for i, x in enumerate(N)}
parent = {c: i for i, x in enumerate(N) for c in x.get('children', [])}
pr = j['meshes'][0]['primitives'][0]
P0 = view(pr['attributes']['POSITION'], '<f4').astype(float)
J = view(pr['attributes']['JOINTS_0'], 'u1'); W = view(pr['attributes']['WEIGHTS_0'], '<f4')
y0 = P0[:, 1].min(); s = 1.78 / np.ptp(P0[:, 1]); P = (P0 - [0, y0, 0]) * s        # measured on a 1.78 m plot of him
# ---- joints
want = {'Neck': (0, 1.235, .0), 'Head': (0, 1.275, .0)}
for sd, g in (('L', 1), ('R', -1)):
    want.update({'Shoulder.' + sd: (.09 * g, 1.19, -.03), 'UpperArm.' + sd: (.245 * g, 1.165, -.07),
                 'Forearm.' + sd: (.395 * g, .935, -.075), 'Hand.' + sd: (.545 * g, .735, -.075)})
ibm = view(skin['inverseBindMatrices'], '<f4')
bind = {nm: np.linalg.inv(ibm[k].reshape(4, 4).T.astype(float)) for nm, k in B.items()}
new = {k: v.copy() for k, v in bind.items()}
for nm, p in want.items(): new[nm][:3, 3] = np.array(p) / s + [0, y0, 0]
local = lambda g, nm: (np.linalg.inv(g[N[parent[node[nm]]]['name']]) @ g[nm])[:3, 3]
shift = {nm: local(new, nm) - local(bind, nm) for nm in names if nm not in ('Root',)}
for nm in names: ibm[B[nm]] = np.linalg.inv(new[nm]).T.ravel()
done = {}
for nm, d in shift.items():
    if np.abs(d).max() < 1e-6: continue
    x = N[node[nm]]; x['translation'] = [round(float(v), 6) for v in np.array(x.get('translation', [0, 0, 0])) + d]
    for a in j['animations']:
        for c in a['channels']:
            if c['target'] == {'node': node[nm], 'path': 'translation'}:
                o = a['samplers'][c['sampler']]['output']
                if o in done: assert done[o] == nm; continue
                done[o] = nm; view(o, '<f4')[:] += d.astype('<f4')
# ---- weights
full = np.zeros((len(P), len(names)))
for k in range(4): np.add.at(full, (np.arange(len(P)), J[:, k]), W[:, k])
full /= full.sum(1, keepdims=True)
def sm(k): c = np.clip(k, 0, 1); return c * c * (3 - 2 * c)
ax, y = np.abs(P[:, 0]), P[:, 1]
head = sm((y - 1.243) / .03)
edge = np.interp(y, [.55, .75, .90, 1.04, 1.15, 1.25], [.36, .33, .285, .238, .215, .195])
half = np.interp(y, [1.02, 1.08, 1.25], [.01, .035, .045])
arm = sm((ax - edge + half) / (2 * half)) * (y > .50) * (1 - head)
S, E_, H = np.array([.245, 1.165]), np.array([.395, .935]), np.array([.545, .735]); q = np.stack([ax, y], 1)
def past(o, a, b, band): d = (b - a) / np.linalg.norm(b - a); return sm(((q - o) @ d + band) / (2 * band))
fore, hand = past(E_, S, H, .06), past(H, E_, H, .025)
body = full.copy()
for nm in names:
    if nm.split('.')[0] in ('Shoulder', 'UpperArm', 'Forearm', 'Hand', 'Head', 'Neck'): body[:, B[nm]] = 0
lost = 1 - body.sum(1)                                                        # what those held goes to the trunk at that height
up = sm((y - .85) / .15); hi = sm((y - 1.0) / .12)
for nm, k in (('Hips', 1 - up), ('Spine', up * (1 - hi)), ('Chest', up * hi)): body[:, B[nm]] += lost * k
out = body * ((1 - arm) * (1 - head))[:, None]; out[:, B['Head']] += head
for sd, g in (('L', 1), ('R', -1)):
    a = arm * (P[:, 0] * g > 0)
    out[:, B['UpperArm.' + sd]] += a * (1 - fore); out[:, B['Forearm.' + sd]] += a * fore * (1 - hand); out[:, B['Hand.' + sd]] += a * fore * hand
top = np.argsort(-out, 1)[:, :4]; w = np.take_along_axis(out, top, 1); w[w < 1e-3] = 0; w /= w.sum(1, keepdims=True)
J[:] = np.where(w > 0, top, 0); W[:] = w
js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
blob = struct.pack('<4sII', b'glTF', 2, 20 + len(js) + len(raw) - 20 - n) + struct.pack('<I4s', len(js), b'JSON') + js + bytes(raw[20 + n:])
open(sys.argv[2], 'wb').write(blob)
print('MINISTER_RIG joints', len(want), 'tracks', len(done), 'arm verts', int((arm > .5).sum()), 'head', int((head > .5).sum()), 'bytes', len(blob))
