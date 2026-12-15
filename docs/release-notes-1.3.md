P8 is 1Retro's fantasy console core for MiSTer. It plays PICO-8 carts: a soft RISC-V CPU at 100 MHz with a hardware blitter and a hardware audio unit runs carts that its BIOS compiles to native code on the core itself. Put your `.p8` and `.p8.png` carts on the SD card and play them on your TV, with your controllers.

PICO-8 is a fantasy console by [Lexaloffle Games](https://www.lexaloffle.com/pico-8.php). 1Retro's P8 is not affiliated with or endorsed by Lexaloffle Games. If you enjoy PICO-8 carts, buy PICO-8 and support the people who make them.

## What's new in 1.3

- **Faster**: the core has bigger caches (64 KiB for data, 128 KiB for code), predicts function returns and more branches, and divides faster; the BIOS compiles carts to tighter code: work that doesn't change is moved out of loops, objects find their methods through a cache, more values stay in registers, and text, ovals and maps take less work to draw. On the 828 BBS carts we measure, frames take 24.5% fewer cycles than on 1.2. A loop that builds a long string a piece at a time now writes it once instead of copying it at every step: *Terra*'s save takes a moment instead of 6 seconds. *Solitomb* by krajzeg, *Grippy* by Ivy Sly and *Pico Backrooms* by Electric Gryphon dropped to 30 fps on 1.2; they now hold 60 fps most of the time.
- **60 fps carts that fall behind keep their speed**: when a frame takes too long, the BIOS runs the cart's update twice before the next draw, as PICO-8 does. Before, such carts played at half speed.
- **Garbage collection in small steps**: the collector now also marks in the time each frame has left over, a little at a time, and collects new objects apart from old ones. Carts that build many tables no longer stall for a whole collection every few seconds.
- **Saves made by copying text**: some carts, like *Terra* by cubee, save by copying text to the clipboard and load it back from a file dropped onto PICO-8. The BIOS now keeps the last 4 texts a cart copied in its save file, and **drop saved text** in the pause menu gives one back to the cart.
- **Pause held** for 300 ms opens the pause menu even in carts that use the Pause button themselves, as in PICO-8.
- **Fixes**: pause-menu entries that change their own label keep working (the shadows toggle of *Praxis Fighter X*); entries that show screens of their own show them (*Terra*'s save); `sub()` with an end that isn't a number and shapes drawn with a `nil` colour behave as in PICO-8; the OSD's **Reset** while a cart waits for another cart asks for that cart again; the debug info shows the cart's name.

## Install

The easy way: add P8 to the MiSTer Downloader once, and every **Update All** keeps the core and the BIOS up to date. Over SSH:

```sh
wget -O /media/fat/downloader_p8.ini \
  https://raw.githubusercontent.com/one-retro/P8_MiSTer/db/downloader_p8.ini
```

then run **Update All** (or **Downloader**) from the Scripts menu. If you already have it, **Update All** brings you 1.3.

By hand: copy `P8_<date>.rbf` from this release to `/media/fat/_Console/` (and move the older `P8_*.rbf` away), and `boot.rom` to `/media/fat/games/P8/`. Install both: the 1.3 BIOS also plays on the 1.2 core and the 1.2 BIOS on the 1.3 core, but 1.3's speed takes the two together.

## Playing

1. Start **P8** from the **Console** folder of the main menu.
2. Put carts in `/media/fat/games/P8/`.
3. Open the OSD (F12) and choose **Load Cart**. The BIOS compiles the cart (a few seconds, with a progress bar) and starts it.

- **Controls**: d-pad, O, X and Pause on a controller (Pause is Start by default), or the PICO-8 keyboard layout (player 2 too). Carts that use a mouse or keyboard get them.
- **Pause menu**: Pause opens the cart's menu: continue, the cart's own entries, drop saved text (once the cart has copied some), debug info, reset cart. A cart with a pause screen of its own shows that instead, as in PICO-8; hold Pause, or choose **Cart menu** in the OSD, to open this one.
- **Save states**: **Save state** / **Load state** in the OSD, four slots (**State slot**), or Alt+F1-F4 to save and F1-F4 to load on a keyboard. States are kept in `savestates/P8/`.
- **Cart saves** (high scores, progress, copied texts) are written to `saves/P8/` as the cart saves them.
- **Multi-cart games**: when a cart loads another cart, the BIOS tells you which one; load it from the OSD and the game goes on. If you don't have that cart, press O and the cart goes on without it, as in PICO-8 when the file is missing (some carts try a second name then).
- **Reset** starts the cart again without compiling it again.
- **Show FPS** in the OSD shows the cart's frame rate.

## Compiling carts on a PC (optional)

The BIOS compiles carts on the core, so you don't need this. But if you'd rather skip the compile when a cart loads, or want a little more speed, this release has `p8c`, the same compiler for your computer: `p8c-linux-x86_64`, `p8c-macos-universal` (Apple Silicon and Intel) and `p8c-windows-x86_64.exe`.

```sh
p8c mycart.p8.png -o mycart.p8c        # what the BIOS does on the core
p8c mycart.p8.png -o mycart.p8c -O2    # more optimization: a slower compile, a slightly faster cart
```

Copy the `.p8c` to `/media/fat/games/P8/` and choose **Load compiled cart** in the OSD: it starts at once. A `.p8c` goes with the BIOS it was compiled for: compile those from 1.2's `p8c` again with this release's `p8c` (the 1.3 BIOS refuses them and says so). On Linux and macOS, make the file executable first (`chmod +x`); macOS may also ask you to allow it in **System Settings > Privacy & Security** (it isn't signed).

For cart authors, `--listing mycart.html` also writes the compiled code side by side with the Lua it came from.

## Known limitations

- **Save states** from 1.2 can't be loaded in 1.3: states load only into the same cart with the same core and BIOS version (cart saves are not affected).
- **Compiled carts** (`.p8c`) from 1.2's `p8c` need compiling again with 1.3's.
- Carts take a little longer to compile when they load than on 1.2 (about half a second for a typical cart): the cost of the new optimizations.
- A cart can have a few hundred coroutines alive at once (PICO-8 holds thousands); past that it stops with "out of memory".
- A numeric `for` loop over nearly the whole number range (`for i=-32768,32767`) doesn't run at all.
- **Launchers** that start other BBS carts ask for each cart from the OSD: the core has no network access. Download those carts from the BBS onto the SD card first.
- Every cart starts with the same random seed (PICO-8 seeds from the clock), and `stat(80)`-`stat(85)` report a fixed date: the core has no clock yet.
- `peek` / `poke` don't follow the screen and sprite-sheet remapping of 0x5f54 / 0x5f55 (drawing does); with all four channels busy, `sfx()` may take another channel than PICO-8 would.
- Some carts stop with an error that PICO-8 doesn't show, or run slowly; we're working through them.

## Reporting a problem

Open an issue at [github.com/one-retro/P8_MiSTer/issues](https://github.com/one-retro/P8_MiSTer/issues) with the cart's name and BBS link, what you did, and what happened (a photo of the screen helps). For speed problems, open the pause menu's **debug info** and include a photo of it.

## Licences

The core (`.rbf`) is GPL-3.0; it is built from this repository, which includes the MiSTer framework. `boot.rom`, the BIOS, is a separate program distributed as a binary with each release under the Apache License 2.0 (`LICENSE-APACHE-2.0` in the repository); it is not covered by the GPL.
