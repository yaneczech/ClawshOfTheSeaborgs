# Clawsh of the Seaborgs

[Česky](README.md)

![The game logo and a lobster in a workshop on the sea bed](docs/titul.jpg)

**Tactical hex brawl of cyborg crustaceans on the sea bed.** Rip off your rival’s claw, snap it on and hit them with it.

![A lobster with a chainsaw rips off a crab’s hammer](docs/urvi.webp)

**▶ Teaser, one minute with sound.** Click the picture to play it on the [game’s page](https://yaneczech.github.io/ClawshOfTheSeaborgs/en/):

[![Play the teaser](docs/teaser.jpg)](https://yaneczech.github.io/ClawshOfTheSeaborgs/en/)

- **Nine creatures, sixteen modules, five sea beds.** Whatever your rival is wearing could soon be yours. Finish all ten achievements and a tenth creature joins you.
- **You see every move in advance.** The game shows the damage, the direction of the push and where the ripped module lands. No dice anywhere. Point at a rival to see how far they can reach, too.
- **Five game modes and a campaign** with eleven missions and two endings.
- **Mouse or gamepad,** Xbox or PlayStation. Menus work with the arrow keys too.
- **Larger text and a calm picture,** for whoever wants them.
- **Spatial music for headphones.** In Settings and help → Game → Audio output, choose Stereo, 3D headphones or Home cinema.
- **On one computer, on a home network or over the internet,** against friends, against the computer, or both at once.

| | |
|---|---|
| ![A match showing what an attack will do](docs/ovladani.jpg) | ![Tsunami, the shrimp’s biggest hit](docs/tresk.jpg) |
| ![A hermit crab flying into a chasm](docs/propast.jpg) | ![The campaign boss](docs/sef.jpg) |

## How to get it
There are three packages in [release 0.7.1](https://github.com/yaneczech/ClawshOfTheSeaborgs/releases/tag/v0.7.1). Nothing to install. For Windows the game is also in the [Microsoft Store](https://apps.microsoft.com/detail/9NXKVMG64CM2), without any warning, though new versions get there a little later. The game speaks Czech and English.

| Computer | File | First start |
|---|---|---|
| Mac (Apple and Intel) | `Clawsh-0.7.1-mac.zip` | Unzip, drag to Applications and confirm that you want to open it. Notarized by Apple. |
| Windows (64-bit) | `Clawsh-0.7.1-windows.zip` | Unzip and run. On the blue window choose “More info” and “Run anyway”; the game isn’t signed there. |
| Linux (64-bit, x86-64) | `Clawsh-0.7.1-linux.zip` | Unzip and run `Clawsh.x86_64`. Grant execute permission if needed. |

The first start takes a while, the graphics are being prepared. Begin with the **First game** card, it teaches you all you need.

## How to play
- Two factions face each other: the orange **Wreckers** and the blue **Trenchers**. Each wears its sign on shell and claw. They differ in looks only, not in rules. You pick the sign and the colour separately, and the **Jellies** and **Kelpers** are up for grabs too.
- Each side has three crew slots and two chargers. A regular creature walks up to 3 cells in a turn and then attacks once.
- **A hit for 2 or more takes the claw, a crash takes the back module.** A ripped module softens the blow to at most 1 life and drops to the ground.
- Step on a module on the ground and it’s yours. No room? Click your own creature to swap.
- Crates also drop white supplies that help as soon as you step on them: the **last-gasp tin** restores up to 2 lives, the **energy drink** adds 2 steps, the **superglue** braces you and the **espresso** brings your whole team closer to a tantrum.
- **Tantrum:** a team gets one piece of anger for every lost life and ripped module, and two for a fall into a chasm. With seven (four in a Duel and in Last Crab Standing) one creature may use its biggest hit. From the free game on, in every mode and in the campaign.
- You win by knocking out the entire rival crew or destroying both chargers. After 12 rounds, remaining lives decide.
- The **First game** teaches you to walk, whack, rip and snap on. The **Second game** adds crates and bracing: skip your attack and nobody can move you, and hits hurt 1 less. The **Free game** opens everything: build your crew, give it modules and pick the sea bed. “Shuffle” draws it all again.

Before you click, the game shows the damage, the direction of the push, and which module flies off and where. You can undo steps until you attack.

![Five sea beds: reef, vents, anemones, wreckage and Crabukicho](docs/dna.jpg)

### Training
Forty-three short one-turn situations cover every attack and tantrum, 16 modules, 4 supplies and the tricks of the sea bed. Two of them open with the tenth creature. They are arranged in six groups across two pages. If it doesn’t work out, press **Retry**, or have the game show you. During a match, point at an attack button to read when to use it.

### Other modes
- **Duel:** one on one, two different attacks per turn, three spare modules in your pocket.
- **Last Crab Standing:** two to four players, all for themselves. From round 3 the water boils from the edge and the board shrinks.
- **Scrap Value:** one point for a ripped module, two for a knockout, first to seven.
- **King of the Heap:** whoever has more creatures in the middle at the end of a round scores. First to four.

Any seat can be taken by a human or by a computer: for kids, easy, medium or hard.

### Network game
One player hosts under **Network game** and up to three can join. Everybody needs the same version. You can chat during the match, and the host can limit the time per turn.

**Over the internet:** the host picks this option, gets a nine-digit room code and sends it to the others. Nobody needs an account or a VPN; Epic Online Services makes the connection. The [Privacy page](https://yaneczech.github.io/ClawshOfTheSeaborgs/en/privacy.html) says what is sent.

**On a home network:** the game is usually found by itself, otherwise the host sends their address. No internet needed. The host has to let the game through the firewall (TCP 24816, finding games nearby UDP 24817). On Windows, use **Network game → Windows firewall → Allow LAN** on the host computer, confirm the administrator prompt and try connecting again. Manual instructions are also available.

If a friend loses connection, the game waits a minute and keeps trying to bring them back. Then the computer takes over, but they can return for as long as the match lasts (**Network game → Return to the match**). The host’s match is saved, so after a crash or a break the host can open it again (**Open again**).

### The Claim, a campaign
The box the ship came in was one screw short. The crew sets out to file a claim at an undersea office nine floors deep. Eleven missions await on a branching path (nine in a single playthrough), with perks to choose from and two endings. **The modules you have at the end of a mission are yours to keep.** Progress is saved automatically.

## From source
Open the project in Godot 4.8 and press F5, or from the project folder on a Mac:
```bash
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

## More
- [KONCEPT.md](KONCEPT.md): what sets the game apart and where it should grow (in Czech)
- [game/README.md](game/README.md): rules in detail, code and tests (in Czech)

## Something broken?
[Report a bug](https://github.com/yaneczech/ClawshOfTheSeaborgs/issues/new) and add the game version, your computer and what happened just before.

## License
All rights reserved. You may play, stream and share the unmodified packages for free; the full text is in [LICENSE.md](LICENSE.md) (in Czech, with a short English summary). These parts have licenses of their own:
- Godot Engine: MIT; the full text, including third parties, is in `LICENCE.txt` in every package.
- The Sansation and Saira Condensed fonts: SIL OFL.
- The sounds of a fight are layered from VSCO 2 Community Edition recordings: CC0. More recordings come from freesound.org, also CC0: [list with authors](game/assets/audio/zdroje.md).
- The gamepad outlines are based on the drawings in [game/source/pads](game/source/pads/README.txt): CC0.
- The music and the waves on the boss’s shell were made with the help of Google’s generative tools.
- The comic shapes are based on a set by Graphicook licensed for commercial use. The original files are not in this repository.

A sister game to Bug Bang.
