module main

import math

// Mô phỏng dây (Verlet), người treo, rơi và đáp. Không đụng tới đồ hoạ nên chạy thử được hàng nghìn lần để kiểm màn.
const sim_h = f32(1.0 / 240.0)
const gravity = f32(1500)
const seg_len = f32(22)

enum St {
	hang
	fall
	safe
	wet
	hurt
}

struct Pt {
mut:
	x  f32
	y  f32
	px f32
	py f32
}

struct Rope {
mut:
	def RopeDef
	ax  f32
	who int
	len f32
	pts []Pt // từ xà xuống tới người
	cut int = -1 // đoạn bị cắt; -1 là còn nguyên
	chain int // số đoạn đầu là xích
	age f32 // giây kể từ lúc bị cắt
}

struct Body {
mut:
	kind  int
	x     f32
	y     f32
	px    f32
	py    f32
	vx    f32
	vy    f32
	ang   f32
	st    St = .hang
	t     f32 // giây trong trạng thái
	boat  int = -1
	plat  int = -1
	balloon bool
	cart    bool
	off   f32
	floor f32
	soil  bool // đứng trên đất thật
	goal  f32  // năng lượng đu cần giữ
	flat  f32  // độ nhún khi đáp
}

struct Event {
	kind string
	x    f32
	y    f32
	who  int = -1
}

struct Sim {
mut:
	lv     Level
	ropes  []Rope
	who    []Body
	time   f32
	acc    f32
	used   int
	events []Event
	flowers [][]f32
	got    []bool
	fast   bool // bỏ qua độ cong của dây (người rơi y hệt), dùng khi kiểm màn
}

fn new_sim(lv Level, flowers [][]f32) Sim {
	mut s := Sim{
		lv: lv
		flowers: flowers
		got: []bool{len: flowers.len}
	}
	for wi, w in lv.who {
		mut n := 0
		mut ax := f32(0)
		mut ay := f32(0)
		mut mv := f32(0)
		mut sp := f32(0)
		mut ph := f32(0)
		for r in lv.ropes {
			if r.who == wi {
				n++
				ax = r.ax
				ay = r.ay
				mv = r.move
				sp = r.spd
				ph = r.pha
			}
		}
		mut b := Body{
			kind: w.kind
			x:    w.x
			y:    w.y
			balloon: w.balloon
		}
		if n == 1 && w.swing != 0 {
			l := hyp(w.x - ax, w.y - ay)
			a := w.swing * f32(math.pi) / 180
			b.x = ax - l * f32(math.sin(a))
			b.y = ay + l * f32(math.cos(a))
			b.goal = gravity * l * (1 - f32(math.cos(a)))
		}
		b.px = b.x
		b.py = b.y
		if n == 1 && mv != 0 { // treo dưới xe lăn: bắt đầu ngay dưới xe, cùng vận tốc
			b.x = ax + mv * f32(math.sin(ph))
			b.px = b.x - mv * sp * f32(math.cos(ph)) * sim_h
			b.cart = true
		}
		s.who << b
	}
	for r in lv.ropes {
		b := s.who[r.who]
		ax := r.ax + r.move * f32(math.sin(r.pha))
		mut l := hyp(b.x - ax, b.y - r.ay)
		if r.move != 0 {
			l = lv.who[r.who].y - r.ay
		}
		n := int(l / seg_len) + 1
		mut ro := Rope{
			def: r
			ax:  ax
			who: r.who
			len: l
			chain: int(r.chain * f32(n))
		}
		for i in 0 .. n + 1 {
			k := f32(i) / f32(n)
			x := ax + (b.x - ax) * k
			y := r.ay + (b.y - r.ay) * k
			ro.pts << Pt{x, y, x, y}
		}
		s.ropes << ro
	}
	return s
}

fn hyp(x f32, y f32) f32 {
	return f32(math.sqrt(x * x + y * y))
}

fn (s &Sim) boat_x(i int) f32 {
	b := s.lv.boats[i]
	return b.x + b.amp * f32(math.sin(b.spd * s.time))
}

fn (s &Sim) plat_dx(i int) f32 {
	p := s.lv.plats[i]
	return if p.len > 4 { p[3] * f32(math.sin(p[4] * s.time)) } else { f32(0) }
}

fn half_w(kind int) f32 {
	return if kind == crate { f32(50) } else { f32(24) }
}

fn foot(kind int) f32 {
	return if kind == crate { f32(104) } else { f32(87) }
}

fn (s &Sim) in_zone(z [][]f32, x f32) bool {
	for q in z {
		if x > q[0] && x < q[1] {
			return true
		}
	}
	return false
}

fn (mut s Sim) step(dt f32) {
	s.acc += dt
	for s.acc >= sim_h {
		s.acc -= sim_h
		s.tick()
	}
}

fn (mut s Sim) hanging(w int) int {
	mut n := 0
	for r in s.ropes {
		if r.who == w && r.cut < 0 {
			n++
		}
	}
	return n
}

fn (mut s Sim) tick() {
	h := sim_h
	s.time += h
	g := gravity * h * h
	for mut r in s.ropes {
		if r.def.move != 0 {
			r.ax = r.def.ax + r.def.move * f32(math.sin(r.def.spd * s.time + r.def.pha))
		}
		if r.cut >= 0 {
			r.age += h
		} else if r.def.burn > 0 && s.time >= r.def.burn {
			r.cut = burn_seg(r)
			s.events << Event{'burnt', r.pts[r.cut].x, r.pts[r.cut].y, r.who}
		}
		if s.fast {
			continue
		}
		for mut p in r.pts {
			vx := (p.x - p.px) * 0.9985
			vy := (p.y - p.py) * 0.9985
			p.px = p.x
			p.py = p.y
			p.x += vx
			p.y += vy + g
		}
	}
	for mut b in s.who {
		b.t += h
		if b.st == .hang {
			k := if b.cart { f32(0.9996) } else { f32(0.9999) }
			vx := b.x - b.px
			vy := b.y - b.py
			b.px = b.x
			b.py = b.y
			b.x += vx * k
			b.y += vy * k + g
		}
	}
	rounds := if s.fast { 2 } else { 8 }
	for _ in 0 .. rounds {
		for mut r in s.ropes {
			mut p := unsafe { r.pts }
			n := p.len - 1
			d := r.len / f32(n)
			p[0].x = r.ax
			p[0].y = r.def.ay
			tied := r.cut < 0
			if tied || s.who[r.who].st == .fall {
				p[n].x = s.who[r.who].x
				p[n].y = s.who[r.who].y
			}
			links := if s.fast { 0 } else { n }
			for i in 0 .. links {
				if i == r.cut {
					continue
				}
				dx := p[i + 1].x - p[i].x
				dy := p[i + 1].y - p[i].y
				l := hyp(dx, dy)
				if l < 0.001 {
					continue
				}
				e := (l - d) / l
				fixed_a := i == 0
				fixed_b := i + 1 == n && (tied || s.who[r.who].st == .fall)
				ka := if fixed_a { f32(0) } else if fixed_b { f32(1) } else { f32(0.5) }
				kb := if fixed_b { f32(0) } else if fixed_a { f32(1) } else { f32(0.5) }
				p[i].x += dx * e * ka
				p[i].y += dy * e * ka
				p[i + 1].x -= dx * e * kb
				p[i + 1].y -= dy * e * kb
			}
			if tied { // dây không giãn: kéo thẳng người về đúng tầm dây
				mut b := &s.who[r.who]
				dx := b.x - r.ax
				dy := b.y - r.def.ay
				l := hyp(dx, dy)
				if l > r.len {
					b.x = r.ax + dx * r.len / l
					b.y = r.def.ay + dy * r.len / l
				}
			}
		}
	}
	for i in 0 .. s.who.len {
		s.move_body(i, h)
	}
}

// burn_seg: chỗ lửa đang cháy trên dây.
fn burn_seg(r Rope) int {
	return int(f32(r.pts.len - 1) * 0.5)
}

fn (mut s Sim) move_body(i int, h f32) {
	mut b := &s.who[i]
	b.flat *= 0.975
	if b.kind != crate && (b.st == .hang || b.st == .fall) {
		for k, f in s.flowers {
			if !s.got[k] && hyp(b.x - f[0], b.y - f[1]) < 46 {
				s.got[k] = true
				s.events << Event{'flower', f[0], f[1], i}
			}
		}
	}
	if b.st == .hang {
		n := s.hanging(i)
		if n == 0 {
			b.vx = (b.x - b.px) / h
			b.vy = (b.y - b.py) / h
			b.st = .fall
			b.t = 0
			return
		}
		mut want := f32(0)
		for r in s.ropes {
			if r.who == i && r.cut < 0 {
				want += f32(math.atan2(r.ax - b.x, b.y - r.def.ay)) * 57.3 * 0.8 / f32(n)
				if b.goal > 0 && n == 1 { // giữ đà đu không tắt dần
					vx := (b.x - b.px) / h
					vy := (b.y - b.py) / h
					e := 0.5 * (vx * vx + vy * vy) + gravity * (r.def.ay + r.len - b.y)
					k := (b.goal - e) / b.goal
					f := 1 + f32(fmax(-0.02, fmin(0.02, k * 0.02)))
					b.px = b.x - (b.x - b.px) * f
					b.py = b.y - (b.y - b.py) * f
				}
			}
		}
		b.ang += (want - b.ang) * 0.06
		return
	}
	if b.st == .safe && b.boat >= 0 {
		b.x = s.boat_x(b.boat) + b.off
		return
	}
	if b.st == .safe && b.plat >= 0 {
		b.x = s.plat_dx(b.plat) + b.off
		return
	}
	if b.st == .wet {
		b.vy += (if b.y + foot(b.kind) > ground_y + 62 { f32(-900) } else { f32(700) }) * h
		b.vy *= 0.985
		b.vx *= 0.985
		b.x += b.vx * h
		b.y += b.vy * h
		return
	}
	if b.st != .fall {
		return
	}
	if b.balloon {
		b.vy += gravity * 0.45 * h
		b.vy -= (b.vy - fmin(b.vy, 190)) * 0.05
		b.vx *= 0.998
	} else {
		b.vy += gravity * h
	}
	for w in s.lv.winds {
		if b.x > w.x0 && b.x < w.x1 && b.y > w.y0 && b.y < w.y1 {
			b.vx += w.ax * h
		}
	}
	b.x += b.vx * h
	was := b.y + foot(b.kind)
	b.y += b.vy * h
	now := b.y + foot(b.kind)
	b.ang *= 0.985
	if b.x < 34 {
		b.x = 34
		b.vx = 0
	}
	if b.x > 722 {
		b.x = 722
		b.vx = 0
	}
	if b.vy <= 0 {
		return
	}
	w := half_w(b.kind)
	for m in s.lv.shrooms {
		top := ground_y - 62
		if b.kind != crate && was <= top + 2 && now >= top && math.abs(b.x - m.x) < 62 {
			b.y = top - foot(b.kind)
			b.vy = -1050
			b.vx = m.vx
			s.events << Event{'boing', m.x, top, i}
			return
		}
	}
	for k, p in s.lv.plats {
		o := s.plat_dx(k)
		if was <= p[2] + 2 && now >= p[2] && b.x > p[0] + o - 10 && b.x < p[1] + o + 10 {
			b.plat = k
			b.off = b.x - o
			s.land(i, p[2], false)
			return
		}
	}
	for k in 0 .. s.lv.boats.len {
		bx := s.boat_x(k)
		top := ground_y - 14
		if was <= top + 4 && now >= top && math.abs(b.x - bx) < 82 {
			b.boat = k
			b.off = b.x - bx
			s.land(i, top, false)
			return
		}
	}
	for k in 0 .. s.who.len {
		c := s.who[k]
		if k != i && c.kind == crate && c.st == .safe {
			top := c.y + 4
			if was <= top + 4 && now >= top && math.abs(b.x - c.x) < 50 + w * 0.6 {
				b.boat = c.boat
				b.plat = c.plat
				if c.plat >= 0 {
					b.off = b.x - s.plat_dx(c.plat)
				}
				if c.boat >= 0 {
					b.off = b.x - s.boat_x(c.boat)
				}
				s.land(i, top, false)
				return
			}
		}
	}
	if now >= ground_y {
		if s.in_zone(s.lv.water, b.x) {
			if b.kind == crate {
				s.events << Event{'splash', b.x, ground_y, i}
				s.land(i, ground_y + 62, false)
				return
			}
			if now >= ground_y + 20 {
				b.st = .wet
				b.t = 0
				b.vy *= 0.35
				b.vx *= 0.3
				s.events << Event{'splash', b.x, ground_y, i}
			}
			return
		}
		if s.in_zone(s.lv.thorns, b.x) && b.kind != crate {
			b.y = ground_y - foot(b.kind) - 14
			b.st = .hurt
			b.t = 0
			s.events << Event{'ouch', b.x, ground_y - 30, i}
			return
		}
		s.land(i, ground_y, true)
	}
}

fn (mut s Sim) land(i int, y f32, soil bool) {
	mut b := &s.who[i]
	b.floor = y
	b.y = y - foot(b.kind)
	b.st = .safe
	b.soil = soil
	b.t = 0
	b.ang = 0
	b.flat = 1
	b.vx = 0
	b.vy = 0
	s.events << Event{'land', b.x, y, i}
}

// line_up: ở chế độ nhanh, trải các điểm dây thành đoạn thẳng từ xà tới người.
fn (mut s Sim) line_up() {
	for mut r in s.ropes {
		b := s.who[r.who]
		n := r.pts.len - 1
		for i in 0 .. n + 1 {
			k := f32(i) / f32(n)
			r.pts[i].x = r.ax + (b.x - r.ax) * k
			r.pts[i].y = r.def.ay + (b.y - r.def.ay) * k
		}
	}
}

// slash cắt mọi dây còn nguyên mà đoạn thẳng đi qua; trả về số dây bị cắt.
fn (mut s Sim) slash(x0 f32, y0 f32, x1 f32, y1 f32) int {
	if s.used >= s.lv.cuts {
		return 0
	}
	mut hits := 0
	// tấm sắt chặn: đường chém dừng ở mép tấm đầu tiên
	mut stop := f32(2)
	for g in s.lv.guards {
		t := rect_hit(x0, y0, x1, y1, g)
		if t >= 0 && t < stop {
			stop = t
		}
	}
	if stop < 1.5 {
		s.events << Event{'clang', x0 + (x1 - x0) * stop, y0 + (y1 - y0) * stop, -1}
	}
	for mut r in s.ropes {
		if r.cut >= 0 {
			continue
		}
		for i in 0 .. r.pts.len - 1 {
			a := r.pts[i]
			b := r.pts[i + 1]
			t := crossing(x0, y0, x1, y1, a.x, a.y, b.x, b.y)
			if t >= 0 && t < stop {
				if i < r.chain {
					s.events << Event{'clang', x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, -1}
					break
				}
				r.cut = i
				hits++
				s.events << Event{'cut', x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r.who}
				break
			}
		}
	}
	if hits > 0 {
		s.used++
	}
	return hits
}

// rect_hit: chỗ đoạn thẳng chạm hình chữ nhật, 0 nếu bắt đầu bên trong, -1 nếu không chạm.
fn rect_hit(x0 f32, y0 f32, x1 f32, y1 f32, g []f32) f32 {
	if x0 > g[0] && x0 < g[2] && y0 > g[1] && y0 < g[3] {
		return 0
	}
	mut best := f32(-1)
	for e in [[g[0], g[1], g[2], g[1]], [g[2], g[1], g[2], g[3]], [g[2], g[3], g[0], g[3]], [g[0], g[3], g[0], g[1]]] {
		t := crossing(x0, y0, x1, y1, e[0], e[1], e[2], e[3])
		if t >= 0 && (best < 0 || t < best) {
			best = t
		}
	}
	return best
}

// crossing: vị trí 0..1 trên đoạn thứ nhất nơi hai đoạn cắt nhau, -1 nếu không cắt.
fn crossing(ax f32, ay f32, bx f32, by f32, cx f32, cy f32, dx f32, dy f32) f32 {
	rx := bx - ax
	ry := by - ay
	sx := dx - cx
	sy := dy - cy
	d := rx * sy - ry * sx
	if math.abs(d) < 0.0001 {
		return -1
	}
	t := ((cx - ax) * sy - (cy - ay) * sx) / d
	u := ((cx - ax) * ry - (cy - ay) * rx) / d
	return if t >= 0 && t <= 1 && u >= 0 && u <= 1 { t } else { f32(-1) }
}

// result: 1 thắng, -1 thua, 0 đang chơi.
fn (s &Sim) result() int {
	mut all := true
	mut stuck := false
	for wi, b in s.who {
		if b.kind == crate {
			continue
		}
		if b.st == .wet || b.st == .hurt {
			return -1
		}
		if b.st != .safe {
			all = false
		}
		if b.st == .hang && s.used >= s.lv.cuts {
			mut burning := false
			for r in s.ropes {
				if r.who == wi && r.cut < 0 && r.def.burn > 0 {
					burning = true
				}
			}
			if !burning {
				stuck = true
			}
		}
	}
	if all {
		return 1
	}
	return if stuck { -1 } else { 0 }
}

fn fmin(a f32, b f32) f32 {
	return if a < b { a } else { b }
}

fn fmax(a f32, b f32) f32 {
	return if a > b { a } else { b }
}
