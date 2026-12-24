/* Runs in the page before anything else (Studio.swift puts it there). KEPT: what the app holds of the games, or null.
   Four things: sound with the silent switch, its players found for sure, a second copy of the games, and saving through the system's own sheet. */
(function (KEPT) {
  'use strict';
  var ear = window.webkit.messageHandlers.remi, PIECE = 3 * 262144, late = 0, MINE = ['remi.games', 'remi.gone', 'remi.prefs', 'remi.best'];
  try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) { /* an older system: the switch decides */ }

  // iOS may clear what a web page keeps when the device is full. So the app has a copy, and gives it back when the shelf is gone.
  try { if (KEPT && localStorage.getItem('remi.games') === null) MINE.forEach(function (k) { if (typeof KEPT[k] === 'string') localStorage.setItem(k, KEPT[k]); }); } catch (e) { console.warn(e); }
  var set = Storage.prototype.setItem;
  function copy() { var all = {}; MINE.forEach(function (k) { var v = localStorage.getItem(k); if (v !== null) all[k] = v; }); ear.postMessage({ does: 'keep', text: JSON.stringify(all) }).catch(function () {}); }
  Storage.prototype.setItem = function (k, v) { set.call(this, k, v); if (MINE.indexOf(k) >= 0) { clearTimeout(late); late = setTimeout(copy, 600); } };

  // The players of the sound (worklets). Should the web view not find them inside the app the usual way, they are taken along by hand.
  if (window.AudioWorklet) {
    var add = AudioWorklet.prototype.addModule;
    AudioWorklet.prototype.addModule = function (src, how) {
      var self = this;
      return add.call(self, src, how).catch(function () { return fetch(src).then(function (r) { return r.text(); }).then(function (t) { return add.call(self, URL.createObjectURL(new Blob([t], { type: 'text/javascript' })), how); }); });
    };
  }

  function base64(piece) {
    return new Promise(function (fine, bad) { var r = new FileReader(); r.onload = function () { fine(r.result.slice(r.result.indexOf(',') + 1)); }; r.onerror = function () { bad(r.error); }; r.readAsDataURL(piece); });
  }
  /** A file goes over in pieces, the next one when the last one is written: a whole game has 20 MB, and an iPhone little room in its head. */
  function save(name, blob) {
    var id = Date.now().toString(36) + Math.random().toString(36).slice(2, 8);
    return (function next(at) {
      return base64(blob.slice(at, at + PIECE)).then(function (text) { return ear.postMessage({ does: 'piece', id: id, name: name, text: text, last: at + PIECE >= blob.size }); }).then(function () { if (at + PIECE < blob.size) return next(at + PIECE); });
    })(0).catch(function (e) { console.warn(e); });
  }
  window.RemiShell = { name: 'apple', save: save };
})(/*KEPT*/null);
