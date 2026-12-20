# Fanfarra epica curta: sintese propria, sem amostra externa nem licenca de terceiro.
import math,wave,struct,random
SR=44100; DUR=3.4; N=int(SR*DUR); buf=[0.0]*N
def nota(f,t0,dur,amp=0.5,brilho=0.6):
 for i in range(int(t0*SR),min(N,int((t0+dur)*SR))):
  t=(i/SR)-t0; env=min(1,t/0.03)*math.exp(-1.8*t/dur)
  v=sum((brilho**k)*math.sin(2*math.pi*f*(k+1)*t)/(k+1) for k in range(6))
  buf[i]+=amp*env*v
def tambor(t0,amp=0.7,f=90):
 for i in range(int(t0*SR),min(N,int((t0+0.35)*SR))):
  t=(i/SR)-t0; buf[i]+=amp*math.exp(-14*t)*math.sin(2*math.pi*(f-40*t)*t)
# D maior heroico: D F# A D | acorde final com coro de harmonicos
for f,t,d in [(293.66,0,0.32),(369.99,0.28,0.32),(440,0.56,0.4),(587.33,0.92,1.6),(739.99,0.92,1.6),(880,0.92,1.6),(146.83,0.92,2.2),(220,0.92,2.2),(293.66,1.7,1.5),(440,1.7,1.5),(587.33,1.7,1.5)]: nota(f,t,d,0.34)
for t in [0,0.28,0.56,0.92,1.7,2.3]: tambor(t,0.55)
random.seed(7)
for t in [0.92,1.7]:
 for i in range(int(t*SR),min(N,int((t+0.18)*SR))): buf[i]+=0.08*random.uniform(-1,1)*math.exp(-18*((i/SR)-t))
pico=max(abs(x) for x in buf); buf=[x/pico*0.89 for x in buf]
w=wave.open("assets/musica/vitoria.wav","wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,x))*32767)) for x in buf)); w.close(); print("fanfarra",DUR,"s pico",round(pico,3))
