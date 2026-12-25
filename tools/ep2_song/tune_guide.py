"""Lay a slow spoken reading of Logan's boat song onto the tune of "Row, Row, Row Your Boat" (public domain).

Usage: tune_guide.py <reading.mp3> <out.wav> [lowest note, midi] [seconds a beat]        needs numpy, pyworld, soundfile, ffmpeg
Writes out.wav (a sung guide) and out.wav.json (each note's start, end and pitch). Four beats, one line, to a stroke of the oars.
The syllable times in Y belong to one reading: another recording needs its own, from ElevenLabs' with-timestamps call."""
import sys,subprocess,numpy as np,pyworld as pw,soundfile as sf
reading, out = sys.argv[1:3]
ton = float(sys.argv[3]) if len(sys.argv) > 3 else 45
beat = float(sys.argv[4]) if len(sys.argv) > 4 else .675
SR=44100; FP=5.0
x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',reading,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float)
f,t=pw.harvest(x,SR,f0_floor=60,f0_ceil=400,frame_period=FP); f=pw.stonemask(x,f,t,SR); sp=pw.cheaptrick(x,f,t,SR); ap=pw.d4c(x,f,t,SR)
# onset, vowel, vowel end, syllable end, eighths, semitones over the tonic, last of a breath
Y=[(.06,.19,.43,.60,3,0,0),(.77,.88,1.10,1.29,3,0,0),(1.43,1.53,1.70,1.85,2,0,0),(1.95,2.00,2.11,2.18,1,2,0),(2.26,2.40,2.50,2.86,3,4,1),
(3.24,3.35,3.47,3.66,2,4,0),(3.66,3.77,3.88,3.93,1,2,0),(3.95,4.02,4.20,4.30,2,4,0),(4.33,4.42,4.48,4.53,1,5,0),(4.54,4.82,5.02,5.26,6,7,1)]
for a,p in zip((6.40,7.71,9.02,10.36),(12,7,4,0)):
    Y+=[(a,a+.28,a+.43,a+.44,2,p,0),(a+.44,a+.60,a+.74,a+.80,1,p,0)]
Y[-1]=Y[-1][:6]+(1,)
Y+=[(11.91,12.10,12.19,12.29,2,7,0),(12.29,12.44,12.62,12.70,1,5,0),(13.12,13.17,13.33,13.44,2,4,0),(13.51,13.53,13.58,13.62,1,2,0),(13.65,13.84,14.05,14.28,6,0,1)]
e8=beat/3; lead=.35; now=lead; rng=np.random.default_rng(4); S=[];T=[];notes=[]
cons=[]
for i,(a,v,ve,b,n,p,last) in enumerate(Y):
    cons.append((now+(0 if i==0 else rng.uniform(.0,.03)),now+n*e8)); now+=n*e8
S=[0.];T=[0.]; 
for i,(a,v,ve,b,n,p,last) in enumerate(Y):
    on,end=cons[i]; lc=min(v-a,.17); start=on-lc
    if start<T[-1]+.004: start=T[-1]+.004
    if a>S[-1]: S.append(a);T.append(start)
    else: T[-1]=max(T[-1],start-.0) 
    S.append(v);T.append(on)
    coda=min(b-ve,.34 if i==4 else .2)
    if last: stop=end-(.10 if n==6 else .16)-coda
    else:
        nx=Y[i+1]; stop=cons[i+1][0]-min(nx[1]-nx[0],.17)-coda
    stop=max(stop,on+.05)
    S.append(ve);T.append(stop); S.append(b-1e-3);T.append(stop+coda)
    notes.append((on,end,p,last,n,start))
T=np.maximum.accumulate(np.array(T)+np.arange(len(T))*1e-6); S=np.array(S)
dur=now+.25; N=int(dur*1000/FP); tt=np.arange(N)*FP/1000; src=np.interp(tt,T,S)/ (FP/1000)
gap=np.zeros(N,bool)
for (on,end,p,last,n,start),y in zip(notes,Y):
    if last:
        j=[q for q in notes if q[0]>on]; b=T[np.searchsorted(S,y[3]-1e-3)]
        gap|=(tt>b)&(tt<(j[0][5] if j else dur))
gap|=tt<notes[0][5]
i0=np.clip(np.floor(src).astype(int),0,len(f)-2); w=(src-i0)[:,None]
SP=np.exp(np.log(sp[i0])*(1-w)+np.log(sp[i0+1])*w); AP=ap[i0]*(1-w)+ap[i0+1]*w; V=(f[np.round(src).astype(int).clip(0,len(f)-1)]>0)
m=np.zeros(N); cur=notes[0][2]-1.2
for k,(on,end,p,last,n,start) in enumerate(notes):
    s=start; nxt=notes[k+1][5] if k+1<len(notes) else dur
    m[(tt>=s)&(tt<nxt)]=p
m[tt<notes[0][5]]=0
g=np.hanning(int(.08/(FP/1000))|1); g/=g.sum(); m=np.convolve(np.pad(m,len(g)//2,mode='edge'),g,'valid')
for k,(on,end,p,last,n,start) in enumerate(notes):
    z=tt-on; d=end-on
    if k in(0,1,5,10,18): m-=np.where((z>-.15)&(z<.5),(1.1 if notes[k][4]>=3 else .5)*np.exp(-np.maximum(z,0)/.05),0)            # a scoop up into the phrase
    if n>=3:
        q=np.clip((z-.35)/.35,0,1)*(z<d); m+=.28*q*np.sin(2*np.pi*5.1*z)                                 # an easy vibrato on held notes
    if last: m-=np.where((z>d-.38)&(z<d-.02)&(tt<(notes[k+1][5]-.02 if k+1<len(notes) else 99)),1.0*np.clip((z-d+.38)/.3,0,1)**2,0)                       # lets the end sag
dr=np.convolve(rng.normal(0,1,N),np.hanning(81)/np.hanning(81).sum(),'same'); m+=dr*1.0
hz=440*2**((ton+m-69)/12)*(1+rng.normal(0,.003,N))
F=np.where(V&~gap,hz,0.)
en=np.ones(N)
for on,end,p,last,n,start in notes:
    z=(tt-on)/(end-on)
    if n>=3: en=np.where((z>=0)&(z<1),1-.35*z,en)
en=np.convolve(np.pad(en,10,mode='edge'),np.hanning(21)/np.hanning(21).sum(),'valid'); en[gap]=0
en=np.convolve(np.pad(en,2,mode='edge'),np.ones(5)/5,'valid')
y=pw.synthesize(F.copy(),(SP*(en[:,None]**2+1e-9)).copy(order='C'),AP.copy(order='C'),SR,FP)
y*=.6/np.abs(y).max(); sf.write(out,y,SR)
import json; json.dump([(on,end,ton+p) for on,end,p,*_ in notes],open(out+'.json','w'))
print(out,len(y)/SR)
