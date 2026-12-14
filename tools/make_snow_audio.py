"""Create original, deterministic snow foley textures; standard library only.

No recordings or third-party samples are used. Layered, filtered grains represent
blade entry, compressed snow and powder falling off a shovel. No pitched chirps.
"""
from pathlib import Path
import array, hashlib, json, math, random, wave

RATE=44100
DEST=Path(__file__).resolve().parents[1]/'assets/audio'

def lowpass(samples,hz,passes=1):
    alpha=1-math.exp(-2*math.pi*hz/RATE)
    for _ in range(passes):
        state=0.0;out=[]
        for sample in samples:
            state+=alpha*(sample-state);out.append(state)
        samples=out
    return samples

def texture(seed,duration,kind):
    rng=random.Random(seed);count=int(RATE*duration)
    noise=[rng.uniform(-1,1) for _ in range(count)]
    grain=lowpass(noise,1750,3)
    body=lowpass(noise,430,2)
    floor=lowpass(body,65,1)
    grains=[0.0]*count
    # Rounded, irregular microfractures instead of digital clicks or high-pass hiss.
    time=.025
    while time<duration-.08:
        width=rng.uniform(.012,.034);strength=rng.uniform(.15,1)
        for i in range(max(0,int((time-width)*RATE)),min(count,int((time+width)*RATE))):
            grains[i]+=math.exp(-((i/RATE-time)/(width*.44))**2)*strength
        time+=rng.uniform(.015,.045)
    out=[]
    for i in range(count):
        t=i/RATE;u=t/duration
        attack=min(1,t/.035);release=min(1,(duration-t)/.10)
        entry=math.exp(-((u-.15)/.105)**2)
        scrape=math.sin(math.pi*u)**1.5
        powder=math.exp(-((u-.66)/.20)**2)
        if kind=='crunch':entry*=.6;powder*=.3
        elif kind=='pickup':entry*=.2;scrape*=.45;powder*=1.4
        sample=((body[i]-floor[i])*(entry*1.8+powder*.8)+grain[i]*(.2+grains[i])*(scrape*.8+entry*.4))*attack*release
        out.append(sample)
    # Final rounded filter, DC removal and peak ceiling remain in the WAV asset.
    out=lowpass(out,2100,2)
    dc=sum(out)/count;out=[v-dc for v in out]
    peak=max(abs(v) for v in out)
    ceiling={'shovel':.30,'crunch':.22,'pickup':.18}[kind]
    for i in range(count):
        edge=min(1,i/(RATE*.015))*min(1,(count-1-i)/(RATE*.025))
        out[i]=out[i]/peak*ceiling*edge
    return out

def write(path,samples):
    pcm=array.array('h',(round(max(-1,min(1,v))*32767) for v in samples))
    import sys
    if sys.byteorder!='little':pcm.byteswap()
    with wave.open(str(path),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes(pcm.tobytes())

def main():
    DEST.mkdir(parents=True,exist_ok=True);records=[]
    for kind,count,duration in [('shovel',4,.59),('crunch',3,.26),('pickup',3,.31)]:
        for variant in range(count):
            samples=texture(17031+variant*109+len(kind)*631,duration+variant*.013,kind)
            path=DEST/f'snow_{kind}_{variant+1}.wav';write(path,samples)
            options=path.with_suffix('.wav.import')
            if options.exists():options.write_text(options.read_text().replace('compress/mode=2','compress/mode=0'))
            records.append({'file':path.name,'seconds':len(samples)/RATE,'peak_dbfs':round(20*math.log10(max(abs(v) for v in samples)),2),'rms_dbfs':round(20*math.log10(math.sqrt(sum(v*v for v in samples)/len(samples))),2),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
    (DEST/'snow-audio-manifest.json').write_text(json.dumps({'sample_rate':RATE,'origin':'Original procedural granular foley; no field recordings or external samples.','files':records},indent=2)+'\n')
    print('Created',len(records),'snow sound variations.')

if __name__=='__main__':main()
