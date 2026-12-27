extends Node
## Browser builds only. When the engine stops for good, the page shows a panel that reloads the game instead of a picture that stands still. A refused mouse lock stays quiet.
## It also reports to ErrorReporter once when the engine's memory passes 1,500 of the browser's 2,048 MB, long before it is full.
## The page script is a plain literal: nothing from the game is put into it.

func _ready() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(PAGE_SCRIPT, true)


const PAGE_SCRIPT := """
(function(){
  if (window.__lbGuard) return;
  var g = window.__lbGuard = {heapMb: 0, warned: false, checking: false, shown: false};
  var grow = WebAssembly.Memory.prototype.grow;
  WebAssembly.Memory.prototype.grow = function(n){
    var r = grow.call(this, n);
    g.heapMb = Math.round(this.buffer.byteLength / 1048576);
    if (g.heapMb >= 1500 && !g.warned) {
      g.warned = true;
      setTimeout(function(){ if (window.__lbReport) window.__lbReport('engine_memory_high', 'warning', {heap_mb: g.heapMb, minutes: Math.round(performance.now() / 60000)}); }, 0);
    }
    return r;
  };
  // A browser may refuse the mouse lock (Esc a moment ago, page in the background). The next click asks again, so a refusal is no error.
  var canvas = document.getElementById('canvas');
  var lock = canvas && canvas.requestPointerLock;
  if (lock) canvas.requestPointerLock = function(){
    var asked = lock.apply(canvas, arguments);
    if (asked && asked.catch) asked.catch(function(){});
    return asked;
  };
  function panel(){
    if (g.shown) return;
    g.shown = true;
    try { if (document.exitPointerLock) document.exitPointerLock(); } catch(_){}
    var d = document.createElement('div');
    d.id = 'lb-crash-guard';
    d.setAttribute('role', 'alertdialog');
    d.style.cssText = 'position:fixed;inset:0;z-index:2147483647;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;padding:24px;background:rgba(16,12,8,0.88);color:#f4e6c4;font:20px/1.45 Georgia,serif;text-align:center';
    var t = document.createElement('div');
    t.textContent = 'The game has stopped. Your last checkpoint is saved. Reload, then choose Continue.';
    var b = document.createElement('button');
    b.textContent = 'Reload the game';
    b.style.cssText = 'font:bold 22px Georgia,serif;padding:14px 30px;border:2px solid #d9a441;border-radius:8px;background:#5b3a14;color:#ffe9b8;cursor:pointer';
    b.onclick = function(){ location.reload(); };
    d.appendChild(t); d.appendChild(b);
    (document.fullscreenElement && document.fullscreenElement.tagName !== 'CANVAS' ? document.fullscreenElement : document.body).appendChild(d);
    if (document.fullscreenElement && document.fullscreenElement.tagName === 'CANVAS' && document.exitFullscreen) { try { document.exitFullscreen(); } catch(_){} }
    b.focus();
  }
  // The engine asks for a new frame in every frame. None in two seconds of a visible page means it is gone; an error it survives shows nothing.
  function check(){
    if (g.checking || g.shown) return;
    g.checking = true;
    var asked = 0, raf = window.requestAnimationFrame;
    var counted = function(f){ asked++; return raf.call(window, f); };
    window.requestAnimationFrame = counted;
    var left = 20;
    var wait = setInterval(function(){
      if (document.hidden) return;
      if (asked < 2 && --left > 0) return;
      clearInterval(wait);
      if (window.requestAnimationFrame === counted) window.requestAnimationFrame = raf;
      g.checking = false;
      if (asked < 2) panel();
    }, 100);
  }
  function fatal(e){
    if (e instanceof WebAssembly.RuntimeError || (e && e.name === 'RuntimeError')) check();
  }
  window.addEventListener('error', function(ev){ fatal(ev.error); });
  window.addEventListener('unhandledrejection', function(ev){ fatal(ev.reason); });
})();
"""
