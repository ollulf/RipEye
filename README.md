# RipEye

Multiplayer game made with Godot 4.5.1: spiders with rocket launchers fight in a cardboard box. A rebuild of the Unity game SpiderGame. Open `rip-eye/project.godot`.

- Move: WASD or arrow keys
- Look: mouse
- Walk up trees, rocks and walls: just keep walking into them
- Jump: Space, up and away from the surface you stand on; running gives it speed
- Fire: left click for the right launcher, right click for the left launcher
- Reload: R, or on its own when all rockets are used up
- After the host presses Start, everybody has 10 seconds to select ability and launcher (click, or keys 1 to 6)
- Ability: pick one before the match, use it with E
  - Web: a fast spider web that traps a spider; press Space 6 times to break free
  - Grappling hook: a web thread that pulls you to whatever it hits, up to 100 m away; E again lets go; no shooting while hooked; 4 s cooldown
  - Thrusters: a quick dash in the direction you are moving, or where you look, 2.5 s cooldown
- Launcher: pick one before the match: Standard (8 rockets), Double (2 fast rockets) or Big (1 slow rocket with a huge blast)
- Two maps, picked by the host in the lobby: the box and a workshop
- The lobby shows every player as their spider on the chosen map; "Customize spider" sets the colours of your fur, stripes and launcher; drag a spider to turn it
- Bots: Easy, Normal or Hard, for all of them or one by one; they swap ability and launcher at every respawn
- After a hit the camera follows whoever got you; hold a mouse button to look around
- After a hit you respawn in 5 seconds and can swap your ability (click, or keys 1 to 3) and launcher (keys 4 to 6)
- Menu: Esc
- A hit gives 1 point. The sole leader wears a crown, and hitting them gives 2 points
- A match lasts 3 minutes, most points wins; on a tie it goes on until somebody leads
- After the match the top three stand on a podium with their points, everybody else is listed next to it; then it goes back to the lobby

One player presses "Host game", the others enter the host's address and press "Join game" (UDP port 24565). Over the internet, both sides use Tailscale: the host sends the Tailscale address shown in the lobby (Copy button), the others enter it as host address. Everyone needs the same version of the game (shown at the bottom right of the start menu). To play with bots, press "Add bot" in the lobby (up to 8 players in total). To try the network alone, set Debug > Customize Run Instances to 2 in the editor and join `127.0.0.1`.
