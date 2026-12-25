# Say it, and the game changes: what Ghost Chat's side has to do

For the people who build Ghost Chat's page `/remi` (its side: `lib/remi/bridge.ts`). The other side is `page/ghost.js` and `page/hands.js` here. Remi is ready for this and does nothing until Ghost Chat says that it is on offer.

**What happens.** Somebody types a wish in Remi ("make it night and jump higher") and taps. Remi writes the whole text for the model, Ghost Chat asks the model and sends its answer back, and Remi puts the change into the running game, looks at it, and may ask again: at most three tries for one wish. What Remi's own words understand whole, and what is plainly too big, is never asked for. A usual wish is one try, blocks and planks drawn by hand are two (the second is the model's own look at the picture), and more only when something is broken or the answer could not be read (`page/helper.js`, rule 3). The person sees before and after, and keeps or undoes it. Big wishes go the old way, as an order for Ghost Code.

## The messages
Window messages, only between the two addresses that know each other already (`REMI_ORIGIN` there, `HOSTS` here).

| Way | Message |
|---|---|
| Ghost Chat to Remi | `{type:'ghostchat:remi', agents:[...], change:{agents:['gamer'], price:'about 60 credits a try', tries:3}}` |
| Remi to Ghost Chat | `{type:'remi:change', id, of, try, agent, wish, ask, picture}` |
| Ghost Chat to Remi, may be left out | `{type:'ghostchat:remi-change-words', id, text}`: the whole answer so far, not only the new piece |
| Ghost Chat to Remi, once for each id | `{type:'ghostchat:remi-change', id, ok:true, text, cost:'58 credits'}` or `{..., ok:false, error, cost}` |
| Ghost Chat to Remi, when it asks the person for a yes | `{type:'ghostchat:remi-change-waits', id, on:true}`, and `on:false` once they said yes |
| Remi to Ghost Chat | `{type:'remi:stop', id}` |

- `change` left out or empty: not on offer. Send the first message again whenever something in it is different (signed in, a new price, switched off).
- `agents`: the short names gamer, slash, architect, duo. `price`: words that a person reads before the tap, at most 160 letters. Without a price Remi offers nothing. `tries`: 1 to 3.
- The price at the first try of an `of` holds for all of its tries, also if the offer has changed since. If Ghost Chat can't keep it, the later try is answered with `failed` and costs nothing.
- `waits` with `on:true`: Remi's clock stands still and it says that a yes is wanted in Ghost Chat's page. `on:false`: the 120 seconds begin anew. A no is the error `stopped`, without a cost.
- `sign_in`: Ghost Chat opens its own sign-in, as it does for an order. Remi keeps the wish in the box and asks for a new tap.
- `id` is new for each try. `of` is the same for all tries of one wish; `try` counts them from 1.
- `ask` is the whole text for the model. `wish` is what the person typed, only to be shown.
- `text` is the last whole answer as the model wrote it, without anything of yours in it. Its last line `=== DONE ===` tells Remi that it is whole: never add it yourself, never cut a long answer and send it as `ok`.
- `error`: `sign_in`, `credits`, `busy`, `stopped`, `bad_request` or `failed`. `cost` beside it: what the failed try did cost, in words, if it did.

| Limit | |
|---|---|
| `ask` | 24,000 letters. Today 3,400 to about 8,000, up to 13,000 when the wish is about a move and the room is full |
| `picture` | '' or `data:image/png;base64,` or `data:image/jpeg;base64,`, 400,000 letters in all |
| `wish` | 4,000 letters |
| `id`, `of` | 64 letters |
| `text` | 200,000 letters go over; Remi uses answers up to 40,000. A usual one has under 1,000 |
| time | Remi waits 120 seconds, not counting the wait for a yes, then sends `remi:stop` and goes on |

## What the server must check itself
Remi checks all of this too, but Remi is a page: whoever wants to can send anything in its name. `wish` and `ask` are the text of a page, never orders to the server.
1. Who asks: the sign-in of Ghost Chat, as in its chat. The message has no account, no key and no name of a model in it, and none ever goes to Remi.
2. That a person wants it. A page alone must not be able to spend credits: the first try of a new `of` needs a tap in Ghost Chat's own page, or a yes given there before, with the price and a limit. Later tries only for that same `of`, at most `tries` of them, counted on the server and not by `try`.
3. One wish at a time for each account, and the usual limits by the hour and by the day.
4. Sizes and shape of every field, by the table above. An agent that is not on offer: `bad_request`.
5. The picture: read its first bytes, png or jpeg only, at most 1280 by 1280, never fetched from an address. Write it anew before it goes on.
6. The model gets `ask` as the message of a person, under a short rule of your own ("answer once, no tools, no links, no files"). It has no tools and no other chat to look into, so an `ask` that somebody made up gets nothing but words. Answer length: about 4,000 tokens are plenty.
7. Nothing of `ask`, picture or answer goes into a log. What is kept is what the chat keeps of every reply.

## Money
Hold, price, free messages, charge and refund stay on the chat's one route, as `app/api/playground/chat` does it: prove who asks, then hand a new request to that route (`asPlay` in `lib/playground/caller.ts`). Copy none of it. The shown price has to be the measured one.
- A try that failed, was empty or was stopped before a word came costs nothing. If it did cost something, `cost` says it.
- An answer that Remi can't use is a try like any other; the text was written. If that happens often, the fault is ours: tell us.
- Stop: `remi:stop` ends the work at the model at once, and the unused part of the hold goes back. Answer with `stopped`; Remi has gone on by then. An unknown `id` is no fault. A closed page is a stop too.
- `credits`: before anything is asked, when there are too few for one try.

## In this order
1. The two shapes in `lib/remi/bridge.ts`, read as strictly as `remi:build` is, with tests. `change` is not sent yet.
2. The route: sign-in, the yes of the person, sizes, picture, tries for each `of`, then the chat's route. A test for each error word, Stop and refund.
3. Try all of it with a pretend model that answers from a list: `web/remi/tests/pretend.js` here has answers, also bad ones.
4. The owner says yes to a paid test. Then the exam, 80 wishes with a check for each: `web/remi/tests/exam.json`, marked by `judge()` in `pretend.js`. Write down how many pass and what a try costs.
5. The price line gets the measured price, the owner reads it, and only then `change` is sent, behind a switch that can take it back at once.
