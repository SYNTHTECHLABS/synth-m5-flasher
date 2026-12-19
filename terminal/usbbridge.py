#!/usr/bin/env python3
import faulthandler, signal
faulthandler.register(signal.SIGUSR1)
# TCP<->USB-CDC bridge for ESP32-S3 (303a:1001) via termux-usb fd. Usage: termux-usb -r -e "python3 usbbridge.py" /dev/bus/usb/...
import sys, socket, threading, usb1, os
fd = int(sys.argv[1]); port = int(sys.argv[2]) if len(sys.argv) > 2 else 37870
ctx = usb1.USBContext(with_device_discovery=False)
h = ctx.wrapSysDevice(fd)
dev = h.getDevice()
epin = epout = iface = None
for cfg in dev:
    for i in cfg:
        for s in i:
            if s.getClass() == 10:  # CDC data
                iface = s.getNumber()
                for e in s:
                    a = e.getAddress()
                    if a & 0x80: epin = a
                    else: epout = a
if iface is None: sys.exit('CDC data interface not found')
try: h.detachKernelDriver(iface)
except Exception: pass
h.claimInterface(iface)
print('USB ok iface', iface, hex(epin), hex(epout), flush=True)
srv = socket.socket(); srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(('127.0.0.1', port)); srv.listen(1)

def ctl():
    import time
    cs=socket.socket();cs.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);cs.bind(('127.0.0.1',port+1));cs.listen(1)
    while True:
        k,_=cs.accept();m=k.recv(1)
        try:
            ci=0
            if m==b'R':  # reset into the application: GPIO0 high, EN low briefly
                h.controlWrite(0x21,0x22,1,ci,b'');time.sleep(.1)   # DTR=1,RTS=0
                h.controlWrite(0x21,0x22,3,ci,b'');time.sleep(.1)   # DTR=1,RTS=1
                h.controlWrite(0x21,0x22,0,ci,b'');time.sleep(.1)
                h.controlWrite(0x21,0x22,2,ci,b'');time.sleep(.1)   # RTS=1 -> EN low
                h.controlWrite(0x21,0x22,0,ci,b'')                  # release -> boot
            k.sendall(b'OK')
        except Exception as e:
            k.sendall(('ERR %s'%e).encode())
        k.close()
threading.Thread(target=ctl,daemon=True).start()
print('READY', port, flush=True)
c, _ = srv.accept(); c.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
alive = True
def up():
    global alive
    while alive:
        try:
            d = h.bulkRead(epin, 512, timeout=200)
            if d: c.sendall(bytes(d))
        except usb1.USBErrorTimeout as e:
            if e.received:
                c.sendall(bytes(e.received))
        except Exception as e:
            print('up err', e, flush=True); alive = False
t = threading.Thread(target=up, daemon=True); t.start()
try:
    while alive:
        d = c.recv(4096)
        if not d: break
        for o in range(0, len(d), 64):
            h.bulkWrite(epout, d[o:o+64], timeout=5000)
finally:
    alive = False
