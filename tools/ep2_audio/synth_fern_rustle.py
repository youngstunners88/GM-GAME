# Usage: python3 tools/ep2_audio/synth_fern_rustle.py (writes rustle_1/2.wav in the cwd), then ffmpeg -c:a libvorbis -q:a 3 -> src/episode2/assets/audio/ep2_fern_rustle_0N.ogg
# Fern / undergrowth rustle: many short leaf-contact grains (band-limited noise bursts) under a soft swish envelope.
import numpy as np, wave, sys
SR=44100
def grain(rng, n, lo, hi):
    x=rng.standard_normal(n)
    f=np.fft.rfft(x); fr=np.fft.rfftfreq(n,1/SR)
    f[(fr<lo)|(fr>hi)]=0
    g=np.fft.irfft(f,n)
    env=np.exp(-np.linspace(0,6,n))*np.minimum(1,np.linspace(0,8,n))
    return g*env
def make(seed, dur):
    rng=np.random.default_rng(seed); n=int(SR*dur); out=np.zeros(n)
    t=np.linspace(0,1,n); swish=np.sin(np.pi*np.clip(t*1.15,0,1))**1.4
    for _ in range(int(160*dur)):
        at=int(rng.beta(2.2,2.6)*n*0.92); gl=int(SR*rng.uniform(0.004,0.022))
        if at+gl>=n: continue
        out[at:at+gl]+=grain(rng,gl,rng.uniform(1800,3200),rng.uniform(6000,11000))*rng.uniform(0.3,1.0)
    bed=grain(rng,n,900,5000)*0+rng.standard_normal(n)
    f=np.fft.rfft(bed); fr=np.fft.rfftfreq(n,1/SR); f[(fr<1200)|(fr>7000)]=0; bed=np.fft.irfft(f,n)
    out=out+bed*0.12*swish
    out*=swish
    out/=np.max(np.abs(out))+1e-9; out*=0.8
    pcm=(out*32767).astype(np.int16)
    return pcm
for i,(seed,dur) in enumerate([(11,0.46),(29,0.52)],1):
    w=wave.open(f"rustle_{i}.wav","wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(make(seed,dur).tobytes()); w.close()
