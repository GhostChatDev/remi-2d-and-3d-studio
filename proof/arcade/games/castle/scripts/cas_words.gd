class_name CasWords
extends RefCounted
## Everything that is said and written, in one place.

const KEYS: Array = [["", "KEYBOARD", "CONTROLLER"], ["Move", "Arrows, WASD", "Stick, cross"], ["Jump", "Z, Space", "A"], ["Strike", "X", "X"], ["Throw / second arm", "V", "Y"], ["Step back / roll", "C", "B"],
	["Skills", "F and G", "RB and LB"], ["Drink a flask", "Q", "Right stick in"], ["Use what is here", "Up", "Up"], ["Map", "M", "Back"], ["Pause", "Escape", "Start"]]
const HELP: String = "Hit back at once and the orange part of your candle returns. From behind every blow does more.\n\nIn the air DOWN and strike falls on their heads. A hit bounces you up again.\n\nDOWN and jump drops through planks. Crouch to cut what crawls.\n\nWalls with cracks break. Candles give wax for what you throw."
const INTRO: Array[String] = [
	"|Lowcandle House has a hundred windows and no guests who ever left.",
	"|This evening it lit all its candles and asked for Ilse Sable. She went in to be polite.",
	"Orrin|I trim the candles of this whole valley. Yours, sir, burn without wax. I am coming in."]
const HOUSE_FIRST: Array[String] = ["Orrin|The door shut by itself. Good manners. A chair with a blue candle will remember me."]
const LORDS: Dictionary = {
	"doorman": ["Vaun|Coat. Hat. Weapon. Name.", "Orrin|You may have the hat.", "Vaun|I am afraid the rule is all four, sir."],
	"tallow": ["Mother Tallow|Thirty years I boiled down what the guests leave behind. You smell of good wax, little warden."],
	"archivist": ["Ossory|Every guest is a book, every book has a last page. Yours is short and I have read it.", "Orrin|Then you skipped the notes."],
	"host": ["The Host|You are late. We kept a chair.", "Orrin|I came for my sister.", "The Host|She is so quiet now. They all are. Sit. Someone has to be the host of this house, and I am so very tired."]}
const HOST_NAMED: Array[String] = ["The Host|You are late. We kept a chair.", "Orrin|I have read the guest book. The first name in it was torn out in three pieces.", "Orrin|Aldous. Merrin. Vey. It is your own.", "The Host|...I had one? Then come. Make sure that I am worth it."]
const AFTER: Dictionary = {"doorman": "The Doorman steps aside", "tallow": "The great pot is cold", "archivist": "The last page is torn out", "host": "The table is empty"}
const QUILL_FIRST: Array[String] = [
	"Miss Quill|Quiet, please. I am the librarian. I never signed the guest book, so I may leave. I never found the time.",
	"Miss Quill|I lend without a stamp. Take it now, pay by walking: every room you enter for the first time counts. Until it is paid the house hits you harder. It hates debt.",
	"Miss Quill|And if you find three torn names, bring them to me. There is a hole in my guest book."]
const QUILL_NAMES: Array[String] = ["Miss Quill|A torn name! It fits here ... yes. Only the first line of the book is still open.", "Miss Quill|Two of three. The ink is older than the house. Curious.",
	"Miss Quill|All three. Aldous Merrin Vey. Oh. Orrin, that is not a guest. That is him. He has forgotten who he is. Tell him."]
const QUILL_TALK: Array[String] = ["Miss Quill|Weak walls have cracks. So do hosts.", "Miss Quill|A maul does not mind shields. Neither does walking round them.", "Miss Quill|If a door is too high for you, the house is bigger than you think. Look below.",
	"Miss Quill|I counted the clock's strokes once. Thirteen. Something hangs up there behind the bells."]
const DAWN: Array[String] = ["|He says his name three times, like someone trying on a coat that once was his.", "|One after the other the candles go out by themselves. Behind the windows it is getting light.",
	"Ilse|You came through every single room, did you not.", "Orrin|There was a librarian.", "|A hundred guests walk down the drive. Nobody asks them to stay."]
const CHAIR: Array[String] = ["|The Host falls like a cloth. The candles bend towards the empty chair, and towards Orrin.", "Ilse|Orrin? You are standing so straight.",
	"|She walked home alone. That winter the house lit all its candles again. The new host is said to be very polite.", "|There were three torn names in that house."]
const NIGHT_WON: Array[String] = ["|For one night the house stands still.", "|Then a stair folds, a door walks, and somewhere a bell strikes thirteen. It has begun to turn again."]
const FLOORS: Array[String] = ["First floor: the Halls", "Second floor: the Kitchens", "Third floor: the Stacks"]
const ZONES: Dictionary = {"hall": "The Halls", "cellar": "The Kitchens Below", "library": "The Long Library", "attic": "The Clockwork Attic"}
const LOST: Array[String] = ["The candle is out", "Somebody blew you out", "Dark, and very polite"]
