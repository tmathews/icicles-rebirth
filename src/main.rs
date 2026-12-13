//! Icicles: Rebirth. The 2010 iOS game Icicles, ported from Objective-C and
//! cocos2d. The game lives in `scripts/*.tl`; this host owns the main loop,
//! runs the scripts on Stage, and gives them the natives in
//! [`host`]. `tick` steps by each frame's elapsed time, so motion is smooth
//! at any refresh rate.

mod host;
mod scripts;

use std::path::Path;
use std::process::ExitCode;

use stage::{Clock, Stage, Vfs, Window};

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
    while window.poll(&mut stage) {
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

#[cfg(test)]
mod testing;
#[cfg(test)]
mod tests;
