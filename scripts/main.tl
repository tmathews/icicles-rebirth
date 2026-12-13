// Icicles (2010), ported from Objective-C and cocos2d.
//
// The host calls `init` once, then each displayed frame `tick` with the
// seconds since the last one, and `render`. The original counted its logic
// in 60 Hz frames; the port scales those to seconds (see FRAME).

enum screen { title, play, credits }

sig images {
	hero         image
	boulder      image
	shatter      image
	title        image
	dashboard    image
	music_on     image
	music_off    image
	credits      image
	paused       image
	pause_button image
	game_over    image
	icicles      [image]
	shards       [image]
	cave         [image]
}

sig game {
	art    images
	screen screen
	// The original's soundsOn: music and effects share one switch.
	music  bool = true
	title  title
	play   play
}

func init() game {
	var art = images(
		hero: image_load("hero.png"),
		boulder: image_load("freezing-boulder.png"),
		shatter: image_load("icicle-shatter.png"),
		title: image_load("icicles-title.png"),
		dashboard: image_load("menu-dashboard.png"),
		music_on: image_load("musical-note.png"),
		music_off: image_load("musical-note-broken.png"),
		credits: image_load("credits.png"),
		paused: image_load("paused-banner.png"),
		pause_button: image_load("pause-button.png"),
		game_over: image_load("game-over-banner.png"),
	)
	for i in 1..ICICLE_KINDS + 1 {
		art.icicles << image_load("icicle-" + str(i) + ".png")
	}
	for i in 1..5 {
		art.shards << image_load("ice-shard-" + str(i) + ".png")
		art.cave << image_load("cave-background-" + str(i) + ".png")
	}
	var g = game(art: art)
	if g.music {
		play_music("main-music.wav")
	}
	return g
}

func tick(g game, dt float) {
	if key_pressed(key.fullscreen) {
		toggle_fullscreen()
	}
	match g.screen {
		screen.title   { tick_title(g, dt) }
		screen.play    { tick_play(g, dt) }
		screen.credits { tick_credits(g) }
	}
}

func render(g game) {
	match g.screen {
		screen.title   { render_title(g) }
		screen.play    { render_play(g) }
		screen.credits { draw(g.art.credits, 240.0, 160.0) }
	}
}

func sound(g game, name str) {
	if g.music {
		play_sound(name)
	}
}

// A clickable area, the key that stands in for it, and what pressing it
// does.
sig button {
	area     rect
	key      key
	on_click func(game)
}

// Run the first button pressed this tick, clicked or by its key.
func press(g game, buttons [button]) bool {
	for b in buttons {
		if key_pressed(b.key) || clicked_in(b.area) {
			b.on_click(g)
			return true
		}
	}
	return false
}

// Anything that can be switched on and off: icicles, cave shards.
sig switchable {
	active bool
}

// The ones switched off: the objects themselves, so the caller can switch
// one on.
func idle(xs [T switchable]) [T] {
	var off [T] = []
	for x in xs {
		if !x.active {
			off << x
		}
	}
	return off
}

func clicked_in(r rect) bool {
	const m = mouse()
	return m.released && point_in_rect(r, m.pos)
}

func tick_credits(g game) {
	if key_pressed(key.confirm) || key_pressed(key.back) || mouse().released {
		sound(g, "click.wav")
		go_title(g)
	}
}
