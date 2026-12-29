# RipEye

Godot 4.5 3D multiplayer game (GDScript, GL Compatibility, Jolt), spiders with rocket launchers, everyone against everyone; the game project is in `rip-eye/`. The folder layout and the general systems (settings, options menu, theme, transitions) come from `F:/Fork/CardGame`.

## Conventions
- Write no comments in code.
- UI text in the game is English.
- Use Godot 4.5.1: `C:\Users\maxbr\Downloads\Godot_v4.5.1-stable_win64.exe\Godot_v4.5.1-stable_win64_console.exe`. Don't use a 4.6 build, which would migrate project files.
- Test runs by agents are `--headless`, or use `--write-movie` when a picture is needed, so they never take focus or play sound.

## Game
- Rebuild of the Unity game in `Downloads/SpiderGame` (level, models, textures and values are taken from that build). Known values: move force 100 N, mass 2, drag 0.5, top speed 100, jump every 3 s even in the air, rockets 80 m/s for 5 s. Rockets fly level along the spider's yaw, bounce, and stay dangerous until they expire.
- `scenes/level.tscn`: nodes under `Static` get their collision from their mesh at start (`scripts/level.gd`), so they can be moved freely in the editor. `Props` are the pumpkins and one gravestone with physics.
- The terrain surface is `textures/terrain_height.res` (shader) and `models/terrain_shape.res` (collision); both must change together.

## Networking
- The host is server and player at once. Each player moves their own spider and sends its position 30 times a second; the host owns rockets, hits, scores and props, and sends them to everyone.
- `life` counts a spider's respawns, so positions sent before a respawn are ignored.
- `scripts/network_manager.gd` (autoload): host, join, leave, player list. `_create_host_peer` and `_create_client_peer` are the only places that know ENet; Steam replaces those two (plus the address field in the start menu).
- `scripts/game_manager.gd` (autoload): match flow (lobby, loading, playing, finished) and every match RPC. Keep RPCs on autoloads, because scenes load at different times on each peer.
- Raise `PROTOCOL_VERSION` when an RPC changes.

## Network test
Start one host and two bots in separate processes (the host sets 2 hits to win); each prints `RESULT ok` and exits with 0:
- `<godot> --headless --path rip-eye res://tools/net_test.tscn -- --host --name=Anna --players=3`
- `<godot> --headless --path rip-eye res://tools/net_test.tscn -- --name=Ben` (and once more with another name)
- `--leave-after=<seconds>` makes a bot leave during the match.
