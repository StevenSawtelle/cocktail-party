class_name Phones extends Node
## Phones as controllers. The game hands out one small web page over the local Wi-Fi, and each phone that opens it
## becomes a controller like any other: devices 100, 101, 102 and so on. Nothing leaves the house, nothing is installed,
## and the door is only open while phones are switched on. The address ends in a secret so a neighbour cannot wander in.
const FIRST := 100
const MOST := 6
var web := TCPServer.new()
var line := TCPServer.new()
var port := 0
var key := ""
var asks := []             ## browsers waiting for the page: [stream, what they have sent, since]
var knocks := []           ## phones still shaking hands: [socket, since]
var all := {}              ## device: {ws, id, down = {}, x, y}. ws is null while a phone is away
signal changed

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS

func on() -> bool: return port > 0

func start() -> bool:
	if on(): return true
	key = ""
	for i in 4: key += "ABCDEFGHJKMNPQRSTUVWXYZ23456789"[randi() % 31]
	for p in range(8124, 8164, 2):
		if web.listen(p) != OK: continue
		if line.listen(p + 1) == OK:
			port = p
			return true
		web.stop()
	return false

func stop() -> void:
	for d in all:
		_let_go(d)
		if all[d].ws: all[d].ws.close()
	all.clear()
	for k in knocks: k[0].close()
	knocks.clear()
	asks.clear()
	web.stop()
	line.stop()
	port = 0
	changed.emit()

## This computer's address on the home network.
static func home() -> String:
	var l := []
	for a in IP.get_local_addresses():
		if a.begins_with("192.168."): l.push_front(a)
		elif a.begins_with("10.") or a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32): l.append(a)
	return l[0] if l else ""

func address() -> String: return "http://%s:%d/%s" % [home(), port, key]

func here() -> Array: return all.keys().filter(func(d): return all[d].ws != null)

## What a phone should show right now: only the buttons that do something, each saying what it does.
func _layout() -> String:
	var g = N.game if is_instance_valid(N.game) else null
	if G._pause or not g is Mini: return JSON.stringify({b = [[0, ""], [2, ""], [1, ""], [3, ""]]})
	var m: Mini = g
	if m.phase in ["done", "press"]: return JSON.stringify({b = [[0, Words.t("Next")]]})
	var l := []
	for k in m.controls():
		var i := "ABXY".find(k[1])
		if i >= 0 and not l.any(func(q): return q[0] == i): l.append([i, Words.t(k[2])])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var o := {b = l, s = m is Plat, n = Words.t("Just the stick")}
	if m.phase == "teach":
		if m.demo_: o.b = [[0, Words.t("Try it")]]
		if m.can_choose():
			o.p = Words.t("Players")
			if m.sides_.open: o.b = [[0, Words.t("Done")], [2, Words.t("Shuffle")]]
		o.r = Words.t("Ready")
	return JSON.stringify(o)

func _process(_dt: float) -> void:
	if not on(): return
	if Engine.get_process_frames() % 4 == 0 and all:
		var want := _layout()
		for d in all: if all[d].ws and all[d].get("lay", "") != want:
			all[d].lay = want
			_send(d, "pad " + want)
	var now := Time.get_ticks_msec()
	while web.is_connection_available() and asks.size() < 16: asks.append([web.take_connection(), "", now])
	for a in asks.duplicate():
		var s: StreamPeerTCP = a[0]
		s.poll()
		var n := s.get_available_bytes()
		if n > 0: a[1] += s.get_utf8_string(mini(n, 4096))
		var done_: bool = "\r\n\r\n" in a[1]
		if done_: _answer(s, a[1])
		if done_ or now - a[2] > 4000 or a[1].length() > 8192 or s.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			asks.erase(a)
	while line.is_connection_available() and knocks.size() < 8:
		var w := WebSocketPeer.new()
		w.inbound_buffer_size = 4096
		w.max_queued_packets = 256
		if w.accept_stream(line.take_connection()) == OK: knocks.append([w, now])
	for k in knocks.duplicate():
		k[0].poll()
		var st: int = k[0].get_ready_state()
		if st == WebSocketPeer.STATE_OPEN:
			knocks.erase(k)
			_welcome(k[0])
		elif st == WebSocketPeer.STATE_CLOSED or now - k[1] > 5000: knocks.erase(k)
	for d in all:
		var p: Dictionary = all[d]
		if not p.ws: continue
		p.ws.poll()
		while p.ws.get_available_packet_count(): _heard(d, p.ws.get_packet())
		if p.ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			p.ws = null
			_let_go(d)
			G.note("A phone has gone. Open the page again to carry on")
			changed.emit()

func _answer(s: StreamPeerTCP, q: String) -> void:
	var path := q.get_slice(" ", 1).get_slice("?", 0)
	var ok := q.begins_with("GET ") and path == "/" + key
	var body := (PAGE.replace("PORT", str(port + 1)).replace("KEY", key) if ok else "<h1>That code has expired</h1><p>Scan the one on the screen now.</p>").to_utf8_buffer()
	s.put_data(("HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % ["200 OK" if ok else "404 Not Found", body.size()]).to_ascii_buffer())
	s.put_data(body)

## A phone at the door: /KEY/its own number. One that has been here before gets its old seat back.
func _welcome(w: WebSocketPeer) -> void:
	var bits := w.get_requested_url().split("/")
	var id := bits[-1].left(16) if bits.size() > 2 else ""
	if id == "" or bits[-2] != key:
		w.close(4001, "code")
		return
	var d := -1
	for q in all: if all[q].id == id: d = q
	if d < 0:
		for q in range(FIRST, FIRST + MOST):
			if not all.has(q):
				d = q
				break
	if d < 0:
		w.close(4002, "full")
		return
	if all.has(d) and all[d].ws: all[d].ws.close()
	all[d] = {ws = w, id = id, down = {}, x = 0.0, y = 0.0}
	w.set_no_delay(true)
	G.sfx("join")
	tell(d)
	changed.emit()

## b is a button, 1 or 0 for down or up; s is the stick.
func _heard(d: int, raw: PackedByteArray) -> void:
	if raw.size() > 64: return
	var m := raw.get_string_from_ascii().split(" ")
	if m[0] == "b" and m.size() == 3 and int(m[1]) in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_BACK, JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER]: _button(d, int(m[1]), m[2] == "1")
	elif m[0] == "s" and m.size() == 3: _stick(d, clampf(float(m[1]), -1, 1), clampf(float(m[2]), -1, 1))

func _button(d: int, b: int, on_: bool) -> void:
	if all[d].down.get(b, false) == on_: return
	all[d].down[b] = on_
	var e := InputEventJoypadButton.new()
	e.device = d
	e.button_index = b
	e.pressed = on_
	e.pressure = 1.0 if on_ else 0.0
	Input.parse_input_event(e)

func _stick(d: int, x: float, y: float) -> void:
	for q in [[JOY_AXIS_LEFT_X, "x", x], [JOY_AXIS_LEFT_Y, "y", y]]:
		if all[d][q[1]] == q[2]: continue
		all[d][q[1]] = q[2]
		var e := InputEventJoypadMotion.new()
		e.device = d
		e.axis = q[0]
		e.axis_value = q[2]
		Input.parse_input_event(e)

func _let_go(d: int) -> void:
	for b in all[d].down: if all[d].down[b]: _button(d, b, false)
	_stick(d, 0, 0)

## Tell a phone whose it is, so it can wear their colour.
func tell(d: int) -> void:
	if not all.has(d) or not all[d].ws: return
	var s := "Phone %d" % (d - FIRST + 1)
	var c := "ffb81c"
	if G.duo: for p in G.players:
		if p.human and G.hands[p.hand] == "pad%d" % d:
			s = p.name
			c = G.colour(p).to_html(false)
	_send(d, "who %s %s" % [c, s])

## Put something else on a phone's label for now.
func say(d: int, s: String, c := "ffb81c") -> void: if all.has(d) and all[d].ws: _send(d, "who %s %s" % [c, Words.t(s)])

func _send(d: int, s: String) -> void: if all[d].ws.get_ready_state() == WebSocketPeer.STATE_OPEN: all[d].ws.send_text(s)

func tell_all() -> void: for d in all: tell(d)

func buzz(d: int, ms: int) -> void: if all.has(d) and all[d].ws: _send(d, "buzz %d" % ms)

## The page itself. Left thumb: a stick, wherever it lands. Right thumb: whatever this game uses, as big as will fit.
const PAGE := """<!DOCTYPE html><html lang=en><head><meta charset=utf-8><title>Cocktail Party controller</title>
<meta name=viewport content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover"><meta name=apple-mobile-web-app-capable content=yes>
<style>
*{box-sizing:border-box;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent;touch-action:none}
html,body{margin:0;height:100%;overflow:hidden;background:#0b4a58;color:#120e2a;font:800 17px/1.1 -apple-system,Segoe UI,Roboto,sans-serif}
#p{position:fixed;inset:0;--c:#ffb81c}
#top{position:absolute;left:50%;top:calc(12px + env(safe-area-inset-top));transform:translateX(-50%);display:flex;gap:10px;align-items:center;z-index:2}
#who{background:var(--c);border:4px solid #120e2a;padding:9px 18px;clip-path:polygon(0 8%,60% 0,100% 6%,98% 92%,42% 100%,2% 94%);max-width:44vw;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.s{background:#fff0d0;border:4px solid #120e2a;border-radius:10px;padding:10px 12px;font-size:14px;white-space:nowrap;flex:none}
#l{position:absolute;left:0;top:0;bottom:0;width:50%}
#ring,#nub{position:absolute;border-radius:50%;border:5px solid #120e2a;transform:translate(-50%,-50%);pointer-events:none}
#ring{width:170px;height:170px;background:#0f8f89}#nub{width:82px;height:82px;background:var(--c)}
#r{position:absolute;right:0;bottom:0;width:50%;top:calc(66px + env(safe-area-inset-top))}
.b{position:absolute;border:5px solid #120e2a;border-radius:26px;display:grid;place-content:center;justify-items:center;text-align:center;gap:6px;padding:6px;font-size:16px;box-shadow:inset 0 -10px 0 #0003;pointer-events:none}
.b b{font-size:42px;line-height:1}.b.on,.s.on{filter:brightness(1.3);box-shadow:inset 0 0 0 7px #fff0d0}.b.on b{transform:scale(1.25)}
.b.low{grid-auto-flow:column;align-items:center;gap:14px;font-size:20px}.b.low b{font-size:32px}
.b0{background:#4fae3c}.b1{background:#e23b2e}.b2{background:#4f97e6}.b3{background:#f2b21b}
#none{position:absolute;inset:0;display:none;place-content:center;color:#fff0d0;font-size:18px;opacity:.8;text-align:center;padding:12px}
#tick{position:absolute;left:-99px;top:-99px;opacity:0}
#cross{position:absolute;width:min(196px,46vw);height:min(196px,46vw);transform:translate(-50%,-50%);display:none;pointer-events:none}
#cross svg{width:100%;height:100%;overflow:visible}#cross .a{fill:#0f8f89}#cross .a.on{fill:#ffb81c}
.dp #ring,.dp #nub{display:none}.dp #cross{display:block}
#gone{position:absolute;inset:0;background:#120e2ae8;color:#fff0d0;display:none;place-items:center;text-align:center;font-size:24px;padding:30px;z-index:9}
@media (max-width:420px){#ring{width:140px;height:140px}#nub{width:70px;height:70px}}
@media (orientation:portrait){#r{top:46%}}
</style></head><body><div id=p><div id=top><div class=s data-b=4>Skip</div><div id=who>Joining</div><div class=s data-b=6>Menu</div><div class=s id=who2 data-b=9 style=display:none></div><div class=s id=kind>D-pad</div></div>
<div id=l><div id=ring></div><div id=nub></div><div id=cross><svg viewBox="-100 -100 200 200"><path d="M-34-98h68v64h64v68h-64v64h-68v-64h-64v-68h64z" fill="#0f8f89" stroke="#120e2a" stroke-width="10" stroke-linejoin="round"/><g><path class=a d="M-29-93h58v59h-58z"/><path class=a d="M34-29h59v58h-59z"/><path class=a d="M-29 34h58v59h-58z"/><path class=a d="M-93-29h59v58h-59z"/></g><g fill="#fff0d0" stroke="#120e2a" stroke-width="5" stroke-linejoin="round"><path d="M0-84l17 24h-34z"/><path d="M84 0l-24 17v-34z"/><path d="M0 84l-17-24h34z"/><path d="M-84 0l24-17v34z"/></g></svg></div></div>
<div id=r></div><label id=tick><input type=checkbox switch></label><div id=gone></div></div>
<script>
const $=i=>document.getElementById(i),L=$('l'),R=$('ring'),K=$('nub');let ws,tries=0,home=()=>innerHeight>innerWidth?[L.clientWidth*.5,L.clientHeight-370]:[L.clientWidth*.48,L.clientHeight-130],c=home(),id=null,last='';
let me;try{me=sessionStorage.me||(sessionStorage.me=Math.random().toString(36).slice(2,12))}catch(e){me=Math.random().toString(36).slice(2,12)}
/* a tap you can feel: vibration on Android, the little click of a switch on iPhones that allow it */
const feel=n=>{if(navigator.vibrate)navigator.vibrate(n);else try{$('tick').click()}catch(e){}};
let side=false,way=0;
const say=s=>{if(ws&&ws.readyState==1)ws.send(s)};
const put=(x,y)=>{K.style.left=c[0]+x+'px';K.style.top=c[1]+y+'px';for(const q of [R,$('cross')]){q.style.left=c[0]+'px';q.style.top=c[1]+'px'}};
let dp=false;try{dp=localStorage.dp=='1'}catch(e){}
const kind=()=>{L.classList.toggle('dp',dp);$('kind').textContent=dp?'Stick':'D-pad';c=home();put(0,0)};
/* however far the page has been zoomed, keep the controller exactly as big as the screen */
const V=window.visualViewport,P=$('p');const at=t=>V?[(t.clientX-V.offsetLeft)*V.scale,(t.clientY-V.offsetTop)*V.scale]:[t.clientX,t.clientY];
const fit=()=>{if(V&&V.scale>1.01){P.style.cssText='--c:'+P.style.getPropertyValue('--c')+';inset:auto;left:0;top:0;width:'+V.width*V.scale+'px;height:'+V.height*V.scale+'px;transform-origin:0 0;transform:translate('+V.offsetLeft+'px,'+V.offsetTop+'px) scale('+1/V.scale+')'}else P.style.cssText='--c:'+P.style.getPropertyValue('--c')};
const pad=(x,y)=>{let a=0,b=0;if(Math.hypot(x,y)>16){const k=Math.round(Math.atan2(y,x)/(Math.PI/4));a=Math.round(Math.cos(k*Math.PI/4));b=Math.round(Math.sin(k*Math.PI/4))}
document.querySelectorAll('#cross .a').forEach((q,i)=>q.classList.toggle('on',[b<0,a>0,b>0,a<0][i]));const s='s '+a+' '+b;if(s!=last){last=s;say(s);if(a||b)feel(10)}};
const stick=(x,y)=>{if(dp)return pad(x,y);const m=Math.hypot(x,y),r=R.clientWidth*(side?.2:.36);
/* go past the edge and the stick comes with you, so turning back always works at once */
if(m>r){const k=1-r/m;c=[c[0]+x*k,c[1]+y*k];x-=x*k;y-=y*k}put(x,y);let a=x/r,b=y/r;if(Math.hypot(a,b)<.16)a=b=0;
/* running games: left, right or stop, and down only when you mean it */
if(side){a=Math.abs(a)>.34?Math.sign(a):0;b=Math.abs(b)>.72?Math.sign(b):0}
const w=Math.abs(a)>.5?Math.sign(a):0;if(w!=way){way=w;if(w)feel(9)}const s='s '+a.toFixed(2)+' '+b.toFixed(2);if(s!=last){last=s;say(s)}};
L.addEventListener('touchstart',e=>{e.preventDefault();if(id!==null)return;const t=e.changedTouches[0];id=t.identifier;const q=R.clientWidth/2;const[X,Y]=at(t);if(dp){stick(X-c[0],Y-c[1]);return}c=[Math.max(q,X),Math.min(L.clientHeight-q,Math.max(q+60,Y))];stick(0,0)},{passive:false});
L.addEventListener('touchmove',e=>{e.preventDefault();for(const t of e.changedTouches)if(t.identifier===id){const[X,Y]=at(t);stick(X-c[0],Y-c[1])}},{passive:false});
const off=e=>{for(const t of e.changedTouches)if(t.identifier===id){id=null;c=home();stick(0,0)}};L.addEventListener('touchend',off);L.addEventListener('touchcancel',off);
document.querySelectorAll('[data-b]').forEach(b=>{const go=v=>e=>{e.preventDefault();b.classList.toggle('on',!!v);say('b '+b.dataset.b+' '+v);if(v)feel(14)};b.addEventListener('touchstart',go(1),{passive:false});b.addEventListener('touchend',go(0));b.addEventListener('touchcancel',go(0));b.addEventListener('mousedown',go(1));b.addEventListener('mouseup',go(0))});
/* only the buttons this game uses, as big as they can be. Anywhere on the right presses the nearest one, and a thumb can slide across */
const Z=$('r');let B=[],lay={b:[[0,''],[2,''],[1,''],[3,'']]},T={};
const build=()=>{for(const k in T)up(k);Z.innerHTML='';B=[];const W=Z.clientWidth,H=Z.clientHeight,tall=innerHeight>innerWidth,g=9;let l=lay.b.slice(),y=0;
const add=(q,x,y,w,h)=>{const d=document.createElement('div');d.className='b b'+q[0]+(h<100?' low':'');d.style.cssText=`left:${x+g/2}px;top:${y+g/2}px;width:${w-g}px;height:${h-g}px`;const t=document.createElement('b');t.textContent='ABXY'[q[0]];d.append(t);if(q[1]){const n=document.createElement('span');n.textContent=q[1];d.append(n)}Z.append(d);B.push({d,b:q[0],x,y,w,h})};
if(lay.r){const h=Math.max(74,H*.24);add([3,lay.r],0,0,W,h);y=h}
if(!l.length&&!lay.r){const d=document.createElement('div');d.id='none';d.style.display='grid';d.textContent=lay.n||'';Z.append(d);return}
const h=H-y,o=l.slice(1);if(!l.length)return;if(!o.length)add(l[0],0,y,W,h);else if(tall){const k=h*.42;o.forEach((q,i)=>add(q,W/o.length*i,y,W/o.length,k));add(l[0],0,y+k,W,h-k)}else{const k=W*.42;o.forEach((q,i)=>add(q,0,y+h/o.length*i,k,h/o.length));add(l[0],k,y,W-k,h)}};
const find=t=>{const f=Z.getBoundingClientRect(),[X,Y]=at(t),k=V?V.scale:1,x=X-Z.offsetLeft,y=Y-Z.offsetTop;let m=1e9,n=null;for(const q of B){const d=Math.hypot(Math.max(q.x-x,0,x-q.x-q.w),Math.max(q.y-y,0,y-q.y-q.h));if(d<m){m=d;n=q}}return n};
const down=(i,q)=>{T[i]=q;q.d.classList.add('on');say('b '+q.b+' 1');feel(16)};
const up=i=>{const q=T[i];delete T[i];if(q&&!Object.values(T).includes(q)){q.d.classList.remove('on');say('b '+q.b+' 0')}};
Z.addEventListener('touchstart',e=>{e.preventDefault();for(const t of e.changedTouches){const q=find(t);if(q)down(t.identifier,q)}},{passive:false});
Z.addEventListener('touchmove',e=>{e.preventDefault();for(const t of e.changedTouches){const o=T[t.identifier],q=find(t);if(!o||!q||q==o)continue;const[X,Y]=at(t),x=X-Z.offsetLeft,y=Y-Z.offsetTop;
/* a little past the line, so a resting thumb does not flicker between two */
if(Math.hypot(Math.max(o.x-x,0,x-o.x-o.w),Math.max(o.y-y,0,y-o.y-o.h))>14){up(t.identifier);down(t.identifier,q)}}},{passive:false});
const lift=e=>{for(const t of e.changedTouches)up(t.identifier)};Z.addEventListener('touchend',lift);Z.addEventListener('touchcancel',lift);
Z.addEventListener('mousedown',e=>{const q=find(e);if(q)down('m',q)});addEventListener('mouseup',()=>up('m'));
const gone=s=>{$('gone').style.display=s?'grid':'none';$('gone').textContent=s||''};
function join(){ws=new WebSocket('ws://'+location.hostname+':PORT/KEY/'+me);ws.onopen=()=>{tries=0;gone('');last=''};
ws.onmessage=e=>{if(e.data.startsWith('pad ')){lay=JSON.parse(e.data.slice(4));side=!!lay.s;$('who2').textContent=lay.p||'';$('who2').style.display=lay.p?'':'none';$('kind').style.display=lay.p?'none':'';build();return}const m=e.data.split(' ');if(m[0]=='who'){$('p').style.setProperty('--c','#'+m[1]);$('who').textContent=m.slice(2).join(' ')}else if(m[0]=='buzz')feel(+m[1])};
ws.onclose=e=>{if(e.code==4002)return gone('Every seat is taken');if(e.code==4001)return gone('Scan the code on the screen again');gone(tries<1?'':'Finding the party again');if(tries++<40)setTimeout(join,900);else gone('Scan the code on the screen again')}}
$('kind').addEventListener('touchstart',e=>{e.preventDefault();dp=!dp;try{localStorage.dp=dp?'1':'0'}catch(e){}stick(0,0);kind()},{passive:false});$('kind').addEventListener('click',()=>{dp=!dp;kind()});
/* no double tap, no pinch */
for(const n of ['touchstart','touchmove','touchend','gesturestart','gesturechange','gestureend','dblclick'])document.addEventListener(n,e=>{if(e.cancelable)e.preventDefault()},{passive:false});
if(V){V.addEventListener('resize',fit);V.addEventListener('scroll',fit)}
addEventListener('resize',()=>{fit();c=home();put(0,0);build()});document.addEventListener('contextmenu',e=>e.preventDefault());document.addEventListener('visibilitychange',()=>{if(!document.hidden&&ws.readyState>1){tries=0;join()}});fit();kind();build();join();
</script></body></html>"""

## The page on the big screen with the code to scan.
class Card extends Control:
	var code := []
	var to := ""
	var t := 0.0
	func _ready() -> void:
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mouse_filter = MOUSE_FILTER_STOP
		Btn.back(self, G.close_sheet)
		if G.phones.start():
			to = G.phones.address() if Phones.home() else ""
			if to: code = Qr.make(to)
		Btn.make(self, "Phones off", Vector2(size.x / 2 - 130, size.y - 104), Vector2(260, 52), func(): G.phones.stop(); G.close_sheet(), 1, 27).focus_mode = FOCUS_NONE
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _input(e: InputEvent) -> void:
		if G.notes or e is InputEventMouse: return
		var over: bool = e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("ready") or e.is_action_pressed("ui_accept")
		# somebody trying out the buttons on their phone must not close it
		# so only its Menu button does
		if over and not (e is InputEventJoypadButton and e.device >= FIRST and e.button_index != JOY_BUTTON_START): G.close_sheet()
		if is_inside_tree(): get_viewport().set_input_as_handled()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.INK, .95))
		UI.sign_(self, "Phones as controllers")
		var c := Rect2(size.x / 2 - 470, size.y / 2 - 226, 940, 440)
		UI.cut(self, c, UI.CREAM, 1, 6)
		if code.is_empty():
			UI.text(self, "Join a Wi-Fi network first", c.get_center() - Vector2(0, 16), 44, UI.INK)
			UI.text(self, "The phones and this computer have to be on the same one", c.get_center() + Vector2(0, 34), 22, UI.INK, UI.body())
			return
		var q := 11.0
		var o := c.position + Vector2(62, 52)
		draw_rect(Rect2(o - Vector2(q, q) * 1.5, Vector2.ONE * q * (Qr.N + 3)).grow(5), UI.INK)
		draw_rect(Rect2(o - Vector2(q, q) * 1.5, Vector2.ONE * q * (Qr.N + 3)), Color.WHITE)
		for y in Qr.N: for x in Qr.N: if code[y][x]: draw_rect(Rect2(o + Vector2(x, y) * q, Vector2(q + .3, q + .3)), Color.BLACK)
		var x := c.position.x + 440
		var y := c.position.y + 64
		for i in 3:
			draw_circle(Vector2(x + 16, y), 17, Color("f03a22"), true, -1, true)
			UI.text(self, str(i + 1), Vector2(x + 16, y), 20, UI.CREAM, UI.body())
			UI.text(self, ["Same Wi-Fi as this computer", "Point the phone's camera here", "All in? Tap Menu to start"][i], Vector2(x + 46, y), 23, UI.INK, null, 0)
			y += 48
		UI.text(self, "Or type  " + to.trim_prefix("http://"), Vector2(x, y + 4), 20, Color("8f1030"), UI.body(), 0)
		y += 44
		var l: Array = G.phones.here()
		UI.text(self, "Waiting for the first phone" + ".".repeat(int(t * 2) % 4) if l.is_empty() else "%d phone%s in. Press anything to try it" % [l.size(), "" if l.size() == 1 else "s"], Vector2(x, y + 4), 21, UI.INK, UI.body(), 0)
		y += 32
		for i in Phones.MOST:
			var r := Rect2(x + i * 74, y, 62, 84)
			var d := Phones.FIRST + i
			var up: bool = d in l
			var p: Dictionary = G.phones.all.get(d, {down = {}, x = 0.0, y = 0.0})
			var any: bool = p.down.values().any(func(v): return v)
			draw_style_box(UI._box(UI.INK, 11), r.grow(4))
			draw_style_box(UI._box((Color("ffb81c") if any else Color("0f8f89")) if up else Color("d9c49c"), 8), r)
			if not up: continue
			draw_circle(r.get_center() + Vector2(p.x, p.y) * 15, 12, UI.INK, true, -1, true)
			draw_circle(r.get_center() + Vector2(p.x, p.y) * 15, 8, UI.CREAM, true, -1, true)
		UI.hints(self, [["Esc", "Start", "Done"]])
