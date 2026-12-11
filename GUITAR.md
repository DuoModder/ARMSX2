# Guitar Hero guitar on ARMSX2 for iPhone (unofficial)

This is an **unofficial** copy (fork) of [ARMSX2](https://github.com/ARMSX2/ARMSX2), the PS2 emulator made by the **ARMSX2 team**, which is built on [PCSX2](https://pcsx2.net) by the **PCSX2 Dev Team**. All the real emulator work is theirs. This fork only adds one thing: on iPhone/iPad you can use a Guitar Hero guitar (tested target: CRKD Gibson Les Paul) in the PS2 Guitar Hero games.

You need your own PS2 BIOS and your own game copies. This project does not include or link to any.

## What it does

- A new switch: **Settings > Game Controller > Guitar Hero > "Guitar Controller (Guitar Hero)"**.
- When it is on, the emulator plugs a PS2 Guitar Hero guitar into port 1 instead of a normal controller (the next time a game starts).
- If the iPhone reports a controller with "Guitar" in its name, it switches on by itself.
- While the switch is on, the controller shortcuts for save/load state and speed are turned off (so holding the whammy while pausing can't load a save by accident). **Back/View + Start** still opens the ARMSX2 quick menu.

Button layout (CRKD in PC mode):

| On the guitar | In the game |
|---|---|
| Green fret (A) | Green |
| Red fret (B) | Red |
| Yellow fret (Y) | Yellow |
| Blue fret (X) | Blue |
| Orange fret (LB) | Orange |
| Strum up / down (D-pad up / down) | Strum |
| Whammy (left trigger) | Whammy |
| Tilt (RB) or Back/View button | Star Power |
| Start / Menu | Start (pause) |

## Install it on the iPhone Duo (easiest, no Mac needed)

1. On the iPhone, open Safari and go to: https://github.com/DuoModder/ARMSX2/releases/tag/guitar-latest
2. Tap **ARMSX2-iOS-guitar.ipa** to download it. It goes into the Files app (Downloads).
3. Open **SideStore**, go to **My Apps**, tap **+**, and pick **ARMSX2-iOS-guitar.ipa**.
   - If SideStore asks to replace ARMSX2, say yes. Your BIOS, games list and saves normally stay.
   - If it shows up as a second ARMSX2 instead, point it at your BIOS and games folder again in its settings.
4. Start it with JIT the same way as before: **StikDebug** with LocalDevVPN on, then open ARMSX2.

If that page has no .ipa yet, the online build is still running or it failed. Use the Mac steps below.

## Or build it yourself on the MacBook with Xcode

You need Xcode 27.1 or newer (the app uses the iOS 27.1 SDK; it still runs on iOS 17.4 and up, including iOS 26).

1. Open **Terminal** on the Mac.
2. Install the tools (one time). Paste this and press Return:
   `brew install cmake ninja rustup && rustup-init -y && ~/.cargo/bin/rustup target add aarch64-apple-ios`
   (Rust is only for the optional screen shaders. If this step gives trouble, `brew install cmake ninja` is enough.)
3. Get this fork. Paste this and press Return:
   `git clone -b guitar-support https://github.com/DuoModder/ARMSX2.git ~/ARMSX2 && cd ~/ARMSX2/platforms/ios`
4. Make the Xcode project with your Apple team (find your Team ID in Xcode > Settings > Accounts). Paste, replacing `YOURTEAMID`:
   `TEAM_ID=YOURTEAMID BUNDLE_ID=com.duomodder.armsx2 ./scripts/generate-ios-xcode.sh`
   - This installs as a separate app next to your current ARMSX2, so you'll pick your BIOS and games folder again inside it.
5. Open it: `open build/device/ARMSX2iOS.xcodeproj`
6. In Xcode, at the top, pick the **ARMSX2iOS** scheme and your **iPhoneDuo** as the device, then press the **Play** button. The first build takes a long time (the emulator core is big).
7. Open ARMSX2 on the phone with StikDebug for JIT, like your other emulators.

## Pair the guitar

1. On the guitar, move the platform slider to **PC** mode.
2. Hold the guitar's sync/pair button until the light flashes.
3. On the iPhone: **Settings > Bluetooth**, tap the guitar when it shows up.
4. In ARMSX2: **Settings > Game Controller**, scroll to **Guitar Hero**, turn on **Guitar Controller (Guitar Hero)**.
5. Start your Guitar Hero game. (If a game was already running, stop it and start it again.)
6. In the game's options, run the **lag/calibration** setting once. Bluetooth adds a little delay.

## If something is off

- **Frets are wrong:** remap them in the CRKD app so the guitar matches the table above.
- **Whammy does nothing:** the guitar may send whammy on its right stick instead of the left trigger. Tell Geek; it is a one-line change.
- **Guitar not seen at all:** try a USB-C cable instead of Bluetooth, and make sure the slider is on PC.
- **Want the normal controller back:** turn the switch off and restart the game.

## Credits

- **ARMSX2 team**: the emulator and the iOS app. https://github.com/ARMSX2/ARMSX2
- **PCSX2 Dev Team**: the PS2 emulator core, including its Guitar Hero guitar emulation. https://pcsx2.net
- Fork changes (guitar input for iOS) by DuoModder. Licensed GPL-3.0 like the original.
