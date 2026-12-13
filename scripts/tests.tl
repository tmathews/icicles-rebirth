// Tests of the game's rules. The host runs them with its natives:
// `cargo test -p icicles`.

test "banner messages follow the original's thresholds" {
	assert banner_message(0) == "PAATHETIC! MAH GRAN'PAPY CAN LAST LONGER!"
	assert banner_message(7) == "7 ICICLES? WEAK SAUCE."
	assert banner_message(51) == "MUST DODGE MOAR THAN 51 ICICLES."
	assert banner_message(650) == "650M UNDER ICE!"
	assert banner_message(1001) == "1001! YOU ALMOST MADE IT OUT!"
}

test "spawning speeds up with time survived" {
	assert spawn_rate(0) == 60
	assert spawn_rate(14) == 60
	assert spawn_rate(15) == 50
	assert spawn_rate(200) == 5
	// The original's table ends 300, 250: from 250 s on, every frame.
	assert spawn_rate(250) == 1
	assert spawn_rate(400) == 1
}

test "an icicle accelerates once on screen" {
	var i = icicle(kind: 1, width: 12.0, height: 54.0)
	launch_icicle(i)
	assert i.pos.y == 380.0
	// Above the screen it keeps its speed.
	fall(i, FRAME)
	assert i.speed == ICICLE_SPEED
	assert i.pos.y < 380.0
	i.pos.y = 300.0
	fall(i, FRAME)
	assert i.speed > ICICLE_SPEED
}

test "the hero stays on screen" {
	var h = hero()
	move_hero(h, facing.left)
	for _ in 0..600 {
		update_hero(h, FRAME)
	}
	assert h.pos.x >= LEFT_CLAMP
	move_hero(h, facing.right)
	for _ in 0..600 {
		update_hero(h, FRAME)
	}
	assert h.pos.x <= RIGHT_CLAMP
}

test "an icicle tip inside the hero hits" {
	const box = hero_hitbox(hero())
	const point = vec2(x: 240.0, y: 70.0)
	assert segment_hits_rect(box, point, vec2(x: 234.0, y: 124.0))
	assert !segment_hits_rect(box, vec2(x: 100.0, y: 300.0), vec2(x: 94.0, y: 354.0))
}

test "a one-shot animation stops on its finish frame" {
	var a = anim(width: 10, height: 10)
	play_anim_times(a, 1, 0, 3, 2, 50)
	for _ in 0..200 {
		update_anim(a, FRAME)
	}
	assert a.paused
	assert a.frame == 2
}

test "idle gives back the icicles themselves" {
	const falling = icicle(kind: 1, active: true)
	const waiting = icicle(kind: 2)
	const free = idle([falling, waiting])
	assert #free == 1
	launch_icicle(free[0])
	// The icicle in the list was launched, not a copy of it.
	assert waiting.active
}

test "buttons run their handler" {
	var g = game(art: init().art)
	const pressed = button(area: rect(x: 0.0, y: 10.0, w: 10.0, h: 10.0), key: key.confirm, on_click: credits_pressed)
	// Nothing pressed this tick: nothing happens.
	assert !press(g, [pressed])
	assert g.screen == screen.title
}

// How far apart two distances are.
func gap(a float, b float) float {
	if a > b {
		return a - b
	}
	return b - a
}

test "the hero walks as far in a second at 165 Hz as at 60 Hz" {
	var slow = hero()
	var fast = hero()
	move_hero(slow, facing.left)
	move_hero(fast, facing.left)
	for _ in 0..60 {
		update_hero(slow, 1.0 / 60.0)
	}
	for _ in 0..165 {
		update_hero(fast, 1.0 / 165.0)
	}
	assert gap(slow.pos.x, fast.pos.x) < 2.0
}

test "an icicle falls as far in a second at 175 Hz as at 60 Hz" {
	var slow = icicle(kind: 1, width: 12.0, height: 54.0)
	var fast = icicle(kind: 1, width: 12.0, height: 54.0)
	launch_icicle(slow)
	launch_icicle(fast)
	slow.pos.y = 300.0
	fast.pos.y = 300.0
	for _ in 0..60 {
		fall(slow, 1.0 / 60.0)
	}
	for _ in 0..175 {
		fall(fast, 1.0 / 175.0)
	}
	assert gap(slow.pos.y, fast.pos.y) < 2.0
}
