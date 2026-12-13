// The title screen: the logo and dashboard slide in, then wait for a tap.

// Seconds the logo and dashboard take to slide in.
const INTRO_TIME = 2.0

sig title {
	time float
}

func go_title(g game) {
	g.screen = screen.title
	g.title = title()
}

func toggle_music(g game) {
	g.music = !g.music
	if g.music {
		play_music("main-music.wav")
		play_sound("music-on.wav")
	} else {
		stop_music()
	}
}

// The original's touch areas: most of the screen plays, the dashboard's
// corner shows the credits, the note toggles music.
func title_buttons() [button] {
	return [
		button(area: rect(x: 0.0, y: 280.0, w: 480.0, h: 250.0), key: key.confirm, on_click: play_pressed),
		button(area: rect(x: 380.0, y: 30.0, w: 100.0, h: 30.0), key: key.credits, on_click: credits_pressed),
		button(area: rect(x: 0.0, y: 320.0, w: 30.0, h: 30.0), key: key.music, on_click: toggle_music),
	]
}

func play_pressed(g game) {
	sound(g, "click.wav")
	start_round(g)
}

func credits_pressed(g game) {
	sound(g, "click.wav")
	g.screen = screen.credits
}

func tick_title(g game, dt float) {
	g.title.time += dt
	press(g, title_buttons())
}

func render_title(g game) {
	const t = ease_exp_in_out(progress(g.title.time, INTRO_TIME))
	draw(g.art.title, 240.0, lerp(480.0, 160.0, t))
	draw(g.art.dashboard, 240.0, lerp(-15.0, 15.0, t))
	var note = g.art.music_off
	if g.music {
		note = g.art.music_on
	}
	draw(note, 20.0, lerp(350.0, 300.0, t))
}
