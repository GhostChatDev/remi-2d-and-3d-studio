// The page round the game: the clock, keys, touch, gamepad and the studio panel.
"use strict";
{
  const $ = (i) => document.getElementById(i), root = document.documentElement; cv = $("c"); cx = cv.getContext("2d", { alpha: false });
  const KEEP = "ice-blade-1"; let paused = false, seen = false, quality = 1;
  const limits = { speed: [0.7, 1.6], jump: [0.85, 1.4], health: [1, 12], foes: [0, 2], tough: [0.5, 2.5], boss: [0.25, 2.5] };
  // Whatever is loaded is checked: only what the panel itself could have made comes in.
  const clean = (o) => { const s = { ...DEFAULTS }; if (!o || typeof o !== "object") return s; if (ELEMENTS[o.element]) s.element = o.element; if (HOURS[o.hour]) s.hour = o.hour; if (["snow", "rain", "storm", "clear"].includes(o.weather)) s.weather = o.weather; for (const k in limits) if (Number.isFinite(o[k])) s[k] = clamp(o[k], ...limits[k]); s.health = Math.round(s.health); if (Array.isArray(o.rooms)) { let boss = false; const r = o.rooms.filter((x) => typeof x === "string" && Object.hasOwn(ROOMS, x)).slice(0, 14).filter((x) => x !== "boss" || (!boss && (boss = true))); if (r.length) s.rooms = boss ? [...r.filter((x) => x !== "boss"), "boss"] : r; } return s; };
  try { G.set = clean(JSON.parse(localStorage.getItem(KEEP))); } catch { G.set = clean(null); }
  const keep = () => { try { localStorage.setItem(KEEP, JSON.stringify(G.set)); } catch { /* private window: it just isn't kept */ } };

  // size
  function size() { const r = $("stage").getBoundingClientRect(); if (r.height < 10) return; VW = Math.round(clamp((VH * r.width) / r.height, 560, 1400)); const px = Math.min(1.6, (r.height * Math.min(devicePixelRatio || 1, 2.5)) / VH) * quality; SC = Math.max(0.5, px); cv.width = Math.round(VW * SC); cv.height = Math.round(VH * SC); cache.clear(); if (G.s) camera(true); }
  new ResizeObserver(size).observe($("stage"));

  const hero = (n) => { const name = typeof n === "string" && n.trim() ? n.trim().slice(0, 24) : "Hero"; $("who").textContent = name; $("element-title").textContent = `${name}'s element`; };

  // The hero is a pack: whoever puts another hero.webp and hero.json here has their hero, name and all.
  Promise.all([fetch("hero.json").then((r) => r.json()), new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = no; i.src = "hero.webp"; })]).then(([d, i]) => { sheetData = d; sheet = i; hero(d.name); }).catch(() => note("The hero's pictures did not load. Is hero.webp next to hero.json? Reload the page."));

  // the clock: always 60 steps a second, whatever the screen does
  let last = 0, left = 0, slow = 0;
  function tick(now) {
    requestAnimationFrame(tick); const dt = Math.min(100, now - last); last = now; pad();
    if (!paused) { left += dt; let n = 0; while (left >= 16.6 && n < 5) { step(); left -= 16.667; n++; for (const e of G.ev) { see(e); hear(e); if (e.id === "won") won(); if (e.id === "boss") play("boss"); if (e.id === "again") play("stage"); } G.ev.length = 0; } if (n === 5) left = 0; if (G.mode === "play") band(); }
    const a = performance.now(); draw(); const took = performance.now() - a;
    slow = slow * 0.97 + (took > 15 || dt > 30 ? 1 : 0) * 0.03; if (slow > 0.6 && quality > 0.55 && seen) { quality -= 0.15; slow = 0; size(); }
  }
  function begin() { wake(); keep(); start(); G.falls = 0; bits = []; marks = []; words = []; ghosts = []; camera(true); paused = false; seen = true; $("over").hidden = true; root.classList.remove("menu"); play("stage"); $("stage").scrollIntoView({ block: "start" }); $("go").blur(); }
  function show(a, b, c) { $("t1").textContent = a; $("t2").textContent = b; $("go").textContent = c; $("over").hidden = false; root.classList.add("menu"); }
  function won() { song = null; const r = rank(), m = Math.floor(r.secs / 60), s = String(Math.floor(r.secs % 60)).padStart(2, "0"); setTimeout(() => { if (G.mode === "won") show(`Rank ${r.r}`, `${m}:${s}, ${G.best} hits in a row, hurt ${G.hurtN} times. ${r.p} of 100 points.`, "Play again"); }, 1500); }
  function hold(on) { if (G.mode !== "play") return; paused = on; if (on) { show("Paused", "Change something below, or go on.", "Go on"); for (const k in G.keys) G.keys[k] = false; } else { $("over").hidden = true; root.classList.remove("menu"); left = 0; wake(); } }
  $("go").onclick = () => (paused && G.mode === "play" ? hold(false) : begin()); $("pause").onclick = () => hold(!paused); $("again").onclick = begin;
  $("mute").onclick = () => { quiet = !quiet; if (out) out.v.gain.value = quiet ? 0 : 0.55; $("wav").setAttribute("d", quiet ? "M17 9l5 6M22 9l-5 6" : "M18 9q2 3 0 6"); $("mute").setAttribute("aria-pressed", !quiet); wake(); };
  $("full").onclick = async () => { try { if (document.fullscreenElement) await document.exitFullscreen(); else { await $("game").requestFullscreen(); try { await screen.orientation.lock("landscape"); } catch { /* not on every phone */ } } } catch { note("This browser does not allow full screen here. Turn your phone sideways."); } };
  addEventListener("blur", () => hold(true)); document.addEventListener("visibilitychange", () => document.hidden && hold(true));

  // keys, touch, gamepad
  const KEYS = { ArrowLeft: "left", KeyA: "left", ArrowRight: "right", KeyD: "right", ArrowUp: "up", KeyW: "up", Space: "jump", KeyZ: "jump", KeyJ: "blade", KeyX: "blade", KeyL: "dash", KeyC: "dash", ShiftLeft: "dash", ShiftRight: "dash", KeyK: "shot", KeyV: "shot" };
  addEventListener("keydown", (e) => { if (/TEXTAREA|INPUT/.test(e.target.tagName)) return; if (e.code === "Escape" || e.code === "KeyP") return hold(!paused); const k = KEYS[e.code]; if (!k || G.mode !== "play" || paused || (e.target.tagName === "BUTTON" && e.code === "Space")) return; if (e.ctrlKey || e.metaKey) return; G.keys[k] = true; e.preventDefault(); });
  addEventListener("keyup", (e) => { const k = KEYS[e.code]; if (k) G.keys[k] = false; });
  if (matchMedia("(pointer: coarse)").matches) root.classList.add("touch"); addEventListener("touchstart", () => root.classList.add("touch"), { once: true, passive: true });
  const fingers = new Map(), pads = [...document.querySelectorAll("#pad b")];
  const press = () => { const on = new Set(fingers.values()); for (const b of pads) { b.classList.toggle("on", on.has(b.dataset.k)); G.keys[b.dataset.k] = on.has(b.dataset.k); } };
  const under = (e) => { let best = null, far = 30; for (const b of pads) { const r = b.getBoundingClientRect(), d = Math.hypot(Math.max(r.left - e.clientX, 0, e.clientX - r.right), Math.max(r.top - e.clientY, 0, e.clientY - r.bottom)); if (d < far) { far = d; best = b; } } return best?.dataset.k; };
  const put1 = (e) => { const k = under(e); if (k) fingers.set(e.pointerId, k); else fingers.delete(e.pointerId); press(); };
  $("pad").addEventListener("pointerdown", (e) => { e.preventDefault(); $("pad").setPointerCapture?.(e.pointerId); if (navigator.vibrate) try { navigator.vibrate(8); } catch { /* no motor */ } put1(e); });
  $("pad").addEventListener("pointermove", (e) => fingers.has(e.pointerId) && put1(e)); for (const n of ["pointerup", "pointercancel", "lostpointercapture"]) $("pad").addEventListener(n, (e) => { if (fingers.delete(e.pointerId)) press(); });
  $("pad").addEventListener("contextmenu", (e) => e.preventDefault());
  let had = {}; function pad() { const g = navigator.getGamepads?.()[0]; if (!g) return; const b = (i) => !!g.buttons[i]?.pressed, now = { left: b(14) || g.axes[0] < -0.4, right: b(15) || g.axes[0] > 0.4, up: b(12) || g.axes[1] < -0.6, jump: b(0), blade: b(2), dash: b(5) || b(1) || b(7), shot: b(3) }; for (const k in now) if (now[k] !== had[k]) { G.keys[k] = now[k]; } if (b(9) && !had.menu) G.mode === "play" ? hold(!paused) : begin(); had = { ...now, menu: b(9) }; }

  // the panel
  const cap = (s) => s[0].toUpperCase() + s.slice(1); let noteT = 0; function note(s) { $("note").textContent = s; clearTimeout(noteT); noteT = setTimeout(() => ($("note").textContent = ""), 6000); }
  const choices = { element: Object.keys(ELEMENTS), hour: ["night", "dusk", "dawn"], weather: ["snow", "rain", "storm", "clear"] };
  for (const k in choices) { $(k).innerHTML = choices[k].map((v) => `<button data-v="${v}">${k === "element" ? `<i style="background:${ELEMENTS[v].c[1]}"></i>` : ""}${v === "storm" ? "Snow storm" : cap(v)}</button>`).join(""); $(k).onclick = (e) => { const b = e.target.closest("button"); if (b) { G.set[k] = b.dataset.v; keep(); fill(); } }; }
  for (const k in limits) $("s-" + k).oninput = (e) => { G.set[k] = +e.target.value; keep(); fill(); if (["health", "foes", "tough", "boss"].includes(k) && G.mode === "play") note("This starts with your next game."); };
  function fill() {
    for (const k in choices) for (const b of $(k).children) b.setAttribute("aria-pressed", b.dataset.v === G.set[k]); $("does").textContent = EL().does;
    for (const k in limits) { const i = $("s-" + k); i.value = G.set[k]; i.nextElementSibling.textContent = k === "health" ? G.set[k] : Math.round(G.set[k] * 100) + "%"; }
    const r = G.set.rooms; $("rooms").innerHTML = r.map((k, i) => `<li><span>${ROOMS[k].name}<small>${ROOMS[k].say}</small></span><button data-i="${i}" data-d="-1" aria-label="Move ${ROOMS[k].name} up" ${i === 0 || k === "boss" ? "disabled" : ""}>↑</button><button data-i="${i}" data-d="1" aria-label="Move ${ROOMS[k].name} down" ${i === r.length - 1 || k === "boss" || r[i + 1] === "boss" ? "disabled" : ""}>↓</button><button data-i="${i}" data-d="0" aria-label="Take ${ROOMS[k].name} out" ${r.length === 1 ? "disabled" : ""}>×</button></li>`).join("");
    $("add").innerHTML = Object.keys(ROOMS).filter((k) => k !== "boss" || !r.includes("boss")).map((k) => `<button data-r="${k}" ${r.length > 13 ? "disabled" : ""}>Add ${ROOMS[k].name.toLowerCase()}</button>`).join("");
  }
  const rooms = (r) => { G.set.rooms = r; G.set = clean(G.set); keep(); fill(); if (G.mode === "play") note("Press Play my version to see it."); };
  $("rooms").onclick = (e) => { const b = e.target.closest("button"); if (!b) return; const r = [...G.set.rooms], i = +b.dataset.i, d = +b.dataset.d; if (d) [r[i], r[i + d]] = [r[i + d], r[i]]; else r.splice(i, 1); rooms(r); };
  $("add").onclick = (e) => { const b = e.target.closest("button"); if (b) rooms([...G.set.rooms, b.dataset.r]); };
  $("reset").onclick = () => { G.set = clean(null); keep(); fill(); note("The first game is back."); };
  $("mix").onclick = () => { const p = (l) => l[Math.floor(Math.random() * l.length)], f = (a, b) => +(a + Math.random() * (b - a)).toFixed(2); G.set = clean({ element: p(choices.element), hour: p(choices.hour), weather: p(choices.weather), speed: f(0.9, 1.35), jump: f(0.95, 1.2), health: 6 + Math.floor(Math.random() * 5), foes: f(0.75, 1.75), tough: f(0.75, 1.5), boss: f(0.75, 1.5), rooms: [...["quay", "canal", "roofs", "pipes", "shaft", "arena"].sort(() => Math.random() - 0.5).slice(0, 5), "boss"] }); keep(); fill(); note("A new game is ready. Press Play my version."); };
  $("copy").onclick = async () => { const t = JSON.stringify(G.set); try { await navigator.clipboard.writeText(t); note("Copied. Send it to a friend who has this page."); } catch { $("code").hidden = false; $("code").value = t; $("code").select(); note("Copy the text in the box."); } };
  $("load").onclick = () => { const b = $("code"); if (b.hidden || !b.value.trim()) { b.hidden = false; b.focus(); return; } try { G.set = clean(JSON.parse(b.value)); keep(); fill(); b.value = ""; b.hidden = true; note("Loaded. Press Play my version."); } catch { note("That text is not a copied game."); } };

  fill(); start(); G.mode = "title"; G.ev.length = 0; root.classList.add("menu"); size(); requestAnimationFrame((t) => { last = t; tick(t); });
}
