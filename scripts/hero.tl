// The hero, and the boulder of ice that freezes them when they're hit.

const HITBOX_W = 34.0
const HITBOX_H = 62.0
const LEFT_CLAMP = 17.0   // HITBOX_W / 2
const RIGHT_CLAMP = 463.0 // 480 - HITBOX_W / 2
// In pixels a second: the original's 3 a frame.
const MAX_SPEED = 180.0
const START_SPEED = 60.0
// Below this, a gliding hero stops.
const STOP_SPEED = 15.0
// The original's per-frame factors.
const GLIDE = 0.95

enum facing { none, left, right }

sig hero {
	pos       vec2 = vec2(x: 240.0, y: 58.0)
	speed     float = START_SPEED
	// Per original frame.
	accel     float = 1.03
	moving    bool
	// The sprite faces left; flipped when moving right.
	flip      bool
	alive     bool = true
	idle_time float
	anim      anim = anim(width: 58, height: 66)
}

func move_hero(h hero, dir facing) {
	match dir {
		facing.none {
			h.moving = false
			set_frame(h.anim, 0)
		}
		facing.left, facing.right {
			h.speed = START_SPEED
			h.moving = true
			h.flip = dir == facing.right
			play_anim(h.anim, 5, 11, 57)
		}
	}
}

func kill_hero(h hero) {
	h.alive = false
	h.moving = false
	set_frame(h.anim, 12)
}

func update_hero(h hero, dt float) {
	// Fidget after standing still for five seconds.
	if !h.moving && h.alive {
		h.idle_time += dt
	}
	if h.idle_time > 5.0 {
		play_anim_times(h.anim, 1, 0, 3, 0, 50)
		h.idle_time = 0.0
	}

	// Accelerate while moving, glide to a stop after, moving at the
	// average speed over the step.
	const before = h.speed
	if h.moving {
		if h.speed < MAX_SPEED {
			h.speed *= per_frame(h.accel, dt)
		} else {
			h.speed = MAX_SPEED
		}
	} else if h.speed > STOP_SPEED {
		h.speed *= per_frame(GLIDE, dt)
	} else {
		h.speed = 0.0
	}
	const step = (before + h.speed) / 2.0 * dt
	var x = h.pos.x - step
	if h.flip {
		x = h.pos.x + step
	}
	if x >= LEFT_CLAMP && x <= RIGHT_CLAMP {
		h.pos.x = x
	}
	update_anim(h.anim, dt)
}

func hero_hitbox(h hero) rect {
	return rect(x: h.pos.x - HITBOX_W / 2.0, y: h.pos.y + HITBOX_H / 2.0, w: HITBOX_W, h: HITBOX_H)
}

sig boulder {
	pos     vec2
	flip    bool
	visible bool
	anim    anim = anim(width: 128, height: 128)
}

// Anything with a position and a facing can be followed: the boulder only
// ever follows the hero, but doesn't need to know that.
sig follows {
	pos  vec2
	flip bool
}

func update_boulder(b boulder, target follows, dt float) {
	b.flip = target.flip
	b.pos = vec2(x: target.pos.x, y: target.pos.y + 25.0)
	update_anim(b.anim, dt)
}

func freeze_boulder(b boulder) {
	b.visible = true
	play_anim_times(b.anim, 1, 0, 6, 6, 40)
}
