# The host's voice: the Mac's own speech, directed line by line so it is not one flat reading.
# To use your own recordings instead, save them over sounds/say_*.wav (mono, 16 bit) and do not run this.
#   |      a breath          ||     a longer beat
#   *word* leaned on: higher and slower      _word_ dropped: lower, thrown away
import subprocess, wave, sys, os, numpy as np, re, zlib
from concurrent.futures import ThreadPoolExecutor
out=sys.argv[1]; R=22050
L={
'title':"*Cocktail* _Party!_",
'star':"Good *evening,* | and welcome || to the *Starlite* _Lounge._",
'shaker':"Somewhere on this board | stands the *golden* shaker. || *Twelve* tips, | and it is yours. || Most shakers | _wins._",
'star_step':"*Watch* your step. || The tap, | the spill, | and the *runaway* lime | do not care | _who you are._",
'star_fork':"Short ways are *risky.* || The top shelf | pays _best._",
'star_till':"And *mind* the register. || Three tips to get past. | Whoever *fills* it | takes the _lot._",
'pool':"Good *evening,* | and welcome || to the *motel* _pool._ || No *running.* | No *diving.* | _No refunds._",
'train':"All *aboard* | the *Sleeper* _Train._ || *Nobody* | will be getting any _sleep._",
'train_fork':"The *short* ways | *move* around in here. || So does the _floor._",
'tunnel':"*Tunnel!* || Anybody on the *roof,* | _duck!_",
'pool_step':"Mind the *beach* ball, | the sprinkler, | and whoever is on | the _diving board._",
'pool_fork':"The water slide is *quick,* | if it is _open._ || The lilos are *quicker,* | if they are _there._",
'mini':"Time | for a *little* _game._",
'last':"*Last* round. || Everything counts | _double._",
'bought':"The golden shaker | is *sold!*",
'winner':"Ladies | and gentlemen, || we have | a *winner.*",
'cheers':"*Bottoms* _up._"}
for i,n in re.findall(r'\{id = "(\w+)", name = "([^"]+)"',open('scripts/mini.gd').read()):
    w=(n.replace("Rack 'Em","Rack em")+'.').split()
    L['g_'+i]=('*'+w[0]+'* '+' '.join(w[1:-1]+['_'+w[-1]+'_'])) if len(w)>1 else '*'+w[0]+'*'
# every other line comes from tools/lines.json (the game's own list), with the marks put in by rule
import json
for k,_,t,_ in json.load(open('tools/lines.json')):
    if k in L: continue
    p=re.split(r'(?<=[.!?,]) ',t); q=[]
    for i,x in enumerate(p):
        w=x.split()
        if len(w)>1: w[-1]='_'+w[-1]+'_'
        if len(w)>2 or i==0: w[0]='*'+w[0]+'*' if '_' not in w[0] else w[0]
        q.append(' '.join(w)); 
        if i<len(p)-1: q.append('|' if x.endswith(',') else '||')
    L[k]=' '.join(q)
if len(sys.argv)>4: L={k:t for k,t in L.items() if not os.path.exists(f'{out}/say_{k}.wav')}   # "new": only what is missing
def direct(k,t):
    """Turn the marks into pitch, pace and pauses. The same line always comes out the same."""
    r=np.random.RandomState(zlib.crc32(k.encode())); s=''; at=0
    def pitch(p):
        nonlocal at
        d=p-at; at=p
        return f'[[pbas {d:+.1f}]]' if abs(d)>.05 else ''
    parts=re.split(r'(\|\|?)',t); n=sum(1 for p in parts if '|' not in p); j=0
    for p in parts:
        if '|' in p: s+=f'[[slnc {int((330 if len(p)==2 else 90)*r.uniform(.8,1.25))}]]'; continue
        base=1.6-2.2*j/max(1,n-1)+r.uniform(-.7,.7); j+=1       # each phrase starts a little lower than the last
        for w in p.split():
            if w[0]=='*': s+=pitch(base+3.4)+f'[[rate {int(r.uniform(138,148))}]] '+w.strip('*')+' '
            elif w[0]=='_' or w[-1]=='_': s+=pitch(base-2.4)+f'[[rate {int(r.uniform(146,156))}]] '+w.strip('_')+' '
            else: s+=pitch(base+r.uniform(-.5,.5))+f'[[rate {int(r.uniform(166,182))}]] '+w+' '
    return s
V=sys.argv[2]; tmp=sys.argv[3]
def one(kv):
    k,t=kv; p=f'{tmp}/v_{k}.wav'
    subprocess.run(['say','-v',V,'-o',p,f'--data-format=LEI16@{R}',direct(k,t)],check=True)
    w=wave.open(p); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768; os.remove(p)
    a=np.abs(x)>.01
    if not a.any(): print('SILENT',k); return
    i,j=np.argmax(a),len(a)-np.argmax(a[::-1]); x=x[max(0,i-300):j+800]
    x=np.concatenate([x,np.zeros(int(.35*R))])
    # a good microphone rather than a loudspeaker: warm low end, a little air, no buzz
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R)
    X*=((q/80)**4/(1+(q/80)**4))**.5/(1+(q/9200)**8)**.5*(1+.35*np.exp(-((q-160)/90)**2))*(1-.22*np.exp(-((q-3100)/800)**2))
    x=np.fft.irfft(X,len(x)); x/=np.abs(x).max()
    e=np.sqrt(np.convolve(x*x,np.ones(660)/660,'same'))+.02      # even out loud and quiet words
    x*=(e/.2)**-.3; x/=np.abs(x).max(); x=np.tanh(x*1.15)
    n=int(.32*R); h=np.random.RandomState(1).randn(n)*np.exp(-np.arange(n)/(.075*R)); h[:int(.012*R)]=0   # a small room with a carpet
    h=np.convolve(h,np.ones(5)/5,'same'); h*=.17/np.sqrt((h*h).sum())
    x=x+np.fft.irfft(np.fft.rfft(x,2*len(x)+n)*np.fft.rfft(h,2*len(x)+n))[:len(x)]
    x=x/np.abs(x).max()*.85
    w=wave.open(f'{out}/say_{k}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    return k,round(len(x)/R,2)
with ThreadPoolExecutor(4) as e: print([r for r in e.map(one,L.items())])
