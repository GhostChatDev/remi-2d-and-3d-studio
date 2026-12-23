/* A zip file made in the page, without anybody's help. files: [{name, bytes}]; zip(files) gives a Uint8Array (a promise of one). */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, node = typeof module !== 'undefined' && module.exports, TABLE = new Uint32Array(256);
  for (var n = 0; n < 256; n++) { var c = n; for (var k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; TABLE[n] = c >>> 0; }
  function crc(bytes) { var c = 0xffffffff; for (var i = 0; i < bytes.length; i++) c = TABLE[(c ^ bytes[i]) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }

  function squeeze(bytes) {
    if (typeof CompressionStream === 'undefined') return Promise.resolve(null);
    var stream; try { stream = new CompressionStream('deflate-raw'); } catch (e) { return Promise.resolve(null); }
    return new Response(new Blob([bytes]).stream().pipeThrough(stream)).arrayBuffer().then(function (b) { return new Uint8Array(b); });
  }
  function head(size, parts) {
    var out = new Uint8Array(size), view = new DataView(out.buffer), at = 0;
    parts.forEach(function (p) { if (p[0] === 2) view.setUint16(at, p[1], true); else view.setUint32(at, p[1], true); at += p[0]; });
    return out;
  }

  function zip(files, when) {
    var date = when || new Date(), day = ((Math.max(date.getFullYear(), 1980) - 1980) << 9) | ((date.getMonth() + 1) << 5) | date.getDate(), time = (date.getHours() << 11) | (date.getMinutes() << 5) | (date.getSeconds() >> 1);
    var out = [], list = [], at = 0, text = new TextEncoder(), push = function (b) { out.push(b); at += b.length; };
    return files.reduce(function (before, f) {
      return before.then(function () { return squeeze(f.bytes); }).then(function (small) {
        var name = text.encode(f.name), sum = crc(f.bytes), packed = small && small.length < f.bytes.length ? small : f.bytes, how = packed === f.bytes ? 0 : 8, from = at;
        push(head(30, [[4, 0x04034b50], [2, 20], [2, 0x800], [2, how], [2, time], [2, day], [4, sum], [4, packed.length], [4, f.bytes.length], [2, name.length], [2, 0]]));
        push(name); push(packed);
        list.push(head(46, [[4, 0x02014b50], [2, 20], [2, 20], [2, 0x800], [2, how], [2, time], [2, day], [4, sum], [4, packed.length], [4, f.bytes.length], [2, name.length], [2, 0], [2, 0], [2, 0], [2, 0], [4, 0], [4, from]]), name);
      });
    }, Promise.resolve()).then(function () {
      var from = at;
      list.forEach(push);
      push(head(22, [[4, 0x06054b50], [2, 0], [2, 0], [2, files.length], [2, files.length], [4, at - from], [4, from], [2, 0]]));
      var whole = new Uint8Array(at), to = 0;
      out.forEach(function (b) { whole.set(b, to); to += b.length; });
      return whole;
    });
  }

  function base64(bytes) {
    var out = [], step = 0x8000 - 0x8000 % 3;
    for (var i = 0; i < bytes.length; i += step) out.push(btoa(String.fromCharCode.apply(null, bytes.subarray(i, i + step))));
    return out.join('');
  }

  Remi.zip = { zip: zip, crc: crc, base64: base64 };
  if (node) module.exports = Remi.zip;
})(typeof globalThis !== 'undefined' ? globalThis : this);
