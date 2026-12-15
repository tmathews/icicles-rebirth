//! Icicles: Rebirth. The 2010 iOS game Icicles, ported from Objective-C and
//! cocos2d. The game lives in `scripts/*.tl`; this host owns the main loop,
//! runs the scripts on Stage, and gives them the natives in
//! [`host`]. `tick` steps by each frame's elapsed time, so motion is smooth
//! at any refresh rate.

mod host;
mod scripts;

use std::path::Path;
use std::process::ExitCode;

use stage::input::Device;
use stage::{Clock, Engine, MouseButton, Stage, Vfs, Window};

use crate::host::CONFIG;
use crate::scripts::Scripts;

fn main() -> ExitCode {
    stage::log::init();
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let assets = root.join("assets");
    let opts = match stage::args::Options::parse() {
        Ok(opts) => opts,
        Err(e) => {
            eprintln!("{e}\n\n{}", stage::args::USAGE);
            return ExitCode::from(2);
        }
    };
    let mut stage = Stage::new(&CONFIG, Vfs::dir(&assets), !opts.mute);
    let mut scripts = match Scripts::start(root.join("scripts"), host::api::natives, &mut stage) {
        Ok(scripts) => scripts,
        Err(err) => {
            eprint!("{err}");
            return ExitCode::FAILURE;
        }
    };
    let mut window = match Window::with_options(&CONFIG, &stage, &opts) {
        Ok(window) => window,
        Err(e) => {
            eprintln!("{e}");
            return ExitCode::FAILURE;
        }
    };

    let mut clock = Clock::new();
    let mut cursor = Cursor::default();
    while window.poll(&mut stage) {
        cursor.update(&mut stage);
        scripts.frame(&mut stage);
        scripts.tick(&mut stage, clock.dt());
        stage.end_tick();
        // A stopped game keeps its last frame on screen.
        if !scripts.stopped() {
            stage.clear_draws();
            scripts.render(&mut stage);
        }
        if let Err(e) = window.present(&stage) {
            eprintln!("{e}");
            return ExitCode::FAILURE;
        }
    }
    ExitCode::SUCCESS
}

/// The mouse cursor hides once the keyboard or a pad is played with, and
/// comes back when the mouse moves or clicks: the mouse also plays, as the
/// original's touches.
#[derive(Default)]
struct Cursor {
    last: (f32, f32),
}

impl Cursor {
    fn update(&mut self, stage: &mut host::Host) {
        let p = stage.pointer();
        let moved = (p.x, p.y) != self.last;
        self.last = (p.x, p.y);
        if moved || p.down(MouseButton::Left) {
            stage.show_cursor(true);
        } else if !stage.presses().is_empty() || matches!(stage.devices.last, Device::Pad(_)) {
            stage.show_cursor(false);
        }
    }
}

#[cfg(test)]
mod testing;
#[cfg(test)]
mod tests;
