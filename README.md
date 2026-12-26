# Jax and Pip Adventures — Episodes 1 to 13

A third-person sci-fi action-adventure made in Godot 4.5. You play Jax Vega, a blue, big-grinned freelance courier in a red jacket, with Pip, his one-eyed brass robot, who trots along beside him with a tiny blaster of his own. Episode 1 is the jungle world Verdance. Episode 2 is Port Halcyon, a city on floating rocks above the clouds. Episode 3 is Tessaly, an ice world with a frontier station and a buried alien vault. Episode 4 is Solenne, a desert world past the Veil where a lost colony has lived for three hundred years. Episode 5 is Embrys, a volcanic forge world at the end of Veil lane seven. Episode 6 is Oriel, an ocean world of coral and starglass at the end of the deep lane, where the story with Director Vance ends. Episode 7 is Kaldra, the Builders' foundry world, where the Krell Board has clamped the Forge Titan that made the lanes. Episode 8 is Meridian, past the edge of every chart: a world locked half in day and half in night, where Wayfarer nomads walk the Builders' Long Road. Episode 9 is Seren, the Makers' garden: floating islands above a sea of cloud, crossed with the Lumen Tether, where the story with Chairwoman Crane ends. Episode 10 is Homecoming: Jax flies back to Verdance, to his home town of Haven Falls. Episode 11 is Stormbreak: a parcel with no sender leads to Vesper, a storm moon of high mesas, crossed with the Gust Glider. Episode 12 is Dead Letters: on Farthing, a golden world where every lost parcel in the galaxy ends up, Jax gets the Postmark, which snaps him back to any spot he has stamped, and takes on the Grand Sorter from the inside. Episode 13 is Jubilee, a fairground world with a wheel of fortune at its heart.

## Running it (Windows)
1. Unzip `JaxAndPipAdventures_Windows.zip` anywhere, and `JaxAndPipAdventures_Windows_Part2.zip` into the same folder, so that `JaxAndPipAdventures_Part2.pck` lies beside the program. (If you only have the first file, the title screen can fetch the second.)
2. Run `JaxAndPipAdventures.exe`. If Windows SmartScreen warns you, click "More info", then "Run anyway". The build isn't code-signed.

## Running it (Linux)
1. Unzip `JaxAndPipAdventures_Linux.zip` anywhere, and `JaxAndPipAdventures_Linux_Part2.zip` into the same folder. Both are on the `linux-build` branch.
2. Run `JaxAndPipAdventures.x86_64`. If it does not start, allow it to be run first: `chmod +x JaxAndPipAdventures.x86_64`. It needs a graphics card with Vulkan and its driver, on an ordinary 64-bit PC.

Saves and settings go in `%APPDATA%\Godot\app_userdata\Jax and Pip Adventures\`. Saves from when the game was called Cosmic Courier are picked up by themselves.

## Opening the source
Install Godot 4.5 (standard version, not .NET). Open `project.godot`, then press F5.
Most things are built in code:
- Surfaces come from `scripts/world/surf.gd` and `shaders/surf.gdshader`; the land in each world from `shaders/ground.gdshader`. Their textures are in `assets/textures/`.
- `scripts/world/models.gd` loads Blender models and dresses them in those materials.
- The world comes from `scripts/world/`. Each planet has a script of its own there, and what they all share is in `episode_world.gd`.
- Jax (and Rina), his Gust Glider and Pip are Blender models in `assets/models/`. Jax has a skeleton and keyed animations (idle, walk, run, jump, fall, glide, landing, three hammer swings, hurt, talk, aim, cheer), mixed in `scripts/player/hero_rig.gd`.
- Everybody else is a creature made in Blender (`tools/blender/folk.py`): a dozen kinds of head, four bodies and a wardrobe, which `scripts/player/person_rig.gd` puts together. `scripts/npc/cast.gd` says who looks like what. The enemies, weapons and ships come from `enemies.py`, `guns.py` and `ships.py` in the same folder.
- Sounds are played by `autoload/sfx.gd` from the clips in `assets/sfx/`; the music in `assets/music/` is written and rendered by `tools/audio/make_music.py`. Hit-stop and slow motion are in `autoload/feel.gd`.
- Trees, plants and rocks come from `tools/blender/plants.py`; grass and pebbles are laid down by `scripts/world/ground_cover.gd`, and the skies are in `scripts/world/cloud_dome.gd`.
- Menus and the HUD share their fonts, colours and icons through `scripts/ui/ui.gd`. Graphics quality (Low, Medium, High) is in Settings: try Medium or Low first if the game runs slowly.

The Blender models are made by Python scripts in `tools/blender/` (`jax.py` makes Jax and the glider, `pip.py` makes Pip). To change them, install Blender's Python module (`pip install bpy`, Python 3.13), then run for example `python tools/blender/jax.py assets/models` and reopen the project in Godot.

## Controls
| Action | Keyboard / mouse | Controller |
|---|---|---|
| Move | WASD | Left stick |
| Look | Mouse | Right stick |
| Jump / double jump | Space | A |
| Sprint | Shift | L3 |
| Dodge | Q or Ctrl | B |
| Interact / talk | E | Y |
| Fire | Left mouse | RT |
| Aim | Right mouse | LT |
| Hammer melee (tap for combo) | F or V | X |
| Hammer slam | F or V while high in the air | X |
| Power slide (jump out of it to leap further) | Hold Q after a dodge | Hold B |
| Lumen Tether (once you have it) | G | D-pad down or R3 |
| Pip Uplink (Episode 10) | H | D-pad left |
| Gust Glider (Episode 11) | Hold Space in the air | Hold A in the air |
| Postmark (Episode 12): stamp, then snap back | T | D-pad right |
| Weapons | 1 Blaster, 2 Crossbow, 3 Phaser, 4 Scattergun, 5 Arc Caster, 6 Airmail, 7 Frost Lance, 8 Prism Cannon, 9 Grav Sling, 0 Ricochet Disc, mouse wheel | LB / RB |
| Journal / Map | J or Tab / M | Back / D-pad up |
| Pause | Esc or P | Start |

**Pip** walks beside you and fights with you. His Peashooter learns from every fight: at level 3 he fires in bursts, and at level 5 every fourth burst starts with a pea that explodes. Shops have a shelf just for him: harder peas, a quicker trigger, a first aid pouch (he throws you a patch when you are badly hurt) and poppers that stop a crowd of robots. Stand still next to him and press E for a fist bump, and he hits harder for a while. He opens his wings only where there is no floor, or when you take to the air.

**Rogues' gallery** (pause menu): a portrait of everything you have beaten, how many times, and what works on it. Page Up / Page Down or LB / RB turn the pages of the menu.

**Keep it smooth** (Settings, on by default): if the game runs slowly it draws the 3D picture a little smaller until it runs well again. The writing stays sharp.

**Photo mode** is in the pause menu, on foot and in space: fly the camera about, pose and turn Jax, zoom, blur the background and pick a look. Pictures go to `Pictures/Jax and Pip Adventures`.

## Episode 1 missions
- **Touchdown**: get your gear off the Tuppence and hike to Mossgate.
- **Signed For**: meet the town and its people.
- **Off the Map**: a survey team has gone missing. Get the Thornbow crossbow, find their camp and follow the clues.
- **The Sunken Observatory**: light the crystal pylons, then fight the Krell Excavator. Use the phaser on its shield.
- **Liftoff**: fight your way off-world through a Krell raider ambush, then jump to Port Halcyon.

Side jobs: Glowfruit for Bo, the bounty on Rustjaw, and five lost datapads. The trading post sells weapon upgrades.

## Flying between worlds
Every trip is open space: fly the Tuppence anywhere you like, round, under and through great broken rocks, nebulas, wrecks and minefields. Each of the eleven routes has a mission of its own: dogfights, a freighter to escort, mail thieves to chase through the rocks, frigates to cripple, an ace pilot, and Crane's flagship, the Ledger. On every route there are five lost letters drifting in the awkward places (look for a gold light): find them all for a bonus. And on some of them, if you look up, there are star whales.

| Action | Keyboard and mouse | Controller |
|---|---|---|
| Steer: look where you want to go and she swings round after you | Mouse | Left stick |
| Throttle / brake, slide | W / S, A / D | Right stick |
| Burn (uses the orange gauge) | Shift | L3 |
| Skid round a corner; let go for a kick of speed | Hold S while turning | Right stick back while turning |
| Barrel roll (throws shots back, shakes off missiles) | Space | A or B |
| Cannons | Left mouse | RT |
| Missiles | Hold right mouse to lock, let go to fire | Hold LT, let go |

Aim at the small gold ring ahead of a moving ship. Your shield comes back after a few seconds without being hit. If you lose the ship you restart from the current part of the mission, and the pause menu (Esc) can skip the trip. The shop sells Tuppence upgrades: cannons, deflector, afterburners and missiles.

## Beyond the cliffs
Every world has a second land. On the eleven ground worlds a pass runs through the cliffs to it (the map page shows both lands together, and can go closer); Halcyon and Seren have new islands instead. Each has its own landmark, people, two quests and something new to do.

| World | New land | What is there |
|---|---|---|
| Verdance | The Canopy | A village in the tops of great trees, over a lagoon |
| Halcyon | The Cloudwharf | Cloud fishers, and a sky whale to ride round the city |
| Tessaly | The Iron Whale | An icebreaker frozen into a lake |
| Solenne | The Drowned City | A sunbeam to steer from mirror to mirror |
| Embrys | The Glassworks | Bucket lines and steam vents over a ring of lava |
| Oriel | The Shoals | A bay where the tide comes in and goes out again |
| Kaldra | The Boneyard | A fallen Builder ring, and places where things weigh very little |
| Meridian | Moth Hollow | A dark valley to light, lamp by lamp, and a great moth |
| Seren | The Choir | Tunes to play back on crystals; a right one makes a bridge of light |
| Haven | The Orchard | Windmills, a barn to defend and nine woollies to herd |
| Vesper | Windbreak Canyon | Streams of wind to glide along, and a paper dragon to catch |
| Farthing | The Night Mail Line | A train to ride, with mailbags to catch from its roof |
| Jubilee | The Crazy Green | Six holes of golf, played with the hammer |

## Weather and open country
Clouds drift over and their shadows cross the ground. Snow settles on roofs, rocks and ledges in Tessaly, sand in Solenne and ash in Embrys, and there are puddles to splash through where it has rained. Between the towns stand rock spires and arches, basalt columns, ice shards, cacti and burnt or bare trees, different on each world. Port Halcyon floats on proper islands, with rock, roots and engines underneath.

## Towns

People live in the towns now. They walk the lanes, stop to talk to each other, step out of Jax's way and say what is on their minds, which changes once the trouble there is over and again when the town's lost letter arrives. One of them is a child who will follow you about. Trucks, a mail coach and wagons drawn by woollies use the roads between; they stop for you, and you can ride on the roof.

Every town but Seren's has a second neighbourhood, a short walk from the square (it is on the map). Knock at any door: somebody lives behind it, and up most of the outside stairs as well.

| World | Quarter | In the middle of it |
|---|---|---|
| Verdance | Honey Row | A tree hung with straw beehives |
| Halcyon | Lantern Terrace | A new island, and a turning brass armillary over a fountain |
| Tessaly | Warmside | A hot spring, with two people who never get out |
| Solenne | Dyers' Court | Six vats of dye under lines of drying cloth |
| Embrys | Kiln Row | A glass kiln and racks of coloured bottles |
| Oriel | Parasol Row | A lido |
| Kaldra | Hobnail Row | A clock that is mostly gears |
| Meridian | Winter Camp | A long fire, and a story forty winters old |
| Haven | Bakers' Row | A bandstand |
| Vesper | The Lee | A mast with kites on it |
| Farthing | Penny Terrace | The largest pillar box in the world |
| Jubilee | Backstage | A practice ring and a trapeze |

**The post round.** Each of these has a satchel waiting by a pillar box. There are six parcels in it, and each says who it is for and how to find them instead of an address ("the one with a straw hat on; the house, I mean"). Knock at the right doors before the clock runs out; a wrong door costs six seconds. Your best time is on the Pastimes page, and there is a stamp for walking every round.

Every landing place has a notice board that lists what is still to be done on that world, and a port hand who will tell you what to try next.

## Pastimes

One for every world, and fishing on all of them. The PASTIMES page of the menu keeps your best at each. Win all thirteen for a jacket.

- **Fishing** (every world): look for a small wooden stage with a rod and a book on a post. Cast, strike when the float goes under, hold to reel, and ease off when it pulls. There are three kinds of fish on each world, one of them rare, and one of each you catch goes to live in the tank aboard the Tuppence.
- **The giant clams** (Oriel, the Pearl shallows): ten clams that yawn, shiver and snap shut, each with a pearl in it. Be quick. A shut one is as good as a trampoline.
- **Stones** (Tessaly, the Glass Lake): run at your stone to send it off, let go before the red line, then get ahead of it and sweep. Four each against Gudrun, who has not lost in eleven winters. She will not play while there are rimebacks on the ice.
- **The Cinder Organ** (Embrys, the Cinder Fields): a stair of basalt columns where every step plays a note. Wait for the geysers, do not dawdle near the top, and bring it fire.
- **The log run** (Verdance, outside Mossgate's palisade): hop from log to log down a hundred and ten metres of river. They sink if you stand about, and some of them blink.
- **The Dune Sea** (Solenne, east of the oasis): Zeb lends Pip a detector. He ticks faster the nearer you are to something buried. Eight finds, a stranded ship and most of a giant.
- **The big magnet** (Kaldra, the scrapfields): climb up to Hedda's cab, drive the crane, and drop copper, iron and brass in the right skips before the whistle.
- **Starfall** (Meridian, north-east of Wayfarers' Rest): stand where each star is going to land. Jump, and catch it higher, for more. Catch enough and there is a new picture in the sky for good.
- **Keep It Up** (Port Halcyon, the Court, west of the Promenade): a beach ball the size of a cow. Get under it. Jump into it for two. After a while there is another one.
- **A Tall Order** (Farthing, the field below the Overdue yard): carry parcels over to Mrs Abernathy, stacked in your arms. They lean when you start, stop, swerve or jump, and there are two more of them every trip.
- **The singing flowers** (Seren, over the stepping stones south of the terrace): they sing a tune, you walk it back to them, and they make it one note longer.
- **Whack-a-Board** (Jubilee, on the lawn past the practice rail): the directors of the Krell Board, in papier mache, popping out of barrels. Hammer only. Do not hit Pip.
- **Skimming stones** (Haven Falls, the little pier by the bridge): wind up, let go, and press again each time the stone touches the water. Bram has done eleven.
- **Bottled lightning** (Vesper, the flats east of Stormwatch): run into the ring, set down a jar, and be somewhere else when it lands.

## Inside the Tuppence
Step inside from any landing site: the prompt is to the left of the ramp as you face it. There is a bunk to rest and save in, a rail of jackets, a board of weapons, a kettle, a radio and a table to choose where to fly from. Pennants over the aisle, one for each pastime you have won. A shelf fills up with a snow globe for every world you finish, and a notice board with the letters you deliver.

## The Undermail
Under every world there is a sorting station of the old Tube Post, shut for forty-one years and still running by itself. A blue kiosk with a winged letter on it marks the way down. Inside are three halls of machinery to get past (four on Jubilee), a clerk who never went home, and one letter that was never delivered. Take it to whoever it was meant for. A fall puts you back at the start of the hall you are in, and you can come up again whenever you like.

Once you have the letter out of a station you can run its **Express round**: clock in at the machine by the stair, or ask the clerk. From the stair to the counter against the clock, for bronze, silver or gold, with all the doors shut and the machines wound back.

| World | Kiosk | Halls |
|---|---|---|
| Verdance | Outside Mossgate's north gate | Parcel trays, sorting arms, the long belt |
| Halcyon | On the Promenade | Postmarking hammers, the paternoster, squatters |
| Tessaly | East of Frostline Station | Loose tiles, burst pipes, the bells |
| Solenne | Between Saltreach and the oasis | The long belt, the shaft, squatters |
| Embrys | East of Cinder Rest | Burst pipes, hammers over a belt, parcel trays |
| Oriel | East of Lumen Reach | The bells, the paternoster, postmarking hammers |
| Kaldra | East of Anvilhome | The shaft (where you weigh very little), squatters, loose tiles |
| Meridian | East of Wayfarers' Rest | The letter line, sorting arms, parcel trays |
| Seren | On the terraces | Two paternosters, the bells, burst pipes |
| Haven | On the road south of the falls | Hammers over a belt, sorting arms, squatters |
| Vesper | On the canyon floor, east of Stormwatch | The shaft, postmarking hammers, the letter line |
| Farthing | On the road east of the Returns Desk | The long belt, hammers over a belt, the bells |
| Jubilee | On the way from the gate to the Comet | Sorting arms, the letter line, loose tiles, two paternosters |

Deliver all thirteen and there is one more to open.

## Lost caches
Four lost courier caches are hidden on every world. Pip beeps faster as you get closer; walk up to one to open it.

## Episode 2 missions (Port Halcyon)
- **Port of Call**: cross the Promenade, find the Archive sealed, and get the story from Rook and Mags. Mags sells you the Breaker Scattergun.
- **Hostile Takeover**: storm the Krell depot, wreck its three shield generators, ride the lift to the reactor deck and beat Commander Silas Korr. Korr's barrier only breaks to the hammer.
- **The Archive**: light the three star projectors and find out where the Tuppence goes next.

Side jobs: The Halcyon Gauntlet (three arena rounds for Vexa) and Return to Sender (five lost parcels on the outlying rocks, reached by jump pads). Mags runs the shop here.

Falling off the edge costs a little health and puts you back on the last safe ground. At the Tuppence you can rest, fly back to Verdance, or launch for Tessaly once the Archive is done. Your progress carries over, and Continue on the title screen puts you back on whichever planet you saved on.

## Episode 3 missions (Tessaly)
- **Cold Landing**: hike from the Tuppence through the snow to Frostline Station and meet Chief Brekke.
- **White Out**: Tove gives you the Arc Caster (key 5), whose chain lightning jumps between enemies. Thaw the three frozen geothermal valves with it. Watch out for rimebacks: they wind up, then charge.
- **Deep Cut**: shut down the Krell ice drill, hold off the reinforcements and enter the Vault.
- **The Cold Heart**: charge the three resonance wells, then beat the Warden. Smash its two fists first, because they power its shield. Then hit the core, and jump the low sweeping beam in the last phase. Open the star chamber and launch for the Veil.

Side jobs: Eyes on the Storm (reset four weather beacons for Dr. Saar) and Old Frostjaw (drive off the rimeback alpha at the ice caves for Kasimir). Olek runs the shop, which includes Arc Caster upgrades.

From the Tuppence on Tessaly you can rest, fly back to Port Halcyon, or set course for the Veil once The Cold Heart is done. That flight ends Episode 3 and lands you on Solenne.

## Episode 4 missions (Solenne)
- **The Far Side**: follow the lamp trail from the Tuppence to the town of Saltreach and meet Elder Oduya.
- **Dead Air**: Zara gives you the Airmail (key 6), which fires four homing rockets that lock onto enemies and drones ahead of you. Destroy the three Krell signal jammers around the basin: one in the dune sea to the east, one on the south-east flats and one on the western ridge.
- **The Sunspire**: climb the canyon north of town to the Veil-builder ruins, break the Krell camp, then turn the three sun mirrors toward the Sun Engine to drop the plaza seal.
- **Hostile Director**: beat Director Vance's Juggernaut. Its shield holds while its drones fly, so shoot them down first (the Airmail locks onto them). Then hit the hull and jump the stomp shockwaves. Below 40% it relaunches two drones and calls in troopers. Afterwards, meet Ilsa on top of the Engine and launch from the Tuppence.

Side jobs: Dry Spell (repair Tamsin's three wind pumps west of town) and Express Delivery (a 40-second run through Matteo's courier rings to the lookout). Zara runs the shop, which includes Airmail upgrades.

Duneborers swim under the sand, where nothing can hurt them. When one gets close, an orange ring glows under you: jump or dodge out of it. After it bursts up it stays exposed for a few seconds, so hit it then.

From the Tuppence on Solenne you can rest, fly back to Tessaly or Port Halcyon, or follow the Veil lanes once Hostile Director is done. That flight lands you on Embrys. The Tuppence on Tessaly and Port Halcyon can also fly you straight to Solenne once you've been there.

## Episode 5 missions (Embrys)
- **Lane Seven**: walk east from the Tuppence to the mining town of Cinder Rest and meet Foreman Otto Brask.
- **Cold Feet**: Neeko gives you the Frost Lance (key 7). It fires a fast stream of ice shards. Enough hits freeze an enemy solid for a few seconds, and frozen enemies take extra damage. A lava river cuts the valley in two. Hold the Frost Lance on its three magma vents until they go dark, and the river crusts over so you can walk across.
- **Refinery Run**: cross at the broken bridge, fight into Vance's starglass refinery and smash the three prisoner cages. The last prisoner is an old enemy.
- **Heart of the Forge**: break the Krell collar on Magmaw, the lava serpent in the caldera. The collar's three spikes only take damage while its head is down. That happens after it slams the platform (watch for the red marker and move), or when you freeze its head with the Frost Lance. Watch for spit landing on the orange markers, and in the last phase, jump the lava rings. Afterwards, talk to Ilsa at the caldera gate and launch from the Tuppence.

Side jobs: Glass Act (five starglass shards from the Cinder Fields for Neeko, which also upgrades the Frost Lance) and Bounty: Slagjaw (a giant magmite in the Cinder Fields, for Deputy Bex). Neeko runs the shop, which includes Frost Lance upgrades.

Magmites have tough shells that shrug off most damage. Freeze them first, then hit them. They also lob molten rock, so keep moving. Touching lava hurts and throws you back out.

From the Tuppence on Embrys you can rest, fly back to Solenne, Tessaly or Port Halcyon, or follow the deep lane once Heart of the Forge is done. That flight lands you on Oriel. The Tuppence on the other worlds can fly you straight to Embrys once you've been there.

## Episode 6 missions (Oriel)
- **Deep Water**: walk from the Tuppence to the Keeper hamlet of Lumen Reach and meet Keeper Aster.
- **Light Work**: Quill gives you the Prism Cannon (key 8). Hold fire to charge it and release to shoot a piercing beam. Only a full-charge shot breaks starglass. Light the three light beacons with full-charge shots, and the hardlight causeway forms over the Sounding, the bottomless rift that cuts the island in half.
- **Siege Lines**: cross the causeway, destroy the three starglass fuel conduits, clear the Krell dock garrison and meet Silas Korr, who has changed sides.
- **Ascendant**: break the starglass wall into the Cradle and beat Vance in the Ascendant frame. Its prism barrier only breaks to a full-charge Prism shot, which leaves him exposed for a few seconds. Dodge the shard volleys, the dash sweeps (watch the marker) and the falling crystals, and in the last phase jump the light rings. Afterwards, talk to Aster and launch from the Tuppence.

Side jobs: Pearl Diver (five glowing pearls in the eastern shallows for Marisol, which also upgrades the Prism Cannon) and Bounty: Hesk (Vance's enforcer and his guards, for Korr). Quill runs the shop, which includes Prism Cannon upgrades.

Krell Aegis Troopers carry a starglass shield that blocks hits from the front. Get behind them, or break the shield with a Prism shot. Falling into the Sounding costs a little health and puts you back on the last safe ground.

From the Tuppence on Oriel you can rest or fly back to any earlier world. After Vance, the Tuppence can follow the Cradle's heading to Kaldra. The Tuppence on the other worlds can fly you straight to Oriel once you've been there.

## Episode 7 missions (Kaldra)

- **Foundry Fall**: land in the Lowlands, find the salvager town of Anvilhome inside a fallen ring segment, and talk to Marshal Juno Okafor.
- **Heavy Lifting**: Dex Marrow gives you the Grav Sling (key 9). It throws an orb that opens a gravity well: the well pulls enemies in and holds them in the air, then collapses with a pulse. Drop wells on the three gravity anchors to raise the Sky Stair, sixteen floating plates up the Scarp, then climb it to the Anvil.
- **Board Meeting**: destroy Chairwoman Crane's three lane harvesters, clear the Krell harvest yard (Yardmaster Brandt leads the garrison), and meet Korr there.
- **The Great Forge**: open the Builder stone gate with a grav well, then free the Forge Titan. Its yellow override clamps only come out to a grav well collapsing right on them. With every clamp gone it kneels and its chest-core is open for a few seconds. Dodge the hammer marker and the slag mortars, and from phase 2 jump the sweeping forge-beam. Each phase drives in fresh clamps and brings Board reinforcements. Afterwards, talk to Ilsa and launch from the Tuppence.

Side jobs: Spare Parts (five Builder cogs around the Lowlands for Dex, which also upgrades the Grav Sling) and Bounty: The Grinder (a huge feral golem in the scrap heap on the Anvil, for Juno). Dex runs the shop, which includes Grav Sling upgrades.

Foundry Golems have stone hides and shrug off most damage. Lift them in a grav well first: held golems take extra damage, and the well's pulse hurts them in full.

From the Tuppence on Kaldra you can rest or fly back to any earlier world. The flight off Kaldra follows the Builders' map and lands you on Meridian.

## Episode 8 missions (Meridian)

- **Off the Edge**: land on the golden day side, walk to the Wayfarer camp, and talk to Elder Sefa Tull.
- **The Long Road**: Rook Adeyemi gives you the Ricochet Disc (key 0). It flies at what you aim at, then bounces to the next target in reach, and the next, before it comes back to your hand. The three waystones each have three chimes that only ring when one disc throw strikes all three. Ring all three waystones to open the Dusk Gate through the ridge.
- **Toll Road**: cross to the violet night side. Destroy the Krell Board's three survey beacons, clear the tollhouse (Tollmaster Vey leads the garrison), and meet Korr.
- **The Lantern**: Chairwoman Crane waits at the Lantern in the Executor, a four-legged Board walker. Its shield is fed by three Auditor drones. Hit all three with one disc throw to short them, and the shield drops for a few seconds. Dodge its bolt volleys and the gold "invoice" markers, which call down beams, and from phase 2 step out of the red lane before it rams. In phase 3 the ram leaves a shockwave you have to jump. Afterwards, talk to Ilsa and launch from the Tuppence.

Side jobs: Wayfinding (five lost Wayfarer lanterns across the day side for Sefa, which also upgrades the disc) and Bounty: The Collector (the Board's debt-collector in his camp on the night side, for Rook). Rook runs the shop, which includes Ricochet Disc upgrades.

Duskhounds hunt in packs on both sides of the ridge. They are fast and charge, but they bunch up, so one disc throw can catch several.

The flight off Meridian follows the Lantern's heading and lands you on Seren.

## Episode 9 missions (Seren)

- **The Garden in the Sky**: cross the stone bridge from the landing stone to the Keepers' terrace and talk to Keeper-Warden Lio, who gives you the Lumen Tether (key G). Look at a glowing teal ring and a target circle appears round it; press G and the tether pulls you across to it. Rings on stone stems set you down on the far island. Rings floating in mid-air hold you for a few seconds: look for the next ring and press G again, or jump to let go. The tether also pulls: anything with a ring on it (Board siphon clamps, armour plates, Bulwark shields) gets ripped off, and plain enemies get yanked toward you.
- **Bloom Spires**: three Bloom Spires stand on their own islands (east, south and west). Tether across, pull off the two siphon clamps on each spire's stalk, then wake the spire at the panel by its foot. When all three are awake, the Living Bridge grows from the terrace to the Yard. Report to Lio.
- **Hostile Acquisition**: on the Yard, destroy the Board's three harvest pylons and clear the garrison round the harvest ark (Acquisitions Director Pell leads it), then talk to Korr.
- **The Heartseed**: cross the Petal Way, four floating anchors in a row from the Yard to the Heart Garden. Crane fights you from the Liquidator, a hover barge. Its reactor is behind three armour plates with tether rings underneath: pull all three off before they grow back and the barge sags low with its reactor open for a few seconds. Get off the line of markers when it makes a bombing run, and from phase 2 jump the floor laser as it sweeps round (two beams in phase 3). Afterwards, talk to Ilsa at the Heartseed and launch from the Tuppence, which lands on the pad in the Heart Garden.

Side jobs: Seedkeeping (five Maker seeds on small islets you can only reach by tether, for Bramble, which also upgrades the tether) and Bounty: The Underwriter (the Board's appraiser on his island east of the Yard, for Korr). Bramble runs the shop, which includes Lumen Tether upgrades (longer reach, longer hold on floating anchors).

Board Bulwarks carry a steel shield that blocks every shot from the front. Tether the ring on the shield to rip it away, then shoot them.

If you fall off an island, Pip catches you and puts you back where you last stood, for a little damage.

The flight off Seren now carries on home: the Tuppence lands on Verdance for Episode 10.

## Episode 10 missions (Haven Falls)

The Board is gone, but a leftover Board machine called the Receiver is still running. It has declared Jax's home valley "collateral" and is repossessing it.

- **Homecoming**: walk down the path from the landing meadow to Haven Falls and talk to Rina, Jax's sister, at the Vega Courier Co. depot. She upgrades Pip with the Uplink (key H). Look at a machine or a Board robot and orange brackets appear; press H and Pip flies over and hacks it. Machines take a moment and Pip must stay near them. Robots get jammed: they freeze for a few seconds and their shields drop.
- **Signal Boost**: three Board lien towers shoot at you, and your guns only scratch their plating. Get Pip into each one (H) and it switches sides and starts shooting Board robots instead. With all three hacked, the lien gate in the ridge north of town opens.
- **Repossession**: through the gate, the Repossession Yard. Break the three seizure locks and clear the garrison (Repo Foreman Dask leads it). There is a fourth lien tower in the Yard you can hack to fight for you. Then talk to Korr.
- **Final Notice**: go up to the Old Launch Field and face the Receiver, a four-legged walker. Its core is behind a firewall. It has a data port on each flank: get Pip into both (H) close together and the firewall drops and the walker kneels with its core open for a few seconds. If you take too long, the first port relocks. It fires missiles (get out of the red circles), stomps out a shockwave ring (jump it), and from phase 2 sweeps a beam round the floor (jump it; two beams in phase 3). After the fight, go home to the party at Haven Falls and talk to Rina by the well. The credits roll, and then you can keep playing.

Side jobs: Lost Parcels (five Vega Courier parcels scattered round the valley, for Rina, who also overclocks Pip's Uplink) and Bounty: The Bailiff (an elite Board Bulwark out on the Bluff, for Korr). Rina runs the shop, which includes Uplink upgrades (faster hacks, longer reach, longer jams).

The Tuppence at the landing meadow can take you back to any earlier world, before or after the ending. Every other world's Tuppence also has a "Fly home to Haven Falls" option once Episode 10 has started.

## Episode 11 missions (Vesper)
After the Episode 10 ending, talk to Rina again: a parcel with no sender has come in. Then board the Tuppence and fly to Vesper, a storm moon of tall flat-topped mesas.
- **Stormwatch**: talk to Hollis Brand at Stormwatch station. She gives you the Gust Glider. In the air, hold jump and the glider opens: you sink slowly and can steer. Glide into a vent (a glowing ring in the rock with rising air above it) and the updraft carries you up. Ride the vent by the weather mast up to the deck.
- **Lightning Rods**: each of the three anchor mesas (the Needle, the Anvil, the Spindle) has a vent at its foot. Ride up and shoot the Syndicate storm tap off each anchor. Lightning strikes the open flats: when a ring lights up under you, move.
- **Boarding Party**: go up the ramp onto Corsair Rock, break the Squall Queen's three mooring clamps and clear the garrison, then talk to Korr.
- **Eye of the Storm**: go into the Eye and bring down Maren Vex's Thunderhead. Its belly is armoured, so shots from below do nothing. Ride one of the four vents up above it and shoot down into the core on top. Move out of the lightning rings (they follow you into the air), sidestep the gale cone when it glows, and if Vex chokes a vent, use another. Afterwards, go back to Hollis at the station.

Side jobs: Stray Sondes (five weather sondes on high places, for Wren, who upgrades your glider) and Bounty: The Quartermaster (on Gallows Mesa, for Korr). Hollis runs the shop, which includes glider upgrades (faster gliding, slower sinking).

## Episode 12 missions (Farthing)
After the Episode 11 ending Rina calls: somebody is stealing the post. Fly home to Haven Falls, talk to her, then board the Tuppence for Farthing.
1. **The Returns Desk**: find Clementine at Window One and get the Postmark. Press T to stamp the ground and T again to snap back to it. Practise on the bay behind the desk.
2. **Three Seals**: take a seal from each sorting yard. Stamp a postmark outside, ride the chute in, lift the seal, and snap out before you are filed. Fragile is a climb over breaking glass, Perishable is a belt that runs the wrong way under stamping presses, and some of the parcels in Overdue are not parcels. If you forget to stamp, beat the alarm to raise the shutters.
3. **Special Delivery**: carry the oldest parcel in the galaxy from the Archive (west) to the Great Sorting Hall (north-east).
4. **The Last Post**: the Grand Sorter can only be hurt through its open mouth, or from the inside. Stamp a postmark, let it swallow you, wreck the core and snap back out.

Side jobs: **Wish You Were Here** (Clementine's five postcards, upgrades the Postmark) and **Bounty: The Stamp Collector** (Korr, at the Returns Desk once you have one seal).

## Episode 13 missions (Jubilee)
At the end of Episode 12 a golden ticket turns up in Rina's letters. Board the Tuppence and fly to Jubilee, the funfair moon.
1. **Roll Up, Roll Up**: find Rina at the Main Gate and get the Spark Boots. Jump onto any glowing rail and they grab it. Space hops what's in the way, left or right plus Space leaps to a rail beside you, Shift goes faster, and Q steps off.
2. **Three Golden Bulbs**: ride the Comet up to the Crown, score 22 at Dead-Eye Ducks (yellow 1, pink 3, Dandy's face -2), and climb the Helter-Skelter on the moving teacups. The slide is the way down.
3. **The Big Top**: the Wheel of Fortune can only be hurt on a JACKPOT. Ride the ring rail and pass the bells to jam its brake, then shoot the hub while its doors are open.

Side jobs: **Runaway Prizes** (six toy bears, for Wren) and **Bounty: The Juggler** (Korr, once you have one bulb). There are sky rails on Port Halcyon and Seren too, for when you go back.

## Training and weapon levels
Press K (or open the pause menu). Every level you gain is a point for one of fifteen skills, and you can take them all back for free. Weapons gain experience from what they defeat and from hitting bosses: +8% damage a level, a new trick at level 3, and an evolution with a new name at level 5.

## Courier contracts, stamps and jackets
Once a world's story is finished, the contracts board beside the Tuppence has repeatable jobs for it, ranked bronze, silver or gold:
- **Express Round**: drop a parcel at every mailbox round the roads, against the clock.
- **Lost Property**: find eight stray parcels by the strength of their signal.
- **Clear-Out**: three waves of enemies, toughened to match your level. Halcyon, Seren and Vesper also have a harder **Overtime** version.
- **Space Patrol**: take the Tuppence up and clear the sky above that world. A different fight on each one.

Ranks add up to a courier rating, which unlocks seven jackets for Jax. The **Stamps** page of the pause menu shows the album: 31 stamps, one for each episode and for other feats.

## Difficulty
Enemies hit harder and take more beating the further along the story a world is. Settings has three levels: **Relaxed** (enemies hit about half as hard), **Courier** (the standard game) and **Legend**.

## Notes
- Testing was done on Linux with software rendering, in the same Forward+ renderer that both builds use. It has not yet been run on a real graphics card or a real Windows PC.
- The first launch can take a few seconds while shaders compile.

## Credits
Sound effects are CC0 clips by many authors, listed in `assets/sfx/CREDITS.txt`. Particle sprites are by Kenney (kenney.nl), CC0.
Textures are made from CC0 (public domain) surfaces by ambientCG (ambientcg.com) and Poly Haven (polyhaven.com).
Fonts: Lilita One, Barlow Semi Condensed and Atkinson Hyperlegible Next, under the SIL Open Font License (texts in `assets/ui/fonts/`). Icons are by Phosphor (phosphoricons.com), MIT.
