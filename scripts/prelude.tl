// Host API for Icicles.
//
// Generated from the natives in src/host.rs; don't edit it. Change the
// Rust functions, then run `BLESS=1 cargo test`.
//
// Coordinates are the original game's: a 480x320 screen with y pointing up,
// and sprites positioned by their centre. The host scales that to the window.

// An image loaded from the game's images directory.
opaque image

// What the game's keys mean, bound to the keyboard and pads by `bindings`.
enum key { left, right, confirm, pause, back, music, credits, fullscreen }

// A point in game coordinates.
sig vec2 {
	x float
	y float
}

// The mouse as of this tick, in game coordinates. `released` is the
// original's touch-ended: the button came up since the previous tick.
sig mouse_state {
	pos      vec2
	down     bool
	released bool
}

// Load an image from the assets' graphics directory. Loading the same path
// twice returns the same image.
extern func image_load(path str) image

extern func image_width(img image) int

extern func image_height(img image) int

// Draw a whole image centred on (x, y).
extern func draw(img image, x float, y float)

// Draw the w x h region of an image whose top-left corner is (sx, sy) in the
// image's own pixels, centred on (x, y) and mirrored left-right if `flip`.
extern func draw_region(img image, sx int, sy int, w int, h int, x float, y float, flip bool)

// Draw text centred on (x, y). `color` is 0xRRGGBB.
extern func draw_text(text str, x float, y float, size float, color int)

// Whether a key is held.
extern func key_down(k key) bool

// Whether a key went down since the previous tick.
extern func key_pressed(k key) bool

// The mouse: where it is, and whether its button is held or was just
// released (the original's touches).
extern func mouse() mouse_state

// Play a sound from the assets' audio directory.
extern func play_sound(path str)

// Loop music from the assets' audio directory, replacing what's playing.
extern func play_music(path str)

extern func stop_music()

// Hold the music where it is, or carry on from there. Sound effects
// still play, so pausing can make a sound.
extern func pause_music(paused bool)

// Switch between a window and the whole screen.
extern func toggle_fullscreen()

// A random int with min <= n < max, like the original's RandomHelper.
extern func rand_int(min int, max int) int

extern func pow(base float, exponent float) float

extern func print(s str)
