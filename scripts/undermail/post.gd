class_name Post
extends RefCounted
## What is written down in the Undermail: each world's station, its clerk, the one letter still there, who it is for and what
## they say. And, a piece at a time in whatever order the stations are found, what happened on the night it closed.

const STATIONS := {
	"verdance": {
		"name": "Mossgate Sorting Station", "clerk": "Penny", "to": "oona", "halls": ["trays", "arms", "belts"], "foes": ["scrapper", "hornet", "trooper"],
		"hello": "Name? No. Do not tell me. Courier. It is the shoes.",
		"address": "To the Marshal of Mossgate, whoever that is by the time this arrives",
		"letter": ["Dear Marshal. I am the first one of you, so I thought I had better write some of it down. If the east gate sticks, kick it, low down, on the left. The moss is not a mistake. Leave it be.",
			"You will be frightened sometimes. Do your rounds anyway. They don't need you to be brave. They only need to see the lamp go by. Good luck. You'll do."],
		"reply": ["...On the LEFT. I've been kicking it on the right for nine years.",
		"(she folds it very small and puts it in her top pocket) Thank you. I've got rounds to do."],
		"after": "I went round with the lamp last night. All four gates. Old Fen waved. He's never waved before.",
	},
	"halcyon": {
		"name": "Port Halcyon Air Mail Office", "clerk": "Franklin", "to": "mags", "halls": ["hammers", "wheel", "fight"],
		"foes": ["trooper", "hornet", "bruiser"],
		"hello": "Air mail to the left, sea mail to the right, and there is no sea. In all my years nobody has laughed at that.",
		"address": "To the Armoury, Port Halcyon",
		"letter": ["Dear Armoury. I owe you eleven credits and an apology. The eleven credits are enclosed. The apology is this bit.",
		"I told everybody the cannon did not work. The cannon worked. I had it backwards. I have grown the eyebrows back and I would like to be friends."],
		"reply": ["That was my aunt's shop! She had NO REFUNDS, YOU HAD IT BACKWARDS painted over the door for thirty years, and nobody ever knew why.",
		"Eleven credits. She'd have framed it. I'm going to frame it."],
		"after": "It's up over the till. NO REFUNDS, YOU HAD IT BACKWARDS. Somebody came in today and read it and went very quiet and left.",
	},
	"tessaly": {
		"name": "Frostline Cold Store and Post", "clerk": "Gum", "to": "tove", "halls": ["tiles", "steam", "chimes"],
		"foes": ["rimeback", "trooper", "bruiser"],
		"hello": "Do shut the door. No? It fell off? In that case, do wear a scarf.",
		"address": "To whoever looks after the boiler at Frostline",
		"letter": ["Dear engineer. When I built your boiler I was one washer short, and the ship had gone. So I used my wedding ring. It is on the fourth bolt along. Please do not take it out, it is holding the whole thing up.",
		"Ingrid knows. She says it is the best use anybody has made of it."],
		"reply": ["The gold washer. Fourth bolt along. I've polished it every week for six years and never once asked why it was gold.",
		"...I'm going to go and check the pressure. There's something in my eye. It's the cold."],
		"after": "Pressure's steady. I've started saying good morning to the fourth bolt. Don't tell Brekke.",
	},
	"solenne": {
		"name": "Saltreach Caravan Post", "clerk": "Perf", "to": "oduya", "halls": ["belts", "climb", "fight"], "foes": ["trooper", "duneborer", "aegis"],
		"hello": "Mind the sand. It is not ours. It has never once filled in a form.",
		"address": "To the Elder of Saltreach",
		"letter": ["Dear Elder. These are the last of the blue melons. The well went dry the summer we left and I took the seeds with me so that somebody would have them.",
		"Plant them where the well is, in the shade, and tell nobody the first year. They sulk if they are watched."],
		"reply": ["Blue melons. My grandmother talked about blue melons until the day she died. We all thought it was the sun.",
		"Eleven seeds, and the well full again. I shall tell nobody. You did not see me smiling."],
		"after": "There may or may not be something coming up behind the well house. I have not looked. Do not look.",
	},
	"embrys": {
		"name": "Cinder Rest Express Office", "clerk": "Selvedge", "to": "otto", "halls": ["steam", "press", "trays"], "foes": ["magmite", "aegis", "bruiser"],
		"hello": "Please do not lean on anything. Most of it is on fire, and the rest is thinking about it.",
		"address": "To the Foreman, Cinder Rest",
		"letter": ["Dear Foreman. I am nine and I would like a job please. I am good at carrying. I am not scared of lava.",
		"I am a bit scared of lava. I can start on Monday. Yours sincerely, Otto Brask."],
		"reply": ["That's... that's MY letter. That's my handwriting. I drew a pickaxe on the back. I thought they'd turned me down!",
		"I went and asked again in person. Took me a year to get up the nerve. (he looks at it for a long time) All right, lad. You're hired. Monday."],
		"after": "The lad starts Monday. I've put his name on a peg. I know. I KNOW. I've put it there anyway.",
	},
	"oriel": {
		"name": "Lumen Reach Tide Post", "clerk": "Cachet", "to": "marisol", "halls": ["chimes", "wheel", "hammers"], "foes": ["trooper", "aegis", "bruiser"],
		"hello": "High tide was at six. Low tide was at noon. The one in between was in here.",
		"address": "To Miss Perla, the end house, Lumen Reach",
		"letter": ["Dear Perla. I have built a boat and I have called it after you and I would like to know if you would marry me.",
		"If it is yes, hang out a red lamp. If it is no, hang out any other colour, and I will say I was only asking about the boat."],
		"reply": ["Perla was my grandmother! She got tired of waiting and asked HIM. He always swore he'd written first. She always said, a likely story.",
		"Fifty years they argued about it. He was telling the truth. Oh, I'm going to read this out at the festival. I'm going to read it LOUDLY."],
		"after": "I hung a red lamp outside the end house. Just for a night. You should have heard the old ones talk.",
	},
	"kaldra": {
		"name": "Anvilhome Heavy Parcels", "clerk": "Bisect", "to": "juno", "halls": ["climb", "fight", "tiles"], "foes": ["golem", "trooper", "bruiser"],
		"hello": "Heavy parcels only. How heavy are you? Hm. I will make an exception.",
		"address": "To the Marshal, Anvilhome",
		"letter": ["Dear Marshal. It was us that took the hammer off the great anvil. We were nineteen and it was somebody's birthday.",
		"It is under the canteen floor. We meant to put it back but it was very heavy and we got tired. We are sorry. It was a good birthday."],
		"reply": ["There has been an unsolved case on this desk since before I was born. File number one. THE HAMMER.",
		"I have eaten my lunch on top of it every day for eleven years. (she stamps something, very hard) CLOSED."],
		"after": "We dug it up. Took nine of us. It's back on the anvil. The canteen has a hole in it now, but a tidy one.",
	},
	"meridian": {
		"name": "Wayfarers' Rest Forwarding Office", "clerk": "Tab", "to": "sefa", "halls": ["rail", "arms", "trays"],
		"foes": ["duskhound", "bulwark", "bruiser"],
		"hello": "It is always just before closing time here. It is a comfort, in its way.",
		"address": "To the one who leads the singing, on the Long Road",
		"letter": ["Dear friend. You asked me how the walking song ends and I could not remember, and you had to go on without it. I have remembered.",
		"'And if the road runs out of light, then we shall be the lamp; and if the road runs out of road, then this shall be the camp.' That is all. It was not very long."],
		"reply": ["We hum it. The last verse. For forty years we have got to the end and hummed, and looked at each other.",
		"'Then this shall be the camp.' (she sings it, once, quite quietly) There. Now it's finished. Now we can start it again."],
		"after": "The children have it already. They sing the last verse first, because it is new. I suppose that is one way round a road.",
	},
	"seren": {
		"name": "Garden Terrace Post", "clerk": "Coil", "to": "lio", "halls": ["wheel", "chimes", "steam"], "foes": ["trooper", "aegis", "bulwark"],
		"hello": "A tree has grown through the parcels counter. I stamp it every morning. It seems to like it.",
		"address": "To the Gardener",
		"letter": ["Dear Gardener. We have dug a post office underneath your garden. It has since been pointed out to us that we should have asked.",
		"We went round the big roots. We moved the bulbs one at a time, with spoons. We are very sorry and it is the nicest place we have ever worked. The Surveyors."],
		"reply": ["With spoons. (the Warden is quiet for some time) I have always wondered why the pears grew in a straight line.",
		"Forgiven. Entirely. I shall write back. How long does the post take?"],
		"after": "I have written back. Four pages. I put it in the tube and it went 'thoop'. I am told that is the correct noise.",
	},
	"haven": {
		"name": "Haven Falls Riverside Post", "clerk": "Dot", "to": "kito", "halls": ["press", "arms", "fight"], "foes": ["bulwark", "trooper", "bruiser"],
		"hello": "Vega country! There used to be a Vega on nights here. Best stamping arm I ever saw.",
		"address": "To the Ranger, Haven Falls",
		"letter": ["Dear Ranger. You said there was no such bird. I have enclosed a feather.",
		"It nests behind the falls, on the left, and sings at ten to six. It is as blue as anything. I have named it after you, because you were so sure. A Friend."],
		"reply": ["The Haven kingfisher. Entry one in the rangers' log. 'No such bird.' Every ranger since has copied it out. I copied it out!",
		"It's REAL. It's got my JOB for a name. What time is it? I have to be behind a waterfall at ten to six."],
		"after": "Ten to six. Left of the falls. It's got a nest. It's got THREE. I've had to sharpen a new pencil.",
	},
	"vesper": {
		"name": "Stormwatch Weather Post", "clerk": "Albus", "to": "hollis", "halls": ["climb", "hammers", "rail"], "foes": ["bulwark", "hornet", "bruiser"],
		"hello": "Wet out? I ask everybody. It is always wet out. I like to give people something to say yes to.",
		"address": "To Hollis Brand, aged seven, Stormwatch",
		"letter": ["Readings for the third. Wind, nine. Rain, all of it. Happy birthday, my little Hollis, seven today and I am stuck on the Anvil till the weekend.",
		"Go outside at noon. I have had a word with the storm and it is going to stop for one minute, just for you. Your loving Mam."],
		"reply": ["(she doesn't say anything for a while) ...It was the eye going over. I worked it out when I was about twelve. It stopped, and I stood in it, and there was the sun.",
		"I never knew she knew. I never knew it was a PRESENT. Thank you, courier. I'll be all right in a minute. Just the one minute."],
		"after": "I keep it in the log book, at the third. Wren asked me what the reading was that day. I said, fair.",
	},
	"farthing": {
		"name": "Farthing Dead Letter Office", "clerk": "Tuppence", "to": "clem", "halls": ["belts", "press", "chimes"],
		"foes": ["boxer", "paperwing", "stamper"],
		"hello": "This is the Dead Letter Office. I prefer 'resting'.",
		"address": "To any Courier in Difficulties",
		"letter": ["Dear colleague. Regulation four, which nobody reads. If the queue is longer than the day, sit down. Put the kettle on.",
		"The post will wait. People will wait longer than you think. You first, then the post. Signed, the Postmaster."],
		"reply": ["Six years. Six years I've been stood at that desk, and there was a REGULATION telling me to sit down.",
		"(she sits down) ...Oh, that's lovely. Oh, that's nice. Is there any tea?"],
		"after": "I sat down again today. For an entire afternoon. A parcel looked at me. I looked at it. It was wonderful.",
	},
	"jubilee": {
		"name": "Jubilee Parcels and Prizes", "clerk": "Cindy", "to": "wren", "halls": ["arms", "rail", "tiles", "wheel"],
		"foes": ["skittle", "goose", "bruiser"],
		"hello": "Roll up, roll up. Sorry. Forty years of hearing it through the ceiling. It gets in.",
		"address": "To the holder of ticket number forty-one",
		"letter": ["Dear ticket number forty-one. Congratulations! You have won FIRST PRIZE. Please collect it whenever you like. It does not go off.",
		"The prize is that you may stay up as late as you want, once, and nobody will say anything. The Management."],
		"reply": ["I've GOT ticket forty-one! I found it in the grass the day we came! Everyone said it didn't count!",
		"Disputed? DISPUTED? Not ANY more! I'm staying up till MORNING! ...Will you tell Gran, or shall I?"],
		"after": "I stayed up till MORNING. It's mostly just dark. But I SAW it.",
	},
}

## What a clerk adds, by how many letters had been collected before.
const NIGHT := [
	[["%s", "Forty-one years. The Tube Post was the best way there ever was to send a letter. Then a company called Krell bought it, and switched it off on a Tuesday, with the post still in the pipes."], ["%s", "They told us to stop. Nobody told the belts. One letter left here. It is not much, but it is somebody's."]],
	[["%s", "Thirteen stations. Thirteen clerks. The order to close came at ten past four, and the last post went at quarter past. Somebody saw to that."], ["Jax", "Who?"], ["%s", "The apprentice. I should not say. It was very much against the rules."]],
	[["%s", "The apprentice stayed when they locked the doors. Went down the pipes with a torch, trying to get the last letters out by hand. Nine worlds, in one night."], ["Pip", "That is a lot of pipe."]],
	[["%s", "I will say this about the apprentice. Blue hands. I only mention it because you have blue hands."],
	["Jax", "...Lots of people have blue hands."], ["%s", "Not in the post, sir."]],
	[["Jax", "This apprentice. There must have been a name."], ["%s", "On the rota. On every rota. She took everybody's shifts. M. Vega."],
	["Pip", "Jax?"], ["Jax", "...That's Mum."]],
	[["Jax", "She never told us. She never said a word about any of this."], ["%s", "What did she say?"],
	["Jax", "Never lose a parcel. Not once. Every single day. We thought it was just... a rule."]],
	[["%s", "She sat in that chair and she cried. Thirteen letters she could not get to. Then she blew her nose, said 'Right', and asked me where a person might buy a second-hand ship."]],
	[["%s", "She painted the name on it herself. VEGA COURIER CO. It was our paint. I did not report it."],
	["Pip", "That is the blue on the depot sign at home. Rina will not let anybody touch it. I thought she just liked blue."]],
	[["%s",
	"She came back once, with a young fellow who carried the bag. He mended my left arm while she talked. It has not squeaked since."],
	["Jax", "Dad couldn't sit still in a room with anything broken in it."]],
	[["%s", "She tried again, you know, for the letters. She could not get past the machines. She was laughing. She said, 'Never mind. I'll just have to raise somebody who can jump.'"], ["Jax", "(laughs, and then has to look at the ceiling for a bit)"]],
	[["%s", "Every midwinter we got a card. 'Still thirteen. Haven't forgotten.' Every year. And then one year we did not."],
	["Jax", "No. ...No, you wouldn't have."], ["%s", "I am sorry, sir. She was the best of us."]],
	[["%s", "There was one more thing in with the last card. It is not addressed. It says, 'For whoever brings them all.' We have been passing it along the pipe ever since, to be ready."], ["Jax", "One more to go, then."]],
	[["%s", "That is thirteen, sir. That is all of them. You had better have this as well. It has been waiting. Deliver that one first. She would say so."], ["Jax", "Yeah. She would."]],
]

## Marina Vega's letter, opened when the thirteenth has been handed over.
const LAST := [
	["Pip", "Jax. That was the last one. There are none left. You can open it now."],
	["Mum's letter", "To whoever brings them all. If you're reading this, then you have done something I couldn't, and I have been trying for thirty years, so well done, and I hope you've eaten."],
	["Mum's letter", "I have a boy who jumps off things and a girl who counts them. If it's you, my loves, then I'm sorry I never said. I was ashamed of the thirteen. I made it a rule instead of a story, and that's an easy mistake to make."],
	["Mum's letter", "So here is the story. It was never about the parcels. It's that somebody, somewhere, is stood at a window. That's all it is. You go because they're stood at a window."],
	["Mum's letter", "Now it really is not one lost. Not once. Go home and tell your sister. All my love, always. Mum."],
	["Jax", "..."],
	["Pip", "Your eyes are leaking. I have a setting for that. It is called 'being here'."],
	["Jax", "Come on, Pip. Let's go and tell Rina."],
]

static func line(who: String, lines: Array) -> Array:
	var out := []
	for l in lines:
		out.append([who, l] if l is String else [who if l[0] == "%s" else l[0], l[1]])
	return out

## The errand for a world's station, in the same form as every other mission.
static func quest(id: String) -> Dictionary:
	var world := id.trim_prefix("um_")
	if not id.begins_with("um_") or not STATIONS.has(world):
		return {}
	var s: Dictionary = STATIONS[world]
	var tier := maxi(0, Game.WORLD_ORDER.find(world))
	return {
		"title": "Undermail: " + s["name"],
		"summary": "Under every world there is a sorting station of the old Tube Post, shut for forty-one years, with one letter still in it.",
		"stages": [
			{"text": "Get through the sorting halls to the postmaster's office", "marker": "um_office"},
			{"text": "Deliver the letter. " + s["address"], "marker": "npc_" + s["to"]},
		],
		"reward": {"xp": 180 + 40 * tier, "credits": 160 + 40 * tier},
	}

## What to show in the dialogue box for somebody (or something) that is not a person.
static func portrait(who: String) -> String:
	if who.ends_with(" letter"):
		return "undermail/gold_letter"
	for w in STATIONS:
		if STATIONS[w]["clerk"] == who:
			return "undermail/clerk"
	return ""

static func delivered() -> int:
	var n := 0
	for w in STATIONS:
		if Game.is_quest_done("um_" + w):
			n += 1
	return n

static func collected() -> int:
	var n := 0
	for w in STATIONS:
		if Game.is_quest_done("um_" + w) or Game.quest_stage("um_" + w) >= 1:
			n += 1
	return n
