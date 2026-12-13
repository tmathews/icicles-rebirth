# Developing Icicles

The game needs Rust 1.85 or newer, a Vulkan 1.3 driver, and Git LFS for the
assets. On Linux it needs a Wayland compositor; on Windows, nothing more. T and Stage are submodules in `vendor`, so clone
with them:

```sh
git clone --recursive https://github.com/tmathews/icicles-rebirth.git
```

## How It Is Built

The whole game is in `scripts`, written in T. The Rust host in `src` gives
the scripts their natives, owns the main loop, and steps the scripts by each
frame's elapsed time. The original counted 60 Hz frames, and the port
converts those to seconds.

While the game runs, saved scripts reload without losing the round, and F5
restarts it.

## Testing

```sh
cargo test
```

This runs the scripts' tests and plays ten minutes of the game without a
window.

The scripts' prelude declares the natives the host gives them, and is
generated from the host. After changing a native, regenerate it and review
the result:

```sh
BLESS=1 cargo test
git diff
```
