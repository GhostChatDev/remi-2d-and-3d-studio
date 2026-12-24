/* A game as a link. Everything that was chosen lies in the address itself, behind #game=, and nowhere else: no server ever sees it.
     pack(game)     promise of that text: 1 and the game squeezed (deflate), or 0 and the game as it is, both as base64 with - and _;
                    in front of the game four bytes that only fit to it, so that a link with a letter lost or changed is noticed
     unpack(text)   promise of a game, whole and clean; or an Error whose message can be said as it is
     home()         the address of this page, if others can open it; in our apps the one of the website, if the build knew it (REMI_HOME); else ''
   Of the way to the light nothing goes along: whoever opens the game looks for it anew. */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports, choices = node ? require('./choices.js') : Remi.choices, crc = (node ? require('./zip.js') : Remi.zip).crc;
  var MOST = 200000, TORN = 'That link is torn. Ask for it once more.', LONG = 'That link is far too long for one of my games.';
  var fail = function (words) { return Promise.reject(new Error(words)); };

  /** Bytes through a stream of the browser; more than `most` of them are not even looked at. */
  function through(stream, bytes, most) {
    var reader = new Blob([bytes]).stream().pipeThrough(stream).getReader(), parts = [], n = 0;
    return reader.read().then(function step(r) {
      if (r.done) { var out = new Uint8Array(n), at = 0; parts.forEach(function (p) { out.set(p, at); at += p.length; }); return out; }
      n += r.value.length;
      if (most && n > most) { reader.cancel().catch(function () {}); throw new Error(LONG); }
      parts.push(r.value); return reader.read().then(step);
    });
  }

  /** The sum of the whole game, and behind it the game, squeezed or not. */
  function text(whole, packed) {
    var sum = crc(whole), bytes = new Uint8Array(packed.length + 4), s = '';
    bytes.set([sum >>> 24, sum >>> 16 & 255, sum >>> 8 & 255, sum & 255]); bytes.set(packed, 4);
     for (var i = 0; i < bytes.length; i += 0x2000) s += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x2000));
    return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  }

  /** Only what is not as in the first game. */
  function pack(game) {
    var first = choices.first(), slim = { remi: game.remi }, bytes;
    Object.keys(game).forEach(function (k) { if (k !== 'way' && k !== 'remi' && JSON.stringify(game[k]) !== JSON.stringify(first[k])) slim[k] = game[k]; });
    bytes = new TextEncoder().encode(JSON.stringify(slim));
    var plain = function () { return '0' + text(bytes, bytes); };
    if (typeof CompressionStream === 'undefined') return Promise.resolve(plain());
    try { return through(new CompressionStream('deflate-raw'), bytes).then(function (b) { return '1' + text(bytes, b); }, plain); } catch (e) { return Promise.resolve(plain()); }
  }

  function unpack(t) {
    var bytes, read = function (b) {
      var words, sum = crc(b); if ([24, 16, 8, 0].some(function (n, i) { return (sum >>> n & 255) !== bytes[i]; })) throw new Error(TORN);
      try { words = new TextDecoder('utf-8', { fatal: true }).decode(b); JSON.parse(words); } catch (e) { throw new Error(TORN); }
      return choices.read(words);
    };
    t = String(t || ''); if (t.length > MOST + 200) return fail(LONG);             // before a pattern looks at it
    t = t.replace(/[^A-Za-z0-9_-]{1,200}$/, '');                          // a full stop or a bracket that the chat took for a part of it
    if (t.length > MOST) return fail(LONG);
    if (!/^[01][A-Za-z0-9_-]+$/.test(t)) return fail(TORN);
    try { bytes = Uint8Array.from(atob(t.slice(1).replace(/-/g, '+').replace(/_/g, '/')), function (c) { return c.charCodeAt(0); }); } catch (e) { return fail(TORN); }
    if (bytes.length < 5) return fail(TORN);
    if (t[0] === '0') return Promise.resolve(bytes.subarray(4)).then(read);
    if (typeof DecompressionStream === 'undefined') return fail('This browser is too old to open a link. Ask for the file instead.');
    return through(new DecompressionStream('deflate-raw'), bytes.subarray(4), MOST).catch(function (e) { throw e.message === LONG ? e : new Error(TORN); }).then(read);
  }

  function home() {
    var framed = root.parent !== root && !(Remi.ghost && Remi.ghost.inside());       // in a frame of somebody else nobody could open it
    return /^https?:$/.test(root.location.protocol) && !framed ? root.location.origin + root.location.pathname : Remi.sizes && Remi.sizes.web || '';
  }

  Remi.link = { pack: pack, unpack: unpack, home: home };
  if (node) module.exports = Remi.link;
})(typeof globalThis !== 'undefined' ? globalThis : this);
