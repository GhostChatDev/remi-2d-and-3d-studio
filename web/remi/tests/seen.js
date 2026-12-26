/* Runs in a page before anything else: this device has seen the tour (page/tour.js), so it does not come by itself. For the tests of everything else; browser.cjs ... tour does without it. */
try { if (!localStorage.getItem('remi.prefs')) localStorage.setItem('remi.prefs', '{"tour":1}'); } catch (e) { /* no store: then it comes */ }
