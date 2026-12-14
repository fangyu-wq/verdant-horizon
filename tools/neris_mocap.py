"""Rebuild the offline Neris stride markers from CMU Graphics Lab ASF/AMC.

Run with the directory containing 16.asf, 09.asf and the three takes below.
120 Hz Vicon data: https://mocap.cs.cmu.edu/subjects/{subject}/{filename}
NSF #0196217. Redistribution and modification: https://mocap.cs.cmu.edu/faqs.php
"""
from pathlib import Path
import sys

import numpy as np
from scipy.spatial.transform import Rotation


def capture(path):
    rig, tree = path.with_name(path.name[:2] + '.asf').read_text().split(':hierarchy')
    parent = {}
    for row in map(str.split, tree.splitlines()):
        for child in row[1:]:
            parent[child] = row[0]
    channels = {}
    for row in map(str.split, path.read_text().splitlines()):
        if row and row[0].isalpha():
            channels.setdefault(row[0], []).append(row[1:])
    root = np.array(channels['root'], float)
    scale = .0254 / .45
    position = {'root': root[:, :3] * scale}
    world = {'root': Rotation.from_euler('xyz', root[:, 3:], degrees=True)}
    for block in rig.split(':bonedata')[1].split('begin')[1:]:
        info = {row[0]: row[1:] for row in map(str.split, block.splitlines()) if row}
        bone = info['name'][0]
        q = world[parent[bone]]
        if 'dof' in info:
            basis = Rotation.from_euler('xyz', info['axis'][:3], degrees=True)
            axes = ''.join(d[1] for d in info['dof'])
            q = q * basis * Rotation.from_euler(axes, channels[bone], degrees=True) * basis.inv()
        world[bone] = q
        offset = np.array(info['direction'], float) * float(info['length'][0]) * scale
        position[bone] = position[parent[bone]] + q.apply(offset)
    return position, world


def cycle(path, right, period):
    p, world = capture(path)
    # Phase .25 = right ankle passing under the hip, .75 = left. Fit an extra
    # tenth of a stride at both ends so the join has continuous velocity.
    phase = (np.arange(len(p['root'])) - right) / period + .25
    keep = (phase >= -.1) & (phase <= 1.1)
    u = phase[keep, None]
    waves = np.exp(2j * np.pi * u * np.arange(1, 9))
    design = np.column_stack((np.ones_like(u), waves.real, waves.imag))
    mirror = np.array([-1., 1., 1.])
    root = p['root'][keep] * mirror
    # Remove travel, not the lateral transfer of weight between steps.
    root -= root[0] + u * (root[-1] - root[0]) / (u[-1] - u[0])
    markers = [root]
    for bone in ('root', 'thorax', 'head'):
        markers.append(world[bone][keep].as_euler('YXZ', degrees=True) * [-1., 1., -1.])
    for side in 'lr':
        def segment(start, end):
            return (p[side + end][keep] - p[side + start][keep]) * mirror
        for a, b in [('clavicle', 'humerus'), ('humerus', 'wrist'), ('hipjoint', 'femur')]:
            direction = segment(a, b)
            markers.append(direction / np.linalg.norm(direction, axis=1, keepdims=True))
        ankle = p[side + 'tibia'][keep]
        foot = segment('tibia', 'foot')
        markers.append(np.column_stack((ankle[:, 1], ankle[:, 2] - p['root'][keep, 2],
                                        -np.degrees(np.arctan2(foot[:, 1], foot[:, 2])))))
    values = np.column_stack(markers)
    fit = np.linalg.lstsq(design, values, rcond=None)[0].reshape(len(design.T), -1, 3)
    fit[0, :4] = 0.  # Use the target's neutral pelvis, thorax and gaze.
    return fit.astype('<f4')


if __name__ == '__main__':
    source = Path(sys.argv[1])
    np.savez_compressed(Path(__file__).with_name('neris_strides.npz'),
                        Walk=cycle(source / '16_15.amc', 241, 142),
                        Jog=cycle(source / '16_35.amc', 60, 96),
                        Sprint=cycle(source / '09_01.amc', 48, 89))
