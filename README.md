# RipEye

Multiplayer game made with Godot 4.5.1: spiders with rocket launchers fight in a cardboard box. A rebuild of the Unity game SpiderGame. Open `rip-eye/project.godot`.

- Move: WASD or arrow keys
- Look: mouse
- Jump: Space (every 3 seconds, also in the air)
- Fire: left click for the right launcher, right click for the left launcher
- Menu: Esc
- First to 5 hits wins

One player presses "Host game", the others enter the host's address and press "Join game" (UDP port 24565). To try it alone, set Debug > Customize Run Instances to 2 in the editor and join `127.0.0.1`.
