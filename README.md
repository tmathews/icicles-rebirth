# Icicles: Rebirth

![Icicles Logo](assets/graphics/icicles-title.png)

Icicles is a small arcade game that is a clone of the TI-83 calculator
Avalanche game. It was originally built for iOS back in 2010. This is an
updated remake written in Rust demonstrating toolkits I'm crafting: [the T
Programming Language](https://github.com/tmathews/tlang) and
[Stage](https://github.com/tmathews/stage).

![Icicles: Rebirth](docs/screenshot.png)

## Playing

It needs Rust, a Wayland compositor, a Vulkan 1.3 driver, and Git LFS. See
[Developing Icicles](docs/development.md) for more.

```sh
git clone --recursive https://github.com/tmathews/icicles-rebirth.git
cd icicles-rebirth
cargo run --release
```

| Key | Gamepad | Action |
| --- | --- | --- |
| Left / A, Right / D | D-pad, left stick | Walk |
| Enter / Space | South (A on Xbox) | Start, confirm |
| P | Start | Pause |
| Escape / Backspace | East (B on Xbox) | Back |
| M | Select | Music on or off |
| C | North (Y on Xbox) | Credits |
| F11 / F | | Fullscreen on or off |

Face buttons go by position, so every brand of gamepad plays the same.

Alternatively the mouse can be used to simulate the original's touch controls.
Hold on a side of the screen walks that direction, and click to press buttons.

The cursor hides while playing with the keyboard or a gamepad and returns
when the mouse moves. Pausing holds the music where it is.

Pass `--mute` to play without sound.
