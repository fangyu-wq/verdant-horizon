"""Launch the local game or one of its reproducible, project-scoped production passes."""
import argparse
import datetime as dt
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
BIN = Path(r"C:\Maker\UrhoXEditor-beta.8\UrhoXEditor1\versions\0.9.0-beta.79_20261210.125401.2bc62e583d77")
SOURCE = Path(r"E:\Maker\UrhoXEditor")
BUILDER = BIN / "project-tools/project_builder.py"
CACHE = ROOT / ".cache/verdant"
GAME = ROOT.as_posix()
os.chdir(ROOT)
os.environ.update(PYTHONUTF8="1", PYTHONDONTWRITEBYTECODE="1")

def verify(*, source=False):
    """Return the selected runtime. Production tools stay on the pinned beta.79 kit."""
    if source:
        folder = SOURCE / 'build_agent/bin'
        for name in ('UrhoXRuntime.exe', 'Urho3D.dll', 'Data/urhox-libs/Rendering/TextureBaker/Graph.lua'):
            if not (folder / name).is_file():
                raise SystemExit(f'Missing {folder / name}. Build UrhoXRuntime Release or run Play-beta79.cmd.')
        # Tool mode mounts the bin subdirectories via -ap. Stale copies can shadow the checkout.
        for name in ('Data', 'CoreData', 'Res'):
            expected = (SOURCE if name == 'Res' else SOURCE / 'engine/bin') / name
            if not expected.is_dir() or (folder / name).resolve() != expected.resolve():
                raise SystemExit(f'Expected {folder / name} to link to {expected}. Use Play-beta79.cmd for beta.79.')
    else:
        folder = BIN
        manifest = json.loads((BIN / "urhox-editor-build.json").read_text('utf-8-sig'))
        assert manifest['release_id'] == BIN.name and manifest['commit'] == '2bc62e583d77'
        assert (BIN / 'UrhoXRuntime.exe').is_file() and (BIN / 'UrhoXEditor.exe').is_file()
    assert json.loads((ROOT/'.project/project.json').read_text('utf-8-sig'))["project_id"] == "verdant-horizon"
    engine = json.loads((ROOT/'.project/engine.json').read_text('utf-8-sig'))
    temporal = engine["shadows"]["temporal"]
    assert engine["rendering"]["pipeline"] == "deferred" and engine["rendering"]["hdr_enabled"]
    assert temporal["enabled"] and temporal["static_cache"] and temporal["max_atlas_bytes"] == 268435456
    assert engine["shadows"]["cluster_local"]["enabled"]
    assert not engine['rendering'].get('voxel') and not engine.get('sdf',{}).get('enabled')
    return folder / 'UrhoXRuntime.exe'

def meta():
    verify()
    subprocess.run([sys.executable, '-B', str(BUILDER), '--project', str(ROOT), '--meta-only'], check=True)

def tailor():
    verify()
    studio = ROOT / 'scripts/_proc/atelier'
    blender = Path(r'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe')
    version = subprocess.check_output([str(blender), '--version'], encoding='utf8')
    assert version.startswith('Blender 5.2.'), 'Pinned toolchain requires Blender 5.2'
    for name in ('Surfaces.py','Bind.py'):
        subprocess.run([sys.executable,'-B',str(studio/name)],check=True)
    subprocess.run([str(blender),'--background','--factory-startup','--python-exit-code','9',
                    '-P',str(studio/'Neris.py')],check=True)
    for name in ('Transfer.py','Motion.py'):
        subprocess.run([sys.executable,'-B',str(studio/name)],check=True)
    meta()

class CaptureFault(RuntimeError):
    """An explicit engine or script error has already disqualified this take."""


def check_capture_log(log, report):
    issues=[x for x in (log.read_bytes().decode('utf8','backslashreplace')+'\n'+report).splitlines()
            if re.search(r'ERROR:|stack traceback:|VH/ABORT|[Ff]ailed to compile|Temporal shadow atlas needs',x)]
    if issues:
        raise CaptureFault('\n'.join(issues[:5]))


def run(entry, tag, extra, w=1920, h=1080, interactive=False, limit=0, *, fit_client=False, source=False):
    """The OS process handle identifies the same process for the lifetime of the child."""
    runtime = verify(source=source)
    CACHE.mkdir(exist_ok=True, parents=True)
    log = CACHE / (tag + ".log")
    cmd = [str(runtime), entry if entry.startswith(".cache/verdant/") else "scripts/" + entry, "-engine_project="+GAME, "-tapcode_dir="+GAME, "-tool_mode",
           "-w", "-x", str(w), "-y", str(h), "-ap", runtime.parent.as_posix()+";"+GAME,
           "-p", "ResCache;Res;CoreData;Data;.;assets;scripts", "-deferred", "-renderertype", "vulkan", "-skip_login",
           "-vh-root="+GAME, "-vh-log="+(CACHE/(tag+".txt")).as_posix(), "-log", "info", *extra]
    print("SEEDWAKE |", runtime, entry, w, h, flush=True)
    with log.open('wb') as out:
        p = subprocess.Popen(cmd, cwd=ROOT, stdout=out, stderr=subprocess.STDOUT,
                             creationflags=subprocess.CREATE_NO_WINDOW)
        start = dt.datetime.now().astimezone()
        record = dict(project=GAME, pid=p.pid, started=start.isoformat(), exe=str(runtime),
                      entry=entry, tag=tag, args=extra, width=w, height=h)
        with (CACHE/'runs.jsonl').open('a', encoding='utf8') as f:
            f.write(json.dumps(record)+'\n')
        print("Runtime", p.pid, start.isoformat(), "log", log.relative_to(ROOT), flush=True)
        observer=None
        try:
            if entry=='main.lua' and '-vh-meter' in extra:
                from telemetry import Recorder
                observer=Recorder(p,log,start.timestamp())
            if entry=='main.lua' or fit_client:
                from runtime_window import resize
                resize(p,w,h,interactive)
            if any(x.startswith('-vh-director=') for x in extra):
                receipt=CACHE/(tag+'.txt')
                last=''
                while True:
                    try:
                        rc=p.wait(timeout=20.)
                        break
                    except subprocess.TimeoutExpired:
                        if limit and time.time()-start.timestamp()>limit:
                            raise
                        # A failed Start() can leave a live window with no future frames.
                        # Test the same concrete faults as the final verifier. A lengthy
                        # shader compile or an expensive frame alone is never a failure.
                        lines=receipt.read_bytes().decode('utf8','backslashreplace') if receipt.is_file() else ''
                        check_capture_log(log,lines)
                        if lines:
                            for line in reversed(lines.splitlines()):
                                if line.startswith('VH/ROLL '):
                                    if line!=last: print(line,flush=True)
                                    last=line
                                    break
            else:
                rc = p.wait(timeout=limit or None)
        except (KeyboardInterrupt, subprocess.TimeoutExpired, CaptureFault):
            import psutil
            if p.poll() is None:
                check = psutil.Process(p.pid)
                if (Path(check.exe()) == runtime and abs(check.create_time()-start.timestamp()) < 3
                        and ("-engine_project="+GAME) in check.cmdline() and p.poll() is None):
                    p.terminate()
                    p.wait()
            raise
        finally:
            if observer: observer.close()
    print("exit",rc, "elapsed",round((dt.datetime.now().astimezone()-start).total_seconds(),2), flush=True)
    lines=log.read_bytes().decode('utf-8',errors='backslashreplace').splitlines()
    report=[x for x in lines if re.search(r'VH/|ERROR|Error:|stack traceback|FATAL|exception',x)]
    for s in (report[-32:] or lines[-8:]): print(s[:550])
    receipt=CACHE/(tag+".txt")
    if receipt.exists() and receipt.stat().st_mtime>start.timestamp()-1:
        print(receipt.read_text('utf-8')[-1250:])
    if rc: raise SystemExit(rc)
    return lines

def survey_probes(tag='prism', raw_only=False):
    folder=CACHE/'probe-raw'
    folder.mkdir(exist_ok=True, parents=True)
    args=['-vh-survey='+folder.as_posix(),'-vh-camera=3','-vh-mode=dusk','-vh-at=3','-vh-atlas',
          '-vh-clean','-vh-trace','-screenshot='+(CACHE/(tag+'-guard.png')).as_posix(),'-screenshot-frame=99999999']
    start=time.time()
    logs=run('main.lua',tag,args,limit=65)
    body=(CACHE/(tag+'.txt')).read_text('utf-8')
    assert not any('ERROR:' in x or 'stack traceback' in x for x in logs+body.splitlines())
    assert len(re.findall('^VH/PROBE ',body,re.M))==18 and 'VH/EXIT' in body
    for name in ('Archive','Foundry','Causeway'):
        for face in range(6):
            out=folder/f'Mirror_{name}_{face}.f32'
            assert out.stat().st_mtime>start-1 and out.stat().st_size==256*256*16
    if not raw_only:
        subprocess.run([sys.executable,'-B',str(ROOT/'scripts/_proc/Prefilter.py')],check=True)
        meta()

def requested_record(tag,started):
    record=CACHE/(tag+'.txt')
    if not record.is_file() or record.stat().st_mtime<started-1: return False
    messages=record.read_text('utf8').splitlines()
    return messages.count('VH/REQUEST_RECORD')==1 and 'VH/EXIT after final present' in messages


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--size',default='1920x1080')
    ap.add_argument('--beta79',action='store_true',help='Play or capture with the original beta.79 runtime instead of the local source build')
    ap.add_argument('--check',action='store_true',help='Check the baked scene, local assets and recorded movies without launching the game')
    ap.add_argument('--bake',action='store_true')
    ap.add_argument('--tailor',action='store_true',help="Fit the local H3.5 scan in Blender and regenerate maps, skin streams and UANI clips")
    ap.add_argument('--meta',action='store_true')
    ap.add_argument('--record-pv',action='store_true',help='Shoot and verify the 4K, 1080p and portrait editions')
    ap.add_argument('--keep-rushes',action='store_true',help='Retain this take for detailed editorial review')
    ap.add_argument('--resume-pv',default='',help='Finish an existing verified take, e.g. VH_1234abcdef56')
    ap.add_argument('--survey-probes',action='store_true',help="Capture three local HDR probes and convolve GGX mip chains")
    ap.add_argument('--raw-only',action='store_true')
    ap.add_argument('--shot', help="name of PNG in docs/captures/Mn or .cache/verdant")
    ap.add_argument('--frame',type=int,default=150)
    ap.add_argument('--camera',type=int,choices=range(1,9))
    ap.add_argument('--milestone',choices=['M'+str(i) for i in range(8)]+['M5_Hero'])
    ap.add_argument('--mode',default='')
    ap.add_argument('--tag',default='')
    ap.add_argument('--limit',type=int,default=0)
    ops,other=ap.parse_known_args()
    if ops.check:
        from review import run as check_release
        check_release()
        return
    if ops.record_pv or ops.resume_pv:
        from pipeline import record
        record(ops.keep_rushes,ops.resume_pv)
        return
    if ops.meta: meta(); return
    if ops.survey_probes:
        tag=ops.tag or 'prism'
        assert re.fullmatch('[A-Za-z0-9_-]+',tag)
        survey_probes(tag,ops.raw_only)
        return
    if ops.tailor or (ops.bake and not (CACHE/'atelier/Neris.skin').exists()):
        tailor()
        if not ops.bake: return
    if ops.bake:
        if not (CACHE/'coast/headland.raw').exists():
            subprocess.run([sys.executable,'-B',str(ROOT/'scripts/_proc/Coast.py'),'--height-only'],check=True)
        start=time.time()
        logs=run('_proc/Bake.lua','bake',other,limit=ops.limit or 180)
        receipt=CACHE/'bake.txt'
        if any('ERROR' in line for line in logs) or not receipt.exists() or receipt.stat().st_mtime<start or 'VH/BAKED' not in receipt.read_text('utf-8'):
            raise SystemExit("Bake failed; do not capture the previous scene")
        from neris import export_prefab
        meta()
        export_prefab()
        return
    width,height=map(int,ops.size.lower().split('x'))
    flags=[]
    if ops.camera: flags+=['-vh-camera='+str(ops.camera)]
    if ops.mode: flags+=['-vh-mode='+ops.mode]
    tag=ops.tag or ops.shot or ('metrics_'+str(time.time_ns()) if '-vh-meter' in other else 'play')
    if not re.fullmatch('[A-Za-z0-9_-]+',tag):
        raise ValueError("Invalid capture tag")
    # On Windows a shot label and an instrumented pass can differ only in case.
    # Preserve the timing columns, log and matching runtime receipt together.
    if any((CACHE / (tag + suffix)).exists() for suffix in ('.frames','.hw','.views')):
        if ops.tag or ops.shot:
            raise FileExistsError(f"Timing run already present for {tag}. Use a fresh --tag.")
        tag='play_'+str(time.time_ns())
    if ops.shot:
        assert re.fullmatch('[A-Za-z0-9_-]+',ops.shot)
        folder=ROOT/'docs/captures'/ops.milestone if ops.milestone else CACHE
        folder.mkdir(parents=True,exist_ok=True)
        shot=folder/(ops.shot+'.png')
        flags+=['-screenshot='+shot.as_posix(),'-screenshot-frame='+str(ops.frame),'-vh-clean']
    elif ops.beta79 and '-vh-meter' not in other and any(arg.startswith('-vh-route=') for arg in other):
        # Only beta.79 needs the native capture window. The source build treats an
        # unfulfilled frame request as an error; route proofs capture their own frames.
        flags+=['-screenshot='+(CACHE/(tag+'-guard.png')).as_posix(),'-screenshot-frame=99999999']
    started=time.time()
    # Runtime tokenizes commas even inside a single argv value. Keep all camera axes intact.
    other=[token.replace(',', '_') if token.startswith(('-vh-eye=', '-vh-aim=')) else token for token in other]
    lines=run('main.lua',tag,flags+other,width,height,
              not ops.shot and ('-vh-meter' in other or not any(arg.startswith('-vh-route=') for arg in other)),
              ops.limit or (150 if ops.shot else 0),source=not ops.beta79)
    if not ops.shot and requested_record(tag,started):
        from pipeline import record
        record(ops.keep_rushes)
        return
    if ops.shot:
        assert shot.exists() and shot.stat().st_size>1000 and shot.stat().st_mtime>started-1, "No new capture"
        text=(CACHE/(tag+".txt")).read_text('utf-8')
        issues=[x for x in lines+text.splitlines() if 'ERROR:' in x or 'stack traceback:' in x]
        if issues or 'VH/READY' not in text: raise SystemExit('Frame not accepted: '+str(issues[:2]))
        print(shot)
    if ops.shot or any(arg.startswith('-vh-route=') for arg in other):
        body=(CACHE/(tag+".txt")).read_text('utf8')
        if not re.search(r"^VH/VIEW %d(?:\.0)?x%d(?:\.0)?$" % (width,height),body,re.M):
            if not ops.shot or ops.frame >= 70:
                raise SystemExit("Runtime did not confirm the requested backbuffer dimensions")
        if not ops.shot:
            bad=[a for a in lines+body.splitlines() if "ERROR:" in a or "stack traceback:" in a]
            if bad: raise SystemExit('Session error: '+str(bad[:3]))
            if any(a in ('-vh-route=express','-vh-route=tour') for a in other):
                if 'VH/JOURNEY finished=true' not in body or 'VH/END elapsed=' not in body:
                    raise SystemExit("Traversal incomplete")

if __name__=='__main__':
    main()
