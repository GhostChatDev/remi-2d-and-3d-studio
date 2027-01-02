/* The game folders of the big workshop. The editor keeps them in this browser's own store (IndexedDB, as Emscripten's IDBFS lays them down), so they can be read
   without asking the editor: after it was closed, and even after it fell over.
     Remi.box.put(what) / take()      a game on its way from Remi Game Studio to here: {name, folder, zip}
     Remi.files.games()               the folders that are kept: [{folder, files}]
     Remi.files.zip(folder)           one of them as a zip, without what Godot makes anew by itself (.godot)
     Remi.files.unzip(bytes)          [{name, bytes}] */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {}, HOME = '/home/web_user', TOP = HOME + '/remi/', STORE = 'FILE_DATA';
  function wish(q) { return new Promise(function (fine, bad) { q.onsuccess = function () { fine(q.result); }; q.onerror = function () { bad(q.error); }; }); }

  function open(name, store) {
    return new Promise(function (fine, bad) {
      var q = indexedDB.open(name, 1);
      q.onupgradeneeded = function () { q.result.createObjectStore(store); };
      q.onsuccess = function () { fine(q.result); }; q.onerror = function () { bad(q.error); };
    });
  }
  /** The editor's own store, or null as long as it was never there: making it here would leave it without its index. */
  function kept() {
    return new Promise(function (fine, bad) {
      var q = indexedDB.open(HOME), fresh = false;
      q.onupgradeneeded = function () { fresh = true; q.transaction.abort(); };
      q.onsuccess = function () { fine(q.result); };
      q.onerror = function (e) { if (fresh) { e.preventDefault(); fine(null); } else bad(q.error); };
    });
  }
  function use(name, how, work) {
    return open(name, 'box').then(function (db) { var out = wish(work(db.transaction('box', how).objectStore('box'))); return out.then(function (r) { db.close(); return r; }, function (e) { db.close(); throw e; }); });
  }
  Remi.box = {
    put: function (what) { return use('remi-workshop', 'readwrite', function (s) { return s.put(what, 'game'); }); },
    take: function () { return use('remi-workshop', 'readonly', function (s) { return s.get('game'); }); },
    empty: function () { return use('remi-workshop', 'readwrite', function (s) { return s.delete('game'); }); }
  };

  function paths(db) { return wish(db.transaction(STORE).objectStore(STORE).getAllKeys(IDBKeyRange.bound(TOP, TOP + '\uffff'))); }
  function games() {
    return kept().then(function (db) {
      if (!db) return [];
      return paths(db).then(function (all) {
        db.close();
        var out = {};
        all.forEach(function (p) { var way = p.slice(TOP.length).split('/'); if (way.length === 2 && way[1] === 'project.godot') out[way[0]] = 0; });
        all.forEach(function (p) { var f = p.slice(TOP.length).split('/')[0]; if (f in out) out[f]++; });
        return Object.keys(out).sort().map(function (f) { return { folder: f, files: out[f] }; });
      });
    });
  }
  function zip(folder) {
    return kept().then(function (db) {
      return paths(db).then(function (all) {
        var from = TOP + folder + '/', mine = all.filter(function (p) { return p.indexOf(from) === 0 && p.slice(from.length).split('/')[0] !== '.godot'; });
        var store = db.transaction(STORE).objectStore(STORE);
        return Promise.all(mine.map(function (p) { return wish(store.get(p)).then(function (f) { return f && f.contents ? { name: folder + p.slice(from.length - 1), bytes: new Uint8Array(f.contents) } : null; }); }));
      }).then(function (files) { db.close(); return Remi.zip.zip(files.filter(Boolean)); });
    });
  }

  /** What is in a zip, unpacked. Names that lead out of the folder are left out. */
  function unzip(all) {
    return Promise.all(Remi.zip.list(all).filter(function (f) { return !/\/$/.test(f.name) && !/^\/|\\/.test(f.name) && f.name.split('/').indexOf('..') < 0; }).map(function (f) {
      var plain = f.how === 0 ? Promise.resolve(f.raw) : new Response(new Blob([f.raw]).stream().pipeThrough(new DecompressionStream('deflate-raw'))).arrayBuffer();
      return plain.then(function (b) {
        var bytes = new Uint8Array(b);
        if (bytes.length !== f.size || Remi.zip.crc(bytes) !== f.sum) throw new Error(f.name + ' is broken in this zip');
        return { name: f.name, bytes: bytes };
      });
    }));
  }
  /** The files of the one game in a zip, named from the folder in which its project.godot lies. */
  function game(files) {
    var at = files.map(function (f) { return f.name; }).filter(function (n) { return /(^|\/)project\.godot$/.test(n); }).sort(function (a, b) { return a.split('/').length - b.split('/').length || (a < b ? -1 : 1); })[0];
    if (at === undefined) return null;
    var top = at.slice(0, -'project.godot'.length);
    return files.filter(function (f) { return f.name.indexOf(top) === 0; }).map(function (f) { return { name: f.name.slice(top.length), bytes: f.bytes }; });
  }
  Remi.files = { TOP: TOP, games: games, zip: zip, unzip: unzip, game: game };
  if (typeof module !== 'undefined' && module.exports) module.exports = Remi;
})(typeof globalThis !== 'undefined' ? globalThis : this);
