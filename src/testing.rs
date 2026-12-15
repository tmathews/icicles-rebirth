//! What the tests check, and a headless stage to play the scripts on.

use std::hash::Hash;
use std::path::Path;

use stage::input::{Axis, Button, Family, InputEvent, PadEvent, Source};
use stage::{Config, Stage, Vfs};
use tlang::{Natives, Runtime, Value};

/// `scripts/prelude.tl` is what the natives generate. `BLESS=1` rewrites it.
pub fn assert_prelude_current(root: &Path, generated: &str) {
    let path = root.join("scripts/prelude.tl");
    if std::env::var_os("BLESS").is_some() {
        std::fs::write(&path, generated).expect("write prelude");
    }
    let on_disk = std::fs::read_to_string(&path).expect("read prelude");
    assert!(
        on_disk == generated,
        "{} is out of date with the natives; run `BLESS=1 cargo test`",
        path.display()
    );
}

/// The scripts are as `tlang fmt` lays them out.
pub fn assert_scripts_formatted(root: &Path) {
    let dir = root.join("scripts");
    let mut unformatted = Vec::new();
    for entry in std::fs::read_dir(&dir).expect("scripts dir") {
        let path = entry.expect("entry").path();
        if path.extension().is_none_or(|e| e != "tl") {
            continue;
        }
        let mut sources = tlang::SourceMap::default();
        let text = std::fs::read_to_string(&path).expect("read script");
        let file = sources.add(&path, text.clone());
        match tlang::format(file, &sources) {
            Ok(out) if out == text => {}
            _ => unformatted.push(path.display().to_string()),
        }
    }
    assert!(
        unformatted.is_empty(),
        "run `cargo run --manifest-path vendor/tlang/Cargo.toml -p tlang-cli -- fmt {}`:\n{}",
        dir.display(),
        unformatted.join("\n")
    );
}

/// Load the scripts in `scripts` and start them on a silent, seeded stage
/// using `root`'s assets.
pub fn start<K: Copy + Eq + Hash>(
    config: &Config<K>,
    root: &Path,
    scripts: &Path,
    natives: Natives<Stage<K>>,
) -> (Runtime<Stage<K>>, Stage<K>) {
    let script = tlang::load(scripts).unwrap_or_else(|e| panic!("\n{}", e.render()));
    let runtime = script
        .start(natives)
        .unwrap_or_else(|e| panic!("\n{}", e.render()));
    let mut stage = Stage::new(config, Vfs::dir(root.join("assets")), false);
    // The same game every run, so a play test passes or fails for good.
    stage.seed(0x1C1C_1E55);
    (runtime, stage)
}

/// Press or let go of the first key bound to an action, as a player would.
pub fn key<K: Copy + Eq + Hash>(stage: &mut Stage<K>, action: K, down: bool) {
    let key = stage.players[0]
        .bindings
        .sources(action)
        .find_map(|s| match s {
            Source::Key(k) => Some(k),
            _ => None,
        })
        .expect("the action has a key");
    stage.devices.apply(&InputEvent::Key { key, down });
}

/// Plug a pad into the first slot, as the desktop reports one arriving.
pub fn pad_connect<K>(stage: &mut Stage<K>) {
    stage.devices.apply(&InputEvent::Pad(PadEvent::Connected {
        slot: 0,
        name: "Test Pad".into(),
        family: Family::Xbox,
        motion: false,
    }));
}

/// Press or let go of a button on the first pad.
pub fn pad_button<K>(stage: &mut Stage<K>, button: Button, down: bool) {
    stage.devices.apply(&InputEvent::Pad(PadEvent::Button {
        slot: 0,
        button,
        down,
    }));
}

/// Move an axis of the first pad, from -1 to 1.
pub fn pad_axis<K>(stage: &mut Stage<K>, axis: Axis, value: f32) {
    stage.devices.apply(&InputEvent::Pad(PadEvent::Axis {
        slot: 0,
        axis,
        value,
    }));
}

/// Call a script function; a runtime error fails the test, rendered.
pub fn call<K>(
    runtime: &mut Runtime<Stage<K>>,
    stage: &mut Stage<K>,
    func: &str,
    args: Vec<Value>,
) -> Value {
    runtime
        .call(stage, func, args)
        .unwrap_or_else(|e| panic!("\n{}", runtime.render_error(&e)))
}

/// The step the tests take: one frame at 60 Hz, so a count of ticks is a
/// count of the original's frames.
pub const STEP: f64 = 1.0 / 60.0;

/// `tick` once by [`STEP`], as the loop does each frame: presses last one
/// tick.
pub fn tick<K: Copy + Eq + Hash>(
    runtime: &mut Runtime<Stage<K>>,
    stage: &mut Stage<K>,
    game: &Value,
) {
    call(
        runtime,
        stage,
        "tick",
        vec![game.clone(), Value::Float(STEP)],
    );
    stage.end_tick();
}

/// `render` once, into `stage.draws`.
pub fn render<K>(runtime: &mut Runtime<Stage<K>>, stage: &mut Stage<K>, game: &Value) {
    stage.draws.clear();
    call(runtime, stage, "render", vec![game.clone()]);
}

/// A field by dotted path: `"play.hero.pos.x"`.
pub fn field<H>(runtime: &Runtime<H>, v: &Value, path: &str) -> Value {
    path.split('.')
        .fold(v.clone(), |v, name| runtime.vm.field(&v, name).expect(name))
}

/// Copy `root`'s scripts to a fresh temporary directory, to edit for a
/// reload test. The prelude comes from the natives, not the file, since
/// `BLESS=1` may be rewriting it.
pub fn scratch_scripts(root: &Path, name: &str, prelude: &str) -> std::path::PathBuf {
    let dir = std::env::temp_dir().join(format!("{name}-reload-{}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    for entry in std::fs::read_dir(root.join("scripts")).unwrap() {
        let path = entry.unwrap().path();
        std::fs::copy(&path, dir.join(path.file_name().unwrap())).unwrap();
    }
    std::fs::write(dir.join("prelude.tl"), prelude).unwrap();
    dir
}

/// The game's font is one Stage can shape, not a silent fallback.
pub fn assert_font_parses(path: &Path) {
    let bytes =
        std::fs::read(path).unwrap_or_else(|e| panic!("{}: {e} (Git LFS pulled?)", path.display()));
    assert!(
        stage::text::Font::from_bytes(bytes, 0).is_some(),
        "{} is not a font Stage can read",
        path.display()
    );
}
