// FOCUS V5 Mockups: #still → Endzustand (PNG-Export), #solo=<id> → nur dieses Phone (393 × 852), replay() → Motion erneut.
(function () {
  const h = location.hash;
  if (h.includes('still')) document.documentElement.classList.add('still');
  const m = h.match(/solo=([\w-]+)/);
  if (m) {
    const p = document.getElementById(m[1]);
    if (p) { document.documentElement.classList.add('solo', 'still'); document.body.innerHTML = ''; document.body.appendChild(p); }
  }
})();
function replay() {
  document.querySelectorAll('.anim').forEach(e => { e.classList.remove('anim'); void e.offsetWidth; e.classList.add('anim'); });
}
