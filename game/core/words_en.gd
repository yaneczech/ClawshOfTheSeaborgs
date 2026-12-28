class_name WordsEn
## The game in English. Not a translation word for word: every joke has to be one in English as well.
## The keys and the shape of every table are those of WordsCs; tests/words_test.gd keeps watch over that.

const SIDES := ["wreckers", "trenchers", "jellies", "kelpers"]
const NAMES := {"crab": "Crab", "shrimp": "Shrimp", "lobster": "Lobster", "hermit": "Hermit", "boxer": "Mantis", "fiddler": "Fiddler", "crayfish": "Crayfish", "isopod": "Isopod", "spiny": "Langouste", "charger": "Charger",
	"saw": "Chainsaw", "harpoon": "Harpoon", "battery": "Battery", "weight": "Dumbbell",
	"magnet": "Magnet", "bubble": "Bubble gun", "hammer": "Sledgehammer", "torch": "Blowtorch", "eel": "Electric eel", "mortar": "Mortar", "catapult": "Launch spring", "plunger": "Plunger", "rocket": "Rocket booty", "armor": "Reactive armor", "propeller": "Boat propeller", "speaker": "Bass box", "kit": "Last-gasp tin", "brew": "Energy drink", "glue": "Superglue", "espresso": "Espresso"}
const SHORT := {"saw": "Saw", "harpoon": "Harpoon", "battery": "Battery", "weight": "Dumbbell",
	"magnet": "Magnet", "bubble": "Bubbler", "hammer": "Hammer", "torch": "Torch", "eel": "Eel", "mortar": "Mortar", "catapult": "Spring", "plunger": "Plunger", "rocket": "Rocket", "armor": "Armor", "propeller": "Propeller", "speaker": "Bass", "kit": "Tin", "brew": "Drink", "glue": "Glue", "espresso": "Espresso"}
const NICKS := {"crab": "Digger", "shrimp": "Bang", "lobster": "Snips", "hermit": "Tin Can", "boxer": "Boxer", "fiddler": "Maestro", "crayfish": "Reverse", "isopod": "Cuddles", "spiny": "Antenna"}
const TRAITS := {"hermit": "Tin can: the first hit each round hurts 1 less.", "isopod": "Heavyweight: walks only 2 cells a turn.", "spiny": "No claws: its own attack can’t reach a neighbor."}
const STATES := {"bubbled": "In a bubble: a push sends it flying until it hits something.", "stuck": "Stuck: it can’t walk this turn, but it can still attack."}
const BIOMES := {
	"reef": ["Reef", "Sea currents and chasms."],
	"vents": ["Vents", "They blow every other round. Don’t stand close!"],
	"garden": ["Anemones", "Push somebody into one and they stick."],
	"wreck": ["Wreckage", "Plenty of walls, and more modules on the ground."],
}
const CREW := {"before": "Before: %s", "title": "Build your crew", "solo": "Pick your shell", "hint": "Use the {arrows|[pad:lb] / [pad:rb] buttons} to change creatures and modules. Who plays is set at the top of each panel.", "side": "Faction: a sign and a name, they all play the same. Pick the color beside it.", "worn": "equipped", "pocket": "in pocket", "empty": "This seat is free. Use the button above to put somebody in it.", "fight": "Fight", "shuffle": "Shuffle", "back": "Back"}
const ATTACKS := {
	"shove": ["Shove", "Hits a neighbor for 1 and pushes it to the side you choose."],
	"blast": ["Blast", "The first one in line within 3 cells flies back 2. Does no damage by itself."],
	"snip": ["Snip", "Hits a neighbor for 2 and rips off its claw."],
	"saw": ["Saw", "Hits a neighbor for 3 and rips off its claw."],
	"harpoon": ["Harpoon", "Hits the first one in line within 3 cells for 1 and reels it in."],
	"roll": ["Roll", "Rolls up to 3 cells and pushes whatever it runs into."],
	"punch": ["One-two", "Hits a neighbor twice for 1. Knock somebody out and you attack again."],
	"slap": ["Slap", "Hits a neighbor for 1 and moves it 1 cell around the fiddler. You pick the side."],
	"kick": ["Kick", "Hits a neighbor for 2 and hops back 1 cell. With nowhere to hop it only hits for 1."],
	"press": ["Press", "Hits a neighbor for 1. With a rock, the rim or anybody behind it, for 3."],
	"lunge": ["Lunge", "Hits for 2 at exactly 2 cells in line, over creatures and chasms. Not over rocks."],
	"magnet": ["Magnet", "Steals a rival’s back module within 3 cells. Pulls in loose modules from up to 4."],
	"bubble": ["Bubble", "Seals the first one in line within 3 cells in a bubble. One push and it flies until it hits something."],
	"hammer": ["Hammer", "Hits a neighbor for 1 and knocks it 2 cells straight back."],
	"plunger": ["Plunger", "Sticks to the first thing in line within 3 cells and pulls you there. Hits a rival for 1. Rocks and friends hold too."],
	"catapult": ["Catapult", "Hits a neighbor for 1 and throws it over your head, right behind you. Braced ones too."],
	"torch": ["Torch", "A flame 2 cells long: 2 damage to the first, 1 to the one behind. Friends too!"],
	"eel": ["Zap", "Hits for 1 in line within 2 cells and jumps to everybody next to the target. Friends too!"],
	"mortar": ["Mortar", "Hits for 2 at exactly 3 cells, over rocks and in any direction."],
	"plow": ["Bulldozer", "Hits a neighbor for 2 and plows it ahead for up to 4 cells."],
	"boom": ["Tsunami", "Hits every rival within 2 cells for 1 and throws them back 2."],
	"whirl": ["Blender", "Hits every rival around you for 3 and throws them back 1."],
	"trade": ["Moving day", "Swap places and modules with another creature. You can still walk and attack afterward."],
	"uppercut": ["Uppercut", "Hits a neighbor for 4 and throws it back 3."],
	"clap": ["Applause", "Spins all neighbors 2 cells around the fiddler, friends too. Rivals also lose 2 lives."],
	"tow": ["Tow Away", "Hits a neighbor for 3 and throws it over its back, up to 3 cells."],
	"hug": ["Group Hug", "Pulls the first rival in every line within 2 cells close and hits each for 2."],
	"skewer": ["Kebab", "Skewers every rival on the 2 cells ahead and hits each for 3."],
}
const TIPS := {
	"shove": "Look for a rock or a chasm diagonally behind your rival.",
	"blast": "When your rival is 1 or 2 cells from a chasm or a rock.",
	"snip": "On whoever holds the nastiest weapon.",
	"saw": "On the wounded, and on chargers.",
	"harpoon": "Across a chasm. Or to reel a victim in for a friend.",
	"hammer": "When a chasm or a rock is straight behind your rival.",
	"plunger": "Across a chasm, after a rival or away from one. Any rock will do.",
	"catapult": "When the chasm is behind you. And on anybody who is braced.",
	"torch": "When two rivals stand in a row.",
	"eel": "Into a crowd. Aim at the one with the most neighbors.",
	"mortar": "On anybody hiding behind a rock.",
	"roll": "When you are far away and your rival has a chasm behind.",
	"punch": "To finish off the wounded. Each one gives you another attack.",
	"slap": "Stand so that a rock or a chasm is next to both of you.",
	"kick": "Keep the cell behind you free. The hop also picks up what lies there.",
	"press": "Against a rock. A friend makes a good wall, too.",
	"lunge": "From behind a friend or across a chasm. Don’t get too close.",
	"magnet": "Steal the armor or the dumbbell first, then let a friend hit.",
	"bubble": "On somebody braced. Then have a friend push.",
	"plow": "When there is a long clear run behind your rival, ending in a chasm.",
	"boom": "In the middle of a crowd, ideally next to a chasm.",
	"whirl": "When at least two of them surround you.",
	"trade": "Take the best gear on the board and hit with it right away.",
	"uppercut": "On the strongest one, or on a charger.",
	"clap": "In the middle of a crowd, ideally close to a chasm.",
	"tow": "Keep the chasm behind you, not in front.",
	"hug": "With a chasm between you, they fall in on the way.",
	"skewer": "When two rivals stand one right behind the other.",
}
const TIP := "When: %s"
const DRILLS := {
	"snip": ["Rip and snap on", "Let the lobster snip off the crab’s hammer. Then fetch it with your own crab.", "Lose a claw and you lose your second attack. The module drops behind its owner, so keep somebody empty-clawed nearby."],
	"shove": ["Into the rock", "Shove the lobster into the rock to knock its battery off. The crab pushes diagonally; pick the side with the {mouse|[pad:move]}.", "A crash knocks off the back module and costs a life as well. Find the rock first, then the place to push from."],
	"blast": ["Into the chasm", "The crab has plenty of lives. One shot will do: blow it into the chasm.", "A chasm doesn’t count lives. The shrimp blows 2 cells straight ahead, so line up exactly opposite."],
	"roll": ["The long way round", "Roll the hermit into the shrimp and knock it down.", "Rolling gets you there and still pushes by 1. The path has to be straight and clear."],
	"punch": ["Two in one turn", "The mantis has to knock out both. After each knockout it may take a step and hit again.", "The mantis finishes off anything with 2 lives or fewer. Save it for last."],
	"slap": ["Round we go", "Send the crab into the chasm. The fiddler moves it around himself; pick the side with the {mouse|[pad:move]}.", "A slap doesn’t push away, it turns. Find the spot where the chasm is next to you and next to your victim."],
	"kick": ["Back it up", "Knock out the crab. The crayfish only kicks for 2 with a free cell behind it.", "The crayfish hops back after a kick. With a rock behind it, the kick is half as strong."],
	"press": ["Under pressure", "Knock out the lobster in one go. The press only hits for 3 with a rock behind the lobster.", "The wall need not be a rock. The rim or anybody will do, even a friend."],
	"lunge": ["Keep your distance", "Knock out the mantis. The langouste stabs at exactly 2 cells, so don’t walk right up to it.", "A lunge goes over chasms and over anybody at all. Only a rock stops it."],
	"harpoon": ["Mind the gap", "Stand opposite the mantis with the chasm between you. Now pull.", "The harpoon reels them in. Whatever lies between you, they will find it."],
	"hammer": ["Straight and far", "The chasm is two cells behind the hermit. Find the spot from which the hammer sends it there.", "The hammer knocks a target 2 cells straight away from you. A shove would fall short."],
	"torch": ["Two in a row", "Toast both with a single flame.", "The flame goes right through the first one. Stand next to it, with the second exactly behind."],
	"eel": ["Into the crowd", "Hit all three with one zap.", "A zap jumps to everybody next to the target. Aim for the middle and keep your friends away."],
	"mortar": ["Over the rock", "The shrimp is hiding behind a rock. You are too close, so back off.", "The mortar fires at exactly 3 cells, in any direction. Two steps away it is a paperweight."],
	"plunger": ["Flying plumber", "The mantis has 1 life left and there is a chasm between you. Get in line and stick to it.", "A harpoon pulls them to you, a plunger pulls you to them. You fly over the chasm and land right in front of the target."],
	"catapult": ["Up and over", "The crab is braced. Stand between it and the chasm and throw it behind you.", "The spring throws backwards, and bracing is no help against it. You want the chasm behind you, not behind your rival."],
	"propeller": ["Snip and scram", "Snip the crab’s saw off and go get it. With a propeller you keep your steps after attacking.", "Hit first, walk later. Every step before the attack is one you miss after it."],
	"crash": ["Heads together", "Knock the mantis into the crab. Both lose what is on their backs.", "A crash hurts both. Two rivals side by side are as good as a rock."],
	"speaker": ["Turn it up", "The crab has 3 lives and the lobster hits for 2. Bring the shrimp with the bass box next to it, then snip.", "The bass makes the first blow of everybody next to it harder. Bring the box first, then hit."],
	"magnet": ["Strip it first", "Armor swallows the first hit. Pull it off with the magnet, then let the lobster saw.", "Order matters: first the one who strips, then the one who hits."],
	"bubble": ["The stubborn crab", "The crab is braced and won’t budge. Seal it in a bubble, then blow.", "A bubble breaks the brace, and the victim flies until it hits something. Or falls off something."],
	"friend": ["Throw a friend", "The lobster is too far from the mantis. Pick the shrimp, {press Blast|press [pad:x] (Blast)} and blow the lobster over.", "It doesn’t hurt a friend and they keep their steps. To hit your own side you have to press the attack button first."],
	"bang": ["Tantrum", "All three are braced. Run in between them, {press Tsunami and click yourself|press [pad:rt] (Tsunami) and confirm with [pad:a]}.", "Nobody can brace against a tantrum. Save it for a moment when it hits several rivals."],
}
const DRILL := {"title": "Training", "menu": "Training", "rows": ["Own attacks", "Modules", "Combos"], "status": "Drill %d of %d", "count": "%d of %d", "back": "Back", "start": "Start drill %d", "here": "Start here", "on": "Continue here", "again": "Play again",
	"show": "Show me", "watch": "Watch this", "yours": "Now you", "retry": "Retry", "won": "Nailed it!", "missed": "Not quite", "missed_about": "Press Retry. Or let me show you.", "onto": "To the campaign", "more": "Next drill", "step": "Step %d of %d", "pause": "Step by step", "go": "Next step", "walks": "%s walks to the marked cell.", "hits": "%s uses %s.",
	"why": {"far": "%s is out of steps and can’t reach anybody. Get closer first, then attack.", "fall_none": "Nobody fell into the chasm. Stand so that it lies exactly in the direction of the hit.", "fall_held": "The rival is braced and nobody can move it. Break the brace first.", "fall_some": "Only %d of %d fell in. Find a spot from which you hit them all.",
		"out": "Knocked out %d of %d. Try another spot or another order.", "claw": "It still has its claw. Only a hit for 2 or more rips it off.", "wear": "The claw is on the ground, but nobody fetched it. Step on it with somebody empty-clawed.", "back": "The back module stayed on. The rival has to crash into something.", "back_some": "Only %d of %d lost what was on the back. Knock one into the other."}, "next": "Next", "all": "All drills"}
const BANG := {"name": "Tantrum", "about": "Fills up with everything your team loses. When full, one creature may use it, and nobody can brace against it.", "ready": "Ready!"}
const MODULES := {
	"saw": "Second attack: 3 damage to a neighbor.",
	"harpoon": "Second attack: reels in from 3 cells in line.",
	"battery": "The whole team gets one more step.",
	"weight": "Nobody can move it more than 1 cell.",
	"magnet": "Second attack: steals modules off backs.",
	"bubble": "Second attack: seals a rival in a bubble.",
	"hammer": "Second attack: knocks a neighbor back 2 cells.",
	"torch": "Second attack: a flame 2 cells long.",
	"eel": "Second attack: a zap that jumps around.",
	"mortar": "Second attack: over rocks, at exactly 3 cells.",
	"plunger": "Second attack: pulls you up to 2 cells to a target.",
	"catapult": "Second attack: throws a neighbor behind you.",
	"rocket": "Flies over rocks, crustaceans and chasms.",
	"armor": "Swallows the first hit and returns 1 up close. Crash into it and you take 2. Then it’s gone.",
	"propeller": "Use your leftover steps after attacking.",
	"speaker": "Friends next to it hit 1 harder with their first blow.",
	"kit": "Step on it to get back up to 2 lives.",
	"brew": "Step on it for 2 extra steps right away.",
	"glue": "Step on it to be braced until your next turn. You can still walk and attack.",
	"espresso": "Step on it and your team is 2 points closer to a tantrum.",
}
const NO_CLAW := ["Empty", "A claw weapon snaps on here."]
const CHARGER := "Lose both and you lose the match."
const GROUND := {
	"rock": ["Rock", "Crash into it and you lose your back module."],
	"abyss": ["Chasm", "Fall in and you’re gone."],
	"flow": ["Current", "At the end of the round it carries everything here 1 cell along."],
	"vent": ["Vent", "When it bubbles, it throws everybody around back 2 cells at the end of the round."],
	"anemone": ["Anemone", "Stops anybody. Push somebody in and they can’t walk next turn."],
	"crate": ["Crate", "Lands here next round."],
	"boil": ["Boiling water", "Be here at the end of the round and you lose 2 lives."],
	"soon": ["Warming up", "Next round the water boils here."],
	"hill": ["The Heap", "Have the most creatures here at the end of a round to score a point."],
	"exit": ["Counter", "This is where you need to get."],
}

const MOTTO := "Rip off your rival’s claw. Then hit them with it."
const MENU := {"campaign": "Campaign", "campaign_sub": "A warranty claim on the sea bed", "campaign_on": "Continue: %s", "play": "Match", "play_sub": "against friends or the computer", "resume": "Continue", "play_on": "%s · round %d", "learn": "Learn to play · drill 1", "anew": "New match", "net": "Network game", "help": "Settings and help", "quit": "Quit", "lift": "On the lift", "fresh": "Version %s is out", "fresh_sub": "Download from GitHub"}
const PICK := {"crowd": "You pick the rivals next", "versus": ["Two players, one computer", "You vs. computer · easy", "You vs. computer · medium", "You vs. computer · hard"], "title": "Which game?", "back": "Back", "tip": "Start here", "tip_next": "Try this next", "against": "Second player", "side": "You play", "learn": "Basics", "wild": "Gone wild",
	"facts": ["3 on 3", "3 on 3", "3 on 3", "1 on 1", "2 to 4 players", "first to 7", "first to 4"]}
const DRIVERS := ["nobody", "human", "computer: easy", "computer: medium", "computer: hard"]
const NET := {"title": "Network game", "host_title": "Host a game", "host_about": "The others connect to you. You pick the game, the sea bed and the rounds.", "host": "Host",
	"join_title": "Join a game", "join_about": "A game nearby shows up here by itself.", "by_hand": "Not here? Type in the address of whoever is hosting:", "join": "Join",
	"vpn": "Not in the same house? Everybody turn on the same VPN, such as Hamachi, ZeroTier or Tailscale. The game then treats it as a home network.",
	"looking": "Looking for games nearby…", "around": "Games nearby, just {click|pick one}:",
	"address": "Your address", "address_about": "Send it to the others. {Click|Press [pad:a]} to copy.", "copied": "Copied, now pass it on.", "offline": "This computer is not on any network.",
	"crowd": "Who’s here", "you": "You", "friend": "Friend %d", "boss": "Host", "hint": "Use the {arrows|[pad:lb] / [pad:rb] buttons} to change your creatures and modules. The others look after their own.", "free": "free seat", "pick": "Pick a game",
	"calling": "Calling…", "calling_about": "If this takes long, check the address and make sure no firewall is blocking the game.",
	"inside": "You’re in", "inside_about": "Waiting for the host to pick a game.",
	"nobody": "Nobody answers at this address.", "lost": "The connection was lost.", "address_bad": "That’s not an address. It looks like this: 25.10.20.30",
	"version": "You have different versions of the game.", "busy": "They’re already playing. Try again after the match.", "full": "No free seats there.", "fault": "The two games went out of step, so the match can’t go on.", "port": "Can’t host a game. Is one already running on this computer?",
	"wait": "Host is choosing", "again": "Waiting for the host", "yours": "Your turn", "plays": "Friend’s turn", "plays_sub": "The claw is in their court.", "gone": "Your friend left, the computer takes over.",
	"dropped": "Your friend lost connection", "back": "Your friend is back", "awaited": "Waiting for a friend", "awaited_sub": "They return through Network game.", "awaited_for": "The computer steps in in %d s.", "stand_in": "Let the computer play",
	"rejoin": "Return to the match", "reopen": "Open again", "reopen_sub": "%s, round %d", "returning": "Calling back…", "returning_about": "The connection dropped. The host keeps your seat for a while, and I keep trying.",
	"closed": "The host closed the match. You can return once it’s open again.", "left": "The host ended the game."}
const NETS := {"home": "home network", "hamachi": "Hamachi", "zerotier": "ZeroTier", "tailscale": "Tailscale", "radmin": "Radmin VPN"}
const GAMES := [
	["First game", "Walk, whack, rip, snap on."],
	["Second game", "Now with crates. Skip your attack and you brace."],
	["Free game", "Nine creatures, sixteen modules, four sea beds and tantrums."],
	["Duel", "One on one. Two attacks a turn and full pockets."],
	["Last Crab Standing", "Two to four players, no friends, boiling water."],
	["Scrap Value", "Points for anything you rip off. More crates."],
	["King of the Heap", "Hold the middle. Whoever stands there, rules."],
]
const BATTLE := {"end": "End turn", "sure": "Press again", "turn": "%s to play", "round": "Round %d of %d", "points": ["action points", "action point", "action points"], "far": "Out of reach", "near": "Too close, back off", "line": "Straight lines only", "blocked": "Something is in the way", "done": "Already attacked",
	"held": "Holding!", "torn": "Ripped off!", "out": "Knocked out", "fall": "Into the chasm", "broken": "Charger busted", "lost": "Gone", "soon": "next round", "chain": "Chain ×%d", "vent": "about to blow!", "stuck": "Stuck!", "burst": "Boom!", "again": "Again!", "spin": "Gotta go!", "espresso": "+%d to tantrum", "swap": "Swap", "brew": ["+%d steps", "+%d step", "+%d steps"], "glue": "Glued down!", "empty": "Done?",
	"steps": ["%d steps", "%d step", "%d steps"], "hits": ["%d attacks", "%d attack", "%d attacks"], "wasted": ["%d steps lost", "%d step lost", "%d steps lost"], "rest": ["%d left", "%d left", "%d left"], "other": "next target (%d/%d)", "side": "direction", "choose": "pick direction", "yes": "confirm", "no": "cancel", "aim": "click: confirm · right button: cancel", "can_hit": "Can still attack: %s", "can_walk": "Can still walk: %s", "nobody": "Nobody in reach", "target": "target",
	"boss": "The Manager", "pocket": "From the pocket!", "belt": "pocket", "no_belt": "pocket empty", "exit": "Filed!", "boil": "It’s boiling!", "thinks": "Computer’s turn", "plans": "Plotting something shellfish."}
const LEGEND := {"rounds": "%d more rounds, then remaining lives decide.", "last": "The last round. Remaining lives decide.", "score": "The numbers are points. First to %d wins.", "chargers": "The bolts are chargers still standing. Lose both and you lose the match."}
const GOALS := {
	"crew": "Knock out all rivals.",
	"chargers": "Knock out all rivals or destroy both chargers.",
	"score": "Ripped module 1 point, knockout 2. First to %d wins.",
	"hill": "Most creatures on the Heap scores the round. First to %d wins.",
	"survive": "Hold out until the end of round %d.",
	"reach": "Get somebody to a green cell. You have %d rounds.",
	"boss": "Knock out the Manager. You have %d rounds.",
	"last": "Last crab standing takes all. From round %d the water boils inward.",
	"duel": "One on one. Two different attacks per turn.",
	"boil": "Knock out everybody. From round %d the water boils inward.",
}
const RESULT := {"out": "rivals knocked out", "blown": "chargers destroyed", "won": "%s win", "draw": "Draw", "again": "Rematch", "menu": "Menu", "torn": "modules ripped off", "rounds": ["rounds", "round", "rounds"], "chain": "longest chain",
	"team": "The rivals ran off without their shells.", "chargers": "The rivals are out of juice, both chargers are gone.", "limit": "Out of rounds, remaining lives decided it.", "even": "The sea bed remains neutral. For now.",
	"last": "The rest are boiled, broken or on the run.", "score": "The most scrap in the pile.", "hill": "The Heap has a new king.", "points": "points", "go": "Continue", "retry": "Try again", "map": "To the map",
	"mission_won": "Approved", "mission_lost": "Denied"}
const TOYS := {
	"shell": {"name": "Shelly the scallop", "about": "Won’t open without make-up. Pearls are on loan only.", "acts": [
		["Well, hello!", "Come here often?"],
		["Shut it! I’m not made up!", "There. Now you may look."],
		["You want the pearl, don’t you?", "Ptooey!", "Bring it back, it’s rented."]]},
	"can": {"name": "Tenant in a can", "about": "Lives in a studio with no windows. And no pants.", "bar": "CENSORED", "acts": [
		["Occupied!"],
		["I’m in the shower!", "Pass me a towel."],
		["…", "CLOSE IT!", "This never happened."],
		["That’s it! I’m moving out!", "Nobody will find me here."]]},
	"star": {"name": "Starfish on shift", "about": "On a five-minute break. Since Tuesday.", "acts": [
		["Five-minute break."],
		["Four more.", "You’re in my light."],
		["Right. Back to work!", "I’m getting up. See that?", "That’ll do for today."]]},
	"anchor": {"name": "Joe’s anchor", "about": "Day three of fishing for a whale. This one.", "acts": [
		["Hey! Who did that?!", "Joe, are you touching the anchor?"],
		["Joe, we’ve got a bite!", "Joe, where’s your boot?", "Give it back!"],
		["Pull, Joe!", "It’s a whale, I can feel it!", "Joe. That’s our own anchor."]]},
	"tire": {"name": "Fish in a tire", "about": "Has no license. Has no memory either.", "acts": [
		["Once around and home!", "Beep. Beep. Beep."],
		["Road trip!", "Who put a wall here?!", "Ooh, a tire! Mine."],
		["Taking the garage with me!", "Look, I’m flying!", "…oh, carp."]]},
	"urchin": {"name": "Spike the urchin", "about": "Looking for a hug. No takers so far.", "acts": [
		["Hug?", "Sorry. Nerves."],
		["Look, a bubble!", "And that’s how they all end."],
		["Just a trim, please.", "…", "Stop staring. It grows back."]]},
	"duck": {"name": "Rubber duck", "about": "Lost its bathtub. The bathtub is relieved.", "acts": [
		["Squeak."],
		["…", "I know where you bathe."],
		["Pfffffffff!", "Blow me up again. Please."]]},
}
const FINDS := {"title": "Finds", "count": "%d of %d", "link": "Finds %d of %d", "pop": "Find %d of %d!", "back": "Back", "unknown": "Not found yet", "hint": "Now and then something moves in the reef around the board."}
const PAUSE := {"steam_native": "Steam Input · custom bindings", "steam_unbound": "Unbound", "steam_legacy": "Steam emulates Xbox. Icons refer to virtual outputs; check custom bindings in Steam.", "steam_first": "First attack", "steam_second": "Second attack", "steam_reset": "Whole board", "steam_up": "Up", "steam_down": "Down", "steam_left": "Left", "steam_right": "Right", "percent": "%d%%", "title": "Paused", "help": "Settings and help", "back": "Back to game", "done": "Done", "leave": "Leave match", "leave_drill": "Back to training", "leave_host": "It stays saved, reopen it in Network game", "leave_guest": "You can return while it’s being played", "leave_kept": "It stays saved, finish it later",
	"tabs": ["Game", "Controls", "Gamepad", "Rules", "Graphics"], "goal": "What this match is about", "keyboard": "Keyboard and mouse",
	"outputs": ["Stereo", "3D headphones", "Home cinema"],
	"names": {"output": "Audio output", "language": "Language / Jazyk", "music": "Music", "sound": "Sounds", "tempo": "Speed", "voice": "Ship computer", "comics": "Comics", "large": "Text in a match", "calm": "Camera motion", "updates": "New versions",
		"pad": "Button icons", "ends": "End turn", "buzz": "Vibration", "swift": "Camera speed", "dead": "Dead zone", "flipped": "Zoom"},
	"states": {"voice": ["talks", "keeps quiet"], "comics": ["drawings and banter", "off"], "large": ["larger", "normal"], "calm": ["calm", "full"], "updates": ["keeps an eye out", "doesn’t check"], "flipped": ["inverted", "up is closer"]},
	"abouts": {"output": "3D headphones use an IEM binaural mix. Home cinema preserves front stereo and adds room reflections to the surround speakers. It falls back to stereo on two channels.", "language": "The whole game switches at once.", "music": "Music in the menu and in a match.", "sound": "Hits, sea and buttons.", "tempo": "How fast every action plays out. Take as long as you like to think.", "voice": "Dry remarks of the ship over the board.", "comics": "Drawings on a hit and lines in balloons.", "large": "Cards, numbers and hints over the board grow by a fifth. Good for a small screen or a couch.", "calm": "No shaking, no swaying camera, no slow motion and no blinking.", "updates": "At start the game looks whether GitHub has a newer one. It sends nothing else.",
		"pad": "Detect the controller automatically or choose a layout if the symbols differ. Native Steam Input uses the actual action bindings.", "ends": "Holding means you never end a turn by accident. Two presses are easier if holding a button is hard for you.", "buzz": "Feel the hits, crashes and falls in your hands.", "swift": "How fast the right stick turns and zooms.", "dead": "Does the camera drift by itself? Turn this up, the stick is worn.", "flipped": "Which way on the right stick zooms in: up or down."},
	"version": "Version %s", "hold": "Hold…", "layout": "Layout", "ends": ["by holding", "by two presses"], "buzzes": ["off", "gentle", "full"], "lost": "Gamepad disconnected", "lost_about": "Plug it back in, or carry on with mouse and keyboard.", "marks": ["Automatic", "Xbox", "DualShock 4", "DualSense", "Switch Pro", "Steam Deck", "Generic"],
	"pad": "Gamepad", "pad_try": "Press anything and it lights up.", "pad_none": "none is connected"}
const PICTURE := {"title": "Graphics", "own": "Custom", "on": "on", "off": "off", "speed": "frames per second", "reset": "Reset to defaults",
	"names": {"window": "Display", "vsync": "VSync", "fps": "Frame rate limit", "preset": "Quality", "scale": "Scene resolution", "edges": "Anti-aliasing", "shadows": "Shadows", "ao": "Ambient occlusion", "glow": "Glow", "blur": "Distance blur", "fans": "Fans on the reef"},
	"window": ["Window", "Borderless", "Full screen"], "fps": ["Unlimited", "30", "60", "120", "144"], "preset": ["Low", "Medium", "High", "Ultra"],
	"scale": ["Automatic", "100%", "85%", "70%", "55%"], "edges": ["Off", "2×", "4×", "8×"], "shadows": ["Off", "Rough", "Fine", "Finest"], "vsync": "", "ao": "", "glow": "", "blur": "", "fans": ""}
const HELP := [
	["Turn", "Every creature has its own action points: 3 for steps (Isopod 2) and 1 for an attack, 2 in a duel. The last attack ends its turn: any steps left are gone, unless it wears a boat propeller."],
	["Ripping", "A hit for 2 or more takes the claw; a crash into a rock or a creature takes the back module. A ripped module softens the blow to just 1 life."],
	["Modules", "Step on a module and it’s yours. No room? {Click your own creature|Confirm on your own creature with [pad:a]} to swap. White supplies help right away."],
	["Bracing", "Skip your attack and you brace: nobody can move you and hits hurt 1 less. From the second game on."],
	["Tantrum", "Every loss makes your team angrier. When the meter is full, one creature lets it all out, and bracing won’t help. From the free game on."],
	["Winning", "Knock out all three rivals or destroy both chargers. After twelve rounds, remaining lives decide. Other games show their goal at the top."],
]
const KEYS := [["1  2  3", "two attacks and the tantrum"], ["Tab", "next creature"], ["Space", "end turn"], ["Z", "undo"], ["Q  E", "turn the camera"], ["Wheel", "zoom to the cursor"], ["W A S D", "move, or use the right button"], ["C", "whole board"], ["F11", "full screen"], ["Arrows  Enter", "menus without a mouse, Q and E change an option"]]
const KEYS_PAD := [["ls  dpad", "pick a cell"], ["a", "walk, hit, swap"], ["b", "cancel, undo"], ["x  y", "two attacks"], ["rt", "tantrum"], ["lb  rb", "next creature"], ["view", "end turn"], ["rs", "camera, press: whole board"], ["lt", "hint, next tip"], ["menu", "pause"]]
const PAD_MAP := {"lt": ["hint, next tip", ""], "lb": ["previous creature", "menus: change option"], "ls": ["pick a cell", "menus: choose"], "dpad": ["pick a cell", "menus: choose"],
	"rt": ["tantrum", ""], "rb": ["next creature", "menus: change option"], "y  x": ["two attacks", "again: next target"], "b": ["cancel, undo", "menus: back"], "a": ["walk, hit, swap", "menus: confirm"],
	"rs": ["turn and zoom", "press: whole board"], "view": ["end turn", ""], "menu": ["pause", "menus: main button"]}

const LESSONS := [
	[
		["Walk", "{Click a glowing cell|Pick a glowing cell with the [pad:move] and confirm with [pad:a]}.", "move"],
		["Whack", "Walk up to a rival and {click it|pick it and confirm with [pad:a]}. You’ll see what happens before it does.", "attack"],
		["Rip", "The lobster rips off claws. The shrimp and the crab knock things off backs: push a rival into a rock.", "read"],
		["Snap on", "Step on a module on the ground and it’s yours.", "read"],
		["End turn", "All done? {Hand the mouse to your rival|End your turn with [pad:end] and pass the gamepad}.", "turn"],
	],
	[
		["Crate", "Where you see the shadow, a module or a healing tin drops next round. Be there first!", "read"],
		["Bracing", "Skip your attack and you brace. You can’t be moved and hits hurt less.", "turn"],
	],
	[
		["Who does what", "Point at a creature or a cell and read about it.", "read"],
		["Tantrum", "Every loss makes your team angrier. When the meter is full, one creature gets its biggest hit{.| with [pad:rt].}", "read"],
		["Your crew", "Everybody has their own trick. Try linking them into a chain!", "attack"],
	],
	[
		["Two attacks", "You may attack twice per turn, a different way each time{.| ([pad:x] and [pad:y]).} You keep your steps in between.", "attack"],
		["Pocket", "What’s in your pocket goes on an empty slot at the start of your turn.", "read"],
	],
	[
		["All for one: you", "Two attacks per turn, spare parts in your pocket and no friends.", "read"],
		["Boiling water", "From round three the edge boils. Stay in it and you lose 2 lives every round.", "read"],
	],
	[["Scrap Value", "A ripped module is worth one point, a knockout two. The score is at the top.", "attack"]],
	[["The Heap", "The yellow cells in the middle are the Heap. Whoever has more creatures there scores at the end of the round.", "move"]],
]
const NEXT := "Next"
const SKIP := "Skip"
const GOT_IT := "Got it"

## What comes from the stands: when it goes well for theirs, and when it does not.
const CROWD := {
	"joy": ["Rip it off!", "Do it again!", "I'm recording this!", "Claws up!", "That's MY crustacean!", "That's how it's done!", "Turn up the volts!"],
	"woe": ["I want a refund!", "The ref is a blobfish!", "Nothing some wire can't fix.", "Don't look, kid.", "It's fine, it has eight of them.", "I left my kids with a squid for this."],
}
const SHOUTS := {
	"tear": ["Crunch!", "Rrrip!", "Yoink!", "Snap!", "Mine!"],
	"bump": ["Wham!", "Bonk!", "Thud!", "Crash!", "Clonk!"],
	"out": ["Shell shock!", "De-shelled!", "Peeled!", "Lights out!"],
	"fall": ["Splash!", "Bye-bye!", "Whoops!"],
	"burst": ["Kaboom!", "Blam!"],
	"charger": ["Boom!", "Short circuit!"],
}
const QUIPS := {
	"out": {"any": ["Mommy, I want to go home!", "Don’t look, I’m naked!", "That was a company shell!", "Call my insurance!", "I was only filling in anyway.", "Let me know how it ends!"],
		"lobster": ["Fine, but NOT the hot tub!"], "hermit": ["That can was a rental!"], "shrimp": ["Bang… and it was me."], "crab": ["I’m leaving. Sideways, but leaving."], "boxer": ["Who threw in the towel?"], "fiddler": ["No encore, then."], "crayfish": ["I’m leaving. Backwards, so I can watch you."], "isopod": ["I’m leaving. And nobody hugged me."], "spiny": ["Losing signal!"]},
	"fall": {"any": ["I’m in over my head…", "This wasn’t on the maaaap!", "I’ll send a postcard!"]},
	"tear": {"any": ["Hey! That was screwed on!", "Give it back, I have the receipt!", "That was a gift from Grandma!", "I’m still paying that off!", "Ow. And also ow."],
		"lobster": ["That was my right-claw man!"], "crab": ["Now I can’t even scoop sand!"], "shrimp": ["Thieves!"], "hermit": ["Me too? All I have is a can!"], "boxer": ["Below the belt!"], "fiddler": ["Who cut my bass?"], "crayfish": ["Who parked in my claw?"], "isopod": ["How do I hug now?"], "spiny": ["That was my only claw!"]},
	"snap": {"any": ["Fits like a claw!", "Finders keepers.", "Still warm.", "Exactly my size.", "No need to wrap it, thanks."],
		"lobster": ["Proper cutlery at last."], "crab": ["I can carry that. That too."], "shrimp": ["Now it’ll REALLY go bang!"], "hermit": ["There’s always room in the can."], "boxer": ["Moving up a weight class!"], "fiddler": ["Finally, a proper instrument."], "crayfish": ["I can tow this. And that."], "isopod": ["Let’s squeeze it and see."], "spiny": ["A claw at last! Sort of."]},
	"use": {"any": ["Expired? So is everything down here.", "I can feel all ten legs again.", "I ate the instructions too.", "Tasty. Is there another one?"], "espresso": ["I can hear colors.", "Why is everybody talking so slowly?", "One more and I can see tomorrow.", "I am calm. Perfectly calm. CALM."]},
	"refit": {"any": ["I’ve got a spare!", "Always pack a spare.", "Pockets aren’t just for keys."]},
	"bump": {"any": ["Who put a rock here?", "It’s nothing, I’ve always had that dent.", "Ow, my back!", "I’m better at parking, honest."], "hermit": ["Another dent for the collection."]},
	"held": {"any": ["Not budging.", "Is that all?", "That tickles.", "Try again, I’ll wait."]},
	"bubble": {"any": ["Hello? Bad signal in here.", "Please don’t tap the glass!", "Careful, fragile!"]},
	"stuck": {"any": ["It’s holding my hand!", "It’s either love or glue.", "Sorry, I’m taken!"]},
	"burst": {"any": ["So that’s what single-use means.", "My antennae are ringing!"]},
	"scald": {"any": ["Who added the bay leaf?", "Hot! Hot! Hot!"], "lobster": ["I know this recipe. I don’t like it."]},
	"exit": {"any": ["Hi, this will only take a minute!"]},
	"win": {"any": ["And now, lunch!", "Who’s next?", "I’m keeping the screws.", "Told you it’d work. Sideways.", "Claws down, losers!"]},
	"turn": {"any": ["Shell we?", "I’m hungry and I have a harpoon.", "Play with fire, get steamed.", "I feel like ripping something off today.", "An eye for an eye, a claw for a claw."],
		"lobster": ["Freshly sharpened."], "crab": ["Move it, wide load!"], "shrimp": ["Cover your ears."], "hermit": ["I’d rather stay home. Oh wait, I am home."], "boxer": ["Left, right, form a line, please."], "fiddler": ["And here comes the chorus!"], "crayfish": ["Beep. Beep. Beep."], "isopod": ["Who needs a hug?"], "spiny": ["Two steps back, please."]},
}

const COMPUTER := {
	"bang": ["Recommended dose of rage exceeded.", "This use is not covered in the manual.", "Safety valve open. All of them."],
	"charger": ["Charger disconnected. The bill is in the mail.", "Power outage. Try turning it off and on again.", "The fuses are fine. The charger is not."],
	"fall": ["A crew member has left the map.", "The chasm reports a new arrival."],
	"out": ["Shell removed. Please look away.", "Crew fleeing without pants.", "Employment terminated by mutual agreement.", "Thank you for your service. Return the shell to reception."],
	"lost": ["Module dropped into the chasm. Claim denied.", "Module filed in the deep archive."],
	"claw": ["Claw detached. Not covered by warranty.", "Caution, claw at large.", "One claw missing. Please check your pockets.", "Claw under new ownership. Paperwork is up to you."],
	"back": ["Back module released. One screw left over.", "The cargo has shifted. A lot.", "Back empty. Your spine says thanks."],
	"burst": ["The armor worked. Once."],
	"stuck": ["A crew member is in a relationship with an anemone."],
	"erupt": ["Underfloor heating is on."],
	"bubble": ["Crew member wrapped for shipping."],
	"attract": ["Magnet: what’s yours is mine."],
	"snap": ["Non-original part detected. Works better.", "Foreign module accepted. The password was 1234.", "Hardware update installed by force."],
	"use": ["Supplies issued without a stamp.", "Used. Please recycle the packaging."],
	"crate": ["Parcel delivered. No signature required."],
	"boil": ["Water temperature: soup.", "Lobsters are kindly asked to remain calm."],
	"scald": ["Somebody is cooking. I suggest garlic butter."],
	"join": ["Reinforcements are here. Unannounced, as always.", "Another customer in line."],
	"refit": ["Spare part taken out of a pocket. Clever."],
	"furious": ["The crew is upset. Tantrum ready.", "Boiler pressure: enough."],
	"hurt": ["Hit."],
}
## While the game starts and while a match is being built. `lines` belong under the passes: "any" is for whoever has none of their own.
const LOADING := {"start": "Taking photos for the staff passes…", "secret": "CENSORED", "going": "Diving to",
	"lines": {"any": ["Please do not smile.", "Valid until caught.", "Any likeness is accidental."],
		"crab": ["Won't face forward. Only sideways.", "Licensed to drive: diggers."], "lobster": ["Claws out of the frame, please.", "Allergies: boiling water."],
		"shrimp": ["The lens cracked. Once more.", "Distinguishing marks: loud."], "hermit": ["Permanent address: his back.", "Take the can off, please. No?"],
		"boxer": ["The photographer is back next week.", "Sees us. All of us. At once."], "fiddler": ["He waved. Blurry again.", "The eyes did not fit in the frame."], "crayfish": ["Freshwater only. Brings his own.", "Came in last. Says he was reversing first."], "isopod": ["Has not eaten in five years. Not hungry, he says.", "Came for a hug. The photographer is lying down."], "spiny": ["The antennae did not fit. Neither did the rest.", "Gets seventy channels. Nothing on."], "giant": ["Does not fit in the picture."], "toy": ["Lost property. No peeking."],
		"saw": ["Hand luggage."], "harpoon": ["An extension cord for fish."], "battery": ["Charged. Please don't lick."], "weight": ["We start on Monday."],
		"magnet": ["It wiped our memory card."], "bubble": ["Ages three and up."], "hammer": ["For delicate mechanisms."], "torch": ["Burns underwater. Don't ask."],
		"eel": ["230 volts, pedigree enclosed."], "mortar": ["Mail. Delivered from above."], "catapult": ["All right, who sat on it?"], "plunger": ["Used only once. Don’t ask."], "rocket": ["No sitting down in this one."], "armor": ["Single use. Literally."], "propeller": ["Posed for one picture. Then left."], "speaker": ["The neighbors complained. Not anymore."],
		"kit": ["Only slightly expired."], "brew": ["Gives you fins."], "glue": ["The pass is stuck to the desk."], "espresso": ["Sleep is for fish."],
		"reef": ["Sunny flat, running water everywhere."], "vents": ["Flat with underfloor heating."], "garden": ["A clingy neighbourhood."], "wreck": ["Needs a little work."]},
	"dive": ["Are we there yet? How about now?", "Who had the submarine keys last?", "No seat belts. The shell will do.", "Back in a moment. Sideways.", "Did I leave the oven on?", "I read the manual. Nice pictures.",
		"Complaints in writing only.", "If you have no claw, raise a claw.", "Just try to look expensive.", "Pressure in your ears? Performance pressure."]}
const CHAINS := {4: "Two-for-one service!", 6: "Free full overhaul!", 8: "EVERYTHING MUST GO!"}
