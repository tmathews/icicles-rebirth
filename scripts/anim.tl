// Sprite sheet animation: the original's AnimatorController.
//
// Frames run down a column of the sheet, then continue at the top of the
// next column. `speed` is the original's "fps": a frame lasts 60 - speed of
// the original's 60 Hz frames.

sig anim {
	frame        int
	// Seconds into the current frame.
	time         float
	first        int
	last         int
	speed        int = 60
	paused       bool = true
	// -1 repeats forever; otherwise how many times to play first..last.
	loops        int = -1
	loop         int
	finish       int
	width        int
	height       int
	sheet_height int = 1024
}

// How long each frame shows, in seconds: at least one original frame.
func frame_time(a anim) float {
	if a.speed >= 59 {
		return FRAME
	}
	return float(60 - a.speed) * FRAME
}

// Advance by `dt` seconds, through as many frames as that covers.
func update_anim(a anim, dt float) {
	if a.paused {
		return
	}
	a.time += dt
	const t = frame_time(a)
	for !a.paused && a.time >= t {
		a.time -= t
		a.frame += 1
		if a.frame > a.last {
			a.loop += 1
			if a.loops != -1 && a.loop > a.loops {
				a.frame = a.finish
				a.paused = true
			} else {
				a.frame = a.first
			}
		}
	}
}

// The original started its frame counter at the frame's index, which
// shortens the first frame; kept for the same timing.
func head_start(frame int) float {
	return float(frame) * FRAME
}

// Show one frame and stop.
func set_frame(a anim, frame int) {
	a.frame = frame
	a.time = head_start(frame)
	a.paused = true
}

// Loop first..last forever.
func play_anim(a anim, first int, last int, speed int) {
	a.frame = first
	a.time = head_start(first)
	a.first = first
	a.last = last
	a.speed = speed
	a.paused = false
	a.loops = -1
}

// Play first..last `loops` times, then stop on `finish`.
func play_anim_times(a anim, loops int, first int, last int, finish int, speed int) {
	play_anim(a, first, last, speed)
	a.loop = 1
	a.loops = loops
	a.finish = finish
}

// Draw the current frame centred on (x, y).
func draw_anim(img image, a anim, x float, y float, flip bool) {
	const per_column = a.sheet_height / a.height
	const sx = (a.frame / per_column) * a.width
	const sy = (a.frame % per_column) * a.height
	draw_region(img, sx, sy, a.width, a.height, x, y, flip)
}
