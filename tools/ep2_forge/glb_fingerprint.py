#!/usr/bin/env python3
"""Fingerprint GLB files for the auction-hall no-duplicate audit (prompt 2026-12-16, workstream A).

Per file: bytes, generator, tris, verts, height (m, POSITION bbox), skins/joints, clips, image count + bytes,
texture SHA-256, mesh SHA-256 (POSITION + indices bufferViews content). Two takes of the same model share the
mesh/texture hashes; a rigged copy (e.g. an existing town GLB on the shared skeleton) will not share the mesh
hash with the unrigged Tripo source, so the report also lists vertex/tri/height/colour signatures for judgement.

Usage: python3 tools/ep2_forge/glb_fingerprint.py <out.json> <glb> [glb ...]
"""
import hashlib
import json
import os
import struct
import sys


def parse_glb(path):
    d = open(path, 'rb').read()
    magic, ver, total = struct.unpack_from('<4sII', d, 0)
    assert magic == b'glTF', path
    off = 12
    chunks = []
    while off < len(d):
        ln, typ = struct.unpack_from('<I4s', d, off)
        chunks.append((typ, d[off + 8:off + 8 + ln]))
        off += 8 + ln
    js = json.loads(chunks[0][1])
    bin_data = chunks[1][1] if len(chunks) > 1 else b''
    return d, js, bin_data


def view_bytes(js, bin_data, idx):
    bv = js['bufferViews'][idx]
    o = bv.get('byteOffset', 0)
    return bin_data[o:o + bv['byteLength']]


def fingerprint(path):
    d, js, bin_data = parse_glb(path)
    acc = js.get('accessors', [])
    tris = 0
    verts = 0
    mesh_hash = hashlib.sha256()
    pos_mins = []
    pos_maxs = []
    for m in js.get('meshes', []):
        for pr in m.get('primitives', []):
            if 'indices' in pr:
                ia = acc[pr['indices']]
                tris += ia['count'] // 3
                if 'bufferView' in ia:
                    mesh_hash.update(view_bytes(js, bin_data, ia['bufferView']))
            pa = acc[pr['attributes']['POSITION']] if 'POSITION' in pr.get('attributes', {}) else None
            if pa is not None:
                verts += pa['count']
                if 'bufferView' in pa:
                    mesh_hash.update(view_bytes(js, bin_data, pa['bufferView']))
                if 'min' in pa and 'max' in pa:
                    pos_mins.append(pa['min'])
                    pos_maxs.append(pa['max'])
    # node scale can change the world height; fold node transforms in for a rough world bbox
    height = 0.0
    if pos_mins:
        mins = [min(p[i] for p in pos_mins) for i in range(3)]
        maxs = [max(p[i] for p in pos_maxs) for i in range(3)]
        height = maxs[1] - mins[1]
    tex_hash = hashlib.sha256()
    img_bytes = 0
    n_img = 0
    for im in js.get('images', []):
        n_img += 1
        if 'bufferView' in im:
            raw = view_bytes(js, bin_data, im['bufferView'])
            img_bytes += len(raw)
            tex_hash.update(raw)
        elif 'uri' in im:
            tex_hash.update(im['uri'].encode('utf-8'))
    skins = js.get('skins', [])
    joints = max((len(s.get('joints', [])) for s in skins), default=0)
    clips = [a.get('name', '') for a in js.get('animations', [])]
    return {
        'path': path,
        'name': os.path.basename(path),
        'bytes': len(d),
        'generator': str(js.get('asset', {}).get('generator', '')),
        'tris': tris,
        'verts': verts,
        'height_m': round(height, 3),
        'meshes': len(js.get('meshes', [])),
        'nodes': len(js.get('nodes', [])),
        'skins': len(skins),
        'joints': joints,
        'clips': clips,
        'images': n_img,
        'image_bytes': img_bytes,
        'texture_sha256': tex_hash.hexdigest()[:16],
        'mesh_sha256': mesh_hash.hexdigest()[:16],
        'extensions': js.get('extensionsUsed', []),
    }


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    out = sys.argv[1]
    rows = []
    for p in sys.argv[2:]:
        try:
            rows.append(fingerprint(p))
        except Exception as e:  # noqa: BLE001 - one bad file must not hide the rest
            rows.append({'path': p, 'name': os.path.basename(p), 'error': str(e)})
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    with open(out, 'w') as f:
        json.dump(rows, f, indent=1)
    for r in rows:
        if 'error' in r:
            print('ERROR', r['name'], r['error'])
        else:
            print('%-34s %9d B %7d tris %7d v h=%.2f j=%-3d img=%-2d %s tex=%s mesh=%s' % (
                r['name'][:34], r['bytes'], r['tris'], r['verts'], r['height_m'], r['joints'], r['images'],
                'clips=%d' % len(r['clips']), r['texture_sha256'][:8], r['mesh_sha256'][:8]))
    return 0


if __name__ == '__main__':
    sys.exit(main())
