# Icicles: Rebirth

![Icicles](assets/graphics/icicles-title.png)

Icicles is a small arcade game first released for iOS in 2010. The hero walks
along a cave floor while icicles fall from above, faster the longer the round
goes, and the round ends when one hits. This is a port of the original to
Linux, with the same art, sound and feel.

The gameplay is written in T, the T Programming Language: a statically typed
scripting language for Rust applications. It runs on Stage, a small Vulkan
toolset for Linux apps. The game also serves as T's example of a host: a
Rust program that owns the main loop, gives the scripts their natives, and
reloads them while the game runs.

## Playing

```sh
cargo run --release
```

| Key | Action |
| --- | --- |
| Left / A, Right / D | Walk |
| Enter / Space | Start, confirm |
| P | Pause |
| Escape / Backspace | Back |
| M | Music on or off |
| C | Credits |

The mouse works like the original's touches: holding it walks toward that
side of the screen, and a click presses buttons. Set `ICICLES_MUTE` to
play without sound.

## Building

It needs Rust 1.85 or newer, a Wayland compositor, a Vulkan 1.3 driver, and
Git LFS for the assets. T and Stage are submodules in `vendor`, so clone
with them:

```sh
git clone --recursive https://github.com/tmathews/icicles-rebirth.git
```

## How It Is Built

The whole game is in `scripts`, written in T. The Rust host in `src` gives
the scripts their natives, owns the main loop, and steps the scripts by each
frame's elapsed time. The original counted 60 Hz frames, and the port
converts those to seconds. While developing, saved scripts reload without
losing the round, and F5 restarts.

`cargo test` runs the scripts' tests and plays ten minutes headless.
`BLESS=1 cargo test` regenerates the scripts' prelude after a native
changes.
