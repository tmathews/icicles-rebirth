use std::path::Path;

use crate::testing::{self, call, field, render, tick};
use stage::input::{Axis, Button};
use tlang::Runtime;

use crate::host::{self, CONFIG, Host, Key};

fn root() -> &'static Path {
    Path::new(env!("CARGO_MANIFEST_DIR"))
}

fn start(scripts: &Path) -> (Runtime<Host>, Host) {
    testing::start(&CONFIG, root(), scripts, host::api::natives())
}

#[test]
fn prelude_is_current() {
    testing::assert_prelude_current(root(), &host::api::prelude());
}

#[test]
fn scripts_are_formatted() {
    testing::assert_scripts_formatted(root());
}

#[test]
fn pixel_font_parses() {
    testing::assert_font_parses(&root().join("assets/fonts/04B_25.ttf"));
}

/// The `test` blocks in scripts/, run with the real natives.
#[test]
fn script_tests_pass() {
    let (mut runtime, mut host) = start(&root().join("scripts"));
    let report = runtime.run_tests(&mut host, "");
    assert!(report.passed(), "\n{report}");
    assert!(report.results.len() >= 6, "\n{report}");
}

/// Reload mid-round after editing the scripts: the round carries on.
#[test]
fn reload_keeps_the_round_going() {
    let dir = testing::scratch_scripts(root(), "icicles", &host::api::prelude());
    let (mut runtime, mut host) = start(&dir);
    let game = call(&mut runtime, &mut host, "init", Vec::new());
    // Start a round, then hold right for a while so the hero has moved.
    testing::key(&mut host, Key::Confirm, true);
    tick(&mut runtime, &mut host, &game);
    testing::key(&mut host, Key::Confirm, false);
    testing::key(&mut host, Key::Right, true);
    for _ in 0..90 {
        tick(&mut runtime, &mut host, &game);
    }
    testing::key(&mut host, Key::Right, false);
    for _ in 0..510 {
        tick(&mut runtime, &mut host, &game);
    }
    let before_x = field(&runtime, &game, "play.hero.pos.x").as_float();
    let before_fallen = field(&runtime, &game, "play.fallen").as_int();
    let before_time = field(&runtime, &game, "play.time").as_float();
    assert!(before_x > 240.0, "the hero moved right");

    // Edit: a faster hero with a new field.
    let hero = std::fs::read_to_string(dir.join("hero.tl")).unwrap();
    let edited = hero
        .replace("const MAX_SPEED = 180.0", "const MAX_SPEED = 240.0")
        .replace(
            "\tanim      anim = anim(width: 58, height: 66)",
            "\tanim      anim = anim(width: 58, height: 66)\n\tglow      float = 0.5",
        );
    assert_ne!(hero, edited);
    std::fs::write(dir.join("hero.tl"), edited).unwrap();

    let reloaded = runtime
        .reload(
            &dir,
            host::api::natives(),
            &mut host,
            &crate::scripts::ENTRY,
            &game,
        )
        .unwrap_or_else(|e| panic!("\n{}", e.render()));
    assert!(reloaded.migration.kept(), "{}", reloaded.migration);
    assert!(
        reloaded.migration.notes.is_empty(),
        "{}",
        reloaded.migration
    );
    let game = reloaded.state;
    assert_eq!(
        field(&runtime, &game, "play.hero.pos.x").as_float(),
        before_x
    );
    assert_eq!(
        field(&runtime, &game, "play.fallen").as_int(),
        before_fallen
    );
    assert_eq!(field(&runtime, &game, "play.time").as_float(), before_time);
    assert_eq!(field(&runtime, &game, "play.hero.glow").as_float(), 0.5);
    assert!(field(&runtime, &game, "play.started").as_bool());

    for _ in 0..600 {
        tick(&mut runtime, &mut host, &game);
    }
    assert!(field(&runtime, &game, "play.time").as_float() > before_time);
    std::fs::remove_dir_all(&dir).ok();
}

/// A pad alone plays a round: start, walk both ways, pause and resume.
#[test]
fn plays_with_a_pad() {
    let (mut runtime, mut host) = start(&root().join("scripts"));
    let game = call(&mut runtime, &mut host, "init", Vec::new());
    let press = |runtime: &mut Runtime<Host>, host: &mut Host, b: Button| {
        testing::pad_button(host, b, true);
        tick(runtime, host, &game);
        testing::pad_button(host, b, false);
        tick(runtime, host, &game);
    };
    let x = |runtime: &Runtime<Host>| field(runtime, &game, "play.hero.pos.x").as_float();
    let paused = |runtime: &Runtime<Host>| field(runtime, &game, "play.paused").as_bool();

    testing::pad_connect(&mut host);
    // The title's confirm opens a round, and the next confirm starts it.
    press(&mut runtime, &mut host, Button::South);
    assert!(!field(&runtime, &game, "play.started").as_bool());
    press(&mut runtime, &mut host, Button::South);
    assert!(field(&runtime, &game, "play.started").as_bool());

    let start_x = x(&runtime);
    testing::pad_axis(&mut host, Axis::LeftX, 1.0);
    for _ in 0..30 {
        tick(&mut runtime, &mut host, &game);
    }
    testing::pad_axis(&mut host, Axis::LeftX, 0.0);
    let right_x = x(&runtime);
    assert!(right_x > start_x, "the stick walks right");

    testing::pad_button(&mut host, Button::DpadLeft, true);
    for _ in 0..30 {
        tick(&mut runtime, &mut host, &game);
    }
    testing::pad_button(&mut host, Button::DpadLeft, false);
    assert!(x(&runtime) < right_x, "the d-pad walks left");

    press(&mut runtime, &mut host, Button::Start);
    assert!(paused(&runtime), "start pauses");
    press(&mut runtime, &mut host, Button::Start);
    assert!(!paused(&runtime), "start resumes");
}

/// Plays ten minutes of Icicles headless through the real scripts and
/// natives: start a round, dodge back and forth until hit, restart, pause,
/// go back to the title. Any runtime error fails the test.
#[test]
fn plays_without_runtime_errors() {
    let (mut runtime, mut host) = start(&root().join("scripts"));
    let game = call(&mut runtime, &mut host, "init", Vec::new());

    let mut rounds = 0;
    let mut drawn = 0;
    let (mut games_over, mut was_over, mut best) = (0, false, 0);
    for t in 0..60 * 600 {
        // Every so often press something; mostly steer.
        match t % 400 {
            0 => testing::key(&mut host, Key::Confirm, true),
            1 => testing::key(&mut host, Key::Confirm, false),
            100 => testing::key(&mut host, Key::Left, true),
            180 => testing::key(&mut host, Key::Left, false),
            200 => testing::key(&mut host, Key::Right, true),
            290 => testing::key(&mut host, Key::Right, false),
            350 if t % 1600 == 350 => testing::key(&mut host, Key::Pause, true),
            351 => testing::key(&mut host, Key::Pause, false),
            360 if t % 1600 == 360 => testing::key(&mut host, Key::Pause, true),
            361 => testing::key(&mut host, Key::Pause, false),
            _ => {}
        }
        if t % 400 == 0 {
            rounds += 1;
        }
        if t == 60 * 300 {
            testing::key(&mut host, Key::Back, true);
        }
        if t == 60 * 300 + 1 {
            testing::key(&mut host, Key::Back, false);
        }
        tick(&mut runtime, &mut host, &game);
        let over = field(&runtime, &game, "play.over").as_bool();
        if over && !was_over {
            games_over += 1;
            best = best.max(field(&runtime, &game, "play.fallen").as_int());
        }
        was_over = over;
        render(&mut runtime, &mut host, &game);
        drawn += host.draws.len();
    }
    // Rounds really end: icicles fall, hit the hero, and restart works.
    assert!(rounds > 1 && drawn > 0);
    assert!(games_over >= 3, "only {games_over} rounds ended");
    assert!(best > 0, "no icicle ever reached the floor");
}
