/* Zip files in the page, without anybody's help.
     zip([{name, bytes}])     a promise of a Uint8Array
     list(zip)                what is in one: [{name, raw, how, sum, size}]. Such an entry may go into zip() again as it is, packed
     lay(first, other)        one over the other, as one zip: what stands in other below gone/ is left out of the first (tools/build.js, thin)
     join(zips, changed, top, without)      several as one, in the folder top; changed: name -> bytes, instead of theirs or beside them; without: what is left out. Hundreds of files at once, for nothing is unpacked */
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
      return before.then(function () { return f.raw ? null : squeeze(f.bytes); }).then(function (small) {
        var name = text.encode(f.name), sum = f.raw ? f.sum : crc(f.bytes), packed = f.raw || (small && small.length < f.bytes.length ? small : f.bytes), how = f.raw ? f.how : packed === f.bytes ? 0 : 8, size = f.raw ? f.size : f.bytes.length, from = at;
        push(head(30, [[4, 0x04034b50], [2, 20], [2, 0x800], [2, how], [2, time], [2, day], [4, sum], [4, packed.length], [4, size], [2, name.length], [2, 0]]));
        push(name); push(packed);
        list.push(head(46, [[4, 0x02014b50], [2, 20], [2, 20], [2, 0x800], [2, how], [2, time], [2, day], [4, sum], [4, packed.length], [4, size], [2, name.length], [2, 0], [2, 0], [2, 0], [2, 0], [4, 0], [4, from]]), name);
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

  function list(all) {
    var view = new DataView(all.buffer, all.byteOffset, all.byteLength), end = all.length - 22, out = [], text = new TextDecoder();
    while (end >= 0 && view.getUint32(end, true) !== 0x06054b50) end--;
    if (end < 0) throw new Error('that is no zip');
    for (var i = view.getUint16(end + 10, true), at = view.getUint32(end + 16, true); i > 0; i--) {
      var n = view.getUint16(at + 28, true), from = view.getUint32(at + 42, true), data = from + 30 + view.getUint16(from + 26, true) + view.getUint16(from + 28, true);
      out.push({ name: text.decode(all.subarray(at + 46, at + 46 + n)), raw: all.subarray(data, data + view.getUint32(at + 20, true)), how: view.getUint16(at + 10, true), sum: view.getUint32(at + 16, true), size: view.getUint32(at + 24, true) });
      at += 46 + n + view.getUint16(at + 30, true) + view.getUint16(at + 32, true);
    }
    return out;
  }

  function lay(first, other) {
    var more = list(other), names = {}; more.forEach(function (f) { names[f.name.replace(/^gone\//, '')] = true; });
    return zip(list(first).filter(function (f) { return !names[f.name]; }).concat(more.filter(function (f) { return f.name.indexOf('gone/') !== 0; })));
  }

  function join(zips, changed, top, without) {
    var files = [];
    zips.forEach(function (z) { list(z).forEach(function (f) { if (!without.test(f.name) && !changed[f.name]) files.push(Object.assign(f, { name: top + f.name })); }); });
    Object.keys(changed).forEach(function (name) { files.push({ name: top + name, bytes: changed[name] }); });
    return zip(files);
  }

  function base64(bytes) {
    var out = [], step = 0x8000 - 0x8000 % 3;
    for (var i = 0; i < bytes.length; i += step) out.push(btoa(String.fromCharCode.apply(null, bytes.subarray(i, i + step))));
    return out.join('');
  }

  function bytes(base) { var s = atob(base), out = new Uint8Array(s.length); for (var i = 0; i < s.length; i++) out[i] = s.charCodeAt(i); return out; }

  Remi.zip = { zip: zip, list: list, join: join, lay: lay, crc: crc, base64: base64, bytes: bytes };
  if (node) module.exports = Remi.zip;
})(typeof globalThis !== 'undefined' ? globalThis : this);
