# Icicles: Rebirth

![Icicles Logo](assets/graphics/icicles-title.png)

Icicles is a small arcade game that is a clone of the TI-83 calculator
Avalanche game. It was originally built for iOS back in 2010. This is an
updated remake written in Rust demonstrating toolkits I'm crafting: [the T
Programming Language](https://github.com/tmathews/tlang) and
[Stage](https://github.com/tmathews/stage), an I/O, graphics, and audio
toolkit.

![Icicles: Rebirth](docs/screenshot.png)

## Playing

It needs Rust, a Wayland compositor, a Vulkan 1.3 driver, and Git LFS. See
[Developing Icicles](docs/development.md) for more.

```sh
git clone --recursive https://github.com/tmathews/icicles-rebirth.git
cd icicles-rebirth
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
