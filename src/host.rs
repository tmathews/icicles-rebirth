//! What the scripts can reach: the natives in [`api`], which also generate
//! `scripts/prelude.tl`.

use stage::input::{Axis, Button as B, InputMap, Key as K, Source as Src};
use stage::{Config, Filter, Fit};

/// An image loaded from the game's images directory.
#[derive(Clone, Copy, tlang::Opaque)]
pub struct Image(pub stage::Image);

/// What the game's keys mean, bound to the keyboard and pads by `bindings`.
#[derive(Clone, Copy, PartialEq, Eq, Hash, tlang::Enum)]
pub enum Key {
    Left,
    Right,
    Confirm,
    Pause,
    Back,
    Music,
    Credits,
    Fullscreen,
}

fn bindings(map: &mut InputMap<Key>) {
    let keys = [
        (Key::Left, &[K::Left, K::A][..]),
        (Key::Right, &[K::Right, K::D]),
        (Key::Confirm, &[K::Enter, K::PadEnter, K::Space]),
        (Key::Pause, &[K::P]),
        (Key::Back, &[K::Escape, K::Backspace]),
        (Key::Music, &[K::M]),
        (Key::Credits, &[K::C]),
        (Key::Fullscreen, &[K::F11, K::F]),
    ];
    for (action, ks) in keys {
        for &k in ks {
            map.bind_key(action, k);
        }
    }
    // Face buttons by position, so each family's pad plays the same.
    // Fullscreen stays on the keyboard, beside the desktop it changes.
    let pad = [
        (
            Key::Left,
            &[Src::Button(B::DpadLeft), Src::AxisMinus(Axis::LeftX)][..],
        ),
        (
            Key::Right,
            &[Src::Button(B::DpadRight), Src::AxisPlus(Axis::LeftX)],
        ),
        (Key::Confirm, &[Src::Button(B::South)]),
        (Key::Pause, &[Src::Button(B::Start)]),
        (Key::Back, &[Src::Button(B::East)]),
        (Key::Music, &[Src::Button(B::Back)]),
        (Key::Credits, &[Src::Button(B::North)]),
    ];
    for (action, srcs) in pad {
        for &src in srcs {
            map.bind(action, src);
        }
    }
}

/// A point in game coordinates.
#[derive(Clone, Copy, Debug, Default, PartialEq, tlang::Sig)]
pub struct Vec2 {
    pub x: f32,
    pub y: f32,
}

/// The mouse as of this tick, in game coordinates. `released` is the
/// original's touch-ended: the button came up since the previous tick.
#[derive(Clone, Copy, Debug, Default, PartialEq, tlang::Sig)]
pub struct MouseState {
    pub pos: Vec2,
    pub down: bool,
    pub released: bool,
}

/// The original's screen: 480x320, y up. Natives convert to the stage's
/// y-down pixels.
pub const HEIGHT: f32 = 320.0;

pub const CONFIG: Config<Key> = Config {
    title: "Icicles",
    app_id: "icicles",
    window: (960, 640),
    // One 480x320 layout on every screen, as on the phone.
    fit: Fit::Letterbox,
    width: 480.0,
    height: HEIGHT,
    clear: [0.0, 0.0, 0.0, 1.0],
    // Pixel art, scaled up.
    filter: Filter::Nearest,
    images: "graphics",
    audio: "audio",
    font: Some("fonts/04B_25.ttf"),
    volume: 1.0,
    fallback_fonts: &[],
    bindings,
    quit: &[],
};

pub type Host = stage::Stage<Key>;

/// Host API for Icicles.
///
/// Generated from the natives in src/host.rs; don't edit it. Change the
/// Rust functions, then run `BLESS=1 cargo test`.
///
/// Coordinates are the original game's: a 480x320 screen with y pointing up,
/// and sprites positioned by their centre. The host scales that to the window.
#[tlang::host_api(Host)]
pub mod api {
    use super::{HEIGHT, Host, Image, Key, MouseState, Vec2};
    use stage::{Draw, Engine, MouseButton};

    /// Load an image from the assets' graphics directory. Loading the same path
    /// twice returns the same image.
    pub fn image_load(host: &mut Host, path: &str) -> Result<Image, String> {
        host.image(path).map(Image)
    }

    pub fn image_width(host: &mut Host, img: Image) -> i64 {
        host.image_size(img.0).map_or(0, |s| s.0 as i64)
    }

    pub fn image_height(host: &mut Host, img: Image) -> i64 {
        host.image_size(img.0).map_or(0, |s| s.1 as i64)
    }

    /// Draw a whole image centred on (x, y).
    pub fn draw(host: &mut Host, img: Image, x: f32, y: f32) {
        let (w, h) = host.image_size(img.0).unwrap_or((0, 0));
        let (w, h) = (w as f32, h as f32);
        host.draw(Draw::Image {
            image: img.0,
            src: [0.0, 0.0, w, h],
            x: x - w / 2.0,
            y: HEIGHT - y - h / 2.0,
            flip: false,
            alpha: 1.0,
        });
    }

    /// Draw the w x h region of an image whose top-left corner is (sx, sy) in the
    /// image's own pixels, centred on (x, y) and mirrored left-right if `flip`.
    #[allow(clippy::too_many_arguments)]
    pub fn draw_region(
        host: &mut Host,
        img: Image,
        sx: i64,
        sy: i64,
        w: i64,
        h: i64,
        x: f32,
        y: f32,
        flip: bool,
    ) {
        let (w, h) = (w as f32, h as f32);
        host.draw(Draw::Image {
            image: img.0,
            src: [sx as f32, sy as f32, w, h],
            x: x - w / 2.0,
            y: HEIGHT - y - h / 2.0,
            flip,
            alpha: 1.0,
        });
    }

    /// Draw text centred on (x, y). `color` is 0xRRGGBB.
    pub fn draw_text(host: &mut Host, text: &str, x: f32, y: f32, size: f32, color: i64) {
        host.draw(Draw::Text {
            text: text.to_string(),
            x,
            y: HEIGHT - y,
            size,
            color: color as u32,
        });
    }

    /// Whether a key is held.
    pub fn key_down(host: &mut Host, k: Key) -> bool {
        host.down(k)
    }

    /// Whether a key went down since the previous tick.
    pub fn key_pressed(host: &mut Host, k: Key) -> bool {
        host.pressed(k)
    }

    /// The mouse: where it is, and whether its button is held or was just
    /// released (the original's touches).
    pub fn mouse(host: &mut Host) -> MouseState {
        let p = host.pointer();
        MouseState {
            pos: Vec2 {
                x: p.x,
                y: HEIGHT - p.y,
            },
            down: p.down(MouseButton::Left),
            released: p.released(MouseButton::Left),
        }
    }

    /// Play a sound from the assets' audio directory.
    pub fn play_sound(host: &mut Host, path: &str) -> Result<(), String> {
        host.sound(path)
    }

    /// Loop music from the assets' audio directory, replacing what's playing.
    pub fn play_music(host: &mut Host, path: &str) -> Result<(), String> {
        host.music(path, 0.0)
    }

    pub fn stop_music(host: &mut Host) {
        host.stop_music(0.0);
    }

    /// Hold the music where it is, or carry on from there. Sound effects
    /// still play, so pausing can make a sound.
    pub fn pause_music(host: &mut Host, paused: bool) {
        host.pause_bus(stage::Bus::Music, paused);
    }

    /// Switch between a window and the whole screen.
    pub fn toggle_fullscreen(host: &mut Host) {
        let on = host.fullscreen();
        host.set_fullscreen(!on);
    }

    /// A random int with min <= n < max, like the original's RandomHelper.
    pub fn rand_int(host: &mut Host, min: i64, max: i64) -> i64 {
        host.random(min, max)
    }

    pub fn pow(base: f32, exponent: f32) -> f32 {
        base.powf(exponent)
    }

    pub fn print(s: &str) {
        println!("{s}");
    }
}
