# RipEye

Godot 4.5 3D multiplayer game (GDScript, GL Compatibility, Jolt), spiders with rocket launchers, everyone against everyone; the game project is in `rip-eye/`. The folder layout and the general systems (settings, options menu, theme, transitions) come from `F:/Fork/CardGame`.

## Team
- The session the user talks to is the producer; the roles are artist, game designer, programmer, sound designer and writer. Setup as in Rauchen Game.
- Brief, status board, reports and generators are in `%LOCALAPPDATA%/ripeye-team` (`team-brief.md`, `team-status.md`). Every session reads both before a task.
- Each role is its own session in its own worktree and works on `task/<slug>` branches. The producer turns feedback into assignments, checks finished branches (import, network test), merges them and logs the merge.
- Small fixes and questions the producer handles directly. Nobody pushes unless the user asks.

## Conventions
- Write no comments in code.
- UI text in the game is English.
- Use Godot 4.5.1: `C:\Users\maxbr\Downloads\Godot_v4.5.1-stable_win64.exe\Godot_v4.5.1-stable_win64_console.exe`. Don't use a 4.6 build, which would migrate project files.
- Test runs by agents are `--headless`, or use `--write-movie` when a picture is needed, so they never take focus or play sound.

## Game
- Rebuild of the Unity game in `Downloads/SpiderGame` (level, models and textures are taken from that build). Movement, pounce and rockets are our own and differ from the original.
- `scripts/spider.gd`: a CharacterBody3D that sticks to layer 1. `_probe` mixes rays with an exact closest-point query; without that query spiders fall off thin branches. `orientation` is the full rotation, there is no yaw. `_view` is the calm camera frame that the mouse turns; the body follows its heading, the camera orbits the spider so it always stays in the picture. `aim` turns `Launcher` and is sent to everyone. The jump is instant and only works from a surface.
- `scripts/spider_legs.gd`: skeleton with two bones per leg, inverse kinematics and stepping, computed on every peer from the motion, never sent. `models/spider_rigged.res` is the skinned body.
- Weapons: `Weapon.LIST` (`scripts/classes/weapon.gd`) holds every value of the three launchers (Standard, Double, Big): tubes, speed, reload, kill radius, push, scenes, sounds. `PlayerInfo.weapon` is chosen like the ability. `explosion_big.tscn` shows its kill radius as a shockwave, so change both together.
- Rockets fly straight to the crosshair and explode on the first impact; a rocket keeps the weapon it was fired with. A shooter is pushed but not killed by their own rocket.
- `Launcher` is the pivot, `Mount` stays on the body, `Tips` holds one rocket per tube in the order left half, right half. The host picks the tube (`next_tube`) and sends its number; -1 means a web.
- Magazine and reload and web cooldown (3 s) run on every peer in `spider.gd`; the host decides whether a shot counts. Each player picks an ability on the loadout screen (`PlayerInfo.ability`, saved in `Settings`), used with E. Web: `WebBall`, a `Rocket` with other values: the host lands it, `stick()` holds the victim, the victim reports breaking free.
- Sounds: `scripts/sfx.gd` (autoload) picks a random variant by name (`Sfx.play`, `Sfx.play_at`, `Sfx.play_step`); add a sound as `sounds/<name>_<n>.wav` plus its count in `VARIANTS`. World sounds use the `World` bus, which sends to `SFX`. Footsteps come from `SpiderLegs.stepped`, their surface from the group under `Static` (`Level.SURFACES`). Wind and falling air are in `scripts/wind.gd`.
- The web leaves from the raised abdomen (`WEB_START`, `_raise`). While the hook is busy `can_fire` is false, and `SpiderLegs` drags the legs behind (`_drag_pose`).
- A hit calls `Spider.die`: the spider lies dead and is not sent for `RESPAWN_TIME` (5 s), then the host sends `respawn_spider`. Only then, in the lobby and during the loadout countdown, the host accepts a new ability (`GameManager.is_waiting`). `ChoicePicker` holds the buttons for abilities (keys 1-3) and weapons (keys 4-6) on the loadout screen and the respawn panel.
- Grappling hook: `scripts/grapple.gd` holds rope, tip and state on every peer. The owner fires and is pulled at once (`Spider.fire_hook`, `_pull`); `GameManager.send_hook` only tells the others so they draw the rope. It can hold on to the world, props and spiders. Range 100 m, cooldown 4 s after a pull and 1 s after a miss; the rope is a web drawn by `shaders/rope.gdshader`.
- Thrusters: `Spider.dash` moves the owner at once (`start_dash`: 80 m/s for 0.2 s, cooldown 2.5 s, in the direction of the pressed keys or the view); `GameManager.send_dash` tells the others so they show flame and sound (`scripts/thruster.gd`, `scenes/thruster.tscn`).
- Fur is 16 shells in one mesh (`models/spider_fur.res`, `shaders/fur.gdshader`): rest position in CUSTOM0, shell and hair length in UV2. Models face outward with clockwise triangles.
- A dead spider stays until it respawns: `Spider._tumble` drops it onto its back, `SpiderLegs.curl` folds the legs, the eyes close, the launcher is hidden. Every peer works this out itself.
- Own view: `OwnLauncher` (`scripts/classes/own_launcher.gd`) shows the local player's launcher lower and smaller and makes it see-through while an enemy is behind it or the camera is close; the loaded rockets stay readable. `muzzle()` and `aim` don't know about it; an own rocket starts at the shown tube and slides onto its real path within 0.3 s (`Rocket._settle`), with thinner smoke (`materials/rocket_puff_own.tres`).
- Death: `FurPuff.burst` throws tufts in the spider's colours and plays `fur_puff` if `Sfx` has it; `SpiderEyes.knock_out` spins the pupils for 1.5 s before the eyes close.
- Traces: `scripts/marks.gd` (node `Marks` in `arena.tscn`) lays scorch marks and web scraps on layer 1 from the signals of `GameManager`, on each peer by itself. A mark is a small mesh wrapped onto the surface with rays, 48 rays a frame; at most 48 marks, 12 to 30 s each.
- `scenes/crown.tscn`: origin at bottom centre; place on `Pivot/Body`: (-0.44, 1.1, -1.0), turned (4, 0, 18) degrees.
- Points: a hit gives `HIT_POINTS` (1), a hit on the crown `CROWN_POINTS` (2). `GameManager.crown_id` is the sole leader with at least one point, worked out on every peer; on your own spider the crown sits on the abdomen. `HitFeed` shows hit messages, call-outs and their sounds.
- `SpiderFigure` (`scripts/classes/spider_figure.gd`) is a spider for show without physics: colours, launcher, crown and the dance (`energy`, `hop`). `SpiderPreview`, the lobby and the podium use it. `loosen()` shifts it against the beat, so a group doesn't dance in step.
- Lobby: `SpiderLineup` puts every player on a block at `Level.MAPS[n].stage`; `lobby.gd` draws names and bot buttons over it, turns a spider while it is dragged (only on this peer) and crossfades (`_cross_fade`) when the map or the screen changes. `MapBackdrop` keeps the last map loaded.
- Podium: `scripts/podium.gd` in `arena.tscn` opens `WIN_TIME` (2 s) after `match_finished`, hides everything else in the arena except the level, and works on a copy of the results. `RESULT_TIME` (8 s) covers both. A new map needs `stage` and `stage_turn`: flat, about 30 m wide, free for 28 m towards the camera.
- New 3D models are made directly through the Blender MCP.
- Loadout: Start opens `State.LOADOUT` for `LOADOUT_TIME` (10 s, `LoadoutPanel`); at 0 the host locks the choices, waits for every peer (`_loadout_ready`) and loads the arena. The preview spider dances to `Music.menu_beat()`; `MENU_BPM` belongs to the menu track.
- Behind the loadout screen `MapBackdrop` shows the chosen map (`Level.MAPS[n].view`) without script, collision or physics; the lobby starts loading it in the background. `SpiderPreview.new(true)` is see-through.
- Bots have a level (`PlayerInfo.level`: Easy, Normal, Hard), set in the lobby for all (`Settings.bot_level`) or one by one; `BotBrain.LEVELS` holds the values. They always hunt and take a new ability and launcher at every respawn (`NetworkManager.swap_bot_loadout`).
- Bots fire salvos with launchers whose `bot_salvo_max` is above 1 (`BotBrain._continue_salvo`).
- The last 15 seconds play `time_*` sounds from `match_hud.gd`.
- Kill cam: while dead the camera stays at the place of death and looks at the killer; once the view is blocked for 0.4 s it follows them (`Spider._watch`). `die` gets the killer.
- Every shot pushes the shooter back (`Weapon.recoil`), applied where the spider is simulated.
- Music: `scripts/music.gd` (autoload) picks menu or match track by scene, on the `Music` bus; off in headless and movie runs.
- `scenes/level.tscn`: nodes under `Static` get their collision from their mesh at start (`scripts/level.gd`), so they can be moved freely in the editor. `Props` are the pumpkins with physics.
- Maps: `Level.MAPS` lists name and scene; the host picks one in the lobby (`NetworkManager.map`), and `arena.gd` loads it. Every map needs `Static`, `Props` (bodies with a `Mesh` child) and `Spawns`; nodes under `Decor` have no collision. `scenes/workshop.tscn` uses `models/workshop/` and `materials/workshop/`, 1 m stands for 1 cm.
- The workshop is flat coloured: `shaders/flat.gdshader` with one colour per material, no textures.
- Colours: each player picks fur, stripes and launcher in the lobby (`ColorPanel` with `SpiderPreview`); `SpiderColors` holds swatches and schemes and applies them. `PlayerInfo.colors` holds three indices, saved in `Settings`, sent with `_register`; bots get a free scheme.
- Eyes: `shaders/googly_eye.gdshader`; `scripts/spider_eyes.gd` blinks the eyes of a spider at random in a fast wave from one side to the other (`WAVE_STEP`) and turns them to the closest living enemy in front within 70 m, otherwise lets them glance around, on each peer by itself.
- The terrain surface is `textures/terrain_height.res` (shader) and `models/terrain_shape.res` (collision); both must change together.

## Networking
- The host is server and player at once. Each player moves their own spider and sends position, rotation, air state and aim 30 times a second; the host owns rockets, hits, scores and props, and sends them to everyone.
- A match lasts `GameManager.MATCH_TIME` (3 minutes), then the one with most points wins; on a tie it goes on until somebody leads. Every peer counts `time_left` down itself, the host decides the end and sends the time at the start and to late loaders.
- `life` counts a spider's respawns, so positions sent before a respawn are ignored.
- `scripts/network_manager.gd` (autoload): host, join, leave, player list. `_create_host_peer`, `_create_client_peer` and `_on_peer_connected` (timeout) are the only places that know ENet; Steam replaces those (plus the address field in the start menu).
- `scripts/game_manager.gd` (autoload): match flow (lobby, loading, playing, finished) and every match RPC. Keep RPCs on autoloads, because scenes load at different times on each peer.
- Bots are players with a negative id (`PlayerInfo.is_bot`), added by the host in the lobby. The host simulates their spider (`Spider.is_simulated`, `steering`) and `scripts/bot_brain.gd` steers it with the same requests a player sends; other peers see a normal remote spider. A joining player takes the place of a bot when the game is full.
- `scripts/connection_watch.gd` (autoload): host and clients ping each other twice a second and give up after 6 s of silence, 60 s while loading. Who loads longer than 10 s gets the running match through `GameManager.catch_up`.
- Playing over the internet works through Tailscale: the host's lobby shows that address (`NetworkManager.tailscale_address`), others enter it as host address. UDP port 24565.
- Windows build: `<godot> --headless --path rip-eye --export-release Windows <file>.exe` (`export_presets.cfg`, one file, without `tools/`).
- Mac build: the same with the preset `macOS` and a `.zip` as target (universal, signed ad hoc, not notarised). Set `TEMP` and `TMP` to an empty folder first: Godot packs everything from `Temp/RipEye` into the zip and then deletes that folder. Repacking on Windows loses the executable bit; `generators/zip_addfile.pl` in the team folder adds a file without that.
- The game version is `config/version` in `project.godot` (three numbers, each below 100). The start menu shows it, and the host only accepts players with exactly the same one. Raise it for every build that goes to other people, name the zip `RipEye-<version>.zip` and tag the commit `v<version>`.

## Network test
Start one host and two bots in separate processes (the host sets a match of 25 s); each prints `RESULT ok` and exits with 0:
- `<godot> --headless --path rip-eye res://tools/net_test.tscn -- --host --name=Anna --players=3`
- `<godot> --headless --path rip-eye res://tools/net_test.tscn -- --name=Ben` (and once more with another name)
- `--load-delay=<seconds>` makes a player load slowly, to test joining late.
- `--leave-after=<seconds>` makes a bot leave during the match.
- `--loadout=<seconds>` on the host sets the loadout countdown (1 s in tests), `--cancel-after=<seconds>` cancels it once, `--leave-loadout=<seconds>` leaves during it, `--late-choice` changes the loadout in the last moment.
- `--weapon=<n>` picks the launcher (0 Standard, 1 Double, 2 Big).
- `--hook` gives a test player the grappling hook and `--thrusters` the thrusters, otherwise it has the web.
- `--level=<n>` on the host sets the bot level (0 Easy, 1 Normal, 2 Hard).
- `--bots=<n>` on the host adds bots, `--time=<seconds>` changes the match length; a very short one tests the tie; with bots `--players=1` is enough and no second process is needed.
- `--map=<n>` on the host picks the map (0 box, 1 workshop).
- `--address=<address>` on a joining player connects somewhere other than this computer, for example a Tailscale address.
- `--colors=<fur>,<stripes>,<launcher>` sets a player's colours by index.
- `--version=<version>` pretends to be another version, to test that the host refuses it.
- `--port=<port>` (on all of them) keeps the test away from a game that is already open on the default port.
