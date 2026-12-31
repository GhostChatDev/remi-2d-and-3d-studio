# GUIDE: change this number and see

| Change in `game/data.gd` | You will feel |
|---|---|
| `GUNS.kestrel.kick` 0.62 to 0.2 | everybody can hold the button; at 1.1 only short bursts hit |
| `GUNS.kestrel.run` 3.2 to 0.5 | people run and shoot; at 5 they stop first |
| `BODY.head_times` 4.0 to 2.0 | the pistol is no danger any more |
| `BODY.stop` 46 to 12 | they slide, and shoot late |
| `MATCH.round` 95 to 45 | hurry; `MATCH.fuse` 32 to 60: time to come back |
| `MATCH.side` 4 to 2 | two against two: quiet, every step counts |
| `MIND.wait` [0.28, 0.55] to [0.1, 0.2] | they are faster than you; [0.7, 1.2]: a lesson |
| `MIND.off` 4.4 to 9.0 | their first shots go wide |
| `MONEY.start` 800 to 5000 | rifles from the first round |
| `HOUSE` [4.2, 5.4, 6.6] to [2.0, 2.4] | walls of a garden: one hears and nearly sees them |
| `SKY` "noon" to "evening" | long shadows give people away |

A new town: rows of the same length in `TOWN`, a wall of `#` all round, `a` and `b` far apart, three ways between, `R` nearer to neither. High boxes `C` cut long looks; low ones `c` are for hiding and climbing. Then `tools/balance.gd`.
