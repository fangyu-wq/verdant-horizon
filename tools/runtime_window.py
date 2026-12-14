"""Size only this launcher child's resizable Windows client area before the first scene frame."""
from ctypes import (windll, wintypes as W, WINFUNCTYPE, POINTER, c_void_p,
                    byref, create_unicode_buffer, c_long)
import time

U=windll.user32
WNDPROC=WINFUNCTYPE(W.BOOL,W.HWND,W.LPARAM)
U.GetWindowThreadProcessId.argtypes=[W.HWND,POINTER(W.DWORD)]
U.GetClientRect.argtypes=U.GetWindowRect.argtypes=[W.HWND,POINTER(W.RECT)]
U.GetClassNameW.argtypes=[W.HWND,W.LPWSTR,W.INT]
U.SetWindowPos.argtypes=[W.HWND,W.HWND,W.INT,W.INT,W.INT,W.INT,W.UINT]
U.IsWindowVisible.argtypes=[W.HWND]
U.GetWindowLongW.argtypes=[W.HWND,W.INT]
U.GetWindowLongW.restype=W.LONG
U.SetWindowLongW.argtypes=[W.HWND,W.INT,W.LONG]
U.SetWindowLongW.restype=W.LONG
U.ShowWindowAsync.argtypes=[W.HWND,W.INT]
U.SetThreadDpiAwarenessContext.argtypes=[c_void_p]
U.SetThreadDpiAwarenessContext.restype=c_void_p

def windows(p):
    found=[]
    @WNDPROC
    def callback(hwnd,_):
        pid=W.DWORD()
        U.GetWindowThreadProcessId(hwnd,byref(pid))
        if pid.value==p.pid:
            r=W.RECT()
            U.GetClientRect(hwnd,byref(r))
            name=create_unicode_buffer(200)
            U.GetClassNameW(hwnd,name,200)
            if r.right>=600 and r.bottom>=400:
                found.append((hwnd,r.right,r.bottom,name.value,bool(U.IsWindowVisible(hwnd))))
        return True
    U.EnumWindows(callback,0)
    return found

def resize(p,w,h,interactive):
    U.SetThreadDpiAwarenessContext(c_void_p(-4))
    until=time.monotonic()+45
    previous=None
    pending=0.
    while p.poll() is None and time.monotonic()<until:
        choices=windows(p)
        if choices:
            hwnd,x,y,name,shown=max(choices,key=lambda a:a[1]*a[2])
            if (x,y,name,shown)!=previous:
                print('Client',p.pid,x,y,name,'visible',shown,flush=True)
                previous=x,y,name,shown
            if 'SDL' in name:
                if (w,h)==(x,y):
                    if not interactive or shown:
                        return hwnd
                    pid=W.DWORD()
                    U.GetWindowThreadProcessId(hwnd,byref(pid))
                    if pid.value==p.pid and p.poll() is None and time.monotonic()>=pending:
                        pending=time.monotonic()+.8
                        U.ShowWindowAsync(hwnd,5)
                    time.sleep(.06)
                    continue
                outer=W.RECT()
                U.GetWindowRect(hwnd,byref(outer))
                pid=W.DWORD()
                U.GetWindowThreadProcessId(hwnd,byref(pid))
                if pid.value==p.pid and p.poll() is None and time.monotonic() >= pending:
                    pending=time.monotonic()+.92
                    # Preserve window position, Z order and focus. SDL handles WM_SIZE on its own thread.
                    if not interactive and h>U.GetSystemMetrics(1)-20:
                        # A decorated top-level window is constrained by the monitor work area.
                        # Use a borderless render window for high-resolution captures only.
                        style=U.GetWindowLongW(hwnd,-16)
                        borderless=(style & ~0x00cf0000) | 0x80000000
                        if style&0xffffffff != borderless&0xffffffff:
                            U.SetWindowLongW(hwnd,-16,c_long(borderless))
                        U.SetWindowPos(hwnd,None,0,0,w,h,0x4036)
                    else:
                        U.SetWindowPos(hwnd,None,0,0,outer.right-outer.left-x+w,outer.bottom-outer.top-y+h,0x4016)
        time.sleep(.08)
    if p.poll() is None: print("Client size could not be confirmed",flush=True)
    return None
