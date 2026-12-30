module main

import math

// Mô phỏng dây (Verlet), người treo, rơi và đáp. Không đụng tới đồ hoạ nên chạy thử được hàng nghìn lần để kiểm màn.
//
// Lớp vật lý tương đương Box2D (lý do không nhúng Box2D thật: xem README): bước cố định 120 Hz
// gồm 2 substep 240 Hz (giữ nguyên quỹ đạo 100 màn đã kiểm lời giải), tích luỹ thời gian +
// nội suy vị trí vẽ nên không giật theo tần số quét màn hình; va chạm tròn/hộp với hệ số nảy
// (restitution), ma sát (friction), vận tốc góc; dây là ràng buộc khoảng cách giải lặp 8 vòng.
const step_h = f32(1.0 / 120.0) // bước vật lý cố định
const sim_h = f32(1.0 / 240.0) // substep (2 substep mỗi bước)
const gravity = f32(1500)
const seg_len = f32(22)

enum St {
	hang
	fall
	safe
	wet
	hurt
	slide // đang trượt trên mặt đất/ván sau khi đáp (chưa an toàn hẳn)
}

struct Pt {
mut:
	x  f32
	y  f32
	px f32
	py f32
	ox f32 // vị trí substep trước, để nội suy vẽ
	oy f32
	rx f32 // vị trí vẽ đã nội suy
	ry f32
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
	ang   f32 // độ
	ang_v f32 // vận tốc góc, độ/giây
	ox    f32 // vị trí substep trước, để nội suy vẽ
	oy    f32
	oang  f32
	rx    f32 // vị trí vẽ đã nội suy
	ry    f32
	rang  f32
	st    St = .hang
	t     f32 // giây trong trạng thái
	boat  int = -1
	plat  int = -1
	balloon bool
	cart    bool
	off   f32
	floor f32
	soil  bool // đứng trên đất thật
	flat  f32  // độ nhún khi đáp
	// v1.5: vật lý thật hơn + item
	wind_v   f32 // vận tốc gió đã tích quán tính
	slide_v  f32 // vận tốc trượt khi đáp
	slide_fric f32
	slide_t  f32 // nhịp bụi trượt
	roll_v   f32 // thùng lăn sau khi đáp
	plat_v   f32 // trượt dọc ván nghiêng/bập bênh
	item_plat int = -1 // item dạng ván đang đỡ
	on_crate int = -1
	bungee   int = -1 // item dây đàn hồi đang níu
	bungee_t f32
	shield   bool
	heart    bool
	umb      bool
	glider   bool
	magnet_t f32
	bubble_t f32
	portal_cd f32
	web_t    f32
	grav_t   f32
	grav_cd  f32
	start_x  f32
	start_y  f32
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
	alpha  f32  // phần dư tích luỹ / substep, hệ số nội suy vẽ 0..1
	rtime  f32  // thời gian vẽ đã nội suy (thuyền/ván chạy theo nó cho mượt)
	items  []ItemSt // trạng thái item v1.5
	slow_t f32 // đồng hồ chậm thời gian còn lại (giây thật)
	boat_dip   []f32 // độ nhún thuyền theo trọng lượng
	boat_dip_v []f32
	plat_dip   []f32 // độ nhún ván
	plat_dip_v []f32
}

fn new_sim(lv Level, flowers [][]f32) Sim {
	mut s := Sim{
		lv: lv
		flowers: flowers
		got: []bool{len: flowers.len}
		items: []ItemSt{len: lv.items.len}
		boat_dip: []f32{len: lv.boats.len}
		boat_dip_v: []f32{len: lv.boats.len}
		plat_dip: []f32{len: lv.plats.len}
		plat_dip_v: []f32{len: lv.plats.len}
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
		}
		b.start_x = b.x
		b.start_y = b.y
		b.px = b.x
		b.py = b.y
		b.ox = b.x
		b.oy = b.y
		b.rx = b.x
		b.ry = b.y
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
			ro.pts << Pt{
				x:  x
				y:  y
				px: x
				py: y
				ox: x
				oy: y
				rx: x
				ry: y
			}
		}
		s.ropes << ro
	}
	return s
}

fn hyp(x f32, y f32) f32 {
	return f32(math.sqrt(x * x + y * y))
}

fn (s &Sim) boat_x(i int) f32 {
	return s.boat_x_at(i, s.time)
}

fn (s &Sim) boat_x_at(i int, t f32) f32 {
	b := s.lv.boats[i]
	return b.x + b.amp * f32(math.sin(b.spd * t))
}

fn (s &Sim) plat_dx(i int) f32 {
	return s.plat_dx_at(i, s.time)
}

fn (s &Sim) plat_dx_at(i int, t f32) f32 {
	p := s.lv.plats[i]
	return if p.len > 4 { p[3] * f32(math.sin(p[4] * t)) } else { f32(0) }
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

// visual_half: nửa bề ngang thân vẽ (người gồm đuôi/tay, thùng gồm góc) để xét vắt mép hồ.
fn visual_half(kind int) f32 {
	return if kind == crate { f32(52) } else { f32(34) }
}

// snap_into_water: tâm đã trong hồ mà thân còn vắt mép đất thì đưa hẳn vào trong hồ,
// tránh vẽ nửa thân trên đất nửa thân dưới nước bị bờ/nước trước cắt dọc.
fn snap_into_water(z [][]f32, x f32, half f32) f32 {
	for q in z {
		if x > q[0] && x < q[1] {
			if q[1] - q[0] <= half * 2 {
				return (q[0] + q[1]) / 2
			}
			if q[0] > 0 && x - q[0] < half {
				return q[0] + half
			}
			if q[1] < 756 && q[1] - x < half {
				return q[1] - half
			}
			return x
		}
	}
	return x
}

// snap_onto_land: tâm trên đất mà thân lấn qua mép hồ thì lùi hẳn lên bờ,
// nhân vật đứng trọn trên đất, không nửa người treo trên mặt nước.
fn snap_onto_land(z [][]f32, x f32, half f32) f32 {
	for q in z {
		if q[0] > 0 && x <= q[0] && x + half > q[0] {
			return q[0] - half
		}
		if q[1] < 756 && x >= q[1] && x - half < q[1] {
			return q[1] + half
		}
	}
	return x
}

// step: tích luỹ thời gian thật, chạy các bước cố định 120 Hz (mỗi bước 2 substep 240 Hz),
// phần dư để nội suy vị trí vẽ. Máy 60/90/120 Hz đều cho cùng quỹ đạo, không giật.
fn (mut s Sim) step(dt0 f32) {
	mut dt := dt0
	if s.slow_t > 0 { // đồng hồ chậm: thời gian game chạy 45%
		s.slow_t -= dt0
		dt = dt0 * 0.45
	}
	s.acc += dt
	if s.acc > step_h * 14 { // khung hình khựng dài: bỏ phần thừa, tránh vòng xoáy bù bước
		s.acc = step_h * 14
	}
	for s.acc >= sim_h {
		s.acc -= sim_h
		s.tick()
	}
	s.alpha = s.acc / sim_h
	s.render_pos()
}

// render_pos: vị trí vẽ = nội suy giữa substep trước và substep hiện tại.
fn (mut s Sim) render_pos() {
	a := s.alpha
	s.rtime = s.time - sim_h + a * sim_h
	for mut b in s.who {
		b.rx = b.ox + (b.x - b.ox) * a
		b.ry = b.oy + (b.y - b.oy) * a
		b.rang = b.oang + (b.ang - b.oang) * a
	}
	for mut r in s.ropes {
		for mut p in r.pts {
			p.rx = p.ox + (p.x - p.ox) * a
			p.ry = p.oy + (p.y - p.oy) * a
		}
	}
}

// snapshot: ghi vị trí đầu substep để nội suy.
fn (mut s Sim) snapshot() {
	for mut b in s.who {
		b.ox = b.x
		b.oy = b.y
		b.oang = b.ang
	}
	for mut r in s.ropes {
		for mut p in r.pts {
			p.ox = p.x
			p.oy = p.y
		}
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
	s.snapshot()
	s.time += h
	s.tick_items(h)
	for i in 0 .. s.boat_dip.len { // thuyền nhún lò xo tắt dần
		s.boat_dip_v[i] += (-s.boat_dip[i] * 95 - s.boat_dip_v[i] * 8.5) * h
		s.boat_dip[i] += s.boat_dip_v[i] * h
	}
	for i in 0 .. s.plat_dip.len { // ván nhún lò xo tắt dần
		s.plat_dip_v[i] += (-s.plat_dip[i] * 130 - s.plat_dip_v[i] * 10) * h
		s.plat_dip[i] += s.plat_dip_v[i] * h
	}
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
			// đu mất năng lượng dần: cản không khí theo vận tốc (không giữ đà ảo)
			vx := b.x - b.px
			vy := b.y - b.py
			sp := hyp(vx, vy) / h
			k := 1 - (0.02 + 0.000045 * sp) * h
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
				if l <= d {
					continue // dây chỉ kéo khi căng; chùng thì võng thật, không cứng như gậy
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
	s.collide_bodies()
}

// collide_bodies: va chạm tròn-tròn giữa các thân (người/thùng). Chỉ thân đang rơi mới bị đẩy
// và đổi vận tốc theo pháp tuyến với hệ số nảy 0.4; thân đang treo/đã an toàn là vật cản.
fn (mut s Sim) collide_bodies() {
	for i in 0 .. s.who.len {
		for j in i + 1 .. s.who.len {
			mut a := &s.who[i]
			mut b := &s.who[j]
			if a.st != .fall && b.st != .fall {
				continue
			}
			if a.st == .wet || a.st == .hurt || b.st == .wet || b.st == .hurt {
				continue
			}
			ra := if a.kind == crate { f32(50) } else { f32(30) }
			rb := if b.kind == crate { f32(50) } else { f32(30) }
			ax := a.x
			ay := a.y + if a.kind == crate { f32(52) } else { f32(45) }
			bx := b.x
			by := b.y + if b.kind == crate { f32(52) } else { f32(45) }
			dx := bx - ax
			dy := by - ay
			d := hyp(dx, dy)
			if d < 0.01 || d >= ra + rb - 4 { // chỉ xử khi lún rõ, tránh chạm nhẹ đổi quỹ đạo
				continue
			}
			nx := dx / d
			ny := dy / d
			push := (ra + rb - 4 - d) / 2
			avx := if a.st == .fall { a.vx } else { (a.x - a.px) / sim_h }
			avy := if a.st == .fall { a.vy } else { (a.y - a.py) / sim_h }
			bvx := if b.st == .fall { b.vx } else { (b.x - b.px) / sim_h }
			bvy := if b.st == .fall { b.vy } else { (b.y - b.py) / sim_h }
			rel := (bvx - avx) * nx + (bvy - avy) * ny // <0 là đang lao vào nhau
			if a.st == .fall {
				a.x -= nx * push
				a.y -= ny * push
				if rel < 0 {
					a.vx += nx * rel * 0.7
					a.vy += ny * rel * 0.7
					a.ang_v += rel * 0.02
				}
			}
			if b.st == .fall {
				b.x += nx * push
				b.y += ny * push
				if rel < 0 {
					b.vx -= nx * rel * 0.7
					b.vy -= ny * rel * 0.7
					b.ang_v -= rel * 0.02
				}
			}
		}
	}
}

// burn_seg: chỗ lửa đang cháy trên dây.
fn burn_seg(r Rope) int {
	return int(f32(r.pts.len - 1) * 0.5)
}

fn (mut s Sim) move_body(i int, h f32) {
	mut b := &s.who[i]
	b.flat *= 0.975
	if b.kind != crate && b.st in [.hang, .fall, .slide] {
		if b.magnet_t > 0 { // nam châm hút hoa bay về phía người
			for k, mut f in s.flowers {
				if !s.got[k] {
					dx := b.x - f[0]
					dy := b.y + 45 - f[1]
					d := hyp(dx, dy)
					if d < 215 && d > 1 {
						f[0] += dx / d * 560 * h
						f[1] += dy / d * 560 * h
					}
				}
			}
		}
		for k, f in s.flowers {
			if !s.got[k] && hyp(b.x - f[0], b.y - f[1]) < 46 {
				s.got[k] = true
				s.events << Event{'flower', f[0], f[1], i}
			}
		}
		s.check_pickups(i)
	}
	if b.st == .hang {
		n := s.hanging(i)
		if n == 0 {
			b.vx = (b.x - b.px) / h
			b.vy = (b.y - b.py) / h
			// đà đu thành vận tốc góc: thùng lộn nhẹ, người nghiêng theo hướng văng
			b.ang_v = fmax(-130, fmin(130, b.vx * if b.kind == crate { f32(0.055) } else { f32(0.02) }))
			b.st = .fall
			b.t = 0
			return
		}
		mut want := f32(0)
		for r in s.ropes {
			if r.who == i && r.cut < 0 {
				want += f32(math.atan2(r.ax - b.x, b.y - r.def.ay)) * 57.3 * 0.8 / f32(n)
			}
		}
		// người xoay theo hướng đu: nghiêng thêm theo vận tốc ngang
		want += fmax(-16, fmin(16, (b.x - b.px) / h * 0.022))
		b.ang += (want - b.ang) * 0.06
		return
	}
	if b.st == .safe {
		s.safe_body(i, h)
		return
	}
	if b.st == .slide {
		s.slide_body(i, h)
		return
	}
	if b.st == .wet {
		b.vy += (if b.y + foot(b.kind) > ground_y + 62 { f32(-900) } else { f32(700) }) * h
		b.vy *= 0.985
		b.vx *= 0.985
		b.x += b.vx * h
		b.y += b.vy * h
		// trôi trong hồ không vắt mép bờ: thân ngập trọn trong nước
		b.x = snap_into_water(s.lv.water, b.x, visual_half(b.kind))
		return
	}
	if b.st != .fall {
		return
	}
	// --- rơi: trọng lực + item + gió quán tính + cản không khí theo vận tốc ---
	acc := s.apply_items(i, h)
	if b.st != .fall {
		return // vòng lửa/khiên đã đổi trạng thái
	}
	mut grav_mul := if b.balloon { f32(0.45) } else { f32(1) }
	if acc.grav_mul != 0 {
		grav_mul = acc.grav_mul
	}
	mut wind_target := f32(0)
	for w in s.lv.winds {
		if b.x > w.x0 && b.x < w.x1 && b.y > w.y0 && b.y < w.y1 {
			wind_target += w.ax * if b.umb { f32(2.2) } else { f32(1) }
		}
	}
	b.wind_v += (wind_target - b.wind_v) * fmin(1, 14.0 * h) // gió đẩy có quán tính, không giật
	b.vx += (acc.ax + b.wind_v) * h
	b.vy += (gravity * grav_mul + acc.ay) * h
	if b.glider && b.kind != crate && math.abs(b.vx) > 185 {
		b.vx += if b.vx > 0 { f32(155) } else { f32(-155) } * h // dù lượn bay tới
	}
	// cản không khí bậc hai theo vận tốc
	sp := hyp(b.vx, b.vy)
	drag_k := 0.00045 * sp * if b.balloon { f32(2.2) } else { f32(1) }
	b.vx -= b.vx * drag_k * h
	b.vy -= b.vy * drag_k * h
	// vận tốc rơi tối đa theo trạng thái
	term := if b.balloon {
		f32(195)
	} else if b.glider {
		f32(308)
	} else if b.umb {
		f32(278)
	} else {
		f32(1260)
	}
	if b.vy > term {
		b.vy = term + (b.vy - term) * 0.45
	}
	b.px = b.x
	b.py = b.y
	b.x += b.vx * h
	was := b.y + foot(b.kind)
	b.y += b.vy * h
	now := b.y + foot(b.kind)
	if b.kind == crate { // thùng lộn theo vận tốc góc, tắt dần vì sức cản không khí
		b.ang += b.ang_v * h
		b.ang_v *= 1 - 0.35 * h
	} else {
		// người xoay/nghiêng theo hướng vận tốc, mô-men va chạm tắt dần
		tilt := fmax(-38, fmin(38, f32(math.atan2(b.vx, fmax(b.vy, 0) + 430)) * 57.3))
		b.ang += (tilt - b.ang) * 4 * h + b.ang_v * h
		b.ang_v *= 1 - 2.2 * h
	}
	rest_wall := if b.kind == crate { f32(0.45) } else { f32(0.35) }
	if b.x < 34 {
		b.x = 34
		if b.vx < -70 {
			b.ang_v -= b.vx * 0.05 // mô-men khi va tường
			b.vx = -b.vx * rest_wall
		} else {
			b.vx = 0
		}
	}
	if b.x > 722 {
		b.x = 722
		if b.vx > 70 {
			b.ang_v -= b.vx * 0.05
			b.vx = -b.vx * rest_wall
		} else {
			b.vx = 0
		}
	}
	if b.vy <= 0 {
		return
	}
	w := half_w(b.kind)
	if s.land_on_items(i, was, now) {
		return
	}
	for m in s.lv.shrooms {
		top := ground_y - 62
		if b.kind != crate && was <= top + 2 && now >= top && math.abs(b.x - m.x) < 74 {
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
			s.plat_dip_v[k] += b.vy * 0.16 // ván nhún theo trọng lượng
			if s.land_or_bounce(i, p[2], false, 820) > 0 {
				b.plat = k
				b.off = b.x - o
			}
			return
		}
	}
	// va chạm cạnh ván: tròn (người) / hộp (thùng) chạm mép ván thì bật ra, ma sát dọc mép
	for k, p in s.lv.plats {
		o := s.plat_dx(k)
		if s.plat_side(i, p[0] + o, p[1] + o, p[2]) {
			return
		}
	}
	for k in 0 .. s.lv.boats.len {
		bx := s.boat_x(k)
		top := ground_y - 14
		if was <= top + 4 && now >= top && math.abs(b.x - bx) < 82 {
			s.boat_dip_v[k] += b.vy * 0.20 // thuyền nhún theo trọng lượng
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
				b.on_crate = k
				if c.plat >= 0 {
					b.off = b.x - s.plat_dx(c.plat)
				}
				if c.boat >= 0 {
					b.off = b.x - s.boat_x(c.boat)
				}
				s.land_or_bounce(i, top, false, 820)
				return
			}
		}
	}
	if now >= ground_y {
		if s.in_zone(s.lv.water, b.x) {
			if s.hazard_save(i, 'water') {
				return
			}
			// rơi sát mép: vào hẳn trong hồ trước khi splash/ngập, không vắt nửa đất nửa nước
			b.x = snap_into_water(s.lv.water, b.x, visual_half(b.kind))
			b.px = b.x
			b.ox = b.x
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
			if s.hazard_save(i, 'thorns') {
				return
			}
			b.y = ground_y - foot(b.kind) - 14
			b.st = .hurt
			b.t = 0
			s.events << Event{'ouch', b.x, ground_y - 30, i}
			return
		}
		// tiếp đất sát mép hồ: lùi hẳn lên bờ (trừ khi chỗ lùi là bụi gai)
		nx := snap_onto_land(s.lv.water, b.x, visual_half(b.kind))
		if nx != b.x && !s.in_zone(s.lv.thorns, nx) {
			b.x = nx
			b.px = b.x
			b.ox = b.x
		}
		s.land_or_bounce(i, ground_y, true, s.ground_item_fric(b.x))
	}
}

// safe_body: đã đáp an toàn — theo thuyền/ván/item, băng chuyền chở đi,
// thùng lăn theo đà rồi phẳng dần.
fn (mut s Sim) safe_body(i int, h f32) {
	mut b := &s.who[i]
	if b.kind == crate {
		if b.roll_v != 0 {
			b.x += b.roll_v * h
			b.ang += b.roll_v / 52 * 57.3 * h // lăn theo góc
			dec := 430 * h
			b.roll_v = if math.abs(b.roll_v) <= dec { f32(0) } else { b.roll_v - if b.roll_v > 0 { dec } else { -dec } }
			if b.x < 40 {
				b.x = 40
				b.roll_v = 0
			}
			if b.x > 716 {
				b.x = 716
				b.roll_v = 0
			}
			if b.soil && s.in_zone(s.lv.water, b.x) {
				b.soil = false
				b.floor = ground_y + 62
				b.y = b.floor - foot(b.kind)
				b.roll_v *= 0.3
				s.events << Event{'splash', b.x, ground_y, i}
			}
		} else {
			b.ang *= 1 - 7 * h
		}
	} else {
		b.ang *= 1 - 7 * h // người đứng thẳng lại
	}
	if b.boat >= 0 {
		b.x = s.boat_x(b.boat) + b.off
		b.y = b.floor - foot(b.kind) + s.boat_dip[b.boat]
	}
	if b.plat >= 0 {
		b.x = s.plat_dx(b.plat) + b.off
		b.y = b.floor - foot(b.kind) + s.plat_dip[b.plat]
	}
	if b.item_plat >= 0 {
		s.follow_item_plat(i, h)
		return
	}
	if b.soil {
		belt := s.conveyor_at(b.x)
		if belt != 0 { // băng chuyền chở cả người lẫn thùng
			b.x += belt * h
			if b.kind != crate {
				if s.in_zone(s.lv.water, b.x) {
					if !s.hazard_save(i, 'water') {
						b.st = .wet
						b.t = 0
						s.events << Event{'splash', b.x, ground_y, i}
					}
					return
				}
				if s.in_zone(s.lv.thorns, b.x) {
					if !s.hazard_save(i, 'thorns') {
						b.st = .hurt
						b.t = 0
						s.events << Event{'ouch', b.x, ground_y - 30, i}
					}
					return
				}
			}
		}
	}
}

// follow_item_plat: đứng trên ván item (thang máy/bập bênh/mây/ván nghiêng/xích đu/cổng/đệm).
fn (mut s Sim) follow_item_plat(i int, h f32) {
	mut b := &s.who[i]
	k := b.item_plat
	it := s.lv.items[k]
	if it.kind == it_cushion {
		b.y = it.y - foot(b.kind)
		return
	}
	cx, top, hw := s.item_plat_pos(k, b.x)
	if hw < 0 { // mây tan / cổng mở: rơi xuống
		b.item_plat = -1
		b.st = .fall
		b.t = 0
		b.vx = b.plat_v
		b.vy = 50
		return
	}
	if it.kind == it_cloud {
		s.items[k].t += h
		if s.items[k].t > 1.15 {
			s.items[k].used = true
			s.items[k].cd = 4
			s.item_event(it.kind, cx, top, i)
			b.item_plat = -1
			b.st = .fall
			b.t = 0
			b.vx = 0
			b.vy = 50
			return
		}
	}
	if it.kind in [it_tilt, it_seesaw] {
		slope := if it.kind == it_tilt {
			it.b
		} else {
			f32(math.tan(s.items[k].ang * f32(math.pi) / 180))
		}
		b.plat_v += gravity * slope / (1 + slope * slope) * h
		b.plat_v *= 1 - 1.6 * h
		b.off += b.plat_v * h
		if math.abs(b.off) > hw + 6 {
			b.item_plat = -1
			b.st = .fall
			b.t = 0
			b.vx = b.plat_v
			b.vy = 40
			return
		}
	}
	b.x = cx + b.off
	_, top2, _ := s.item_plat_pos(k, b.x)
	b.floor = top2
	b.y = top2 - foot(b.kind)
}

// slide_body: trượt sau khi đáp, ma sát hãm dần; trượt khỏi ván/vào hồ/gai thì rơi/ướt/đau.
fn (mut s Sim) slide_body(i int, h f32) {
	mut b := &s.who[i]
	if b.soil {
		b.slide_fric = s.ground_item_fric(b.x)
		belt := s.conveyor_at(b.x)
		if belt != 0 {
			b.slide_v += (belt - b.slide_v) * fmin(1, 2.2 * h)
		}
	}
	dec := b.slide_fric * h
	if math.abs(b.slide_v) <= dec && s.conveyor_at(b.x) == 0 {
		b.slide_v = 0
		b.st = .safe
		b.t = 0
		s.events << Event{'land', b.x, b.floor, i}
		return
	}
	b.slide_v -= if b.slide_v > 0 { dec } else { -dec }
	b.x += b.slide_v * h
	b.ang += (fmax(-24, fmin(24, b.slide_v * 0.045)) - b.ang) * 6 * h
	b.slide_t -= h
	if b.slide_t <= 0 {
		b.slide_t = 0.13
		s.events << Event{'slide', b.x, b.floor, i}
	}
	if b.x < 36 {
		b.x = 36
		b.slide_v = 0
	}
	if b.x > 720 {
		b.x = 720
		b.slide_v = 0
	}
	// chỗ đỡ còn không?
	if b.plat >= 0 {
		p := s.lv.plats[b.plat]
		o := s.plat_dx(b.plat)
		b.floor = p[2] + s.plat_dip[b.plat]
		b.y = b.floor - foot(b.kind)
		if b.x < p[0] + o - 8 || b.x > p[1] + o + 8 {
			b.plat = -1
			b.st = .fall
			b.vx = b.slide_v
			b.vy = 60
		}
		return
	}
	if b.item_plat >= 0 {
		cx, top, hw := s.item_plat_pos(b.item_plat, b.x)
		if hw < 0 || math.abs(b.x - cx) > hw + 8 {
			b.item_plat = -1
			b.st = .fall
			b.vx = b.slide_v
			b.vy = 60
			return
		}
		b.off = b.x - cx
		b.floor = top
		b.y = top - foot(b.kind)
		return
	}
	if b.on_crate >= 0 {
		c := s.who[b.on_crate]
		if c.st != .safe || math.abs(b.x - c.x) > 58 {
			b.on_crate = -1
			b.st = .fall
			b.vx = b.slide_v
			b.vy = 60
			return
		}
		b.floor = c.y + 4
		b.y = b.floor - foot(b.kind)
		return
	}
	if b.soil {
		b.y = ground_y - foot(b.kind)
		if s.in_zone(s.lv.water, b.x) {
			if s.hazard_save(i, 'water') {
				return
			}
			b.st = .wet
			b.t = 0
			b.vx = b.slide_v * 0.3
			b.vy = 120
			s.events << Event{'splash', b.x, ground_y, i}
			return
		}
		if s.in_zone(s.lv.thorns, b.x) {
			if s.hazard_save(i, 'thorns') {
				return
			}
			b.st = .hurt
			b.t = 0
			s.events << Event{'ouch', b.x, ground_y - 30, i}
			return
		}
	}
}

fn (mut s Sim) land(i int, y f32, soil bool) {
	mut b := &s.who[i]
	b.floor = y
	b.y = y - foot(b.kind)
	b.st = .safe
	b.soil = soil
	b.t = 0
	if b.kind != crate {
		b.ang = 0
	}
	b.flat = fmax(0.45, fmin(1.25, math.abs(b.vy) / 850))
	b.roll_v = if b.kind == crate { b.vx * 0.62 } else { f32(0) }
	b.vx = 0
	b.vy = 0
	b.ang_v = 0
	b.slide_v = 0
	b.item_plat = -1
	b.on_crate = -1
	s.events << Event{'land', b.x, y, i}
}

// land_or_bounce: tiếp đất thật hơn — va mạnh thì nảy nhẹ, còn đà ngang thì
// trượt ma sát rồi mới dừng, không dừng chết tức thì.
// Trả 0 = còn trên không (nảy), 1 = đáp an toàn, 2 = đang trượt.
fn (mut s Sim) land_or_bounce(i int, y f32, soil bool, fric f32) int {
	mut b := &s.who[i]
	if b.kind == crate {
		// hệ số nảy theo góc thùng: chạm góc nảy hơn chạm mặt phẳng
		rest := 0.20 + 0.20 * math.abs(f32(math.sin(b.ang * f32(math.pi) / 180)))
		if b.vy > 460 && math.abs(b.vx) < 230 {
			b.y = y - foot(b.kind)
			b.vy = -b.vy * rest
			b.vx *= 0.55
			b.ang_v = fmax(-170, fmin(170, b.vx * 0.5 + b.ang_v * 0.35))
			b.flat = 1
			s.events << Event{'bounce', b.x, y, i}
			return 0
		}
		s.land(i, y, soil)
		return 1
	}
	if b.vy > 1010 { // rơi mạnh: nảy nhẹ một nhịp
		b.y = y - foot(b.kind)
		b.vy = -b.vy * 0.16
		b.vx *= 0.86
		b.ang_v += b.vx * 0.02
		b.flat = 1.1
		s.events << Event{'bounce', b.x, y, i}
		return 0
	}
	if math.abs(b.vx) > 160 && fric > 0 { // còn đà: trượt ma sát
		b.floor = y
		b.y = y - foot(b.kind)
		b.soil = soil
		b.st = .slide
		b.t = 0
		b.slide_v = b.vx * 0.70
		b.slide_fric = fric
		b.flat = fmax(0.45, fmin(1.1, math.abs(b.vy) / 850))
		b.vy = 0
		s.events << Event{'land', b.x, y, i}
		return 2
	}
	s.land(i, y, soil)
	return 1
}

// plat_side: thân đang rơi chạm cạnh ván (hộp x0..x1, mặt trên y, dày 30). Đẩy ra theo pháp
// tuyến ngang, bật vận tốc ngang với restitution 0.38, ma sát làm chậm rơi dọc mép.
fn (mut s Sim) plat_side(i int, x0 f32, x1 f32, y f32) bool {
	mut b := &s.who[i]
	rad := if b.kind == crate { f32(46) } else { f32(24) }
	cx := b.x
	cy := b.y + if b.kind == crate { f32(52) } else { f32(foot(b.kind) - 24) }
	if cy < y - 6 || cy > y + 30 + rad {
		return false
	}
	qx := fmax(x0, fmin(x1, cx))
	qy := fmax(y, fmin(y + 30, cy))
	dx := cx - qx
	dy := cy - qy
	d := hyp(dx, dy)
	if d >= rad {
		return false
	}
	if d < 0.01 { // tâm nằm trong ván: đẩy ra mép gần nhất
		if cx - x0 < x1 - cx {
			b.x = x0 - rad
			if b.vx > 0 {
				b.vx = -b.vx * 0.38
			}
		} else {
			b.x = x1 + rad
			if b.vx < 0 {
				b.vx = -b.vx * 0.38
			}
		}
		s.events << Event{'bump', b.x, cy, i}
		return true
	}
	nx := dx / d
	ny := dy / d
	if math.abs(nx) < 0.45 { // chạm mặt trên/dưới: để luật đáp mặt trên xử, không can thiệp
		return false
	}
	b.x += nx * (rad - d)
	b.y += ny * (rad - d)
	vn := b.vx * nx + b.vy * ny
	if vn < 0 {
		b.vx -= (1 + 0.38) * vn * nx
		b.vy -= (1 + 0.38) * vn * ny
		b.vy *= 0.92 // ma sát dọc mép ván
		b.ang_v += vn * 0.04
		s.events << Event{'bump', qx, qy, i}
	}
	return true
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
