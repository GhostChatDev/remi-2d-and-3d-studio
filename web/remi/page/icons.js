/* Small line icons of our own, one stroke width. <svg data-icon="play"> is filled in by Remi.icons(). */
(function (root) {
  'use strict';
  var Remi = root.Remi = root.Remi || {};
  var I = {
    plus: 'M12 5v14M5 12h14', play: 'M8 5.5v13l10.5-6.5z', stop: 'M7 7h10v10H7z', menu: 'M4 7h16M4 12h16M4 17h10', close: 'M6 6l12 12M18 6L6 18', up: 'M12 19V5M6 11l6-6 6 6',
    undo: 'M9 14L4 9l5-5M4 9h10a6 6 0 010 12h-3', redo: 'M15 14l5-5-5-5M20 9H10a6 6 0 000 12h3', moon: 'M20 14.5A8.5 8.5 0 119.5 4a7 7 0 0010.5 10.5z',
    sun: 'M12 8a4 4 0 100 8 4 4 0 000-8zM12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M5 19l1.5-1.5M17.5 6.5L19 5',
    bubble: 'M20 12a7 7 0 01-7 7H5l1.8-3A7 7 0 0111 5h2a7 7 0 017 7z', leaf: 'M5 19c0-9 5-14 14-14 0 9-5 14-14 14zM5 19l7-7', heart: 'M12 20S4 15 4 9.5A4.2 4.2 0 0112 7a4.2 4.2 0 018 2.5C20 15 12 20 12 20z',
    name: 'M5 19l1-4L16.5 4.5a2 2 0 013 3L9 18zM14 7l3 3', hero: 'M12 4a3.5 3.5 0 100 7 3.5 3.5 0 000-7zM5 20c0-4 3-6 7-6s7 2 7 6', world: 'M3 18l6-9 4 6 3-4 5 7zM17 4a2 2 0 100 4 2 2 0 000-4z',
    room: 'M4 20V9h6v5h5v-3h5v9zM6 5h.01M12 5h.01M18 5h.01', feel: 'M4 7h9M17 7h3M4 17h3M11 17h9M15 5v4M9 15v4', sound: 'M9 18V6l10-2v12M9 18a2.5 2.5 0 11-5 0 2.5 2.5 0 015 0zM19 16a2.5 2.5 0 11-5 0 2.5 2.5 0 015 0z',
    moves: 'M14 5a2 2 0 100-4 2 2 0 000 4zM13 8l-3 6 4 3v6M10 14l-5 1M13 8l5 3 2-3M13 8L8 7 5 10',
    build: 'M13.500 4.500l6 6-3 3-6-6zM12 9l-8 8 3 3 8-8', gamer: 'M7 8h10a4 4 0 014 4l-1 5a2 2 0 01-3.500 1L14 15h-4l-2.500 3A2 2 0 014 17l-1-5a4 4 0 014-4zM8 10v3M6.500 11.500h3M16 11.500h.01', slash: 'M19.500 4.500L10 14M19.500 4.500v4L12 16M19.500 4.500h-4L8 12M6 12l6 6M9 15l-5 5',
    architect: 'M4 20V10l8-6 8 6v10zM9 20v-6h6v6M12 9h.01', duo: 'M9 7a5 5 0 100 10A5 5 0 009 7zM15 7a5 5 0 110 10 5 5 0 010-10z',
    keep: 'M12 4v11M7 10l5 5 5-5M4 20h16', file: 'M7 3h7l4 4v14H7zM14 3v4h4', copy: 'M9 9h11v11H9zM5 15H4V4h11v1', page: 'M4 5h16v14H4zM4 9h16M7 7h.01', agent: 'M4 6h16v12H4zM8 10l2 2-2 2M12.5 14H16', open: 'M3 7h6l2 2h10v10H3z',
    hand: 'M8 12V6a1.5 1.5 0 013 0v5M11 10V4.5a1.5 1.5 0 013 0V11M14 10V6a1.5 1.5 0 013 0v8a6 6 0 01-6 6c-3 0-4-1.5-6-5l-1-2a1.5 1.5 0 012.5-1.5L8 13', way: 'M5 20c6 0 0-8 7-8s2-8 7-8M16 2l3 2-2 3', broom: 'M14 4l-3 8M7 12h8l2 8H5z', star: 'M12 4l2.3 5 5.4.600-4 3.7 1.1 5.4L12 16l-4.8 2.7 1.1-5.4-4-3.7 5.4-.600z',
    camera: 'M4 7.500h4l1.500-2.500h5l1.500 2.500h4V19H4zM12 9.500a3.500 3.500 0 100 7 3.500 3.500 0 000-7z',
    device: 'M8 3h8a2 2 0 012 2v14a2 2 0 01-2 2H8a2 2 0 01-2-2V5a2 2 0 012-2zM12 7v7M9 11.500l3 3 3-3',
    dots: 'M12 5.500h.01M12 12h.01M12 18.500h.01',
    again: 'M19.500 12a7.500 7.500 0 11-2.200-5.300M19.500 3.500v4.500H15',
    send: 'M21 3L3 10.500l7 3 3 7.500zM10 13.500L21 3',
    box: 'M12 3l8 4.500v9L12 21l-8-4.500v-9zM4 7.500l8 4.500 8-4.500M12 12v9',
    check: 'M5 12.500l4.500 4.500L19 7.500',
    left: 'M15 5l-7 7 7 7', right: 'M9 5l7 7-7 7', down: 'M5 9l7 7 7-7', high: 'M5 15l7-7 7 7', dice: 'M5 5h14v14H5zM9 9h.01M15 15h.01M12 12h.01M15 9h.01M9 15h.01', bin: 'M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13'
  };
  Remi.icon = function (name) { return '<svg data-icon="' + name + '" viewBox="0 0 24 24" aria-hidden="true"><path d="' + I[name] + '"/></svg>'; };
  Remi.icons = function (within) {
    (within || document).querySelectorAll('svg[data-icon]:empty').forEach(function (s) { s.setAttribute('viewBox', '0 0 24 24'); s.setAttribute('aria-hidden', 'true'); s.innerHTML = '<path d="' + I[s.dataset.icon] + '"/>'; });
  };
})(globalThis);
