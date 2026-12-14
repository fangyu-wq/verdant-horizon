"""Deterministic local 4K finishing session. The engine supplies every picture and sound.

Use Play.ps1 --record-pv, or the 'record' control on the live inspection desk.
Each take has a private staging directory. Existing deliveries are replaced only
after decoding and checking the new files, and only if they are still ours.
"""
from __future__ import annotations
import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import time
import uuid

import numpy as np
from scipy.interpolate import PchipInterpolator

from horizon import CACHE, ROOT, BIN, run, verify, check_capture_log
from filmcheck import digest, probe, monitor, bmp_luma, verify as validate_movie
from score import render as mix, read_strokes, VERTICAL, BLOOMS

TMP=ROOT/'.cache/pv_frames'
PV=ROOT/'docs/pv'
MASTER='PV_4K_60fps_Master.mp4'
SHARE='PV_1080p_60fps_Share.mp4'
CLIP='PV_Vertical_15s_Highlight.mp4'
PRINTS=(MASTER,SHARE,CLIP)
STARTS=(0,600,1200,1800,2460,3000,3600,4080)
CUTS=STARTS+(4155,4230,4305,4380)
LOCKS={876:'ripple',1718:'string',1731:'rupture',1976:'plunge',3210:'string',3285:'clang',
       3351:'string',3377:'rupture',3607:'keel',**dict.fromkeys(BLOOMS,'pollen'),4080:'aperture',4155:'aperture',4230:'aperture',
       4305:'aperture',4380:'aperture'}
FRAME_SIZE=3840*2160*3+54
REGISTRY='Projection.json'
FF=['ffmpeg','-v','error','-hide_banner','-nostdin','-xerror']
TARGET=ROOT/'assets/Scenes/Main.xml'


def string(path):
    return path.read_text(encoding='utf8')


def dump(path,obj):
    path.write_text(json.dumps(obj,ensure_ascii=False,indent=2)+'\n',encoding='utf8')


def announce(msg):
    print(dt.datetime.now().astimezone().isoformat(timespec='seconds'),msg,flush=True)


def source_key():
    # No editor metadata in the key. A running editor may refresh UUID sidecars.
    h=hashlib.sha256()
    for top in ('scripts','assets','.project'):
        for path in sorted((ROOT/top).rglob('*')):
            if path.is_file() and path.suffix.lower() not in ('.meta','.pyc') and (
                    top!='.project' or path.name in ('engine.json','project.json','settings.json')):
                if top=='scripts' and path.suffix not in ('.lua','.fsm','.json','.blendspace'): continue
                h.update(path.relative_to(ROOT).as_posix().encode())
                h.update(bytes.fromhex(digest(path)))
    return h.hexdigest()


def workflow():
    """Keep tooling separate from the scene so a presentation-only reframe
    remains possible while retaining provenance for both recording and mix."""
    h=hashlib.sha256()
    for name in ('horizon.py','pipeline.py','score.py','filmcheck.py'):
        h.update(name.encode())
        h.update(bytes.fromhex(digest(ROOT/'tools'/name)))
    return h.hexdigest()


def current():
    files=[PV/name for name in (*PRINTS,REGISTRY)]
    if any(p.is_symlink() for p in files):
        raise RuntimeError('Refusing to replace a linked delivery')
    if not any(p.exists() for p in files): return {}
    if not all(p.is_file() for p in files):
        raise RuntimeError('Delivery set is incomplete. Existing work has not been overwritten.')
    known=json.loads(string(files[-1]))
    assert known['project']=='verdant-horizon'
    hashes={p.name:digest(p) for p in files}
    for movie in known['files']:
        if hashes.get(movie['name'])!=movie['sha256']:
            raise RuntimeError('Existing movie was changed externally: '+movie['name'])
    assert {f['name'] for f in known['files']}==set(PRINTS)
    return hashes


def preflight(fresh=True):
    verify()
    if not __debug__: raise RuntimeError('Run with normal Python checks enabled.')
    ver=subprocess.check_output(['ffmpeg','-version'],encoding='utf8').splitlines()[0]
    assert ver.startswith('ffmpeg version 9.0'),ver
    assert 'ffprobe version 9.0' in subprocess.check_output(['ffprobe','-version'],encoding='utf8')
    assert 'libx264' in subprocess.check_output(['ffmpeg','-hide_banner','-encoders'],encoding='utf8')
    for folder in (TMP,PV):
        assert folder.resolve()==folder and folder.is_relative_to(ROOT)
        folder.mkdir(exist_ok=True,parents=True)
    required=FRAME_SIZE*4500+9_000_000_000 if fresh else 7_000_000_000
    if shutil.disk_usage(TMP).free<required:
        raise RuntimeError(f'Insufficient free space on {TMP.drive}. This stage needs {required/1e9:.1f} GB.')
    return ver


def owned(path):
    assert path.resolve()==path and path.parent==TMP and re.fullmatch('VH_[a-f0-9]{12}',path.name)
    state=json.loads(string(path/'slate.json'))
    assert state['key']==path.name and state['project']=='verdant-horizon'
    return state


def member(directory,name):
    p=(directory/name)
    assert p.is_file() and p.resolve()==p and p.is_relative_to(directory)
    return p


def checklog(tag):
    report=string(member(CACHE,tag+'.txt'))
    check_capture_log(CACHE/(tag+'.log'),report)
    return report


def ingest(take):
    clip=ROOT/'assets/Transmission/Seedbank.mp4'
    source=probe(clip)['streams'][0]
    assert (source['width'],source['height'],source['r_frame_rate'],int(source['nb_frames']))==(1280,720,'30/1',180)
    bank=take/'seedbank'
    bank.mkdir()
    subprocess.run(FF+['-n','-i',str(clip),'-an','-pix_fmt','rgb24','-compression_level','1',
                       '-start_number','0',str(bank/'%03d.png')],check=True)
    for i in range(180): assert member(bank,f'{i:03}.png').stat().st_size>400
    return bank


def synthesize(take):
    bank=take/'stems'
    bank.mkdir()
    tag=take.name+'_audio'
    run('_proc/FilmMix.lua',tag,['-vh-stems='+bank.as_posix()])
    receipt=checklog(tag)
    parts=re.search(r'VH/STEMS count=(\d+) recipes=(\d+) rate=48000 oneFrame=800',receipt)
    assert parts and int(parts[1])==len(list(bank.glob('*.wav')))
    files={p.name:digest(member(bank,p.name)) for p in sorted(bank.glob('*.wav'))}
    return dict(stems=int(parts[1]),recipes=int(parts[2]),wave_sha256=files)


def audio(take,sources,report):
    strokes=read_strokes(report)
    result=mix(take,take/'stems',strokes)
    result.update({k:sources[k] for k in ('stems','recipes')})
    sheet=json.loads(string(take/'marks.json'))
    calls={(n,k) for n,k,_ in sheet['events']}
    assert set(LOCKS.items()).issubset(calls)
    assert [(n,i) for n,k,i in sheet['events'] if k=='pollen']==[(n,j+1) for j,n in enumerate(BLOOMS)]
    assert [n for n,k,i in sheet['events'] if k=='stroke']==[s[0] for s in strokes]
    result['locked_frames']=LOCKS
    result['mix_sha256']={name:digest(member(take,name)) for name in ('programme.wav','reprise.wav','marks.json')}
    return result


def markers(take):
    report=checklog(take.name)
    # Frame numbers are the numbers read back from the runtime, not planned take lengths.
    assert 'VH/CINEMA resolution=3840x2160 pipeline=DeferredDesktop step=1/60s ultra=true ssr=4 ssgi=3' in report
    assert 'VH/WRAP saved=4500 last=4499 sync=72 marks=8 hits=3' in report
    assert 'media=frame-locked' in report and 'signals=100 spindle=true' in report
    assert 'cells=24' in report and 'VH/EXIT after final present' in report
    cuts=[int(n) for n in re.findall('VH/TAKE S[1-8] first=([0-9]+)',report)]
    passes=[int(n) for n in re.findall('VH/PASS [1-5] frame=([0-9]+)',report)]
    cues=[int(n) for n in re.findall('VH/CUE ([0-9]+)',report)]
    assert cuts==list(STARTS) and passes==list(CUTS[7:])
    assert cues==list(LOCKS)[:8]
    blooms=[(int(j),int(n)) for j,n in re.findall(r'VH/BLOOM plant=(\d+) f=(\d+)',report)]
    assert blooms==list(enumerate(BLOOMS,1))
    assert len(re.findall(r'VH/IBL S\d source=\w+ cloud=true',report))==8
    assert 'Plate1 id=24 impact=3285' in report and 'Tank1 id=23 impact=3377' in report
    tags=re.compile(r'^VH/(?:CINEMA|IBL|CIRRUS|READY|CHOIR|TAKE|PASS|CUE|BLOOM|STROKE|FRACTURE|WRAP|EXIT|PRISM|ARCHIVE|NURSERY)\b')
    kept=[s for s in report.splitlines() if tags.match(s)]
    sources=[json.loads(line) for line in string(CACHE/'runs.jsonl').splitlines() if take.name in line]
    return dict(scene_sha256=digest(TARGET),processes=[{k:r[k] for k in ('tag','pid','started','entry','width','height')}
                for r in sources],runtime=BIN.name,slates=72,source_frames=4500,rail_fps=60,starts=cuts,
                passes=passes,events=cues,blooms=[n for _,n in blooms],receipts=kept)


def shoot():
    baseline=current()
    tool=preflight()
    take=TMP/('VH_'+uuid.uuid4().hex[:12])
    take.mkdir()
    slate=dict(key=take.name,project='verdant-horizon',started=dt.datetime.now().astimezone().isoformat(),
               baseline=baseline,ffmpeg=tool,source=source_key(),record_workflow=workflow())
    dump(take/'slate.json',slate)
    announce(f'Take {take.name} | synthesizing at 48 kHz')
    slate['orchestra']=synthesize(take)
    dump(take/'slate.json',slate)
    bank=ingest(take)
    guard='-screenshot='+(take/'unused.png').as_posix()
    arguments=[guard,'-screenshot-frame=99999999','-vh-camera=1','-vh-clean','-vh-atlas',
               '-vh-director='+take.as_posix(),'-vh-bank='+bank.as_posix()]
    announce('Recording eight takes, 4,500 native 3840 x 2160 frames')
    start=time.monotonic()
    run('main.lua',take.name,arguments,3840,2160)
    slate['record_seconds']=round(time.monotonic()-start,2)
    slate['cinema']=markers(take)
    announce('Mixing from the recorded animation and camera cues')
    slate['audio']=audio(take,slate['orchestra'],checklog(take.name))
    assert source_key()==slate['source'] and workflow()==slate['record_workflow'],'Stage changed during recording'
    dump(take/'slate.json',slate)
    return take


def check_burst(check, levels):
    """Detect a clipped reflection that the whole-frame black/white test misses."""
    # Each rupture lasts 0.721 s. The flare belongs in the core of the effect,
    # but a saturated disc over the foreground rider is a defective take.
    windows=[]
    for frame,kind in LOCKS.items():
        if kind!='rupture':
            continue
        end=frame+44
        coverage,idx=max((levels[i],i) for i in range(frame,end))
        windows.append(dict(first=frame,last=end-1,peak_frame=idx,
                            fraction_over_246=round(coverage,7)))
        if coverage>.08:
            raise ValueError(f'Clipped foreground at f{idx:05d}: {coverage:.2%} of the luma grid')
    check['burst_highlights']=windows

    # In the tight orbit before the gate, a glint off the wet mount can
    # hide the rider without clipping the whole frame. Neither lightning
    # nor a rupture is cued in this section. Never repair a rejected frame.
    fraction,idx=max((levels[i],i) for i in range(1593,1681))
    check['chase_highlights']=dict(first=1593,last=1680,peak_frame=idx,
                                   fraction_over_246=round(fraction,7))
    if fraction>.01:
        raise ValueError(f'Rider reflection at f{idx:05d}: {fraction:.2%} of the luma grid')


def rushes(take):
    announce('Reading every uncompressed picture for light levels, cadence and single-frame intrusions')
    assert len(list(take.glob('f?????.bmp')))==4500
    table={}
    for i in range(4500):
        p=member(take,f'f{i:05}.bmp')
        st=p.stat()
        assert st.st_size==FRAME_SIZE,p
        table[p.name]=st.st_mtime_ns
    # Fingerprint consecutive native BMPs in presentation order as we read them.
    originals=hashlib.sha256()
    clipping=[]
    def pictures():
        for number,plane in enumerate(bmp_luma(take,0,4500,originals),1):
            if number%500==0: announce(f'Picture check {number} / 4500')
            clipping.append(float(np.mean(plane>246.)))
            yield plane
    check=monitor(pictures())
    check_burst(check,clipping)
    check['bmp_sequence_sha256']=originals.hexdigest()
    assert not any(check['luma_extremes']) and not check['frozen_pairs'],check
    if (take/'pictures.json').exists(): assert json.loads(string(take/'pictures.json'))==table
    else: dump(take/'pictures.json',table)
    return check

def times_vertical():
    cuts=[]
    pos=0
    for begin,count,knots in VERTICAL:
        cuts.append(pos)
        pos+=count
    assert pos==900
    return cuts


def framing():
    for first,length,knots in VERTICAL:
        curve=PchipInterpolator(np.linspace(0.,1.,len(knots)),knots)
        for n,centre in enumerate(curve(np.linspace(0.,1.,length))):
            x=round(centre*3840.-1215./2)
            assert 0<=x<=3840-1215
            yield first+n,x


def portrait(take):
    # A 1215 x 2160 crop has the exact 9:16 aspect ratio. There is no time interpolation.
    for n,x in framing():
        p=take/f'f{n:05}.bmp'
        with p.open('rb') as f:
            info=f.read(54)
            w,h=struct.unpack_from('<ii',info,18)
            assert w==3840 and abs(h)==2160 and info[28]==24 and struct.unpack_from('<I',info,10)[0]==54
            data=np.frombuffer(f.read(),np.uint8).reshape(2160,3840,3)
            if h>0: data=data[::-1]
            yield data[:,x:x+1215].tobytes()


def encoder(w,h,cuts,preset):
    filt=f'scale={w}:{h}:flags=lanczos+accurate_rnd+full_chroma_int:in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p,setsar=1'
    return ['-vf',filt,'-c:v','libx264','-threads:v','16','-profile:v','high','-preset',preset,
            '-pix_fmt','yuv420p','-g','120','-keyint_min','1','-x264-params','aq-mode=3:aq-strength=0.87:rc-lookahead=64',
            '-force_key_frames',','.join(f'{f/60:.9f}' for f in cuts),'-fps_mode','passthrough',
            '-color_range','tv','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709']


def mux(title,bitrate):
    return ['-metadata','title=Seedwake | '+title,'-metadata','artist=Seedwake',
            '-c:a','aac','-b:a',bitrate,'-ar','48000','-ac','2','-movflags','+faststart',
            '-video_track_timescale','60000','-f','mp4']


def encode(take,out,which):
    raw=['-framerate','60','-start_number','0','-i',str(take/'f%05d.bmp')]
    sound=['-i',str(take/'programme.wav'),'-map','0:v:0','-map','1:a:0']
    base=FF+['-n','-filter_threads','8']
    announce('Encoding '+which)
    if which==MASTER:
        params=encoder(3840,2160,CUTS,'medium')+['-crf','13','-maxrate','221M','-bufsize','252M',
                                                 '-level:v','5.2','-tune','film']
        subprocess.run(base+raw+sound+params+mux('4K','320k')+[str(out/MASTER)],check=True)
    elif which==SHARE:
        # Force all cuts, including the five final render passes. Keep the IDRs
        # inside each shot evenly spaced so none falls just before a transition.
        inserts=(155,304,453,  750,900,1050,  1350,1500,1650,  1945,2075,2205,2335,
                 2595,2730,2865,  3120,3230,3345,3475,  3720,3840,3960)
        keys=tuple(sorted(CUTS+inserts))
        # Two-pass bitrate weights for the canopy, red grass, rain, dive and foreground action.
        zones='/'.join((
            '0,23,b=1.29','126,176,b=1.22','177,246,b=1.06',
            '574,599,b=1.22','600,1040,b=1.06','1460,1590,b=1.04',
            '1800,1849,b=1.24','1850,1994,b=1.16','1995,2049,b=1.28',
            '2050,2220,b=1.08','2670,2780,b=1.04','3000,3140,b=1.05'))
        # Prioritise fine detail in the action area. addroi passes QP offsets
        # to x264 as frame metadata. It leaves the full raster untouched.
        priority=(
            ',addroi=x=608:y=256:w=720:h=576:qoffset=-2/51'
            ',addroi=x=320:y=128:w=1280:h=832:qoffset=-1/51')
        for kb in (2494,2455,2420,2380,2315,2200):
            params=encoder(1920,1080,keys,'veryslow')+['-level:v','4.2','-b:v',f'{kb}k','-maxrate','9800k',
                '-bufsize','15700k','-passlogfile',str(out/f'twopass_{kb}')]
            params[params.index('-vf')+1]+=priority
            params[params.index('-g')+1]='161'
            params[params.index('-x264-params')+1]=(
                'ref=4:bframes=8:aq-mode=1:aq-strength=0.27:rc-lookahead=120:'
                'psy-rd=0.61,0.04:deblock=0,0:scenecut=0:qcomp=0.61:zones='+zones)
            # The two passes use the same delivered view, colour conversion and timebase.
            announce(f'Share pass 1 at {kb} kb/s')
            subprocess.run(base+raw+params+['-pass','1','-an','-f','null','-'],check=True)
            announce('Share pass 2')
            candidate=out/f'preview_{kb}.mp4'
            subprocess.run(base+raw+sound+params+['-pass','2']+mux('1080p','144k')+[str(candidate)],check=True)
            if candidate.stat().st_size<25_000_000:
                candidate.rename(out/SHARE)
                return dict(video=params[:params.index('-passlogfile')],passes=2,audio='144k')
            announce('Strict 25 MB limit exceeded. Rebalancing the bit budget.')
        else:
            raise RuntimeError('Share movie exceeded size limit')
    elif which==CLIP:
        source=['-f','rawvideo','-pixel_format','bgr24','-video_size','1215x2160','-framerate','60',
                '-i','pipe:0','-i',str(take/'reprise.wav'),'-map','0:v:0','-map','1:a:0']
        params=encoder(1080,1920,times_vertical(),'slow')+['-level:v','4.2','-crf','16','-maxrate','29M','-bufsize','34M']
        cmd=base+source+params+mux('A Door for the Wind / 15 s','192k')+[str(out/CLIP)]
        with subprocess.Popen(cmd,stdin=subprocess.PIPE) as proc:
            for image in portrait(take): proc.stdin.write(image)
            proc.stdin.close()
            if proc.wait(): raise subprocess.CalledProcessError(proc.returncode,cmd)
    else:
        raise ValueError(which)
    return dict(video=params,passes=1,audio='320k' if which==MASTER else '192k')


def finish(take,revise=()):
    """Make the full set or refine selected encodes from an already checked take.

    A reframe may change optical centres but cannot change the event times, audio,
    recording, or unselected movies. Use an explicit take, never 'the latest'.
    """
    preflight(False)
    slate=owned(take)
    finishing=workflow()
    for name,expected in slate['audio']['mix_sha256'].items():
        assert digest(member(take,name))==expected, 'Mix changed: '+name
    baseline=current()
    assert source_key()==slate['source'] and markers(take)==slate['cinema']
    if revise:
        assert set(revise).issubset(PRINTS) and baseline and 'raw' in slate
        previous=json.loads(string(PV/REGISTRY))
        assert previous['key']==take.name and previous['source']==slate['source']
        assert previous['cinema']==slate['cinema'] and previous['raw']==slate['raw']
        slate=previous
    else:
        assert baseline==slate['baseline']
        slate['raw']=rushes(take)
        dump(take/'slate.json',slate)
    pictures=json.loads(string(take/'pictures.json'))
    assert len(pictures)==4500 and all(member(take,n).stat().st_mtime_ns==stamp for n,stamp in pictures.items())
    selected=tuple(revise) if revise else PRINTS
    if CLIP in selected:
        assert [(t,n) for t,n,_ in slate['audio']['vertical']]==[(t,n) for t,n,_ in VERTICAL]
        slate['audio']['vertical']=VERTICAL
    out=take/('out_'+uuid.uuid4().hex[:8])
    out.mkdir()
    reports=[]
    sizes={MASTER:(3840,2160),SHARE:(1920,1080),CLIP:(1080,1920)}
    for name in (CLIP,MASTER,SHARE):
        if name not in selected:
            reports.append(next(r for r in previous['files'] if r['name']==name))
            continue
        recipe=encode(take,out,name)
        announce('Decoding and checking every presentation timestamp: '+name)
        checked=validate_movie(out/name,sizes[name],15 if name==CLIP else 75,name==SHARE)
        assert not checked['frozen_pairs'],checked['frozen_pairs'][:8]
        checked['encoder']=recipe
        checked['finish_workflow']=finishing
        reports.append(checked)
        announce(f"{name}  {checked['count']} frames  {checked['bytes']:,} bytes")
    assert current()==baseline and workflow()==finishing and source_key()==slate['source']
    for name,expected in slate['audio']['mix_sha256'].items():
        assert digest(member(take,name))==expected, 'Mix changed: '+name
    assert all(member(take,n).stat().st_mtime_ns==stamp for n,stamp in pictures.items())
    public={k:v for k,v in slate.items() if k!='baseline'}
    public.update(files=reports,finished=dt.datetime.now().astimezone().isoformat())
    dump(out/REGISTRY,public)
    # All outputs are first staged on the same volume. Each replacement is an atomic rename.
    for name in (*selected,REGISTRY):
        old=PV/name
        target=baseline.get(name)
        assert (target is None and not old.exists()) or (target and old.is_file() and digest(old)==target)
        os.replace(member(out,name),old)
    assert current()[MASTER]==next(r['sha256'] for r in reports if r['name']==MASTER)
    return public

def clear(take):
    """Remove this take's recognised intermediates only after verifying the delivery set."""
    data=owned(take)
    current()
    release=json.loads(string(PV/REGISTRY))
    assert release['key']==data['key'] and release['source']==data['source']
    # Avoid deleting unrelated files dropped beside the private frame sequence.
    pictures=json.loads(string(member(take,'pictures.json')))
    names=set(pictures)
    assert names=={f'f{n:05}.bmp' for n in range(4500)}
    assert all(member(take,n).stat().st_mtime_ns==stamp for n,stamp in pictures.items())
    names.update({f'seedbank/{i:03}.png' for i in range(180)})
    mixes=data['audio']['mix_sha256']
    assert set(mixes)=={'programme.wav','reprise.wav','marks.json'}
    for name,expected in mixes.items():
        assert digest(member(take,name))==expected
        names.add(name)
    for name,expected in data['orchestra']['wave_sha256'].items():
        assert re.fullmatch(r'[a-z]+[1-5][.]wav',name)
        assert digest(member(take/'stems',name))==expected
        names.add('stems/'+name)
    for item in take.iterdir():
        if item.is_dir() and not item.is_symlink() and re.fullmatch('out_[a-f0-9]{8}',item.name):
            for p in item.iterdir():
                if re.fullmatch(r'(twopass_[0-9]+-0\.log(\.mbtree)?|preview_[0-9]+\.mp4)',p.name):
                    names.add(item.name+'/'+p.name)
    targets=[member(take,n) for n in sorted(names)]
    for p in targets: p.unlink()
    for item in take.iterdir():
        if (item.is_dir() and item.resolve()==item and
                (item.name in ('seedbank','stems') or re.fullmatch('out_[a-f0-9]{8}',item.name))
                and not any(item.iterdir())):
            item.rmdir()
    for name in ('pictures.json','slate.json'): member(take,name).unlink()
    if not any(take.iterdir()): take.rmdir()
    if TMP.is_dir() and TMP.resolve()==TMP and not any(TMP.iterdir()): TMP.rmdir()
    announce('Cleaned validated capture sequence '+take.name)


def record(keep=False,resume=''):
    start=time.monotonic()
    take=TMP/resume if resume else shoot()
    data=finish(take)
    if not keep: clear(take)
    announce(f"Completed {data['key']} in {time.monotonic()-start:.1f} s")
    for name in PRINTS: print(PV/name)
