#!/usr/bin/env python3
"""Shrink a gltfpack -noq GLB without KHR_mesh_quantization (Godot 4.3 refuses that extension):
   NORMAL  float VEC3 (12 B/vert) -> normalized signed byte VEC3, 4-byte stride (4 B/vert)
   TEXCOORD_0 float VEC2 (8 B/vert) -> normalized unsigned short VEC2 (4 B/vert)
Positions stay float (KHR_mesh_quantization-free); skins/anims/images untouched. Used for the auction rich-crowd GLBs so
the 9-clip models fit 12-16k tris at <= 1.0 MB while keeping smooth normals.

Usage: python3 tools/ep2_forge/glb_compact_attrs.py in.glb out.glb
"""
import json
import struct
import sys

COMP = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
NCOMP = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT2': 4, 'MAT3': 9, 'MAT4': 16}


def load(path):
    d = open(path, 'rb').read()
    magic, ver, total = struct.unpack_from('<4sII', d, 0)
    assert magic == b'glTF'
    off = 12
    chunks = []
    while off < len(d):
        ln, typ = struct.unpack_from('<I4s', d, off)
        chunks.append((typ, d[off + 8:off + 8 + ln]))
        off += 8 + ln
    return d, json.loads(chunks[0][1]), chunks[1][1]


def save(path, js, bin_data):
    new_json = json.dumps(js, separators=(',', ':')).encode('utf-8')
    while len(new_json) % 4:
        new_json += b' '
    while len(bin_data) % 4:
        bin_data += b'\x00'
    js_buf = js
    js_buf['buffers'][0]['byteLength'] = len(bin_data)
    new_json = json.dumps(js_buf, separators=(',', ':')).encode('utf-8')
    while len(new_json) % 4:
        new_json += b' '
    out = bytearray()
    out.extend(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(new_json) + 8 + len(bin_data)))
    out.extend(struct.pack('<I4s', len(new_json), b'JSON'))
    out.extend(new_json)
    out.extend(struct.pack('<I4s', len(bin_data), b'BIN\x00'))
    out.extend(bin_data)
    open(path, 'wb').write(out)


def raw_accessor(js, bin_data, ai):
    a = js['accessors'][ai]
    bv = js['bufferViews'][a['bufferView']]
    base = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    csz = COMP[a['componentType']]
    n = NCOMP[a['type']]
    stride = bv.get('byteStride', csz * n)
    out = []
    for i in range(a['count']):
        off = base + i * stride
        out.append(struct.unpack_from('<' + ('f' if a['componentType'] == 5126 else 'I') * n, bin_data, off))
    return out, a


def main():
    inp, outp = sys.argv[1], sys.argv[2]
    _, js, bin_data = load(inp)
    acc = js['accessors']
    bvs = js['bufferViews']
    converted = {}
    new_bvs = []
    new_bin = bytearray()
    for m in js.get('meshes', []):
        for pr in m.get('primitives', []):
            attrs = pr.get('attributes', {})
            for key, kind in (('NORMAL', 'n'), ('TEXCOORD_0', 'uv')):
                if key not in attrs:
                    continue
                ai = attrs[key]
                if ai in converted:
                    continue
                a = acc[ai]
                if a.get('componentType') != 5126:
                    continue
                vals, _ = raw_accessor(js, bin_data, ai)
                bv_index = len(bvs) + len(new_bvs)
                data = bytearray()
                if kind == 'n':
                    for v in vals:
                        x, y, z = v
                        l = (x * x + y * y + z * z) ** 0.5
                        if l < 1e-9:
                            x, y, z = 0.0, 0.0, 1.0
                        else:
                            x, y, z = x / l, y / l, z / l
                        data.extend(struct.pack('<bbb', max(-127, min(127, int(round(x * 127)))),
                                                max(-127, min(127, int(round(y * 127)))),
                                                max(-127, min(127, int(round(z * 127))))))
                        data.append(0)
                    new_bvs.append({'buffer': 0, 'byteOffset': len(new_bin), 'byteLength': len(data), 'byteStride': 4,
                                    'target': 34962})
                    a['componentType'] = 5120
                    a['normalized'] = True
                    a['byteOffset'] = 0
                    a['bufferView'] = bv_index
                else:
                    mn = min(min(v) for v in vals)
                    mx = max(max(v) for v in vals)
                    if mn < -0.001 or mx > 1.001:
                        print('WARN UV outside 0..1 (%.3f..%.3f); keeping float' % (mn, mx))
                        continue
                    for v in vals:
                        u = max(0, min(65535, int(round(v[0] * 65535))))
                        w = max(0, min(65535, int(1.0 - v[1]) * 0 + round(v[1] * 65535)))
                        data.extend(struct.pack('<HH', u, w))
                    new_bvs.append({'buffer': 0, 'byteOffset': len(new_bin), 'byteLength': len(data),
                                    'target': 34962})
                    a['componentType'] = 5123
                    a['normalized'] = True
                    a['byteOffset'] = 0
                    a['bufferView'] = bv_index
                while len(new_bin) % 4:
                    new_bin.append(0)
                new_bin.extend(data)
                converted[ai] = kind
    # drop old bufferViews that were only used by replaced accessors (rebuild referenced set)
    used = set()
    for a in acc:
        if 'bufferView' in a:
            used.add(a['bufferView'])
    for im in js.get('images', []):
        if 'bufferView' in im:
            used.add(im['bufferView'])
    # every replaced accessor now points at a new bv; any old bv no longer referenced is dropped
    keep_old = [i for i in range(len(bvs)) if i in used]
    remap = {}
    out_bin = bytearray()
    out_bvs = []
    for i in keep_old:
        bv = dict(bvs[i])
        while len(out_bin) % 4:
            out_bin.append(0)
        bv['byteOffset'] = len(out_bin)
        out_bin.extend(bin_data[bvs[i].get('byteOffset', 0):bvs[i].get('byteOffset', 0) + bvs[i]['byteLength']])
        remap[i] = len(out_bvs)
        out_bvs.append(bv)
    # new bvs were recorded with byteOffset relative to new_bin; re-lay them in order after old ones
    base_new = len(out_bvs)
    for k, bv in enumerate(new_bvs):
        while len(out_bin) % 4:
            out_bin.append(0)
        bv2 = dict(bv)
        src = new_bin[bv['byteOffset']:bv['byteOffset'] + bv['byteLength']]
        bv2['byteOffset'] = len(out_bin)
        out_bin.extend(src)
        out_bvs.append(bv2)
    for a in acc:
        if 'bufferView' in a:
            a['bufferView'] = remap[a['bufferView']] if a['bufferView'] in remap else base_new + (a['bufferView'] - len(bvs))
    for im in js.get('images', []):
        if 'bufferView' in im:
            im['bufferView'] = remap[im['bufferView']]
    js['bufferViews'] = out_bvs
    save(outp, js, out_bin)
    print('compacted %s -> %s (%d -> %d B), converted %d accessors' % (inp, outp, len(open(inp, 'rb').read()), len(open(outp, 'rb').read()), len(converted)))


if __name__ == '__main__':
    main()
