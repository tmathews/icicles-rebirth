// The cave: three parallax layers that slide against the hero's position,
// a floor, and ice shards that now and then fall in the background.

const SHARD_X = [142.0, 188.0, 283.0, 313.0]
// In pixels a second: the original's 5.5, 3.5, 4 and 5 a frame.
const SHARD_SPEED = [330.0, 210.0, 240.0, 300.0]
const SHARD_RESET_Y = 200.0

sig shard {
	// Index into the cave's shard images.
	kind   int
	// Offsets from the screen centre.
	x      float
	y      float = 200.0
	speed  float
	active bool
}

sig cave {
	shards  [shard]
	// Seconds since the last shards fell, and until the next.
	timer   float
	trigger float
	// Parallax offset of the front layer; the others move less.
	offset  float
}

func new_cave() cave {
	var c = cave()
	for i in 0..#SHARD_X {
		c.shards << shard(kind: i, x: SHARD_X[i] - 240.0, speed: SHARD_SPEED[i])
	}
	next_shard_time(c)
	return c
}

func next_shard_time(c cave) {
	c.timer = 0.0
	c.trigger = float(rand_int(1400, 2400)) * FRAME
}

func launch_shard(c cave) {
	const free = idle(c.shards)
	if #free > 0 {
		free[rand_int(0, #free)].active = true
	}
}

func update_cave(c cave, hero_x float, dt float) {
	c.timer += dt
	if c.timer >= c.trigger {
		for _ in 0..rand_int(1, 3) {
			launch_shard(c)
		}
		next_shard_time(c)
	}
	for s in c.shards {
		if s.active {
			s.y -= s.speed * dt
		}
		if s.y < -160.0 {
			s.active = false
			s.y = SHARD_RESET_Y
		}
	}
	c.offset = 100.0 - 200.0 * hero_x / 480.0
}

func draw_cave(art images, c cave) {
	draw(art.cave[0], 240.0 + c.offset * 0.5, 160.0)
	draw(art.cave[1], 240.0 + c.offset * 0.75, 160.0)
	for s in c.shards {
		if s.active {
			draw(art.shards[s.kind], 240.0 + s.x, 160.0 + s.y)
		}
	}
	draw(art.cave[2], 240.0 + c.offset, 160.0)
	draw(art.cave[3], 240.0, 160.0)
}
