// A round: dodge icicles until one hits.

// Seconds the game-over banner takes to drop in.
const BANNER_TIME = 1.0
const BANNER_COLOR = 0xA14415

sig play {
	hero        hero
	boulder     boulder
	cave        cave
	icicles     [icicle]
	// Icicles that reached the floor: the score.
	fallen      int
	// Seconds played, for difficulty.
	time        float
	spawn_timer float
	started     bool
	paused      bool
	over        bool
	over_time   float
	message     str
	// The direction the keyboard is steering.
	held        facing
}

func start_round(g game) {
	g.screen = screen.play
	g.play = play(cave: new_cave(), icicles: new_icicles(g.art))
}

// The most recently pressed arrow wins; letting go falls back to the other
// one if it's still held. Holding the mouse walks toward that half of the
// screen, like the original's touches.
func steer(p play) {
	const m = mouse()
	var want = p.held
	if key_pressed(key.left) {
		want = facing.left
	} else if key_pressed(key.right) {
		want = facing.right
	} else if m.down {
		want = facing.right
		if m.pos.x < 240.0 {
			want = facing.left
		}
	} else if want == facing.left && !key_down(key.left) || want == facing.right && !key_down(key.right) {
		want = facing.none
		if key_down(key.left) {
			want = facing.left
		} else if key_down(key.right) {
			want = facing.right
		}
	}
	if want != p.held {
		p.held = want
		move_hero(p.hero, want)
	}
}

func tick_play(g game, dt float) {
	const p = g.play
	if p.over {
		p.over_time += dt
		if press(g, over_buttons()) {
			return
		}
	} else if p.paused {
		if key_pressed(key.pause) || key_pressed(key.confirm) || mouse().released {
			p.paused = false
			pause_music(false)
			sound(g, "pause-out.wav")
		}
		return
	} else if key_pressed(key.pause) || key_pressed(key.back) || clicked_in(rect(x: 0.0, y: 320.0, w: 60.0, h: 60.0)) {
		p.paused = true
		pause_music(true)
		sound(g, "pause-in.wav")
		return
	}

	if !p.started && (key_pressed(key.left) || key_pressed(key.right) || key_pressed(key.confirm) || mouse().released) {
		p.started = true
	}
	if p.hero.alive {
		steer(p)
	}
	update_cave(p.cave, p.hero.pos.x, dt)
	if !p.over && p.started {
		spawn_icicles(p, dt)
	}
	if update_icicles(g, p, dt) {
		game_over(g)
	}
	update_hero(p.hero, dt)
	update_boulder(p.boulder, p.hero, dt)
}

// The game-over banner's retry and menu buttons.
func over_buttons() [button] {
	return [
		button(area: rect(x: 330.0, y: 150.0, w: 150.0, h: 40.0), key: key.confirm, on_click: retry_pressed),
		button(area: rect(x: 0.0, y: 150.0, w: 85.0, h: 40.0), key: key.back, on_click: menu_pressed),
	]
}

func retry_pressed(g game) {
	sound(g, "click.wav")
	start_round(g)
}

func menu_pressed(g game) {
	sound(g, "click.wav")
	go_title(g)
}

func game_over(g game) {
	const p = g.play
	p.over = true
	kill_hero(p.hero)
	freeze_boulder(p.boulder)
	sound(g, "death-sequence.wav")
	p.message = banner_message(p.fallen)
}

func banner_message(score int) str {
	const s = str(score)
	if score == 0 {
		return "PAATHETIC! MAH GRAN'PAPY CAN LAST LONGER!"
	} else if score > 1000 {
		return s + "! YOU ALMOST MADE IT OUT!"
	} else if score > 800 {
		return s + " - YOU'LL BE A MASTER SOON ENOUGH."
	} else if score > 600 {
		return s + "M UNDER ICE!"
	} else if score > 400 {
		return "MUST CONSTRUCT MORE THAN " + s + " ICICLES"
	} else if score > 300 {
		return s + " ICICLES. BETTER I SUPPOSE."
	} else if score > 200 {
		return s + "... THATS YOUR SCORE?"
	} else if score > 100 {
		return "PENGUINS DODGE MORE THAN " + s + " ICICLES."
	} else if score > 50 {
		return "MUST DODGE MOAR THAN " + s + " ICICLES."
	}
	return s + " ICICLES? WEAK SAUCE."
}

func render_play(g game) {
	const p = g.play
	const art = g.art
	draw_cave(art, p.cave)
	draw_anim(art.hero, p.hero.anim, p.hero.pos.x, p.hero.pos.y, p.hero.flip)
	draw_icicles(art, p)
	if !p.started {
		draw_text("PRESS LEFT OR RIGHT TO START", 240.0, 200.0, 16.0, 0xFFFFFF)
	}
	if p.over {
		const y = lerp(400.0, 160.0, ease_bounce_out(progress(p.over_time, BANNER_TIME)))
		draw(art.game_over, 240.0, y)
		draw_text(p.message, 240.0, y - 10.0, 24.0, BANNER_COLOR)
	}
	if p.paused {
		draw(art.paused, 240.0, 160.0)
	} else if !p.over {
		draw(art.pause_button, 15.0, 305.0)
	}
	if p.boulder.visible {
		draw_anim(art.boulder, p.boulder.anim, p.boulder.pos.x, p.boulder.pos.y, p.boulder.flip)
	}
}
