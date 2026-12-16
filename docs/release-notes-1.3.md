P8 is 1Retro's fantasy console core for MiSTer. It plays PICO-8 carts on your TV with your controllers: a RISC-V CPU at 100 MHz, with a hardware blitter and audio unit, runs carts that its BIOS compiles to native code on the core itself.

PICO-8 is a fantasy console by [Lexaloffle Games](https://www.lexaloffle.com/pico-8.php). 1Retro's P8 is not affiliated with or endorsed by Lexaloffle Games. If you enjoy PICO-8 carts, buy PICO-8 and support the people who make them.

## What's new in 1.3

- **Faster**: frames take 24.5% fewer cycles than on 1.2 across the 828 BBS carts we measure. The core has bigger caches and predicts more branches; the BIOS compiles tighter code. *Solitomb* by krajzeg, *Grippy* by Ivy Sly and *Pico Backrooms* by Electric Gryphon now hold 60 fps most of the time. *Terra*'s save takes a moment instead of 6 seconds.
- **Slow frames keep the game's speed**: when a 60 fps cart falls behind, the BIOS runs its update twice per draw, as PICO-8 does. Before, such carts played at half speed.
- **No more garbage collection stalls**: the collector works a little in each frame's spare time instead of stopping the cart every few seconds.
- **Saves made by copying text**: carts like *Terra* by cubee save by copying text to the clipboard. The BIOS keeps the last 4 texts in the cart's save file, and **drop saved text** in the pause menu gives one back.
- **Hold Pause** for 300 ms to open the pause menu, even in carts that use Pause themselves, as in PICO-8.
- **Fixes**: pause-menu entries that change their label or show their own screens work (*Praxis Fighter X*, *Terra*); `sub()` and `nil` colours behave as in PICO-8; the OSD's **Reset** while a cart asks for another cart asks again; debug info shows the cart's name.

## Install

If P8 is already in your Downloader, run **Update All** to get 1.3. Otherwise:

1. Add P8 to the MiSTer Downloader over SSH:
   ```sh
   wget -O /media/fat/downloader_p8.ini https://raw.githubusercontent.com/one-retro/P8_MiSTer/db/downloader_p8.ini
   ```
2. Run **Update All** (or **Downloader**) from the Scripts menu.
   It installs the core and the BIOS, and every later run keeps them up to date.

To install by hand instead:

1. Copy `P8_<date>.rbf` from this release to `/media/fat/_Console/`.
2. Move any older `P8_*.rbf` out of `/media/fat/_Console/`.
3. Copy `boot.rom` to `/media/fat/games/P8/`.
   Install both files: either BIOS plays on either core, but 1.3's speed needs the two together.

## Playing

1. Copy your `.p8` and `.p8.png` carts to `/media/fat/games/P8/`.
2. Start **P8** from the **Console** folder of the main menu.
3. Choose a cart with **Load Cart** in the OSD (F12).
   The BIOS compiles it in a few seconds, with a progress bar, and starts it.

- **Controls**: d-pad, O, X and Pause (Start by default) on a controller, or PICO-8's keyboard layout. Carts that use a mouse or keyboard get them.
- **Pause menu**: Pause opens it, with the cart's own entries, **drop saved text**, **debug info** and **reset cart**. Carts with a pause screen of their own show it instead; hold Pause or choose **Cart menu** in the OSD for this one.
- **Save states**: **Save state** / **Load state** in the OSD, four slots, kept in `savestates/P8/`. On a keyboard, Alt+F1-F4 saves and F1-F4 loads.
- **Cart saves** (high scores, progress, copied texts) go to `saves/P8/`.
- **Multi-cart games**: when a cart loads another, the BIOS names it. Load that cart from the OSD, or press O to go on without it.
- **Reset** restarts the cart without compiling it again. **Show FPS** in the OSD shows its frame rate.

## Compiling carts on a PC (optional)

A cart compiled on your computer starts at once and can run a little faster.

1. Download `p8c` for your system from this release.
   The files are `p8c-linux-x86_64`, `p8c-macos-universal` (Apple Silicon and Intel) and `p8c-windows-x86_64.exe`.
2. Make it executable with `chmod +x` on Linux or macOS.
   macOS may ask you to allow it in **System Settings > Privacy & Security**, since it isn't signed.
3. Compile the cart with `p8c mycart.p8.png -o mycart.p8c`.
   Adding `-O2` makes the compile slower and the cart slightly faster.
4. Copy `mycart.p8c` to `/media/fat/games/P8/`.
5. Choose it with **Load compiled cart** in the OSD.

Cart authors can add `--listing mycart.html` to see the compiled code beside the Lua it came from.

## Known limitations

- **Save states** and **compiled carts** (`.p8c`) from 1.2 don't load in 1.3. Compile `.p8c` files again with 1.3's `p8c`; cart saves are not affected.
- Carts take about half a second longer to compile than on 1.2.
- A cart can have a few hundred coroutines alive at once (PICO-8 holds thousands); past that it stops with "out of memory".
- A numeric `for` loop over nearly the whole number range (`for i=-32768,32767`) doesn't run.
- **Launchers** of other BBS carts ask for each cart from the OSD, since the core has no network. Download those carts to the SD card first.
- Every cart starts with the same random seed, and `stat(80)`-`stat(85)` report a fixed date: the core has no clock yet.
- `peek` / `poke` don't follow the 0x5f54 / 0x5f55 remapping (drawing does); with all four channels busy, `sfx()` may pick another channel than PICO-8.
- Some carts stop with an error PICO-8 doesn't show, or run slowly; we're working through them.

## Reporting a problem

1. Open an issue at [github.com/one-retro/P8_MiSTer/issues](https://github.com/one-retro/P8_MiSTer/issues).
2. Give the cart's name and BBS link.
3. Describe what you did and what happened.
   A photo of the screen helps.
4. Add a photo of the pause menu's **debug info** if the cart runs slowly.

## Licences

The core (`.rbf`) is GPL-3.0; it is built from this repository, which includes the MiSTer framework. `boot.rom`, the BIOS, is a separate program distributed as a binary with each release under the Apache License 2.0 (`LICENSE-APACHE-2.0` in the repository); it is not covered by the GPL.
