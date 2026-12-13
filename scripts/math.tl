// Geometry, easing and timing shared by every scene.

// One frame of the original, which ran its logic at 60 Hz: its speeds and
// timers are in these frames, and the port converts them to seconds.
const FRAME = 1.0 / 60.0

// A per-frame factor of the original's, such as an acceleration of 1.03 a
// frame, applied over `dt` seconds.
func per_frame(factor float, dt float) float {
	return pow(factor, dt / FRAME)
}

// vec2 comes from the host (prelude.tl).

// A rectangle as the original's collision code used them: (x, y) is the
// top-left corner and it extends down by h, since y points up.
sig rect {
	x float
	y float
	w float
	h float
}

// Strictly inside, like SimpleCollisionDetection's pointInsideRect.
func point_in_rect(r rect, p vec2) bool {
	return p.x > r.x && p.x < r.x + r.w && p.y < r.y && p.y > r.y - r.h
}

// Whether segment a-b crosses segment c-d.
func segments_cross(a vec2, b vec2, c vec2, d vec2) bool {
	const den = (d.y - c.y) * (b.x - a.x) - (d.x - c.x) * (b.y - a.y)
	if den == 0.0 {
		return false
	}
	const ua = ((d.x - c.x) * (a.y - c.y) - (d.y - c.y) * (a.x - c.x)) / den
	const ub = ((b.x - a.x) * (a.y - c.y) - (b.y - a.y) * (a.x - c.x)) / den
	return ua >= 0.0 && ua <= 1.0 && ub >= 0.0 && ub <= 1.0
}

// Whether segment a-b crosses any side of r.
func segment_hits_rect(r rect, a vec2, b vec2) bool {
	const upper_left = vec2(x: r.x, y: r.y)
	const upper_right = vec2(x: r.x + r.w, y: r.y)
	const lower_left = vec2(x: r.x, y: r.y - r.h)
	const lower_right = vec2(x: r.x + r.w, y: r.y - r.h)
	return segments_cross(upper_left, upper_right, a, b) ||
	       segments_cross(upper_right, lower_right, a, b) ||
	       segments_cross(lower_left, lower_right, a, b) ||
	       segments_cross(upper_left, lower_left, a, b)
}

func lerp(a float, b float, t float) float {
	return a + (b - a) * t
}

// Fraction of the way through `duration` seconds, clamped to 0..1.
func progress(time float, duration float) float {
	if time >= duration {
		return 1.0
	}
	return time / duration
}

// cocos2d's CCEaseExponentialInOut.
func ease_exp_in_out(t float) float {
	if t <= 0.0 {
		return 0.0
	}
	if t >= 1.0 {
		return 1.0
	}
	const u = t * 2.0
	if u < 1.0 {
		return 0.5 * pow(2.0, 10.0 * (u - 1.0))
	}
	return 0.5 * (2.0 - pow(2.0, -10.0 * (u - 1.0)))
}

// cocos2d's CCEaseBounceOut.
func ease_bounce_out(t float) float {
	if t < 1.0 / 2.75 {
		return 7.5625 * t * t
	}
	if t < 2.0 / 2.75 {
		const u = t - 1.5 / 2.75
		return 7.5625 * u * u + 0.75
	}
	if t < 2.5 / 2.75 {
		const u = t - 2.25 / 2.75
		return 7.5625 * u * u + 0.9375
	}
	const u = t - 2.625 / 2.75
	return 7.5625 * u * u + 0.984375
}
