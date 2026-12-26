/* The arithmetic of the 3D test: how long each picture took (ms) goes in, a plain verdict comes out. No page in here, so node can test it (../tests/measure.test.js). */
(function (root) {
  'use strict';
  // fps: pictures a second at least. wait, share: at most this part of the TIME may go into waits longer than `wait` ms (counting pictures would hide freezes on a
  // quick screen). worst: ms, longer than this never.
  var LIMITS = { good: { fps: 55, wait: 50, share: 0.02, worst: 500 }, 'so-so': { fps: 28, wait: 120, share: 0.05, worst: 1500 } };

  /** gaps: ms between two pictures, of the half minute that counts. */
  function sum(gaps) {
    var all = gaps.reduce(function (a, b) { return a + b; }, 0), n = gaps.length;
    if (!n || !(all > 0)) return null;
    var fps = 1000 * n / all, worst = gaps.reduce(function (a, b) { return Math.max(a, b); }, 0);
    var stuck = function (ms) { return gaps.reduce(function (a, b) { return a + (b > ms ? b : 0); }, 0) / all; };
    var fits = function (l) { return fps >= l.fps && worst <= l.worst && stuck(l.wait) <= l.share; };
    return { fps: fps, worst: worst, stuck: stuck(50), verdict: fits(LIMITS.good) ? 'good' : fits(LIMITS['so-so']) ? 'so-so' : 'too slow',
      held: fps > 28 && fps < 31 && stuck(42) < 0.01 && stuck(25) > 0.9 };                  // evenly 30: the phone itself holds back, mostly to save its battery
  }
  var SAYS = {
    good: 'A small 3D game runs smoothly here.',
    'so-so': 'A small 3D game can be played here, but it is not smooth.',
    'too slow': 'Even a small 3D game is too much here.'
  };
  function seconds(ms) { return (ms / 1000).toFixed(ms < 995 ? 2 : 1); }

  /** What stands on the card. m: from sum(), more: {mb, load, first, start, light, screen, chip, draws, tris} */
  function card(m, more) {
    var word = m.verdict[0].toUpperCase() + m.verdict.slice(1), fine = m.verdict !== 'too slow';
    var lines = ['Pictures a second: ' + Math.round(m.fps) + ' (60 is smooth)', 'Longest wait for one picture: ' + seconds(m.worst) + ' seconds',
      'Loading ' + more.mb.toFixed(1) + ' MB took ' + seconds(more.load) + ' seconds, then ' + seconds(more.first) + ' more to the first picture'];
    if (more.start > 150) lines.push('In its first 3 seconds it stood still once for ' + seconds(more.start) + ' seconds');
    return { verdict: m.verdict, title: !more.light ? word : fine ? word + ', but only the light version' : word + ', even the light version',
      says: SAYS[m.verdict] + (more.light && fine ? ' It has to be painted coarser and without shadows for that.' : ''), lines: lines,
      hint: m.held ? 'It runs at exactly 30. Is the battery saver on? Switch it off and try once more.' : '',
      note: 'This was half a minute. A real game also has sound and more to think about, and a warm phone gets slower.',
      small: [more.light ? 'light version' : 'usual version', more.screen, more.chip, more.draws + ' draw calls', more.tris.toLocaleString('en') + ' triangles'].filter(Boolean).join(' · ') };
  }
  function text(c) { return ['3D test: ' + c.title].concat(c.lines, c.hint || [], c.small).join('\n'); }
  var out = { sum: sum, card: card, text: text, LIMITS: LIMITS };
  if (typeof module === 'object' && module.exports) module.exports = out; else root.Measure = out;
})(typeof globalThis === 'object' ? globalThis : this);
