"Bake a local-only preview from the owner's compact ECHO export (Python 3.14)."
import argparse
import base64
import hashlib
from compression import zstd
from pathlib import Path
import numpy as np
import struct
import json
from scipy.spatial.transform import Rotation as R

root = Path('local-work/art-sources/OPERATOR-04_ECHO_VARIANT/candidate')
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--cc0-review', action='store_true', help='Bake only the two CC0 tracks to the ignored review area')
review = parser.parse_args().cc0_review
candidate = Path('local-work/DEEPSEEK-OPERATOR-31/candidate')
source = candidate / 'ECHO_CC0.glb' if review else root / 'ECHO_lobby_roblox_compact.glb'
expected = ('b483454c4dc2b9d9157f66c50f673810a9ba62a44cd0f50e625f7ab29a098575' if review
            else '05d4850e225b1ed042a7541dc49a50783e76eece43fdaf3aa3fd51975ee90f0c')
d = source.read_bytes()
if hashlib.sha256(d).hexdigest() != expected:
    raise ValueError('Unexpected ECHO source. Recheck the mesh order, units and skeleton before baking.')
n = struct.unpack_from('<I', d, 12)[0]
j = json.loads(d[20:20 + n])
src = memoryview(d)[28 + n:]

def read(i):
    a = j['accessors'][i]
    v = j['bufferViews'][a['bufferView']]
    x = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(src[x:x + v['byteLength']], dtype={5126: '<f4', 5123: '<u2', 5121: 'u1', 5125: '<u4'}[a['componentType']]).reshape(a['count'], -1).astype(float)

nodes = j['nodes']
parents = {c: i for i, a in enumerate(nodes) for c in a.get('children', [])}
skin = j['skins'][0]
ids = skin['joints']
invbind = read(skin['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)

def trs(i):
    a = nodes[i]
    m = np.eye(4)
    m[:3, 3] = a.get('translation', [0, 0, 0])
    m[:3, :3] = R.from_quat(a.get('rotation', [0, 0, 0, 1])).as_matrix() @ np.diag(a.get('scale', [1, 1, 1]))
    return m

def world(i):
    return world(parents[i]) @ trs(i) if i in parents else trs(i)

out = candidate / 'EchoLocal-review' if review else Path('src/client/menu/EchoLocal')
out.mkdir(exist_ok=True)

# Studio imported centimetres and converted X and Z. Stage units are studs.
axis = np.diag([-1.0, 1.0, -1.0, 1.0])
scale = 5.6 / 1.868575
order = sorted(ids, key=lambda i: -i)
assert all((parents[i] == 81 or parents[i] > i for i in order))

def convert(m):
    m = axis @ m @ axis
    m[:3, :3] = R.from_matrix(m[:3, :3]).as_matrix()
    m[:3, 3] *= scale
    return m

def pack(m):
    return np.r_[m[:3, 3], R.from_matrix(m[:3, :3]).as_quat(canonical=True)]

def numbers(row):
    return ','.join((f'{x:.6f}'.rstrip('0').rstrip('.') if abs(x) > 5e-07 else '0' for x in row))

rest = {i: convert(world(i)) for i in order}

def local(frame, i):
    return np.linalg.inv(frame[parents[i]]) @ frame[i] if parents[i] in frame else frame[i]

def write(name, data):
    file = out / (name + '.luau')
    command = 'scripts/art/bake_echo_preview.py' + (' --cc0-review' if review else '')
    data = '-- Generated private ECHO preview. Regenerate with ' + command + '\n' + data + '\n'
    assert len(data) < 198000, (name, len(data))
    if file.exists() and file.read_text() == data:
        return
    if file.exists() and (not file.read_text().startswith('-- Generated private ECHO')):
        raise ValueError('Refusing to replace ' + str(file))
    file.write_text(data, encoding='utf-8', newline='\n')
    print(name, len(data))

def blob(name, data):
    s = base64.b64encode(zstd.compress(data, level=12)).decode()
    write(name, 'return "' + s + '"')

parts = j['meshes'][0]['primitives']
assert [len(read(p['indices'])) // 3 for p in parts] == [4760, 3236, 688]
centers = []
for p in parts:
    v = read(p['attributes']['POSITION'])
    centers.append(axis[:3, :3] @ (v.min(0) + v.max(0)) * 0.5 * scale)
lines = ['return {', 'scale=' + str(scale / 100) + ',', 'centers={' + ','.join(('Vector3.new(' + numbers(c) + ')' for c in centers)) + '},', 'joints={']
for i in order:
    parent = order.index(parents[i]) + 1 if parents[i] in order else 0
    lines.append('{name="' + nodes[i]['name'] + '",parent=' + str(parent) + ',rest=CFrame.new(' + numbers(pack(local(rest, i))) + ')},')
lines.append('},')

# Ground each sample with the skinned boot vertices, not just the ankle pivot.
attrs = parts[0]['attributes']
v = read(attrs['POSITION'])
feet = v[:, 1] < 0.22
verts = np.c_[v[feet], np.ones(feet.sum())]
joints = read(attrs['JOINTS_0'])[feet].astype(int)
weights = read(attrs['WEIGHTS_0'])[feet]

# The review GLB also contains the legacy actions. Never select by suffix.
prefix = 'ECHO_CC0_' if review else 'ECHO_'
clips = {}
for key in ('Idle', 'Walk'):
    matches = [a for a in j['animations'] if a['name'] == prefix + key]
    if len(matches) != 1:
        raise ValueError('Expected exactly one ' + prefix + key)
    clips[key] = matches[0]
for name, clip in clips.items():
    t = {}
    for channel in clip['channels']:
        k = channel['target']
        sampler = clip['samplers'][channel['sampler']]
        t[k['node'], k['path']] = (read(sampler['input']).ravel(), read(sampler['output']))
    # Blender exports these tracks starting on frame one. Sample relative to the
    # common start so the first pose is not held for an extra frame per cycle.
    origin = min(x[0] for x, _ in t.values())
    duration = max(x[-1] for x, _ in t.values()) - origin
    print(clip['name'], 'origin', round(origin, 6), 'seconds', round(duration, 4))
    count = round(duration * 20)
    frames = []
    for time in np.linspace(origin, origin + duration, count + 1):
        raw = {}
        for i in [81] + order:
            m = trs(i)
            for path in ('translation', 'rotation'):
                if (i, path) not in t:
                    continue
                ts, vs = t[i, path]
                j1 = np.searchsorted(ts, time).clip(1, len(ts) - 1)
                a, b = (vs[j1 - 1], vs[j1])
                u = np.clip((time - ts[j1 - 1]) / (ts[j1] - ts[j1 - 1]), 0, 1)
                if path == 'rotation':
                    if a @ b < 0:
                        b = -b
                    m[:3, :3] = R.from_quat(a + (b - a) * u).as_matrix()
                else:
                    m[:3, 3] = a + (b - a) * u
            raw[i] = raw[parents[i]] @ m if i in parents else m
        sk = np.array([raw[i] for i in ids]) @ invbind
        lowest = np.einsum('vji,vi,vj->v', sk[joints][:, :, 1, :], verts, weights).min()
        frame = {i: convert(raw[i]) for i in order}
        for m in frame.values():
            m[1, 3] -= lowest * scale
        frames.append([pack(np.linalg.inv(local(rest, i)) @ local(frame, i)) for i in order])
    frames = np.array(frames)
    # Keep only joints that move relative to bind. Include the final sample for interpolation.
    active = np.where(np.abs(frames[:, :, :6]).max((0, 2)) > 0.0001)[0]
    values = frames[:, active].astype('<f4')
    # Fade the small end-pose mismatch over the last 150 ms of the loop.
    if review:
        # Quaternions of opposite signs encode the same orientation.
        # Correct the sign before the seam blend to avoid a one-frame spin.
        dots = np.sum(values[0, :, 3:] * values[-1, :, 3:], axis=1)
        print('raw seam peak degrees', round(np.degrees(2 * np.arccos(np.clip(np.abs(dots), 0, 1))).max(), 3))
        values[-1, dots < 0, 3:] *= -1
    end_delta = values[0] - values[-1]
    for offset in range(3):
        values[-1 - offset] += end_delta * (1 - offset / 3)
        rotation = values[-1 - offset, :, 3:]
        rotation /= np.linalg.norm(rotation, axis=1, keepdims=True)
    values[-1] = values[0]
    assert np.isfinite(values).all()
    blob(name, values.tobytes())
    lines.append(name + '={duration=' + str(round(duration, 4)) + ',count=' + str(count) + ',tracks={' + ','.join((str(k + 1) for k in active)) + '}},')
    print(name, len(active), 'tracks', 'loop gap', np.abs(values[0] - values[-1]).max())
write('Rig', '\n'.join(lines + ['}']))
