// Every sound is made here, by code. No recordings. It wakes at the first tap, as browsers ask.
"use strict";
let ac = null, out = null, noise = null, music = null, quiet = false;
function wake() {
  if (!ac) { const A = window.AudioContext || window.webkitAudioContext; if (!A) return; ac = new A(); out = ac.createDynamicsCompressor(); const v = ac.createGain(); v.gain.value = 0.55; out.connect(v); v.connect(ac.destination); out.v = v; noise = ac.createBuffer(1, ac.sampleRate, ac.sampleRate); const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; music = ac.createGain(); music.gain.value = 0.5; music.connect(out); }
  if (ac.state === "suspended") ac.resume();
}
function tone(f0, f1, t, vol, type = "sine", at = 0, to = out) { if (!ac || quiet) return; const s = ac.currentTime + at, o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(f0, s); o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), s + t); g.gain.setValueAtTime(0.0001, s); g.gain.exponentialRampToValueAtTime(vol, s + 0.006); g.gain.exponentialRampToValueAtTime(0.0001, s + t); o.connect(g); g.connect(to); o.start(s); o.stop(s + t + 0.02); }
function hiss(f0, f1, t, vol, q = 1, at = 0, kind = "bandpass", to = out) { if (!ac || quiet) return; const s = ac.currentTime + at, b = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(); b.buffer = noise; b.loop = true; f.type = kind; f.Q.value = q; f.frequency.setValueAtTime(f0, s); f.frequency.exponentialRampToValueAtTime(f1, s + t); g.gain.setValueAtTime(vol, s); g.gain.exponentialRampToValueAtTime(0.0001, s + t); b.connect(f); f.connect(g); g.connect(to); b.start(s, Math.random()); b.stop(s + t + 0.02); }
const lastAt = {};
function hear(e) {
  if (!ac || quiet) return; const now = ac.currentTime, gap = { freeze: 0.05, crack: 0.09, melt: 0.09, step: 0.1, scrape: 0.1 }[e.id] || 0.02; if (now - (lastAt[e.id] || -1) < gap) return; lastAt[e.id] = now;
  const r = 0.94 + Math.random() * 0.12, big = e.v >= 8, chime = (list, len = 0.5, v = 0.12) => list.forEach((f, i) => { tone(f, f, len, v, "triangle", i * 0.07); tone(f * 2.01, f * 2, len * 0.6, v * 0.4, "sine", i * 0.07); });
  switch (e.id) {
    case "cut": hiss(1500 * r, 5200, 0.13, 0.34, 1.2); break;
    case "great": hiss(500, 4200, 0.3, 0.6, 0.9); tone(160, 60, 0.3, 0.3, "triangle"); break;
    case "hit": tone(big ? 150 : 230 * r, 50, big ? 0.3 : 0.14, big ? 0.7 : 0.42, "triangle"); hiss(3800 * r, 700, 0.1, 0.4, 0.7); [2100, 3150, 4300].forEach((f, i) => tone(f * r, f * 0.97, 0.12 + i * 0.03, 0.05)); break;
    case "clang": [1240, 1870, 2710].forEach((f) => tone(f * r, f * 0.99, 0.3, 0.09, "square")); break;
    case "break": hiss(2400, 200, 0.35, 0.55, 0.6); tone(300, 60, 0.3, 0.35, "square"); chime([880, 1320], 0.3, 0.07); break;
    case "jump": tone(300 * r, 560, 0.12, 0.16, "triangle"); break;
    case "kick": tone(240, 620, 0.12, 0.2, "triangle"); hiss(900, 300, 0.08, 0.3); break;
    case "land": hiss(420, 120, 0.09, 0.32, 0.8); break;
    case "step": hiss(1700 * r, 700, 0.045, 0.10, 1.4); break;
    case "dash": hiss(700, 3200, 0.22, 0.36, 0.8); tone(420, 210, 0.16, 0.10, "sawtooth"); break;
    case "freeze": tone(2300 * r + Math.random() * 900, 3000, 0.10, 0.07); hiss(6000, 3500, 0.07, 0.12, 2); break;
    case "crack": hiss(4200 * r, 2000, 0.04, 0.18, 4); break;
    case "melt": tone(700 * r, 300, 0.09, 0.05); break;
    case "splash": hiss(900, 260, 0.5, 0.6, 0.5); break;
    case "needle": tone(1900, 900, 0.16, 0.16, "triangle"); hiss(5200, 2600, 0.12, 0.2, 2); break;
    case "empty": tone(210, 190, 0.09, 0.12, "square"); break;
    case "shard": hiss(5200, 2600, 0.12, 0.22, 2); break;
    case "hurt": tone(420, 110, 0.26, 0.4, "sawtooth"); hiss(1200, 260, 0.2, 0.4); break;
    case "fall": [392, 330, 262, 196].forEach((f, i) => tone(f, f * 0.98, 0.4, 0.2, "triangle", i * 0.16)); break;
    case "warn": tone(880, 880, 0.07, 0.16, "square"); tone(1174, 1174, 0.09, 0.16, "square", 0.09); break;
    case "sign": tone(520, 1040, 0.22, 0.2, "sawtooth"); break;
    case "snap": hiss(1400, 500, 0.1, 0.4); tone(300, 140, 0.1, 0.2, "square"); break;
    case "dive": tone(1500, 500, 0.35, 0.14, "triangle"); break;
    case "steam": hiss(2600, 900, 0.4, 0.3, 0.6); break;
    case "feather": tone(1300 * r, 1700, 0.08, 0.10, "square"); break;
    case "thrust": hiss(600, 3000, 0.16, 0.5, 0.8); break;
    case "stamp": tone(95, 34, 0.5, 0.9, "sine"); hiss(700, 90, 0.35, 0.6, 0.5); break;
    case "leap": hiss(300, 1400, 0.4, 0.35, 0.6); break;
    case "cry": tone(620, 1250, 0.25, 0.22, "sawtooth"); tone(1250, 480, 0.6, 0.22, "sawtooth", 0.24); break;
    case "boss": case "gate": tone(70, 48, 1.0, 0.6, "sawtooth"); hiss(260, 90, 0.9, 0.4, 0.7); break;
    case "gateopen": tone(60, 40, 1.4, 0.7, "sawtooth"); hiss(800, 200, 1.4, 0.5, 0.4); break;
    case "burst": tone(130, 40, 0.3, 0.5, "square"); hiss(1800, 150, 0.35, 0.5, 0.5); break;
    case "bossdead": tone(200, 28, 1.3, 0.9, "sawtooth"); hiss(3000, 80, 1.2, 0.8, 0.4); break;
    case "ready": chime([1568, 2093], 0.3, 0.09); break;
    case "lamp": chime([659, 880, 1109], 0.6, 0.12); break;
    case "heart": chime([784, 988, 1319], 0.4, 0.11); break;
    case "open": chime([523, 659, 784, 1047], 0.6, 0.13); break;
    case "won": [523, 659, 784, 1047, 1319].forEach((f, i) => { tone(f, f, 0.7, 0.18, "triangle", i * 0.13); tone(f / 2, f / 2, 0.7, 0.12, "square", i * 0.13); }); break;
    case "burn": hiss(1500, 600, 0.12, 0.2); break;
    case "puff": hiss(1400, 300, 0.2, 0.25); break;
  }
}
// The tune: written for this game. Minor key, 148 beats for the stage and 168 for the boss.
const mid = (n) => 440 * 2 ** ((n - 69) / 12);
const TUNE = {
  stage: { bpm: 148, bass: [45, 45, 41, 43, 45, 45, 48, 40], lead: ["76 . 74 72 . 71 72 . 69 . . 72 . 74 . .", "76 . 79 76 . 74 72 . 74 . . . 71 . . .", "77 . 76 74 . 72 74 . 72 . . 69 . 72 . .", "74 . 71 . 74 . 79 . 78 . 74 . 71 . . ."] },
  boss: { bpm: 168, bass: [38, 38, 41, 36, 38, 38, 34, 33], lead: ["74 . . 74 77 . 74 . 81 . 79 77 . 74 . .", "73 . . 73 76 . 73 . 79 . 77 76 . 73 . .", "74 . 77 . 82 . 81 . 79 . 77 . 76 . 77 .", "76 . 73 . 76 . 79 . 81 . . . 69 . . ."] },
};
let songAt = 0, songStep = 0, song = null;
function play(name) { if (song !== name) { song = name; songStep = 0; songAt = 0; } }
function band() {
  if (!ac || quiet || !song || ac.state !== "running") return; const T = TUNE[song], len = 60 / T.bpm / 4; if (songAt < ac.currentTime) songAt = ac.currentTime + 0.05;
  while (songAt < ac.currentTime + 0.18) { const at = songAt - ac.currentTime, i = songStep % 16, bar = Math.floor(songStep / 16), b = T.bass[bar % 8], ld = T.lead[bar % 4].split(" ")[i];
    if (i % 4 === 0) tone(130, 42, 0.13, 0.42, "sine", at, music); if (i % 8 === 4) hiss(2300, 900, 0.13, 0.26, 0.6, at, "bandpass", music); if (i % 2) hiss(8000, 7000, 0.035, 0.09, 1, at, "highpass", music);
    if (i % 2 === 0) tone(mid(b + (i % 8 === 6 ? 12 : 0)), mid(b), len * 1.8, 0.20, "sawtooth", at, music);
    if (i % 2 === 0) tone(mid(b + 24 + [0, 7, 12, 15][(i / 2) % 4]), mid(b + 24 + [0, 7, 12, 15][(i / 2) % 4]), len * 1.5, 0.045, "square", at, music);
    if (ld !== "." && bar % 16 > 1) { const f = mid(+ld); tone(f, f, len * 3, 0.085, "square", at, music); tone(f * 1.005, f * 1.005, len * 3, 0.06, "triangle", at, music); }
    songAt += len; songStep++; }
}
