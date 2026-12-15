"""Read the material samplers after scene startup; XML alone cannot prove the GPU has mip levels."""
import argparse
import re
import xml.etree.ElementTree as ET

import horizon


def bindings():
    assets = horizon.ROOT / 'assets'
    for path in sorted((assets / 'Materials').glob('*.xml')):
        material = ET.parse(path)
        shader = material.find('surfaceshader')
        if shader is None:
            continue
        code = (assets / shader.attrib['name']).read_text('utf8')
        for slot in material.findall('surfacetexture'):
            key, texture = slot.attrib['name'], slot.attrib['texture']
            decl = re.search(r'\bsampler\w+\s+' + re.escape(key) + r'\b([^;]*);', code)
            if not decl:
                raise ValueError(f'No sampler for {path.stem}.{key}')
            yield path.stem, key, texture, 'source_color' in decl[1], 'mipmap' in decl[1]


def check(beta79):
    slots = list(bindings())
    tag = 'CheckSampling79' if beta79 else 'CheckSamplingSource'
    entry = horizon.CACHE / (tag + '.lua')
    output = horizon.CACHE / (tag + '.txt.samplers')
    horizon.CACHE.mkdir(exist_ok=True, parents=True)
    calls = [f'    read("{name}.{key}", mat("{name}"):GetSurfaceTexture("{key}"))'
             for name, key, *_ in slots]
    calls.extend(['    read("Terrain.A", mat("Headland"):GetTexture(TU_SPECULAR))',
                  '    read("Terrain.M", mat("Headland"):GetTexture(TU_EMISSIVE))'])
    slots.extend([('Terrain', 'A', 'Textures/Strata/Albedo.xml', True, True),
                  ('Terrain', 'M', 'Textures/Strata/Mix.xml', False, True)])
    output.unlink(missing_ok=True)
    with entry.open('x', encoding='utf8') as f:
        f.write('''require "main"
local update, frame = HandleUpdate, 0
local function mat(name) return cache:GetResource("Material", "Materials/"..name..".xml") end
function HandleUpdate(event, data)
    frame = frame + 1
    if frame <= 150 then update(event, data) end
    if frame == 154 then engine:Exit() end
    if frame ~= 150 then return end
    local log = File(require("Game.Options").log..".samplers", FILE_WRITE)
    local function read(slot, t)
        assert(t, slot)
        log:WriteLine(string.format("%s %s %s %d %d %d %d %d", slot, t.name, tostring(t.sRGB),
            t.width, t.height, t.levels, t.filterMode, t.anisotropy))
    end
''' + '\n'.join(calls) + '\n    log:Close()\nend\n')
    try:
        horizon.run(entry.relative_to(horizon.ROOT).as_posix(), tag,
                    ['-vh-camera=3', '-vh-mode=dusk', '-vh-at=8', '-vh-atlas', '-vh-clean'],
                    960, 540, limit=95, fit_client=True, source=not beta79)
    finally:
        entry.unlink()
    horizon.check_capture_log(horizon.CACHE / (tag + '.log'), (horizon.CACHE / (tag + '.txt')).read_text('utf8'))
    errors = set()
    for binding, row in zip(slots, output.read_text('utf8').splitlines(), strict=True):
        name, key, path, color, mip = binding
        label, actual, srgb, width, height, levels, _, _ = row.split()
        if (label, actual, srgb) != (name + '.' + key, path, str(color).lower()):
            errors.add(f'{name}.{key}: expected {path}, sRGB={color}, got {row}')
        expected = max(int(width), int(height)).bit_length()
        if mip and int(levels) != expected:
            errors.add(f'{path}: {levels} mip levels, expected {expected}')
    if errors:
        raise SystemExit('\n'.join(sorted(errors)))
    print(f'{len(slots)} bindings checked, {sum(s[-1] for s in slots)} with mip filtering')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--beta79', action='store_true')
    check(parser.parse_args().beta79)
