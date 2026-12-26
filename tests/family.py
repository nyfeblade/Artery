"""Opt-in Mac test instrumentation. Record aggregates only.

XPC web processes have launchd as their Unix parent. Use lifetimes as an
estimate and count candidates excluded because they outlived this run.
"""
import ctypes as c
import json
from pathlib import Path
import subprocess
from threading import Thread
import time


class Usage(c.Structure):
    # rusage_info_v0 from the macOS SDK's sys/resource.h
    _fields_ = [('uuid', c.c_uint8 * 16)] + [
        (field, c.c_uint64) for field in
        ('user', 'system', 'idle', 'interrupts', 'pageins', 'wired', 'rss',
         'footprint', 'start', 'end')
    ]


rusage = c.CDLL('/usr/lib/libproc.dylib').proc_pid_rusage
rusage.argtypes = [c.c_int, c.c_int, c.POINTER(Usage)]
rusage.restype = c.c_int
roles = {'com.apple.WebKit.' + k: k for k in ('WebContent', 'GPU', 'Networking')}


def snapshot(host=None, ignore=()):
    rows = {}
    for line in subprocess.check_output(
            ['/bin/ps', '-axo', 'pid=,time=,comm='], text=True, errors='replace').splitlines():
        parts = line.split(None, 2)
        if len(parts) < 3:
            continue
        pid = int(parts[0])
        role = 'Host' if pid == host else roles.get(parts[2].rsplit('/', 1)[-1])
        if not role or pid in ignore:
            continue
        if host is None:
            rows[pid] = None
            continue
        usage = Usage()
        ok = rusage(pid, 0, c.byref(usage)) == 0
        cpu = 0
        for n in parts[1].split(':'):
            cpu = cpu * 60 + float(n)
        rows[pid] = (role, usage if ok else None, cpu)
    return rows


def summarize(samples, remaining):
    stamps = {name: stamp for name, (stamp, _) in samples.items()}
    data = {name: {p: row for p, row in raw.items() if p not in remaining}
            for name, (_, raw) in samples.items()}
    interval = stamps['idle'] - stamps['settled']
    result = {'idleSeconds': interval, 'measurements': {}, 'interval': {},
              'outlivedTest': len(set().union(*(r.keys() for _, r in samples.values())) & remaining)}
    for role in ['Host', *roles.values()]:
        for phase, values in data.items():
            usage = [u for x, u, _ in values.values() if x == role]
            result['measurements'].setdefault(phase, {})[role] = {
                'count': len(usage), 'missingUsage': usage.count(None),
                'footprintMiB': round(sum(x.footprint for x in usage if x) / 1048576, 2)}
        before, after = data['settled'], data['idle']
        pairs = [(before[p], after[p]) for p in before.keys() & after.keys()
                 if before[p][0] == after[p][0] == role and before[p][1] and after[p][1]
                 and before[p][1].start == after[p][1].start]
        result['interval'][role] = {
            'sampled': len(pairs),
            'cpuSeconds': round(sum(b[2] - a[2] for a, b in pairs), 2),
            'interruptWakeups': sum(b[1].interrupts - a[1].interrupts for a, b in pairs),
            'packageIdleWakeups': sum(b[1].idle - a[1].idle for a, b in pairs)}
    return result


def measure(exe, env):
    count = int(env['ARTERY_LIVE'])
    before = set(snapshot())
    samples = {}
    with subprocess.Popen([exe], env=env, stdout=subprocess.PIPE, text=True) as app:
        def collect():
            for line in app.stdout:
                print(line, end='', flush=True)
                if line.startswith('FAMILY '):
                    samples[line.strip().split()[1]] = (time.monotonic(), snapshot(app.pid, before))
        reader = Thread(target=collect)
        reader.start()
        try:
            code = app.wait(timeout=120)
        except subprocess.TimeoutExpired:
            app.kill()
            raise
        finally:
            reader.join()
        if code:
            raise subprocess.CalledProcessError(code, str(exe))
    time.sleep(2)
    family = summarize(samples, set(snapshot()))
    print('Footprints at rest', family['measurements']['idle'])
    print('Idle counters', family['interval'])
    path = Path(f'.build/live-{count}.json')
    data = json.loads(path.read_text())
    data['familyEstimate'] = family
    path.write_text(json.dumps(data, indent=2) + '\n')
