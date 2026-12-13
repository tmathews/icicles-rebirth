// Icicles: spawned faster the longer you survive, falling with growing
// speed, shattering on the floor or on the hero.

const TOTAL_ICICLES = 56
const ICICLE_KINDS = 6
// In pixels a second: the original's 4 a frame.
const ICICLE_SPEED = 240.0
const WAITING_SPEED = 120.0
// Per original frame.
const ACCEL = 1.025
// Seconds survived -> original frames between spawns. The original's
// difficulty table.
const DIFFICULTY_TIMES = [0, 15, 30, 45, 60, 100, 150, 200, 300, 250]
const DIFFICULTY_SPEEDS = [60, 50, 40, 30, 20, 15, 10, 5, 3, 1]

sig icicle {
	// 1..ICICLE_KINDS: picks the image and the shatter sound.
	kind     int
	pos      vec2 = vec2(x: -60.0, y: -60.0)
	width    float
	height   float
	active   bool
	visible  bool
	breaking bool
	broken   bool
	speed    float = WAITING_SPEED
	accel    float
	shatter  anim = anim(width: 64, height: 32)
}

// The points of an icicle's triangle, for collisions.
sig spike {
	pos    vec2
	width  float
	height float
}

func tip(s spike) vec2 {
	return vec2(x: s.pos.x, y: s.pos.y - s.height / 2.0)
}

func top_left(s spike) vec2 {
	return vec2(x: s.pos.x - s.width / 2.0, y: s.pos.y + s.height / 2.0)
}

func top_right(s spike) vec2 {
	return vec2(x: s.pos.x + s.width / 2.0, y: s.pos.y + s.height / 2.0)
}

func new_icicles(art images) [icicle] {
	var all [icicle] = []
	for i in 0..TOTAL_ICICLES {
		const kind = i % ICICLE_KINDS + 1
		const img = art.icicles[kind - 1]
		all << icicle(kind: kind, width: float(image_width(img)), height: float(image_height(img)))
	}
	return all
}

func reset_icicle(i icicle) {
	i.visible = false
	i.breaking = false
	i.broken = false
	i.active = false
	i.speed = WAITING_SPEED
	i.accel = 0.0
	set_frame(i.shatter, 0)
	i.pos = vec2(x: -60.0, y: -60.0)
}

func launch_icicle(i icicle) {
	i.active = true
	i.visible = true
	i.speed = ICICLE_SPEED
	i.accel = ACCEL
	i.pos = vec2(x: float(rand_int(0, 480)), y: 380.0)
}

func shatter_icicle(g game, i icicle) {
	i.breaking = true
	sound(g, "icicle-" + str(i.kind) + ".wav")
	play_anim(i.shatter, 0, 3, 57)
}

func fall(i icicle, dt float) {
	// Slow at first while entering the screen, then accelerate. Entering,
	// the original moved by what its whole-pixel rounding left of the
	// speed, so that's the speed here.
	var speed = i.speed
	if i.pos.y > 310.0 {
		const frame_px = i.speed * FRAME
		speed = (frame_px - float(int(frame_px * 0.9))) / FRAME
	} else {
		// The average over the step, so the distance doesn't depend on how
		// the second is cut into frames.
		const before = i.speed
		i.speed *= per_frame(i.accel, dt)
		speed = (before + i.speed) / 2.0
	}
	i.pos.y -= speed * dt
}

func spawn_rate(seconds int) int {
	var rate = 0
	for i, t in DIFFICULTY_TIMES {
		if seconds >= t {
			rate = DIFFICULTY_SPEEDS[i]
		}
	}
	return rate
}

func spawn_icicles(p play, dt float) {
	p.spawn_timer += dt
	// The original counted seconds survived as frames over 59.
	const seconds = int(p.time / FRAME) / 59
	const interval = float(spawn_rate(seconds)) * FRAME
	for p.spawn_timer >= interval {
		p.spawn_timer -= interval
		const free = idle(p.icicles)
		if #free > 0 {
			launch_icicle(free[0])
		}
	}
}

// Returns whether an icicle hit the hero this step.
func update_icicles(g game, p play, dt float) bool {
	p.time += dt
	var hit = false
	for i in p.icicles {
		if i.shatter.frame == 3 {
			i.broken = true
		}
		update_anim(i.shatter, dt)
		if !i.active {
			continue
		}
		// Where the tip was, so a long step can't pass through the hero.
		const before = tip(i)
		if !i.breaking {
			fall(i, dt)
			if tip(i).y < 20.0 {
				p.fallen += 1
				shatter_icicle(g, i)
			}
		}
		if i.broken {
			reset_icicle(i)
			continue
		}
		const box = hero_hitbox(p.hero)
		if p.hero.alive && !i.breaking &&
		   (segment_hits_rect(box, tip(i), top_left(i)) || segment_hits_rect(box, tip(i), top_right(i)) ||
		    segment_hits_rect(box, before, tip(i))) {
			shatter_icicle(g, i)
			hit = true
		}
	}
	return hit
}

func draw_icicles(art images, p play) {
	for i in p.icicles {
		if !i.visible {
			continue
		}
		if i.breaking {
			draw_anim(art.shatter, i.shatter, i.pos.x + 6.0, i.pos.y - i.height / 2.0 + 32.0, false)
		} else {
			draw(art.icicles[i.kind - 1], i.pos.x, i.pos.y)
		}
	}
}
