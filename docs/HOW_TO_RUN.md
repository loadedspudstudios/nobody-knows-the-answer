# How to run (Phase 1 office sandbox)

Godot: 4.7.2 standard (`C:\Users\joshu\OneDrive\Desktop\Game Dev\Godot_v4.7.2-stable_win64.exe`).

## Play with yourself (4 windows on one PC)
1. Open the project in Godot (Import → pick `project.godot`).
2. Debug → Customize Run Instances… → Enable multiple instances, set **4**.
3. Launch arguments per instance:
   - Instance 1: `-- --host --name=Josh`
   - Instances 2–4: `-- --join=127.0.0.1 --name=Bob` (Carla, Dee…)
4. Press F5. Every window drops straight into the office.

Or just press F5 with one instance and use the menu: **Host an office**, then run more copies and **Join an office**.

## Play with friends
- Host: click **Host an office**. Friends need your IP address and UDP port **24680** open/forwarded (Steam lobbies replace this in Phase 6).
- Friends: type the host's IP, click **Join an office**.
- Voice: Discord until in-game proximity voice lands (P2-14).

## Controls
WASD move · Shift run · Mouse look · E interact (sit, pick up, use) · LMB throw · Q drop · Tab ping · Esc menu (Resume, Leave, Quit)

## Things to try
Sit at every desk, throw the rubber duck at someone, knock on the Supervisor's door, brew coffee, ping the board, pick up a mug and drop it on the island.

## Automated check
`godot --headless -- --host --autotest --expect=4` and 3 × `godot --headless -- --join=127.0.0.1 --name=X --autotest` → prints `AUTOTEST PASS`.
