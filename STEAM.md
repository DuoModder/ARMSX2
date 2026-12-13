# Steam Controller on ARMSX2 for iPhone (unofficial)

This is an **unofficial** copy (fork) of [ARMSX2](https://github.com/ARMSX2/ARMSX2), the PS2 emulator made by the **ARMSX2 team**, built on [PCSX2](https://pcsx2.net) by the **PCSX2 Dev Team**. All the real emulator work is theirs. This fork adds the 2026 Valve Steam Controller (Bluetooth LE, Triton, PID `0x1303`) on top of the Guitar Hero guitar build. Guitar support is still there.

The Bluetooth driver is the MIT-licensed [SteamControllerKit](platforms/ios/SteamControllerKit) package from [DuoModder/NX2Apple](https://github.com/DuoModder/NX2Apple) (branch `steam-controller`). It is not a copy of EmuPC. See `platforms/ios/SteamControllerKit/CREDITS.md`.

You need your own PS2 BIOS and your own game copies. This project does not include or link to any.

## What it does

- The driver starts when the app starts and stays on while a game is running. The controller turns its keyboard-and-mouse mode back on if those writes stop.
- Player 1 is a normal DualShock 2. In **Settings > Game Controller** the row is named **Steam Controller**.
- The Steam button opens the in-game pause menu.
- Turn **Guitar Hero** mode off. While that switch is on, port 1 is a guitar and the Steam Controller does not drive it.

| On the Steam Controller | In the game |
| --- | --- |
| A (bottom) | Cross |
| B (right) | Circle |
| X (left) | Square |
| Y (top) | Triangle |
| Left bumper | L1 |
| Right bumper | R1 |
| Left trigger | L2 (analog) |
| Right trigger | R2 (analog) |
| Left stick click | L3 |
| Right stick click | R3 |
| D-pad | D-pad |
| Left stick | Left stick |
| Right stick | Right stick |
| Menu | Start |
| View | Select |
| Steam button | Pause menu |

Rear grips, the quick-access button, and the trackpads are not used. Stick up is up.

## Install it on the iPhone

1. On the iPhone, open Safari and go to: https://github.com/DuoModder/ARMSX2/releases/tag/steam-latest
2. Tap **ARMSX2-iOS-steam.ipa** to download it. It goes into the Files app (Downloads).
3. Open **SideStore**, go to **My Apps**, tap **+**, and pick **ARMSX2-iOS-steam.ipa**.
   - If SideStore asks to replace ARMSX2, say yes. Your BIOS, games list and saves normally stay.
4. Start it with JIT the same way as before: **StikDebug** with LocalDevVPN on, then open ARMSX2.
5. When ARMSX2 asks, allow Bluetooth.

The .ipa is unsigned. SideStore re-signs it.

## Pair the controller

1. Turn the controller off. Hold the right bumper, B, and the Steam button for about ten seconds while turning it on, until the light blinks.
2. On the iPhone: **Settings > Bluetooth**, tap the controller.
3. Open ARMSX2. **Settings > Game Controller** should list **Steam Controller** as Connected.
4. Start a game. If the controller types letters, turn it off and on again next to the phone and leave ARMSX2 in front.

## Credits

- **ARMSX2 team**: the emulator and the iOS app. https://github.com/ARMSX2/ARMSX2
- **PCSX2 Dev Team**: the PS2 emulator core, including DualShock 2 input. https://pcsx2.net
- **SteamControllerKit**: MIT Bluetooth driver. https://github.com/DuoModder/NX2Apple
- Fork changes (Steam Controller on iOS, kept together with guitar support) by DuoModder. The app stays GPL-3.0. The driver stays MIT.
