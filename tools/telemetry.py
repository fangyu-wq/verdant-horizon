"""Optional Windows process + NVIDIA counters. No changes to driver or clock settings."""
import csv
import ctypes as c
from pathlib import Path
import threading
import time

import psutil


class Formatted(c.Structure):
    _fields_=[('status',c.c_ulong), ('value',c.c_longlong)]


class Item(c.Structure):
    _fields_=[('name',c.c_wchar_p), ('counter',Formatted)]


class GpuMemory:
    """Per-process WDDM counters across the process's adapters, in bytes."""
    def __init__(self,pid):
        self.lib=c.WinDLL('pdh.dll')
        self.query=c.c_void_p()
        self.pid=pid
        self.counters=[]
        assert self.lib.PdhOpenQueryW(None,0,c.byref(self.query))==0
        for name in ('Dedicated Usage','Shared Usage'):
            counter=c.c_void_p()
            path=rf'\GPU Process Memory(pid_{pid}_*)\{name}'
            rc=self.lib.PdhAddEnglishCounterW(self.query,path,0,c.byref(counter))
            if rc: raise OSError(f'GPU memory counter {rc:#x}')
            self.counters.append(counter)

    def sample(self):
        self.lib.PdhCollectQueryData(self.query)
        totals=[]
        for counter in self.counters:
            n,b=c.c_ulong(),c.c_ulong()
            fn=self.lib.PdhGetFormattedCounterArrayW
            fn(counter,0x400,c.byref(b),c.byref(n),None)  # PDH_FMT_LARGE
            buf=c.create_string_buffer(b.value)
            if not b.value or fn(counter,0x400,c.byref(b),c.byref(n),buf)!=0:
                totals.append(None)
                continue
            items=c.cast(buf,c.POINTER(Item))
            values=[row.counter.value for row in items[:n.value]
                    if row.counter.status in (0,1) and row.name.lower().startswith(f'pid_{self.pid}_')]
            totals.append(sum(values) if values else None)
        return totals

    def close(self):
        self.lib.PdhCloseQuery(self.query)


class Board:
    """These measurements describe the board as a whole, not the individual game."""
    class Rates(c.Structure):
        _fields_=[('graphics',c.c_uint),('memory',c.c_uint)]

    class Memory(c.Structure):
        _fields_=[('total',c.c_ulonglong),('free',c.c_ulonglong),('used',c.c_ulonglong)]

    def __init__(self):
        self.lib=c.CDLL(r'C:\Windows\System32\nvml.dll')
        if self.lib.nvmlInit_v2()!=0: raise OSError('NVML init')
        self.device=c.c_void_p()
        if self.lib.nvmlDeviceGetHandleByIndex_v2(0,c.byref(self.device))!=0: raise OSError('GPU 0')
        name=c.create_string_buffer(192)
        if self.lib.nvmlDeviceGetName(self.device,name,len(name))!=0: raise OSError('GPU name')
        self.name=name.value.decode('utf8')

    def sample(self):
        d=self.device
        temp,mhz,watts=c.c_uint(),c.c_uint(),c.c_uint()
        util=self.Rates()
        mem=self.Memory()
        return [
            self.name,
            temp.value if not self.lib.nvmlDeviceGetTemperature(d,0,c.byref(temp)) else None,
            mhz.value if not self.lib.nvmlDeviceGetClockInfo(d,0,c.byref(mhz)) else None,
            watts.value/1000 if not self.lib.nvmlDeviceGetPowerUsage(d,c.byref(watts)) else None,
            util.graphics if not self.lib.nvmlDeviceGetUtilizationRates(d,c.byref(util)) else None,
            mem.used if not self.lib.nvmlDeviceGetMemoryInfo(d,c.byref(mem)) else None,
            mem.total or None,
        ]

    def close(self):
        self.lib.nvmlShutdown()


class Recorder:
    def __init__(self,child,tag,started):
        self.event=threading.Event()
        self.child=child
        self.start=started
        self.path=Path(tag).with_suffix('.hw')
        self.thread=threading.Thread(target=self.collect,name='Playback measurements',daemon=True)
        self.thread.start()

    def collect(self):
        mem=gpu=None
        try:
            p=psutil.Process(self.child.pid)
            mem=GpuMemory(p.pid)
            try:
                gpu=Board()
            except (OSError,AttributeError) as exc:
                print('NVML unavailable',exc)
            p.cpu_percent()
            with self.path.open('w',encoding='utf-8',newline='') as file:
                w=csv.writer(file)
                w.writerow('pid,run_s,cpu_percent,rss_b,private_b,dedicated_b,shared_b,board,temperature_C,clock_MHz,power_W,board_util_percent,board_used_b,board_total_b'.split(','))
                while self.child.poll() is None and p.is_running():
                    m=p.memory_info()
                    w.writerow([p.pid,round(time.time()-self.start,4),p.cpu_percent(),m.rss,m.private,
                                *mem.sample(),*(gpu.sample() if gpu else [None]*7)])
                    file.flush()
                    if self.event.wait(.75): break
        except psutil.NoSuchProcess:
            pass
        finally:
            if gpu: gpu.close()
            if mem: mem.close()

    def close(self):
        self.event.set()
        self.thread.join()
