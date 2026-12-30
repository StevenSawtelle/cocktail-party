# Makes every sound effect and tune for Cocktail Party. Output: game/sounds/*.wav
import numpy as np, wave, sys
R=32000
out=sys.argv[1]
rg=np.random.default_rng(7)
def save(n,x,peak=.85,st=False):
    x=np.asarray(x); m=np.abs(x).max() or 1
    x=x/m*peak
    d=(np.clip(x,-1,1)*32767).astype('<i2')
    w=wave.open(f'{out}/{n}.wav','wb'); w.setnchannels(2 if st else 1); w.setsampwidth(2); w.setframerate(R)
    w.writeframes(d.tobytes()); w.close()
def T(d): return np.arange(int(d*R))/R
def f(m): return 440*2**((m-69)/12)
def lp(x,c):
    # one-pole twice, by spectrum: smooth and quick
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(q/c)**4)**.5,len(x))
def hp(x,c):
    X=np.fft.rfft(x); q=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X*((q/c)**4/(1+(q/c)**4))**.5,len(x))
def noise(d): return rg.standard_normal(int(d*R))
def fade(x,a=.002,b=.01):
    x=x.copy(); n=int(a*R); m=int(b*R); x[:n]*=np.linspace(0,1,n); x[-m:]*=np.linspace(1,0,m); return x
def vib(m,d=.6,v=1.):   # vibraphone bar
    t=T(d); h=f(m); return fade(v*(np.sin(2*np.pi*h*t)*np.exp(-t*3.2/d)+.22*np.sin(2*np.pi*h*4*t)*np.exp(-t*14)+.06*np.sin(2*np.pi*h*10*t)*np.exp(-t*40))*(1+.12*np.sin(2*np.pi*5.2*t)))
def wood(m,d=.12,v=1.): # wooden block, for clicks
    t=T(d); h=f(m); return fade(v*(np.sin(2*np.pi*h*t)+.4*np.sin(2*np.pi*h*2.76*t))*np.exp(-t*45),.0008)
def pluck(m,d,v=1.,bright=.5,seed=1):  # string, by Karplus and Strong
    n=int(R/f(m)); r=np.random.default_rng(seed); b=r.uniform(-1,1,n); b=np.convolve(b,np.ones(3)/3,'same')
    N=int(d*R); x=np.zeros(N); x[:n]=b[:min(n,N)]
    k=n
    while k<N:
        e=min(k+n,N); a=x[k-n:e-n]; p=np.concatenate(([x[k-n-1] if k>n else 0],a[:-1]))
        x[k:e]=.996*(bright*a+(1-bright)*p); k=e
    return fade(v*x,.001,.03)
def bass(m,d,v=1.):
    t=T(d); h=f(m); s=sum(np.sin(2*np.pi*h*k*t)*np.exp(-t*(3+k*2.4)/max(d,.2)*.5)/k**1.3 for k in range(1,7)); return fade(v*s,.004,.03)
def organ(ms,d,v=1.):
    t=T(d); s=sum(np.sin(2*np.pi*f(m)*t)+.5*np.sin(4*np.pi*f(m)*t)+.25*np.sin(6*np.pi*f(m)*t) for m in ms); return fade(v*s*(1+.18*np.sin(2*np.pi*6.1*t)),.008,.05)
def sweep(a,b,d,p=1.):
    t=T(d); q=a*(b/a)**((t/d)**p); return np.sin(2*np.pi*np.cumsum(q)/R)
def seq(l,d):
    x=np.zeros(int(d*R))
    for at,s in l:
        i=int(at*R); s=s[:max(0,len(x)-i)]; x[i:i+len(s)]+=s
    return x
def env(x,k): return x*np.exp(-np.arange(len(x))/R*k)
# ---------- effects ----------
save('blip',wood(84,.07),.35)
save('pick',seq([(0,vib(72,.2)),(.055,vib(79,.3))],.36),.6)
save('join',seq([(0,vib(67,.3)),(.07,vib(72,.3)),(.14,vib(76,.5))],.64),.65)
save('tick',wood(79,.12),.6)
save('go',seq([(0,vib(79,.5)),(0,vib(84,.5)),(0,vib(88,.5)),(0,env(hp(noise(.3),3000),22)*.12)],.55),.7)
save('ding',seq([(0,vib(88,.8)),(.05,vib(93,.8)*.7)],.9),.6)
save('coin',seq([(0,vib(83,.12)),(.055,vib(88,.4))],.46),.55)
save('win',seq([(i*.11,vib(m,.7)) for i,m in enumerate([72,76,79,84])]+[(.46,vib(m,1.1)*.8) for m in (76,79,84,88)]+[(.46,env(hp(noise(1.),4000),4)*.1)],1.6),.75)
save('sad',seq([(0,lp(pluck(58,.5,1,.5,3),1800)),(.2,lp(pluck(57,.5,1,.5,4),1800)),(.4,lp(pluck(56,.5,1,.5,5),1800)),(.62,lp(pluck(55,.9,1.2,.5,6),1500))],1.5),.7)
save('lose',seq([(0,lp(env(np.sign(sweep(330,200,.16)),8),1400)),(.12,lp(env(np.sign(sweep(247,120,.26)),9),1200))],.4),.5)
save('step',env(sweep(170,70,.1),34),.7)
save('land',env(sweep(130,55,.13),30)+.12*env(lp(noise(.13),900),40),.6)
save('jump',fade(env(sweep(300,620,.13,.7),13)),.42)
save('hop',fade(env(sweep(420,900,.12,.7),14)),.42)
n=noise(.22); save('swish',fade(hp(lp(n,3800),700)*np.sin(np.pi*np.linspace(0,1,len(n)))**2),.4)
n=noise(.4); t=T(.4); save('whoosh',fade(sum(hp(lp(n,c*1.6),c)*np.exp(-((t-.05-i*.055)/.07)**2) for i,c in enumerate([500,800,1200,1700,1300,800]))),.55)
save('hit',seq([(0,env(sweep(240,60,.2),20)),(0,env(lp(noise(.12),2600),45)*.7),(.012,wood(64,.1)*.5)],.24),.8)
x=np.zeros(int(.55*R))
for i in range(26):
    at=abs(rg.normal(0,.12)); a=rg.uniform(350,1500); s=env(sweep(a,a*rg.uniform(1.4,2.2),.06),40)*rg.uniform(.2,.7); k=int(at*R); x[k:k+len(s)]+=s[:len(x)-k]
save('splash',fade(x+env(lp(noise(.55),2200),11)*.55),.7)
save('pop',seq([(0,env(sweep(200,1050,.05,.6),30)),(.012,env(lp(noise(.05),5000),80)*.6),(.05,env(hp(noise(.28),3500),14)*.09)],.34),.85)
save('flip',seq([(0,wood(60,.1)),(.05,wood(67,.12)),(.0,fade(hp(lp(noise(.12),3000),900)*np.sin(np.pi*np.linspace(0,1,int(.12*R)))**2)*.25)],.2),.65)
save('card',fade(hp(noise(.09),1800)*np.exp(-((T(.09)-.03)/.018)**2)),.5)
save('glass',seq([(0,wood(98,.3)*.8),(.0,vib(103,.5)*.5),(.02,wood(107,.2)*.4)],.5),.5)
save('cheer',seq([(0,vib(m,1.)) for m in (72,76,79)]+[(.12,vib(m,1.2)) for m in (77,81,84)],1.3),.6)
# later additions go last, so everything above keeps its own noise
save('pong',seq([(0,wood(93,.05)),(0,wood(81,.05)*.4)],.07),.5)
save('rim',seq([(0,wood(72,.05)*.7),(.004,env(lp(noise(.05),2200),90)*.4)],.07),.4)
b_=np.zeros(int(.5*R))
for i in range(7):
    a=420+i*70; q=env(sweep(a,a*1.9,.055),38); k=int((.07+i*.034)*R); b_[k:k+len(q)]+=q*(.6-i*.06)
save('sink',seq([(0,env(sweep(520,140,.11,.6),22)),(.02,env(lp(noise(.3),1700),15)*.7),(0,b_*.6)],.5),.85)
save('crack',seq([(0,env(hp(noise(.06),1500),70)),(.0,env(sweep(300,90,.08),35)*.8),(.05,env(hp(noise(.35),4200),10)*.22)],.42),.7)
save('dice',seq([(0,wood(70,.06)),(.05,wood(66,.06)*.8),(.11,wood(73,.05)*.7),(.19,wood(68,.05)*.5)],.27),.6)
save('drum',seq([(i*.045,env(lp(noise(.06),2600),60)*(.25+.75*i/22)) for i in range(23)]+[(1.05,env(hp(noise(.5),3500),9)*.5),(1.05,env(sweep(160,60,.2),18))],1.6),.6)
save('gulp',seq([(i*.15,fade(env(sweep(190,330,.09),18))*(1-.12*i)) for i in range(3)],.5),.7)
save('fizz',fade(hp(noise(.7),4500)*np.exp(-T(.7)*5)*(1+.5*np.sin(2*np.pi*31*T(.7)))),.3)
save('register',seq([(0,wood(62,.08)),(.06,wood(69,.06)),(.12,vib(96,.9)),(.12,vib(91,.9)*.6),(.3,env(lp(noise(.12),1200),30)*.6)],1.1),.65)
# ---------- tunes ----------
def mix(n,bpm,bars,parts,verb=.22,peak=.8):
    b=60/bpm; L=int(bars*4*b*R); tail=int(2.5*R); st=np.zeros((L+tail,2))
    for at,s,pan,v in parts:
        i=int(at*b*R); j=min(i+len(s),L+tail); s=s[:j-i]*v
        st[i:j,0]+=s*(1-max(0,pan)); st[i:j,1]+=s*(1+min(0,pan))
    # a small room
    for c in range(2):
        r=np.random.default_rng(30+c).standard_normal(int(1.1*R))*np.exp(-T(1.1)*5.5); r=hp(lp(r,3600),250); r/=np.sqrt((r**2).sum())
        m=1<<int(np.ceil(np.log2(L+tail+len(r)))); w=np.fft.irfft(np.fft.rfft(st[:,c],m)*np.fft.rfft(r,m),m)[:L+tail]; st[:,c]+=verb*w
    st[:tail]+=st[L:L+tail]      # what rings past the end wraps round, so the loop has no seam
    st=st[:L]; st=np.tanh(st/np.abs(st).max()*1.5)
    save(n,st,peak,True)
def sw(x): # swing the off-beat
    i=np.floor(x); r=x-i; return i+(r*1.32 if r<=.5 else .66+(r-.5)*.68)
CH={'C':(48,[64,67,71,74]),'A7':(45,[61,67,70,76]),'Dm':(50,[60,65,69,76]),'G7':(43,[59,65,69,76]),'Em':(52,[62,67,71,74]),'F':(53,[60,64,69,72]),'Fm':(53,[60,62,68,74]),'D7':(50,[60,66,69,76]),
 'Am':(45,[60,64,67,71]),'G':(43,[59,62,66,69]),'F#':(42,[60,64,69,76]),'B7':(47,[57,63,66,72]),'E7':(40,[56,62,67,71]),'D':(50,[62,66,69,74]),'CC':(48,[60,64,67,72])}
def kit(bars,style,parts,b):
    ride=fade(env(hp(noise(.28),6500),13)); soft=fade(env(hp(lp(noise(.2),7000),1500),22)); snap=fade(env(hp(lp(noise(.07),4200),1100),60)); kick=env(sweep(120,48,.2),16); rim=wood(76,.06)
    for q in range(bars*4):
        if style=='swing':
            parts.append((q,ride,.35,.11)); 
            if q%2: parts.append((sw(q+.5),ride,.35,.07)); parts.append((q,snap,-.3,.5))
            else: parts.append((q,kick,0,.38))
        elif style=='bossa':
            for e in (0,.5): parts.append((q+e,soft,.3,.09 if e else .14))
            if q%4 in (0,2): parts.append((q,kick,0,.34)); parts.append((q+1.5,kick,0,.22))
        else:
            for e in (0,.5): parts.append((q+e,ride,.35,.1 if e else .06))
            parts.append((q,kick,0,.45 if q%2==0 else .0))
            if q%2: parts.append((q,snap,-.1,.8)); parts.append((q,soft,-.1,.35))
            if q%8==7: parts.append((q+.5,snap,-.1,.5))
    if style=='bossa':
        for bar in range(bars):
            for e in ([0,1.5,3] if bar%2==0 else [1,2.5]): parts.append((bar*4+e,rim,-.4,.2))
# Theme: a finger-snapping lounge tune, 32 bars, A A B A
A=['C','A7','Dm','G7','Em','A7',('Dm','G7'),'C']; B=['F','Fm','C','A7','D7','D7','Dm','G7']
mA=[[(0,76,.5),(.5,79,.5),(1,76,1),(2.5,72,1)],[(0,73,.5),(.5,76,.5),(1,73,1),(2.5,69,1)],[(0,74,.5),(.5,77,.5),(1,74,1),(2.5,69,.5),(3,72,1)],[(0,71,1.5),(2,67,.5),(2.5,69,.5),(3,71,1)],
 [(0,79,.5),(.5,83,.5),(1,79,1),(2.5,76,1)],[(0,76,.5),(.5,79,.5),(1,76,1),(2.5,73,1)],[(0,74,.5),(.5,77,.5),(1,81,1),(2,79,.5),(2.5,77,.5),(3,74,1)],[(0,72,2),(3,67,.5),(3.5,69,.5)]]
mB=[[(0,81,1.5),(1.5,79,.5),(2,77,1),(3,76,1)],[(0,80,1.5),(1.5,77,.5),(2,74,2)],[(0,79,1.5),(1.5,76,.5),(2,74,1),(3,72,1)],[(0,73,1),(1,76,1),(2,79,2)],[(0,78,1.5),(1.5,76,.5),(2,74,1),(3,69,1)],[(0,72,.5),(.5,74,.5),(1,78,1),(2.5,81,1.5)],[(0,77,1),(1,74,1),(2,72,1),(3,69,1)],[(0,71,1),(1,74,1),(2,77,1),(3,79,1)]]
def theme():
    bpm=126; s=60/bpm; P=[]; kit(32,'swing',P,s)
    for k,(ch,me) in enumerate([(A,mA),(A,mA),(B,mB),(A,mA)]):
        for i in range(8):
            at=(k*8+i)*4; c=ch[i]; cs=c if isinstance(c,tuple) else (c,c)
            r0,v0=CH[cs[0]]; r1,v1=CH[cs[1]]
            nx=ch[(i+1)%8]; nr=CH[nx[0] if isinstance(nx,tuple) else nx][0]
            walk=[r0,r0+7 if cs[0]==cs[1] else r0+4,r1 if cs[0]!=cs[1] else r0+9,nr+(1 if nr<r1 else -1)]
            for q,m in enumerate(walk): P.append((at+q,bass(m-12 if m>47 else m,.42),0,.5))
            for e,v in ((sw(.5),v0),(sw(2.5),v1)): P.append((at+e,organ([m for m in v],.13),-.45,.03))
            for e,m,d in me[i]:
                if k==2: P.append((at+sw(e),pluck(m-12,max(.5,d*s*1.6),1,.62,m)*(1+.35*np.sin(2*np.pi*6*T(max(.5,d*s*1.6))[:len(pluck(m-12,max(.5,d*s*1.6),1,.62,m))])),.2,.55))
                else:
                    P.append((at+sw(e),vib(m,max(.55,d*s*1.9)),.15,.34))
                    if k==3: P.append((at+sw(e),pluck(m-12,max(.45,d*s*1.3),1,.6,m),-.35,.26))
    mix('theme',bpm,32,P)
def board():
    bpm=112; s=60/bpm; P=[]; kit(16,'bossa',P,s)
    ch=['Am','D7','G','CC','F#','B7','Em','E7']*2
    me=[[(0,72,1.5),(1.5,71,.5),(2,67,2)],[(1,66,1),(2,69,2)],[(0,71,1.5),(1.5,69,.5),(2,66,2)],[(1,64,1),(2,67,2)],[(0,69,1.5),(1.5,67,.5),(2,64,2)],[(1,63,1),(2,66,1),(3,71,1)],[(0,67,3)],[(2,68,.5),(2.5,71,.5),(3,74,1)],
        [(0,76,1.5),(1.5,74,.5),(2,72,2)],[(1,69,.5),(1.5,72,.5),(2,74,2)],[(0,74,1.5),(1.5,71,.5),(2,69,2)],[(1,67,.5),(1.5,71,.5),(2,72,2)],[(0,72,1),(1,69,1),(2,64,2)],[(0,66,1),(1,69,1),(2,71,2)],[(0,67,2),(2,64,2)],[(2,71,.5),(2.5,74,.5),(3,76,1)]]
    for i in range(16):
        at=i*4; r,v=CH[ch[i]]; r=r-12 if r>47 else r
        for e,m,d in ((0,r,1.4),(1.5,r+7,.5),(2,r+7,1.4),(3.5,r,.5)): P.append((at+e,bass(m,d*s*1.1),0,.46))
        for e in ((0,1,2.5) if i%2==0 else (.5,2,3)):
            for k,m in enumerate(v): P.append((at+e+k*.02,pluck(m,.5,1,.45,m+i),-.35,.16))
        for e,m,d in me[i]: P.append((at+e,vib(m,max(.7,d*s*1.6)),.3,.27))
    mix('board',bpm,16,P)
def party():
    bpm=150; s=60/bpm; P=[]; kit(32,'surf',P,s)
    ch=['Em','Em','C','D','Em','G','Am','B7']*4
    rif=[[(0,64),(.5,64),(1,67),(1.5,64),(2,71),(2.5,69),(3,67),(3.5,64)],[(0,64),(.5,64),(1,67),(1.5,64),(2,62),(2.5,59),(3,62),(3.5,63)]]
    hook=[[(0,71,1),(1,76,1),(2,74,.5),(2.5,71,1.5)],[(0,71,1),(1,76,1),(2,79,2)],[(0,72,1),(1,76,1),(2,79,.5),(2.5,76,1.5)],[(0,74,1),(1,78,1),(2,81,2)],[(0,79,1),(1,76,1),(2,74,.5),(2.5,71,1.5)],[(0,74,1),(1,71,1),(2,67,2)],[(0,69,1),(1,72,1),(2,76,1),(3,72,1)],[(0,71,1),(1,75,1),(2,78,1),(3,81,1)]]
    for i in range(32):
        at=i*4; r,v=CH[ch[i]]; r=r-12 if r>47 else r
        for q in range(8): P.append((at+q/2,bass(r+(12 if q%4==3 else 7 if q%4==2 else 0),.19),0,.42))
        if i//8 in (0,2):
            if ch[i]=='Em':
                for e,m in rif[i%2]: P.append((at+e,pluck(m-12,.26,1,.66,m+int(e*2)),.25,.42))
            else:
                for q in range(8): P.append((at+q/2,pluck(v[q%len(v)]-12,.26,1,.62,q),.25,.36))
        else:
            for e,m,d in hook[i%8]:
                for z in range(int(d*4)): P.append((at+e+z/4,pluck(m-12,.2,1,.66,m+z),.25,.34))   # tremolo picking
                P.append((at+e,organ([m],d*s*.95),-.2,.05))
        for e in (.5,1.5,2.5,3.5): P.append((at+e,organ(v,.09),-.45,.028))
    mix('party',bpm,32,P,.2)
which=sys.argv[2:] or ['theme','board','party']
for k in which:
    if k!='none': globals()[k]()
