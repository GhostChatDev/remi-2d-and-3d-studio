# Take a picture: test results

![Moss Bell downloaded from Keep in phone-sized Chromium](take-a-picture.png)

This is the actual 724 × 407 `moss-bell.png` saved by tapping **Keep → Take a picture**.

| Check | Result |
| --- | --- |
| `node tools/setup.mjs godot` | Godot 4.7.2 available. |
| `node web/remi/tools/build.js --out <page> --work <work>` | Produced the web page used in both browser runs. |
| `node --test web/remi/tests/*.test.js` | 123 passed. |
| `node web/remi/tests/godot.js --work <work>` | Picture, moves and sound suites passed. The full run did not finish in the sandbox. |
| `node web/remi/tests/browser.cjs <page> <pictures> desk` and `phone` | Both green. Both downloaded `moss-bell.png` and decoded it as a nonblank PNG. |

Not checked separately: capture on the title and pause screens, the other game kind, physical phones, and native app saves. The separate GitHub Proof Checks job was already failing on main.
