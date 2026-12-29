module main

import os
import rand
import rand.seed

// Sinh màn 21..100: dựng ngẫu nhiên theo luật bố cục, đánh thử, chỉ giữ màn có lời giải chắc tay, rồi đặt hoa dọc đường rơi của lời giải.
fn rf(a f32, b f32) f32 {
	return a + (b - a) * rand.f32()
}

fn ch(p f32) bool {
	return rand.f32() < p
}

fn sgn() f32 {
	return if ch(0.5) { f32(1) } else { f32(-1) }
}

struct Cut {
	t f32
	l []f32
	rs []int
}

struct Try {
mut:
	win  bool
	plan []Cut
	time f32
}

fn play(lv Level) Try {
	mut s := new_sim(lv, [][]f32{})
	s.fast = true
	mut o := Try{}
	mut next := rf(0.4, 4.5)
	for s.time < 14 {
		if s.time >= next && s.used < s.lv.cuts {
			s.line_up()
			mut open := []int{}
			for k, r in s.ropes {
				if r.cut < 0 {
					open << k
				}
			}
			if open.len > 0 {
				a := open[rand.intn(open.len) or { 0 }]
				b := open[rand.intn(open.len) or { 0 }]
				f := fn (r Rope) Pt {
					c := f32(r.chain) / f32(r.pts.len - 1)
					lo := if c > 0.05 { c + 0.05 } else { f32(0.12) }
					return r.pts[int(f32(r.pts.len - 1) * rf(lo, fmax(lo + 0.08, 0.72)))]
				}
				p := f(s.ropes[a])
				q := f(s.ropes[b])
				mut dx := q.x - p.x
				mut dy := q.y - p.y
				l := hyp(dx, dy)
				if a == b || l < 1 {
					dx = 28
					dy = 0
				} else {
					dx *= 25 / l
					dy *= 25 / l
				}
				e := if a == b { p } else { q }
				line := [p.x - dx, p.y - dy, e.x + dx, e.y + dy]
				was := s.ropes.map(it.cut)
				if s.slash(line[0], line[1], line[2], line[3]) > 0 {
					mut rs := []int{}
					for u in 0 .. was.len {
						if was[u] < 0 && s.ropes[u].cut >= 0 {
							rs << u
						}
					}
					o.plan << Cut{s.time, line, rs}
				}
			}
			next = s.time + rf(0.35, 3.5)
		}
		s.tick()
		s.events.clear()
		r := s.result()
		if r != 0 {
			o.win = r > 0
			o.time = s.time
			break
		}
	}
	return o
}

// replay: chạy lại lời giải với thời điểm lệch; đường chém nhắm theo dây lúc đó như người chơi vẫn làm.
fn replay(lv Level, plan []Cut, off []f32, flowers [][]f32) (int, [][]f32, int) {
	mut s := new_sim(lv, flowers)
	s.fast = true
	mut k := 0
	mut path := [][]f32{}
	mut n := 0
	for s.time < 16 {
		if k < plan.len && s.time >= plan[k].t + off[k] {
			mut hit := false
			for q in plan[k].rs {
				if s.ropes[q].cut < 0 {
					s.ropes[q].cut = s.ropes[q].pts.len / 3
					hit = true
				}
			}
			if hit {
				s.used++
			}
			k++
		}
		s.tick()
		s.events.clear()
		n++
		if n % 6 == 0 {
			for i, b in s.who {
				if b.kind != crate && b.st == .fall {
					path << [b.x, b.y, f32(i), s.time]
				}
			}
		}
		r := s.result()
		if r != 0 {
			mut g := 0
			for v in s.got {
				if v {
					g++
				}
			}
			return r, path, g
		}
	}
	return 0, path, 0
}

// hang_track: đường đi của người khi chưa chém gì trong 14 giây; ok = false nếu văng lố.
fn hang_track(lv Level) (bool, [][]f32) {
	mut s := new_sim(Level{ ...lv, ropes: lv.ropes.map(RopeDef{ ...it, burn: 0 }) }, [][]f32{})
	s.fast = true
	mut o := [][]f32{}
	mut ok := true
	mut n := 0
	for s.time < 14 {
		s.tick()
		n++
		if n % 8 == 0 {
			for i, b in s.who {
				if b.y < 370 || b.x < 24 || b.x > 732 {
					ok = false
				}
				for j, c in s.who {
					if j > i && hyp(b.x - c.x, (b.y - c.y) * 0.4) < 52 {
						ok = false
					}
				}
				if b.kind != crate {
					o << [b.x, b.y]
				}
			}
		}
	}
	return ok, o
}

struct Score {
mut:
	rate   f32
	robust f32
	plan   []Cut
}

fn judge(lv Level, tries int) Score {
	mut o := Score{}
	mut wins := 0
	mut best := f32(-1)
	for i in 0 .. tries {
		if i == 40 && wins == 0 {
			return o
		}
		t := play(lv)
		if !t.win {
			continue
		}
		wins++
		if wins <= 9 && best < 0.95 {
			mut ok := 0
			for _ in 0 .. 14 {
				off := t.plan.map(rf(-0.1, 0.1))
				r, _, _ := replay(lv, t.plan, off, [][]f32{})
				if r > 0 {
					ok++
				}
			}
			q := f32(ok) / 14
			if q > best {
				best = q
				o.plan = t.plan.clone()
			}
		}
	}
	o.rate = f32(wins) / f32(tries)
	o.robust = best
	return o
}

// flowers_for: ba bông hoa nằm trên đường rơi của lời giải, cách nhau đủ xa.
fn flowers_for(lv Level, plan []Cut) [][]f32 {
	_, path, _ := replay(lv, plan, []f32{len: plan.len}, [][]f32{})
	if path.len == 0 {
		return [][]f32{}
	}
	_, hang := hang_track(lv)
	mut good := [][]f32{}
	for p in path {
		mut ok := p[1] < ground_y - 125 && p[0] > 40 && p[0] < 716
		if !lv.who.all(it.swing != 0) {
			for q in hang {
				if hyp(q[0] - p[0], q[1] - p[1]) < 62 {
					ok = false
					break
				}
			}
		}
		if ok {
			good << p
		}
	}
	if good.len == 0 {
		return [][]f32{}
	}
	mut best := [][]f32{}
	for _ in 0 .. 60 {
		mut f := [][]f32{}
		for _ in 0 .. 40 {
			p := good[rand.intn(good.len) or { 0 }]
			mut ok := p[1] < ground_y - 125 && p[0] > 40 && p[0] < 716
			for q in f {
				if hyp(q[0] - p[0], q[1] - p[1]) < 84 {
					ok = false
				}
			}
			for g in lv.guards {
				if p[0] > g[0] - 30 && p[0] < g[2] + 30 && p[1] > g[1] - 30 && p[1] < g[3] + 30 {
					ok = false
				}
			}
			for q in lv.plats {
				if p[0] > q[0] - 30 && p[0] < q[1] + 30 && p[1] > q[2] - 50 && p[1] < q[2] + 50 {
					ok = false
				}
			}
			if ok {
				f << [f32(int(p[0])), f32(int(p[1] + 0))]
				if f.len == 3 {
					break
				}
			}
		}
		if f.len > best.len {
			best = f.clone()
		}
		if best.len == 3 {
			break
		}
	}
	r, _, g := replay(lv, plan, []f32{len: plan.len}, best)
	return if r > 0 && g == best.len { best } else { [][]f32{} }
}

struct Want {
	n     int // số người
	hangs []string
	land  string
	mods  []string
	text  string
	lo    f32
	hi    f32
}

fn rd(v f32) f32 {
	return f32(int(v))
}

fn compose(w Want) Level {
	mut who := []WhoDef{}
	mut ropes := []RopeDef{}
	cw := [f32(600), 310, 206][w.n - 1]
	mut cx := []f32{}
	match w.n {
		1 { cx = [rf(300, 456)] }
		2 { cx = [rf(195, 230), rf(526, 561)] }
		else { cx = [f32(142), 378, 614] }
	}
	if 'crate' in w.mods { // thùng gỗ là một trong các vật treo
		k := rand.intn(w.n + 1) or { 0 }
		_ = k
	}
	look := rand.intn(3) or { 0 }
	for i in 0 .. w.n {
		x := rd(cx[i])
		h := w.hangs[i % w.hangs.len]
		y := rd(rf(500, 690))
		kind := if 'crate' in w.mods && i == 0 && w.n > 1 {
			crate
		} else if (i + int(rand.f32() * 2)) % 2 == 0 {
			girl
		} else {
			ninja
		}
		l := y - 277
		mut sw := f32(0)
		chain := if 'chain' in w.mods && (i == 0 || ch(0.5)) { rd(rf(30, 58)) / 100 } else { f32(0) }
		burn := if 'burn' in w.mods && (i == w.n - 1) { rd(rf(38, 75)) / 10 } else { f32(0) }
		match h {
			'swing' {
				m := fmin(56, f32(57.3) * (cw / 2 - 26) / l)
				sw = rd(rf(m * 0.72, m)) * sgn()
				ropes << RopeDef{ ax: x, who: i, chain: chain, burn: burn }
			}
			'cart' {
				ropes << RopeDef{ ax: x, who: i, move: rd(rf(cw * 0.24, cw / 2 - 45)), spd: rd(rf(9, 16)) / 10, pha: rd(rf(0, 62)) / 10, chain: chain, burn: burn }
			}
			'vee' {
				g := rd(rf(cw * 0.27, fmin(230, cw / 2 - 22)))
				ropes << RopeDef{ ax: x - g, who: i, chain: chain, burn: burn }
				ropes << RopeDef{ ax: x + g, who: i, chain: if ch(0.4) { chain } else { f32(0) } }
			}
			else {
				ropes << RopeDef{ ax: x, who: i, chain: chain, burn: burn }
			}
		}
		who << WhoDef{
			kind:    kind
			x:       x
			y:       y
			swing:   sw
			balloon: 'balloon' in w.mods && kind != crate && (i == w.n - 1 || ch(0.4))
			look:    if kind == ninja { (look + i) % 3 } else { 0 }
		}
	}
	mut water := [][]f32{}
	mut thorns := [][]f32{}
	mut plats := [][]f32{}
	mut boats := []Boat{}
	mut shrooms := []Shroom{}
	wet := ch(0.55)
	mut zones := [][]f32{}
	match w.land {
		'pads' { // chỉ vài khoảng đất trống
			np := 1 + int(rand.f32() * 1.99)
			mut e := f32(0)
			for k in 0 .. np {
				c := if np == 1 { rf(120, 636) } else { rf(90 + f32(k) * 330, 290 + f32(k) * 360) }
				hw := rf(48, 74)
				zones << [rd(e), rd(c - hw)]
				e = c + hw
			}
			zones << [rd(e), 756]
		}
		'pit' {
			c := cx[rand.intn(w.n) or { 0 }]
			hw := rf(90, 170)
			zones << [rd(fmax(0, c - hw)), rd(fmin(756, c + hw))]
			if w.n > 1 && ch(0.5) {
				o := cx[(rand.intn(w.n) or { 0 })]
				if hyp(o - c, 0) > 250 {
					zones << [rd(fmax(0, o - 80)), rd(fmin(756, o + 80))]
				}
			}
		}
		'boat' {
			a := rd(rf(30, 110))
			b := rd(rf(646, 726))
			water << [a, b]
			mid := (a + b) / 2
			amp := (b - a) / 2 - 96
			boats << Boat{ x: rd(mid), amp: rd(rf(amp * 0.6, amp)), spd: rd(rf(8, 15)) / 10 }
		}
		'plat', 'mplat' {
			zones << [f32(0), 756]
			np := if w.n == 1 { 1 + int(rand.f32() * 1.99) } else { w.n }
			for k in 0 .. np {
				half := rf(56, 74)
				c := if np == 1 { rf(130, 626) } else { rf(756 / f32(np) * f32(k) + 78, 756 / f32(np) * f32(k + 1) - 78) }
				y := rd(rf(880, 1010))
				if w.land == 'mplat' && (k == 0 || ch(0.5)) {
					room := fmin(c - half - 14, 742 - c - half)
					amp := fmin(room, if np == 1 { f32(210) } else { f32(72) })
					plats << [rd(c - half), rd(c + half), y, rd(fmax(30, amp * rf(0.7, 1))), rd(rf(9, 17)) / 10]
				} else {
					plats << [rd(c - half), rd(c + half), y]
				}
			}
		}
		'shroom' {
			d := sgn()
			sx := if d > 0 { rf(110, 250) } else { rf(506, 646) }
			land := sx + d * rf(300, 400)
			zones << if d > 0 { [rd(sx + 62), rd(land - 60)] } else { [rd(land + 60), rd(sx - 62)] }
			if d > 0 && sx > 170 {
				zones << [f32(0), rd(sx - 62)]
			}
			if d < 0 && sx < 586 {
				zones << [rd(sx + 62), 756]
			}
			shrooms << Shroom{ x: rd(sx), vx: rd((land - sx) / 1.42) }
		}
		else {}
	}
	for z in zones {
		if z[1] - z[0] < 34 {
			continue
		}
		if wet || (w.land == 'pads' && 'crate' in w.mods) {
			water << z
		} else {
			thorns << z
		}
	}
	mut winds := []Wind{}
	if 'wind' in w.mods {
		y := rd(rf(690, 800))
		winds << Wind{ x0: 0, y0: y, x1: 756, y1: y + rd(rf(170, 250)), ax: rd(rf(500, 1000)) * sgn() }
	}
	mut guards := [][]f32{}
	if 'guard' in w.mods {
		if w.n > 1 {
			for k in 0 .. w.n - 1 {
				if k == 0 || ch(0.6) {
					m := rd((cx[k] + cx[k + 1]) / 2 + rf(-20, 20))
					y := rd(rf(320, 400))
					guards << [m - 13, y, m + 13, y + rd(rf(110, 190))]
				}
			}
		} else {
			y := rd(rf(330, 420))
			d := rd(rf(120, 200))
			guards << [cx[0] - d - 13, y, cx[0] - d + 13, y + 150]
			guards << [cx[0] + d - 13, y - 40, cx[0] + d + 13, y + 110]
		}
	}
	burning := ropes.filter(it.burn > 0).len
	mut cuts := ropes.len
	if w.n > 1 && ch(0.45) && 'guard' !in w.mods {
		cuts--
	}
	if burning > 0 && cuts > 1 && ch(0.5) {
		cuts--
	}
	return Level{ who: who, ropes: ropes, water: water, thorns: thorns, plats: plats, boats: boats, shrooms: shrooms, winds: winds, guards: guards, cuts: cuts, text: w.text }
}

fn clean(lv Level) bool { // bố cục nhìn rõ
	for i, a in lv.ropes {
		for j, b in lv.ropes {
			if i < j && a.who != b.who && hyp(a.ax - b.ax, 0) < 40 {
				return false
			}
		}
	}
	for g in lv.guards {
		for r in lv.ropes {
			if r.ax > g[0] - 24 && r.ax < g[2] + 24 {
				return false
			}
		}
	}
	for g in lv.guards {
		for r in lv.ropes {
			w := lv.who[r.who]
			if rect_hit(r.ax, r.ay, w.x, w.y, [g[0] - 10, g[1], g[2] + 10, g[3]]) >= 0 {
				return false
			}
		}
	}
	ok, _ := hang_track(lv)
	if !ok {
		return false
	}
	for m in lv.shrooms {
		for z in lv.water {
			if m.x > z[0] - 50 && m.x < z[1] + 50 && !(z[0] >= m.x + 60 || z[1] <= m.x - 60) {
				return false
			}
		}
	}
	return true
}

fn n1(v f32) string {
	s := '${v:.1f}'
	return if s.ends_with('.0') { s[..s.len - 2] } else { s }
}

fn arr(a [][]f32) string {
	mut o := []string{}
	for q in a {
		mut p := q.map(n1(it))
		p[0] = 'f32(${p[0]})'
		o << '[' + p.join(', ') + ']'
	}
	return '[' + o.join(', ') + ']'
}

fn emit(lv Level) string {
	mut o := 'Level{ who: ['
	o += lv.who.map(fn (w WhoDef) string {
		mut s := 'WhoDef{ kind: ${['girl', 'ninja', 'crate'][w.kind]}, x: ${n1(w.x)}, y: ${n1(w.y)}'
		if w.swing != 0 {
			s += ', swing: ${n1(w.swing)}'
		}
		if w.balloon {
			s += ', balloon: true'
		}
		if w.look != 0 {
			s += ', look: ${w.look}'
		}
		return s + ' }'
	}).join(', ') + '], ropes: ['
	o += lv.ropes.map(fn (r RopeDef) string {
		mut s := 'RopeDef{ ax: ${n1(r.ax)}, who: ${r.who}'
		if r.move != 0 {
			s += ', move: ${n1(r.move)}, spd: ${n1(r.spd)}, pha: ${n1(r.pha)}'
		}
		if r.chain != 0 {
			s += ', chain: ${r.chain:.2f}'
		}
		if r.burn != 0 {
			s += ', burn: ${n1(r.burn)}'
		}
		return s + ' }'
	}).join(', ') + ']'
	if lv.water.len > 0 {
		o += ', water: ' + arr(lv.water)
	}
	if lv.thorns.len > 0 {
		o += ', thorns: ' + arr(lv.thorns)
	}
	if lv.plats.len > 0 {
		o += ', plats: ' + arr(lv.plats)
	}
	if lv.guards.len > 0 {
		o += ', guards: ' + arr(lv.guards)
	}
	if lv.boats.len > 0 {
		o += ', boats: [' + lv.boats.map('Boat{ x: ${n1(it.x)}, amp: ${n1(it.amp)}, spd: ${n1(it.spd)} }').join(', ') + ']'
	}
	if lv.shrooms.len > 0 {
		o += ', shrooms: [' + lv.shrooms.map('Shroom{ x: ${n1(it.x)}, vx: ${n1(it.vx)} }').join(', ') + ']'
	}
	if lv.winds.len > 0 {
		o += ', winds: [' + lv.winds.map('Wind{ x0: ${n1(it.x0)}, y0: ${n1(it.y0)}, x1: ${n1(it.x1)}, y1: ${n1(it.y1)}, ax: ${n1(it.ax)} }').join(', ') + ']'
	}
	o += ', cuts: ${lv.cuts}'
	if lv.text != '' {
		o += ", text: '${lv.text}'"
	}
	return o + ' }'
}

struct Out {
	src string
	fl  [][]f32
	pl  []Cut
	r   f32
	q   f32
}

fn main() {
	sd := os.args[1] or { '7' }
	rand.seed(seed.time_seed_array(2).map(u32(sd.int() * 7919 + 13)))
	hs := ['static', 'swing', 'cart', 'vee']
	lands := ['pads', 'pit', 'boat', 'plat', 'mplat', 'shroom']
	mut flw := []string{}
	mut plans := []string{}
	mut log := []string{}
	pj := fn (p []Cut) string {
		mut o := []string{}
		for c in p {
			o << '${c.t:.3f},' + c.l.map('${it:.1f}').join(',')
		}
		return '[' + o.join(',') + ']'
	}
	for i, lv in levels_a {
		sc := judge(lv, 400)
		calm, _ := hang_track(lv)
		mut f := [][]f32{}
		for _ in 0 .. 14 {
			if i == 0 || f.len == 3 {
				break
			}
			o := judge(lv, 60)
			if o.robust > 0.6 {
				h := flowers_for(lv, o.plan)
				if h.len > f.len {
					f = h.clone()
				}
			}
		}
		flw << if f.len > 0 { arr(f) } else { '[][]f32{}' }
		plans << pj(sc.plan)
		log << '${i + 1} viet tay | rate ${sc.rate:.2f} robust ${sc.robust:.2f} hoa ${f.len} ${calm}'
	}
	mut src := []string{}
	for k in 0 .. 80 {
		world := k / 20 // 0..3 = vùng 2..5
		pos := k % 20
		dif := f32(pos) / 19
		mut n := if pos < 3 { 1 } else if pos % 5 == 4 { 3 } else { 1 + (pos + world) % 2 }
		mut mods := []string{}
		mut land := lands[(k * 5 + world) % 6]
		mut text := ''
		match world {
			0 {
				if pos == 0 {
					land = 'mplat'
					text = 'Tấm ván cũng biết chạy'
				} else if pos == 2 {
					mods << 'chain'
					text = 'Đoạn xích không cắt được, chém phần dây'
				} else if pos == 3 {
					mods << 'guard'
					n = 2
					text = 'Tấm sắt chặn đường chém'
				} else if pos > 3 {
					mods << ['chain', 'guard', 'crate'][pos % 3]
				}
			}
			1 {
				if pos == 0 {
					mods << 'wind'
					text = 'Gió sẽ đẩy người đang rơi'
				} else if pos == 2 {
					mods << 'balloon'
					text = 'Có bóng bay thì rơi chậm'
				} else {
					mods << ['wind', 'balloon'][pos % 2]
					if pos > 7 {
						mods << ['balloon', 'chain', 'wind', 'guard'][pos % 4]
					}
				}
			}
			2 {
				mods << if pos % 3 == 1 { 'wind' } else { 'burn' }
				if pos == 0 {
					text = 'Dây đang cháy, đừng để tự đứt'
				} else if pos > 4 {
					mods << ['chain', 'guard', 'balloon', 'crate'][pos % 4]
				}
			}
			else {
				mods << ['burn', 'wind', 'chain', 'guard'][pos % 4]
				mut m2 := ['balloon', 'burn', 'wind', 'crate', 'chain'][pos % 5]
				if m2 in mods {
					m2 = 'balloon'
				}
				mods << m2
				if pos == 19 {
					text = 'Màn cuối'
				}
			}
		}
		if 'crate' in mods && n == 1 {
			n = 2
		}
		lo := f32(0.5) - 0.42 * fmax(dif, f32(world) * 0.12)
		mut best := Out{}
		mut bestv := f32(-1)
		for t in 0 .. 1800 {
			mut hh := []string{}
			for _ in 0 .. n {
				hh << hs[rand.intn(4) or { 0 }]
			}
			if t == 900 { // không ra thì đổi kiểu chỗ đáp
				land = lands[rand.intn(6) or { 0 }]
			}
			lv := compose(Want{ n: n, hangs: hh, land: land, mods: mods, text: text })
			if !clean(lv) {
				continue
			}
			q := judge(lv, 60)
			if q.rate < 0.03 || q.robust < 0.7 || q.rate > 0.75 {
				continue
			}
			s := judge(lv, 240)
			if s.robust < 0.78 {
				continue
			}
			f := flowers_for(lv, s.plan)
			if f.len < 3 {
				continue
			}
			v := 1 - fmin(1, hyp(s.rate - lo * 0.6, 0) * 3) + s.robust * 0.4
			if v > bestv {
				bestv = v
				best = Out{ emit(lv), f, s.plan, s.rate, s.robust }
			}
			if bestv > 1.2 {
				break
			}
		}
		if bestv < 0 {
			println('KHONG RA ${k + 21} ${land} ${mods}')
			exit(1)
		}
		eprintln('${k + 21} ${bestv:.2f}')
		src << best.src
		flw << arr(best.fl)
		plans << pj(best.pl)
		log << '${k + 21} ${land} ${mods} n${n} | rate ${best.r:.2f} robust ${best.q:.2f}'
	}
	os.write_file('levels_b.out', "module main\n\n// Màn 21..100, sinh bởi gen/gen.v: đã đánh thử, lời giải chịu được lệch tay 0,1 giây.\nconst levels_b = [\n\t" + src.join(',\n\t') + ",\n]\n\n// Hoa vàng của từng màn, nằm trên đường rơi của lời giải.\nconst flowers = [\n\t" + flw.join(',\n\t') + ",\n]\n") or { panic(err) }
	os.write_file('plans.json', '[' + plans.join(',\n') + ']') or { panic(err) }
	println(log.join('\n'))
}
