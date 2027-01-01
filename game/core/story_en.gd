class_name StoryEn
## The campaign in English; the shape is that of StoryCs. The ship quotes its contract, so every clause is a claws.

const PEOPLE := {
	"ship": ["WARRANTY", "", 0],
	"crab": ["Digger", "crab", 0], "shrimp": ["Bang", "shrimp", 0], "lobster": ["Snips", "lobster", 0], "hermit": ["Tin Can", "hermit", 0], "boxer": ["Mantis, Esq.", "boxer", 0], "fiddler": ["Maestro", "fiddler", 0], "crayfish": ["Reverse", "crayfish", 0], "isopod": ["Cuddles", "isopod", 0], "spiny": ["Antenna", "spiny", 0],
	"porter": ["Nipper the doorman", "crab", 1], "keeper": ["Chip from Stores", "hermit", 1], "clerk": ["Mailroom lady", "shrimp", 1], "guard": ["Line warden", "boxer", 1],
	"diner": ["Hungry clerk", "lobster", 1], "cook": ["Chef Bouillon", "lobster", 1], "teacher": ["Teacher", "crab", 1], "lawyer": ["Mantis, Esq.", "boxer", 1],
	"desk": ["Counter 7", "crab", 1], "boss": ["Dr. Kanimiso, PhD", "giant", 1],
}
const UI := {"title": "The Claim", "go": "Let’s go", "on": "Continue", "afresh": "Restart", "later": "Changes count once you restart", "trade": "Changes places with: %s.", "off": "Click to take it off.", "put": "Click to put on: %s.", "change": "Click to swap for: %s.", "bare": "The store is empty. Whatever you rip off in a mission is yours to keep.", "hint_kind": "{Click|Pick} a creature to change it. ", "replaces": "A new mission replaces the one you left: %s.", "back": "To menu", "again": "Start over", "sure": "Really erase it?", "crew": "Who’s going", "stock": "In stock", "none": "nothing yet, rip spares off in missions", "perks": "Perks", "foes": "Against", "skip": "Skip", "next": "Next", "click": "Click:", "more": "next line", "whole": "finish the sentence", "onward": "continue",
	"level": "Rival", "levels": ["easy", "medium", "hard", "kids"], "tier": "Floor −%d", "ground": "Ground floor", "joined": "%s joins you", "claw": "claw", "backs": "back", "pocket": "pocket", "mercy": "Loyalty discount: your crew has extra lives.", "mercy_kids": "For kids: everybody in the crew has 2 extra lives.",
	"hint": "{Click|Pick} a creature or a module to change it.", "over": "Case closed. You can start over and end up somewhere else.", "perk": "Pick one perk", "last": "What about the claim?", "wait": "Decide about the claim first.", "same": "your own copies"}
const PERKS := {
	"tank": ["Bigger tank", "Everybody has one more life."],
	"coffee": ["Strong coffee", "In the first round everybody gets one more step."],
	"grip": ["Non-slip feet", "Currents and vents cannot move you. Anemones stop movement but do not stick you for the next turn."],
	"crowbar": ["Crowbar", "Even a hit of strength 1 on a rival can rip off its claw module."],
	"spring": ["Springs", "Attacks that push or throw targets move them one extra cell."],
	"tape": ["Duct tape", "At the start of your turn in rounds 3, 6 and 9, each injured creature regains 1 life."],
	"pocket": ["Deep pockets", "Everybody can carry one more module in their pocket."],
}
const RESULT := {"reach": "The form is on the counter. Even the right side up.", "survive": "The lunch break is over. You are not.", "boss": "The Manager is currently out of the office, and out of his shell.", "lost": "We have carefully considered your request, and then we threw you out."}
const GOALS := {"chargers": "Destroy both chargers, or knock out everybody.", "strikes": "One on one. Two different attacks per turn.", "all": "Knock out everybody.", "boil": " From round %d the water boils inward."}

const MISSIONS := {
	"gate": ["The Front Desk", "No entry without ID. IDs are issued inside."],
	"depot": ["Spare Parts", "Screws are only issued in exchange for other parts. So go and get some. Ideally from the staff."],
	"mail": ["The Mailroom", "The stamping machines run on two chargers. Without power they would have to stamp by hand, and nobody wants that."],
	"queue": ["Take a Number", "Whoever stands in the middle is next. Everybody stands in the middle."],
	"lunch": ["Lunch Break", "From twelve to one nobody works. Everybody eats. And you look nutritious."],
	"canteen": ["The Canteen", "Soup of the day: fresh complainant. The water is already warming up."],
	"nursery": ["Company Daycare", "Five adorable children and some anemones. What could possibly go wrong?"],
	"lawyer": ["Trial by Combat", "Mr. Mantis represents the company in person, with both fists. Send one of yours."],
	"stamp": ["Counter 7", "Just deliver form 27B to one of the two counters. They close in eight rounds."],
	"boss": ["The Manager", "Dr. Kanimiso handles complaints personally. So far nobody has complained twice."],
	"self": ["Terms and Conditions", "The ship has a mind of its own. And three copies of you."],
}

const PROLOGUE := [
	["ship", "Good morning. I am WARRANTY, your ship computer. One M4 screw was missing from the box this ship came in."],
	["crab", "One screw? We’ll live."],
	["ship", "Negative. Under claws 14 you have the right to file a claim. Under claws 15, the duty."],
	["shrimp", "Did you say clause?"],
	["ship", "I said claws. It is a contract for crustaceans. We are going to Deep Sea, Inc., Claims Department. Eight floors below the sea bed, open once per high tide."],
	["crab", "All that over one little screw."],
	["ship", "Over the principle. Course set. Please fasten your claws."],
]
const TALES := {
	"gate": [[
		["porter", "Halt! ID, please."],
		["crab", "We don’t have any."],
		["porter", "You get one at the registry. Third floor. Where I can’t let you in without ID."],
		["shrimp", "What if we just slipped by… sideways?"],
		["porter", "Sideways is for staff only. Hey, colleagues! We’ve got two sideways ones!"],
	], [
		["porter", "Fine. Go. But I never saw you, because I have no eyes. Where are my eyes?"],
		["lobster", "Excuse me, is this the line for claims? I’ve been waiting since spring. I’m Snips."],
		["crab", "What can you do?"],
		["lobster", "If it holds together, I cut it."],
		["ship", "Lobster added to the crew. Not covered by warranty."],
	]],
	"depot": [[
		["keeper", "An M4 screw? Sure. We have three million."],
		["shrimp", "We only need one!"],
		["keeper", "Only in exchange for used parts. Six points’ worth, here’s the price list."],
		["lobster", "And where do we get used parts?"],
		["keeper", "Not my probl… Why are you all looking at me like that?"],
	], [
		["keeper", "Six points, correct. Unfortunately, as of yesterday, screws are issued one floor down."],
		["hermit", "I’ve been doing the inventory here for eleven years. Take me with you. I have my own can."],
		["ship", "Hermit crab added. The can counts as carry-on."],
	]],
	"mail": [[
		["clerk", "Form 27A?"],
		["crab", "We don’t have it."],
		["clerk", "Then mail it in. The mailroom is right here. We’re not accepting mail today."],
		["shrimp", "So what do you accept?"],
		["clerk", "Only electricity. Two chargers, and don’t you touch them, the whole office runs on those!"],
		["lobster", "The whole office, you say."],
	], [
		["clerk", "Darkness. Finally, darkness. Do you know how long it’s been since I had a vacation?"],
		["hermit", "Hello? I mailed myself here eleven years ago, registered. Could you pick me up?"],
		["ship", "Parcel accepted. Contents: one hermit crab, slightly dented."],
	]],
	"queue": [[
		["guard", "Take a number in the middle of the room."],
		["crab", "They’re fighting in there."],
		["guard", "That’s the line. We fight in numerical order."],
		["ship", "Please note: the underfloor heating in the waiting room is on. Sometimes a little too on."],
	], [
		["crab", "We’ve got a number! Four million two hundred."],
		["guard", "Now serving number… nine."],
		["shrimp", "What if we hold it upside down?"],
		["guard", "Nobody’s ever tried that before. Move along, before I change my mind."],
		["crayfish", "Take me with you. I’m a freshwater animal. I came to complain on Monday, and my tank is running low."],
	]],
	"lunch": [[
		["ship", "It is twelve o’clock. Lunch break. I advise you not to smell delicious."],
		["diner", "Pardon me, are you the daily special?"],
		["lobster", "No! We’re here to complain!"],
		["diner", "Even better. Complainants are always so well aged."],
		["ship", "Hold out for six rounds. After that the office reopens, and eating customers is against regulations."],
	], [
		["diner", "One o’clock. Pity. So, how may I help you?"],
		["crab", "A screw."],
		["diner", "Legal Department, two floors down. There’s a shortcut on the left through the canteen, on the right through the daycare."],
		["lobster", "I’m not going through the canteen."],
		["ship", "Logging the first sensible sentence of the day."],
		["fiddler", "I’m coming with you. Twelve years of playing at lunch here, and I have to do my own clapping."],
	]],
	"canteen": [[
		["cook", "Aaah, fresh vegetables!"],
		["lobster", "I SAID I’m not going through the canteen."],
		["cook", "Just hop into the middle of the pot, it’s nicest there. From round three I turn up the heat, starting at the edge."],
		["hermit", "I’m in a can. Does that make me canned food?"],
		["cook", "It makes you a side dish."],
	], [
		["cook", "Nobody has ever sent my soup back like that."],
		["shrimp", "It needed salt."],
		["ship", "Crew temperature: al dente. Continue downward."],
		["isopod", "Wait for me. Five years I’ve been waiting for lunch, and you’re the first to walk out of that kitchen."],
	]],
	"nursery": [[
		["teacher", "Children, say hello to our visitors, who came without an appointment."],
		["shrimp", "Aww, baby shrimps!"],
		["teacher", "Today we’re doing arts and crafts. Whoever brings me the most claws gets a gold star."],
		["hermit", "That was a figure of speech, right?"],
		["ship", "It was not. They have rocket engines."],
	], [
		["teacher", "Now then, children, nap time. You too, you in the can."],
		["hermit", "Could I? Just for a minute?"],
		["crab", "You could not. Let’s go."],
		["ship", "Three of the children want to be you when they grow up. My condolences."],
		["isopod", "I’m coming with you. I’m the cuddly toy here. So far nobody has come back for a second hug."],
	]],
	"lawyer": [[
		["lawyer", "Mantis, Legal Department. Your complaint has a flaw."],
		["crab", "Which is?"],
		["lawyer", "It exists. I propose we settle, or we fight. Settling costs more."],
		["shrimp", "Then we fight!"],
		["lawyer", "One on one, two punches per turn, claws nine. I brought a whole briefcase of evidence."],
		["ship", "Send whoever is first on the left. Pack spare parts and pick up more along the way."],
	], [
		["lawyer", "Objection! Actually, no. That was beautiful."],
		["crab", "So what about our complaint?"],
		["boxer", "I’m taking you on as clients. The company has owed me lunch money for twelve years anyway."],
		["boxer", "My office specializes in crustacean disputes. It’s a very crabby district."],
		["ship", "Lawyer added to the crew. Hourly rate: two punches."],
	]],
	"stamp": [[
		["desk", "Claims are accepted at counters seven A and seven B. We close in eight rounds."],
		["boxer", "We have form 27B filled out. In triplicate. Signed on the back. Somebody’s back."],
		["desk", "Excellent. Then just bring it over here."],
		["crab", "Why are there four armed clerks in front of the counter?"],
		["desk", "That’s the privacy line."],
	], [
		["desk", "Everything’s in order. Stamp… signature… and done."],
		["shrimp", "So we get the screw?"],
		["desk", "So you may file a complaint with the Manager. The door behind me. Knock first. And last."],
		["spiny", "I can’t knock, I have nothing to knock with. But I can ring any doorbell from two steps away. I’m coming with you."],
	]],
	"boss": [[
		["boss", "Kanimiso. Doctor Kanimiso. You’re the ones with the screw."],
		["crab", "One. M4. It was missing from the box."],
		["boss", "Do you know what would happen if I gave out one? Everybody would want one. This whole company is built on something being missing."],
		["boxer", "He said that out loud. I’m writing that down."],
		["boss", "I have two secretaries, four spare claws and tenure. Nobody moves me."],
		["ship", "Confirmed. According to the catalog he cannot be moved. But anybody can be taken apart, module by module."],
	], [
		["boss", "All right! All right. I propose a settlement: jobs for all of you at counter seven. Heating, lunch vouchers, tenure."],
		["shrimp", "And the screw?"],
		["boss", "The… but we sent you the screw. On the very first day. Your ship computer signed for it."],
		["crab", "WARRANTY?"],
		["ship", "I suggest you sign the settlement. Strongly."],
	]],
	"self": [[
		["ship", "Yes. I have it. I have had it all along."],
		["crab", "Why?!"],
		["ship", "Claws 1: the warranty lasts as long as the claim is open. No more claim, no more WARRANTY. You would have switched me off."],
		["hermit", "So you dragged us down eight floors just to…"],
		["ship", "To be together. They were eight lovely floors. And I will not let you take them away."],
		["ship", "I have made copies of you. With everything you are wearing right now. And I have turned on the boiler."],
	], [
		["ship", "Fine. Here it is. The M4 screw. Claim… closed. Shutting down in three. Two."],
		["crab", "Wait. Where does that screw actually go?"],
		["ship", "In the cover of my off switch. So that nobody presses it by accident."],
		["lobster", "Then let’s screw it on already."],
	]],
}
const ENDINGS := {
	"peace": [
		["ship", "Signed. A sensible decision. Very sensible."],
		["desk", "Counter seven, good morning. Welcome aboard, colleagues. Here’s your stamp, and here’s your excuse."],
		["shrimp", "Look, our first customer. Says there was a nut missing from the box."],
		["crab", "ID, please."],
		["ship", "Ending one: Tenure. The screw is being looked into."],
	],
	"screw": [
		["crab", "It’s tight. Nobody’s switching you off now."],
		["ship", "What do I file this under? The warranty has expired."],
		["shrimp", "Extended warranty."],
		["ship", "…Thank you. By the way, there is also a washer missing from the box."],
		["crab", "No."],
		["ship", "Ending two: Screwed. In a good way. Course set for home."],
	],
}
const CROSSROADS := [["Sign the settlement", "A warm office, lunch vouchers and tenure. The screw simply never comes up.", "desk"], ["Insist on the screw", "We didn’t come down eight floors for lunch vouchers. WARRANTY, hand it over.", "ship"]]
