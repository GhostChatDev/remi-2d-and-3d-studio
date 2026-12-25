Measured 25 Dec: a whole game from remi.json = 860 files, 26 MB (kit 13.6, tools 9.4, art 1.1, game 1.5), packed 19 MB. studio.gd takes 50 s on a busy machine; the page makes the same project in about 8 s (godot/project.gd, page/share.js join).
Idea: only art/, game/, tests/, a few top files and remi.json are the person's; kit/ and tools/ are the same for all.
1. The page hands Ghost Chat only the person's part (small). Ghost Chat's server takes the common part from Remi's own home (fixed address, checked by its sum).
2. New repository through lib/github/make-repo.ts (exists), then ONE commit. 860 files one by one through the API is slow and hits limits: write one git pack and push it once with the person's own token, or trees with text inside plus few blobs. Measure both.
3. The person's tap in Ghost Chat's own page: name, private or not, "Make it". Then /code opens with this repository picked and only the big wish in the box.
4. Back: "Edit in Remi" where a repository has remi.json; Save writes only changed files as one commit on a branch.

THE OWNER, 25 Dec: "Ghost Chat's normal commit takes at most 25 files, and only PNG, JPG, WebP and MP4 as media (PR_LIMITS and ASSET_TYPES in lib/github/pull-request.ts). A whole game needs its own save in one commit, with sounds, fonts and 3D models, and a check that nothing was left out. Making the repo is there already: lib/github/make-repo.ts." At most 400 lines for each pull request, never merge, title "MONEY:" if it can change what people pay. PR_LIMITS and the normal commit stay as they are.
PARTS
 A (ghost-chat) lib/github/whole-save.ts: many files of any known type as ONE commit on a repository that was just made; list with sizes and git names before, GitHub's own tree read back after: same count, same names, same sums, or it says what is missing and nothing is called done. No PR_LIMITS touched.
 B (ghost-chat) the route: sign-in, this site only, rate limit; takes the person's part, fetches the common part from Remi's own fixed address, checks sums; makes the repository (make-repo.ts), saves (A). A half-made one: says so, goes on with the same repository on a second tap, never makes a second.
 C (ghost-chat, MONEY: the task that follows is another one than today) the card in Ghost Chat's own page (name, private or public, Make it), then /code with that repository picked and only the big wish in the box.
 D (studio) build lays the common part with a list of sums beside the page; "Send to Ghost Code" hands over the person's part.
 E last: Edit in Remi, only for remi.json games, compares each file with what it was when opened, never overwrites, a branch and both versions side by side if both changed.
The messages of B/C use Pip's link if it is there by then.

DECIDED 25 Dec 04:35, after measuring
- The page makes the project already in the browser: page/share.js project(): fixed parts project/*.zip (18.9 MB: game, kit-*, tools; game-<kind>.zip laid over game with Remi.zip.lay; studio/ is left out) + made.files (only what differs, written by godot/project.gd). Vercel takes about 4.5 MB in a request, so only made.files travels; the server fetches the fixed parts from REMI_ORIGIN and joins exactly as Remi.zip.join does.
- tools/build.js writes project/list.json: build id (a sum over all), per kind the full list path, size, git blob sha, mode, and per part its size and sha256. Remi sends the build id with the game; another id = "Remi has been renewed, load it anew", nothing made.
- ONE commit through one git pack over smart HTTP (git-receive-pack) with the person's own token, parent = GitHub's first README commit, the branch moves only if it still stands there. git itself refuses a pack with a missing object. After that the tree is read back (recursive, not truncated) and compared path by path, sha by sha, mode by mode with the list made before. Only then "done". PR_LIMITS and ASSET_TYPES untouched.
- The answer names the repository; Remi keeps it with the game, so a second tap opens that one with only the wish and never makes or overwrites a second.
- Messages: remi:send / ghostchat:remi-send, contract web/remi/SEND.md. Offered in ghostchat:remi as send:true only with the switch on (default off).
