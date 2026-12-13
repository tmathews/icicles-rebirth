//! The game's scripts, running: loaded and checked at start, stepped and
//! drawn each frame, restarted on F5, and reloaded when they change, keeping
//! the game's state (debug builds always; release builds with `--watch`).

use std::hash::Hash;
use std::path::PathBuf;

use stage::{Engine, Stage, Status};
use tlang::{Call, Natives, Runtime, Value};

/// The scripts' entry points: `tick` takes the seconds since the last frame.
pub const ENTRY: tlang::Entry = tlang::Entry {
    init: "init",
    calls: &[
        Call {
            name: "tick",
            args: &["float"],
        },
        Call {
            name: "render",
            args: &[],
        },
    ],
};

const STOPPED: &str = "stopped by a runtime error (see the terminal): fix and save, or F5";

/// A game's scripts, running.
pub struct Scripts<K: 'static> {
    runtime: Runtime<Stage<K>>,
    natives: fn() -> Natives<Stage<K>>,
    dir: PathBuf,
    game: Value,
    watcher: Option<tlang::Watcher>,
    /// After a runtime error the game stops, showing its last frame.
    stopped: bool,
}

impl<K: Copy + Eq + Hash> Scripts<K> {
    /// Load and check the scripts, then call `init`. An error comes back
    /// rendered, for the terminal.
    pub fn start(
        dir: PathBuf,
        natives: fn() -> Natives<Stage<K>>,
        stage: &mut Stage<K>,
    ) -> Result<Scripts<K>, String> {
        let script = tlang::load(&dir).map_err(|e| e.render())?;
        script.check_entry(&ENTRY).map_err(|e| e.render())?;
        let mut runtime = script.start(natives()).map_err(|e| e.render())?;
        let game = runtime
            .call(stage, "init", Vec::new())
            .map_err(|e| runtime.render_error(&e))?;

        // Hot reload: always while developing; in a release build, with --watch.
        let watch = cfg!(debug_assertions) || std::env::args().any(|a| a == "--watch");
        let watcher = match watch.then(|| tlang::Watcher::new(&dir)) {
            Some(Ok(w)) => {
                eprintln!("watching {} for changes (F5 restarts)", dir.display());
                Some(w)
            }
            Some(Err(e)) => {
                stage::log_w!("Scripts", "can't watch {}: {e}", dir.display());
                None
            }
            None => None,
        };
        Ok(Scripts {
            runtime,
            natives,
            dir,
            game,
            watcher,
            stopped: false,
        })
    }

    fn restart(&mut self, stage: &mut Stage<K>) {
        // Starting over: nothing of the old game waits on the host.
        self.runtime.cancel_tasks();
        match self.runtime.call(stage, "init", Vec::new()) {
            Ok(fresh) => {
                self.game = fresh;
                self.stopped = false;
                // A round restarted while paused leaves no music held.
                stage.pause_bus(stage::Bus::Music, false);
                stage.status(Status::info("restarted"));
            }
            Err(err) => {
                eprint!("{}", self.runtime.render_error(&err));
                stage.status(Status::error("init failed: see the terminal"));
            }
        }
    }

    fn reload(&mut self, stage: &mut Stage<K>) {
        match self
            .runtime
            .reload(&self.dir, (self.natives)(), stage, &ENTRY, &self.game)
        {
            Ok(reloaded) => {
                eprintln!("reloaded: {}", reloaded.migration);
                stage.status(if reloaded.migration.kept() {
                    Status::info("reloaded")
                } else {
                    Status::info("reloaded: state couldn't be kept, restarted")
                });
                self.game = reloaded.state;
                self.stopped = false;
            }
            Err(err) => {
                eprint!("{}", err.render());
                let n = err.diagnostics.len();
                stage.status(Status::error(format!(
                    "reload failed: {n} error{} (see the terminal); still running the last good scripts",
                    if n == 1 { "" } else { "s" }
                )));
            }
        }
    }

    /// Call an entry point with the game and `args`, stopping on a runtime
    /// error.
    fn call(&mut self, stage: &mut Stage<K>, func: &str, args: &[Value]) {
        if self.stopped {
            return;
        }
        let mut all = vec![self.game.clone()];
        all.extend_from_slice(args);
        if let Err(err) = self.runtime.call(stage, func, all) {
            eprint!("{}", self.runtime.render_error(&err));
            self.stopped = true;
            stage.status(Status::error(STOPPED));
        }
    }

    /// Once per frame, before the step: F5 restarts the game, and edited
    /// scripts reload.
    pub fn frame(&mut self, stage: &mut Stage<K>) {
        if stage.presses().contains(&stage::Key::F5) {
            self.restart(stage);
        }
        if self.watcher.as_mut().is_some_and(|w| w.changed()) {
            self.reload(stage);
        }
    }

    /// Step the game by `dt` seconds.
    pub fn tick(&mut self, stage: &mut Stage<K>, dt: f32) {
        self.call(stage, "tick", &[Value::Float(dt as f64)]);
    }

    /// Whether the game stopped on a runtime error, leaving its last frame
    /// on screen.
    pub fn stopped(&self) -> bool {
        self.stopped
    }

    pub fn render(&mut self, stage: &mut Stage<K>) {
        self.call(stage, "render", &[]);
    }
}
