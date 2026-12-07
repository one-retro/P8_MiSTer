P8 is 1Retro's fantasy console core for MiSTer. It plays PICO-8 carts: a soft RISC-V CPU at 100 MHz with a hardware blitter and a hardware audio unit runs carts that its BIOS compiles to native code on the core itself. Put your `.p8` and `.p8.png` carts on the SD card and play them on your TV, with your controllers.

PICO-8 is a fantasy console by [Lexaloffle Games](https://www.lexaloffle.com/pico-8.php). 1Retro's P8 is not affiliated with or endorsed by Lexaloffle Games. If you enjoy PICO-8 carts, buy PICO-8 and support the people who make them.

## What's new in 1.2

- **Waveform instruments** (PICO-8 0.2.6's custom waveforms, with detune and the phaser) and the **0x5f40 slowdown** effect now play, in the audio unit itself.
- **PICO-8 0.2.7's new features**: inverted fills (`circfill`, `ovalfill`, `rectfill`, `rrectfill`), `rrect` / `rrectfill` with PICO-8's corners, outlined (`\^o`) and underlined (`\^u`) text, sounds in `print` (`\a`), `sfx()` returning its channel, pause-menu entries that take left / right (and the `0x300` mask that turns them off), `reset()`, and more `print` details: argument forms, tabs, wrapping, scrolling and return values, all checked against PICO-8 0.2.7.
- **Faster**: tables are made, copied, reused and freed by compiled code with far less work; more functions are inlined; the garbage collector does its work in the time a frame has left over; big circles draw only their rows on screen; horizontal `line()`s draw as one span (carts that draw with lines run up to 30% faster); the core multiplies PICO-8 numbers in one instruction; and the BIOS compiles carts faster and with less memory. On the 194 carts we measure, 18% fewer frames are shown late than in 1.1: spacelimit went from 581 late frames out of 970 to 1, praxis fighter x from 137 to 67, bunny envmap from 82 to 14.
- **More carts work**: we ran all 35,339 carts of the PICO-8 BBS through the BIOS, 800 frames each with random input, and compared what failed with PICO-8 itself. 32,797 of them (93%) now run the 800 frames, and none crash the core. The biggest carts now compile, carts that restart themselves with `run()` keep going, coroutines give their memory back, and `all()`, `stat(0)`, `setmetatable` fallbacks, `rawset`, table copies, the bitplane mask and the end point `line()` continues from behave as in PICO-8. Among the carts that stopped or crashed on 1.1 and now play at full speed: *Mathemagician* by Briac, *Call of the Cleric* by hawthornbunny, *PicOrbit* by Niels Ehlen, *Prognosis Negative* by sandbar5 and *Memory Matching Madness* by ZerkDev. And *Pico Space* by Drake Blue now opens its own pause screen (maps, status, game options).
- **Debug info** in the pause menu: the BIOS version, what the core has, how the cart was compiled, the cart's CPU (average, highest, frames over their time), its memory and its save file. Handy when you report a problem.

## Install

The easy way: add P8 to the MiSTer Downloader once, and every **Update All** keeps the core and the BIOS up to date. Over SSH:

```sh
wget -O /media/fat/downloader_p8.ini \
  https://raw.githubusercontent.com/one-retro/P8_MiSTer/db/downloader_p8.ini
```

then run **Update All** (or **Downloader**) from the Scripts menu. If you already have it, **Update All** brings you 1.2.

By hand: copy `P8_<date>.rbf` from this release to `/media/fat/_Console/` (and move the older `P8_*.rbf` away), and `boot.rom` to `/media/fat/games/P8/`. Both files are needed, and they go together: waveform instruments need the 1.2 core's audio unit, and the 1.1 BIOS on the 1.2 core plays the phaser differently.

## Playing

1. Start **P8** from the **Console** folder of the main menu.
2. Put carts in `/media/fat/games/P8/`.
3. Open the OSD (F12) and choose **Load Cart**. The BIOS compiles the cart (a few seconds, with a progress bar) and starts it.

- **Controls**: d-pad, O, X and Pause on a controller (Pause is Start by default), or the PICO-8 keyboard layout (player 2 too). Carts that use a mouse or keyboard get them.
- **Pause menu**: Pause opens the cart's menu: continue, the cart's own entries, debug info, reset cart. A cart with a pause screen of its own shows that instead, as in PICO-8; **Cart menu** in the OSD always opens this one.
- **Save states**: **Save state** / **Load state** in the OSD, four slots (**State slot**), or Alt+F1-F4 to save and F1-F4 to load on a keyboard. States are kept in `savestates/P8/`.
- **Cart saves** (high scores, progress) are written to `saves/P8/` as the cart saves them.
- **Multi-cart games**: when a cart loads another cart, the BIOS tells you which one; load it from the OSD and the game goes on. If you don't have that cart, press O and the cart goes on without it, as in PICO-8 when the file is missing (some carts try a second name then).
- **Reset** starts the cart again without compiling it again.
- **Show FPS** in the OSD shows the cart's frame rate.

## Compiling carts on a PC (optional)

The BIOS compiles carts on the core, so you don't need this. But if you'd rather skip the compile when a cart loads, or want a little more speed, this release has `p8c`, the same compiler for your computer: `p8c-linux-x86_64`, `p8c-macos-universal` (Apple Silicon and Intel) and `p8c-windows-x86_64.exe`.

```sh
p8c mycart.p8.png -o mycart.p8c        # what the BIOS does on the core
p8c mycart.p8.png -o mycart.p8c -O2    # more optimization: a slower compile, a slightly faster cart
```

Copy the `.p8c` to `/media/fat/games/P8/` and choose **Load compiled cart** in the OSD: it starts at once. A `.p8c` goes with the BIOS it was compiled for: after updating P8, compile it again with the new release's `p8c`. On Linux and macOS, make the file executable first (`chmod +x`); macOS may also ask you to allow it in **System Settings > Privacy & Security** (it isn't signed).

## Known limitations

- **Save states** from 1.1 can't be loaded in 1.2: states load only into the same cart with the same core and BIOS version (cart saves are not affected).
- **Launchers** that start other BBS carts ask for each cart from the OSD: the core has no network access. Download those carts from the BBS onto the SD card first.
- Every cart starts with the same random seed (PICO-8 seeds from the clock), and `stat(80)`-`stat(85)` report a fixed date: the core has no clock yet.
- `peek` / `poke` don't follow the screen and sprite-sheet remapping of 0x5f54 / 0x5f55 (drawing does); with all four channels busy, `sfx()` may take another channel than PICO-8 would.
- Some carts stop with an error that PICO-8 doesn't show, or run slowly; we're working through them.

## Reporting a problem

Open an issue at [github.com/one-retro/P8_MiSTer/issues](https://github.com/one-retro/P8_MiSTer/issues) with the cart's name and BBS link, what you did, and what happened (a photo of the screen helps). For speed problems, open the pause menu's **debug info** and include a photo of it.

## Licences

The core (`.rbf`) is GPL-3.0; it is built from this repository, which includes the MiSTer framework. `boot.rom`, the BIOS, is a separate program distributed as a binary with each release under the Apache License 2.0 (`LICENSE-APACHE-2.0` in the repository); it is not covered by the GPL.
