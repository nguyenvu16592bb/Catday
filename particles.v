module main

import math
import velo.core
import velo.render

// Hạt hiệu ứng vẽ bằng code: một pool cố định tái dùng vòng tròn, một mesh thường + một mesh
// cộng sáng cho mọi hạt (2 lượt vẽ), trần 300 hạt để nhẹ trên điện thoại yếu.
// Hình hạt: tròn, chữ nhật (pháo giấy, sợi vụn, dăm gỗ), vệt sáng, sao, tim, giọt nước, vòng sóng.
const part_cap = 300

const sh_circle = 0
const sh_rect = 1
const sh_streak = 2
const sh_star = 3
const sh_heart = 4
const sh_drop = 5
const sh_ring = 6

struct Part {
mut:
	on    bool
	shape int
	add   bool // vẽ cộng sáng (tia lửa, lấp lánh)
	x     f32
	y     f32
	vx    f32
	vy    f32
	g     f32
	drag  f32 // phần vận tốc mất mỗi giây
	life  f32
	t     f32
	size  f32
	size1 f32
	rot   f32 // độ
	spin  f32 // độ/giây
	sway  f32 // biên độ lắc ngang (pháo giấy, tàn lửa)
	phase f32
	r     int
	gc    int
	b     int
	a0    f32 // độ mờ tối đa 0..255
}

struct Particles {
mut:
	pool []Part
	head int
	on   bool = true
	seed u32 = 12345
}

fn new_particles() Particles {
	return Particles{
		pool: []Part{len: part_cap}
	}
}

fn (mut p Particles) rnd(a f32, b f32) f32 {
	p.seed = (p.seed * 1103 + 12347) % 65521
	return a + (b - a) * f32(p.seed) / 65521
}

fn (mut p Particles) clear() {
	for mut q in p.pool {
		q.on = false
	}
}

fn (p &Particles) alive() int {
	mut n := 0
	for q in p.pool {
		if q.on {
			n++
		}
	}
	return n
}

// add ghi đè hạt cũ nhất khi pool đầy, không cấp phát thêm.
fn (mut p Particles) add(shape int, x f32, y f32, vx f32, vy f32, g f32, drag f32, life f32, size f32, size1 f32, rot f32, spin f32, sway f32, c core.Color, additive bool) {
	if !p.on {
		return
	}
	mut q := &p.pool[p.head]
	p.head = (p.head + 1) % part_cap
	q.on = true
	q.shape = shape
	q.add = additive
	q.x = x
	q.y = y
	q.vx = vx
	q.vy = vy
	q.g = g
	q.drag = drag
	q.life = life
	q.t = 0
	q.size = size
	q.size1 = size1
	q.rot = rot
	q.spin = spin
	q.sway = sway
	q.phase = p.rnd(0, 6.28)
	q.r = int(c.r)
	q.gc = int(c.g)
	q.b = int(c.b)
	q.a0 = f32(c.a)
}

fn (mut p Particles) update(dt f32) {
	for mut q in p.pool {
		if !q.on {
			continue
		}
		q.t += dt
		if q.t >= q.life {
			q.on = false
			continue
		}
		q.vy += q.g * dt
		k := fmax(0, 1 - q.drag * dt)
		q.vx *= k
		q.vy *= k
		q.x += (q.vx + q.sway * f32(math.sin(q.phase + q.t * 7))) * dt
		q.y += q.vy * dt
		q.rot += q.spin * dt
	}
}

// --- Các chùm hiệu ứng theo sự kiện của game ---

// Cắt dây: sợi vụn bay + tia sáng loé tại điểm cắt.
fn (mut p Particles) cut_burst(x f32, y f32) {
	for _ in 0 .. 10 {
		p.add(sh_rect, x, y, p.rnd(-190, 190), p.rnd(-260, -20), 780, 0.6, p.rnd(0.4, 0.8),
			p.rnd(7, 14), 6, p.rnd(0, 360), p.rnd(-540, 540), 0,
			[core.rgba(196, 154, 96, 255), core.rgba(150, 108, 62, 255), core.rgba(226, 196, 140, 255)][int(p.rnd(0, 2.99))],
			false)
	}
	for _ in 0 .. 8 {
		a := p.rnd(0, 6.28)
		sp := p.rnd(160, 420)
		p.add(sh_streak, x, y, sp * f32(math.cos(a)), sp * f32(math.sin(a)), 0, 3.2, p.rnd(0.16, 0.3),
			p.rnd(26, 48), 8, 0, 0, 0, core.rgba(255, 240, 180, 255), true)
	}
	p.add(sh_circle, x, y, 0, 0, 0, 0, 0.18, 16, 54, 0, 0, 0, core.rgba(255, 252, 220, 190), true)
}

// Tiếp đất: bụi lan hai bên; người được cứu thêm sao + tim bay lên, thùng thêm dăm gỗ.
fn (mut p Particles) land_burst(x f32, y f32, is_crate bool) {
	for i in 0 .. 12 {
		d := if i % 2 == 0 { f32(-1) } else { f32(1) }
		p.add(sh_circle, x + d * p.rnd(4, 34), y - p.rnd(0, 10), d * p.rnd(40, 170), p.rnd(-70, -6),
			-30, 2.4, p.rnd(0.45, 0.85), p.rnd(13, 24), p.rnd(34, 58), 0, 0, 0,
			core.rgba(216, 196, 160, 130), false)
	}
	if is_crate {
		for _ in 0 .. 6 {
			p.add(sh_rect, x + p.rnd(-30, 30), y - 6, p.rnd(-170, 170), p.rnd(-320, -90), 950, 0.4,
				p.rnd(0.4, 0.7), p.rnd(8, 15), 7, p.rnd(0, 360), p.rnd(-620, 620), 0,
				core.rgba(166, 116, 64, 255), false)
		}
		return
	}
	for _ in 0 .. 3 {
		p.add(sh_star, x + p.rnd(-38, 38), y - p.rnd(70, 120), p.rnd(-36, 36), p.rnd(-120, -60), -60,
			0.8, p.rnd(0.7, 1.1), p.rnd(15, 22), 10, p.rnd(0, 72), p.rnd(-160, 160), 0,
			core.rgba(255, 205, 64, 255), true)
	}
	for _ in 0 .. 2 {
		p.add(sh_heart, x + p.rnd(-34, 34), y - p.rnd(84, 128), p.rnd(-26, 26), p.rnd(-105, -62), -46,
			0.8, p.rnd(0.9, 1.3), p.rnd(17, 24), 15, p.rnd(-16, 16), p.rnd(-40, 40), 18,
			core.rgba(244, 114, 152, 255), false)
	}
}

// Thùng nảy: bụi nhỏ + dăm gỗ.
fn (mut p Particles) bounce_burst(x f32, y f32) {
	for i in 0 .. 6 {
		d := if i % 2 == 0 { f32(-1) } else { f32(1) }
		p.add(sh_circle, x + d * p.rnd(16, 44), y - 4, d * p.rnd(50, 140), p.rnd(-52, -8), -20, 2.6,
			p.rnd(0.35, 0.6), p.rnd(10, 18), p.rnd(26, 42), 0, 0, 0, core.rgba(216, 196, 160, 120), false)
	}
	for _ in 0 .. 3 {
		p.add(sh_rect, x + p.rnd(-34, 34), y - 8, p.rnd(-140, 140), p.rnd(-260, -80), 950, 0.4,
			p.rnd(0.35, 0.6), p.rnd(7, 12), 6, p.rnd(0, 360), p.rnd(-560, 560), 0,
			core.rgba(166, 116, 64, 255), false)
	}
}

// Rơi nước: giọt bắn tung + bọt + vòng sóng lan.
fn (mut p Particles) splash_burst(x f32, y f32) {
	for _ in 0 .. 24 {
		p.add(sh_drop, x + p.rnd(-30, 30), y - 2, p.rnd(-230, 230), p.rnd(-580, -190), 1250, 0.25,
			p.rnd(0.55, 0.95), p.rnd(11, 19), 8, 0, 0, 0,
			[core.rgba(96, 190, 238, 255), core.rgba(150, 220, 250, 255), core.rgba(70, 160, 226, 255)][int(p.rnd(0, 2.99))],
			false)
	}
	for _ in 0 .. 9 {
		p.add(sh_circle, x + p.rnd(-52, 52), y - p.rnd(0, 8), p.rnd(-90, 90), p.rnd(-130, -30), 420,
			1.4, p.rnd(0.4, 0.75), p.rnd(9, 17), p.rnd(20, 34), 0, 0, 0, core.rgba(255, 255, 255, 215),
			false)
	}
	p.add(sh_ring, x, y + 6, 0, 0, 0, 0, 0.85, 26, 150, 0, 0, 0, core.rgba(230, 248, 255, 210), false)
	p.add(sh_ring, x, y + 6, 0, 0, 0, 0, 1.15, 14, 210, 0, 0, 0, core.rgba(190, 232, 252, 160), false)
}

// Tàn lửa bay lên từ chỗ dây đang cháy (gọi theo nhịp, mỗi lần 1 hạt).
fn (mut p Particles) ember(x f32, y f32) {
	p.add(sh_circle, x + p.rnd(-7, 7), y + p.rnd(-4, 6), p.rnd(-26, 26), p.rnd(-150, -70), -130, 0.7,
		p.rnd(0.5, 1.0), p.rnd(5, 10), 2, 0, 0, 42,
		[core.rgba(255, 150, 46, 255), core.rgba(255, 196, 64, 255), core.rgba(255, 104, 36, 255)][int(p.rnd(0, 2.99))],
		true)
}

// Dây cháy đứt: chùm tàn lửa + tia lửa.
fn (mut p Particles) burnt_burst(x f32, y f32) {
	for _ in 0 .. 14 {
		p.ember(x, y)
	}
	for _ in 0 .. 6 {
		a := p.rnd(0, 6.28)
		sp := p.rnd(120, 330)
		p.add(sh_streak, x, y, sp * f32(math.cos(a)), sp * f32(math.sin(a)) - 60, 260, 1.6,
			p.rnd(0.25, 0.45), p.rnd(22, 40), 7, 0, 0, 0, core.rgba(255, 170, 60, 255), true)
	}
}

// Chạm gai: lóe đỏ trắng + sao choáng.
fn (mut p Particles) thorn_burst(x f32, y f32) {
	for _ in 0 .. 10 {
		a := p.rnd(0, 6.28)
		sp := p.rnd(170, 430)
		p.add(sh_streak, x, y, sp * f32(math.cos(a)), sp * f32(math.sin(a)), 320, 2.2, p.rnd(0.2, 0.38),
			p.rnd(26, 46), 8, 0, 0, 0,
			[core.rgba(255, 92, 82, 255), core.rgba(255, 240, 230, 255)][int(p.rnd(0, 1.99))], true)
	}
	for _ in 0 .. 5 {
		p.add(sh_star, x + p.rnd(-30, 30), y - p.rnd(24, 70), p.rnd(-70, 70), p.rnd(-190, -70), 380, 0.8,
			p.rnd(0.5, 0.8), p.rnd(14, 20), 9, p.rnd(0, 72), p.rnd(-260, 260), 0,
			core.rgba(255, 226, 120, 255), true)
	}
	p.add(sh_circle, x, y, 0, 0, 0, 0, 0.2, 20, 74, 0, 0, 0, core.rgba(255, 120, 100, 170), true)
}

// Thu hoa: sao vàng lấp lánh + cánh hoa hồng.
fn (mut p Particles) flower_burst(x f32, y f32) {
	for _ in 0 .. 12 {
		a := p.rnd(0, 6.28)
		sp := p.rnd(50, 210)
		p.add(sh_star, x, y, sp * f32(math.cos(a)), sp * f32(math.sin(a)) - 50, 130, 1.7,
			p.rnd(0.5, 0.9), p.rnd(13, 21), 7, p.rnd(0, 72), p.rnd(-220, 220), 0,
			core.rgba(255, 214, 84, 255), true)
	}
	for _ in 0 .. 6 {
		p.add(sh_circle, x, y, p.rnd(-130, 130), p.rnd(-190, -40), 300, 1.1, p.rnd(0.6, 1.0),
			p.rnd(9, 14), 7, 0, 0, 30, core.rgba(250, 168, 196, 235), false)
	}
}

// Thắng màn: pháo giấy nhiều màu rơi flutter + sao/tim.
fn (mut p Particles) confetti(x f32, y f32, n int) {
	cols := [core.rgba(244, 114, 152, 255), core.rgba(96, 190, 238, 255), core.rgba(255, 205, 64, 255),
		core.rgba(120, 214, 120, 255), core.rgba(176, 140, 240, 255), core.rgba(255, 150, 80, 255)]
	for _ in 0 .. n {
		p.add(sh_rect, x + p.rnd(-46, 46), y + p.rnd(-16, 16), p.rnd(-260, 260), p.rnd(-560, -230), 560,
			1.15, p.rnd(1.5, 2.4), p.rnd(11, 18), 12, p.rnd(0, 360), p.rnd(-560, 560), 74,
			cols[int(p.rnd(0, 5.99))], false)
	}
}

// Chém trúng xích/tấm sắt: tia kim loại.
fn (mut p Particles) clang_burst(x f32, y f32) {
	for _ in 0 .. 9 {
		a := p.rnd(0, 6.28)
		sp := p.rnd(200, 470)
		p.add(sh_streak, x, y, sp * f32(math.cos(a)), sp * f32(math.sin(a)), 520, 1.8, p.rnd(0.2, 0.4),
			p.rnd(24, 44), 7, 0, 0, 0, core.rgba(255, 230, 160, 255), true)
	}
}

// Nảy nấm: lá xanh + sao.
fn (mut p Particles) boing_burst(x f32, y f32) {
	for _ in 0 .. 8 {
		p.add(sh_circle, x + p.rnd(-44, 44), y, p.rnd(-170, 170), p.rnd(-330, -110), 620, 0.9,
			p.rnd(0.5, 0.85), p.rnd(9, 15), 7, 0, 0, 36, core.rgba(140, 220, 130, 235), false)
	}
	for _ in 0 .. 4 {
		p.add(sh_star, x + p.rnd(-36, 36), y - 12, p.rnd(-120, 120), p.rnd(-360, -180), 560, 0.9,
			p.rnd(0.5, 0.8), p.rnd(13, 19), 8, p.rnd(0, 72), p.rnd(-240, 240), 0,
			core.rgba(255, 226, 120, 255), true)
	}
}

// Vệt mờ khi đu nhanh: bóng tròn mờ để lại sau lưng.
fn (mut p Particles) trail(x f32, y f32) {
	p.add(sh_circle, x, y, 0, 0, 0, 0, 0.38, 40, 12, 0, 0, 0, core.rgba(255, 255, 255, 34), false)
}

// Lấp lánh ở đầu ngón tay khi kéo chém.
fn (mut p Particles) drag_spark(x f32, y f32) {
	p.add(sh_star, x + p.rnd(-8, 8), y + p.rnd(-8, 8), p.rnd(-36, 36), p.rnd(-36, 36), 0, 1.6,
		p.rnd(0.28, 0.45), p.rnd(9, 15), 5, p.rnd(0, 72), p.rnd(-180, 180), 0,
		core.rgba(190, 236, 255, 255), true)
}

// Bụi trượt khi đáp còn đà.
fn (mut p Particles) slide_dust(x f32, y f32) {
	for _ in 0 .. 3 {
		p.add(sh_circle, x + p.rnd(-18, 18), y - 6, p.rnd(-70, 70), p.rnd(-70, -18), 160, 1.4,
			p.rnd(0.35, 0.6), p.rnd(12, 20), 26, 0, 0, 0, core.rgba(232, 220, 196, 150), false)
	}
}

// Bùng hạt khi item kích hoạt, màu theo nhóm item.
fn (mut p Particles) item_burst(x f32, y f32, kind int) {
	c := match kind {
		it_spring, it_cushion, it_star, it_key, it_elastic { core.rgba(255, 205, 80, 255) }
		it_fan, it_ice, it_shield, it_portal, it_mirror, it_umbrella { core.rgba(140, 225, 250, 255) }
		it_magnet, it_heart, it_bomb, it_firering { core.rgba(255, 120, 105, 255) }
		it_gravity, it_blackhole, it_clock { core.rgba(190, 150, 255, 255) }
		it_honey, it_conveyor, it_cannon, it_rocket { core.rgba(255, 175, 70, 255) }
		else { core.rgba(170, 235, 160, 255) }
	}
	for _ in 0 .. 12 {
		p.add(sh_star, x + p.rnd(-16, 16), y + p.rnd(-16, 16), p.rnd(-230, 230), p.rnd(-300, 60),
			560, 1.1, p.rnd(0.4, 0.8), p.rnd(11, 19), 6, p.rnd(0, 72), p.rnd(-280, 280), 0, c, true)
	}
	for _ in 0 .. 7 {
		p.add(sh_circle, x + p.rnd(-24, 24), y + p.rnd(-10, 18), p.rnd(-160, 160), p.rnd(-190, 30),
			420, 1.3, p.rnd(0.4, 0.75), p.rnd(8, 15), 5, 0, 0, 0, c, false)
	}
	p.add(sh_ring, x, y, 0, 0, 0, 0, 0.42, 18, 74, 0, 0, 0, c, true)
}

// --- Vẽ ---

// ParticlePainter gộp mọi hạt thành 2 mesh (thường + cộng sáng), màu theo từng đỉnh.
pub struct ParticlePainter {
	core.Component
pub mut:
	game &GameController = unsafe { nil } @['hide']
}

pub fn (pp &ParticlePainter) meshes() []render.TexturedMesh {
	if pp.game == unsafe { nil } {
		return []
	}
	mut pos := []f32{}
	mut col := []core.Color{}
	mut idx := []int{}
	mut apos := []f32{}
	mut acol := []core.Color{}
	mut aidx := []int{}
	for q in pp.game.parts.pool {
		if !q.on {
			continue
		}
		if q.add {
			part_geo(q, mut apos, mut acol, mut aidx)
		} else {
			part_geo(q, mut pos, mut col, mut idx)
		}
	}
	mut out := []render.TexturedMesh{}
	if idx.len > 0 {
		out << render.TexturedMesh{
			positions: pos
			colors:    col
			indices:   idx
		}
	}
	if aidx.len > 0 {
		out << render.TexturedMesh{
			positions: apos
			colors:    acol
			indices:   aidx
			additive:  true
		}
	}
	return out
}

fn part_geo(q Part, mut pos []f32, mut col []core.Color, mut idx []int) {
	k := q.t / q.life
	e := 1 - (1 - k) * (1 - k) // ease-out cho cỡ hạt
	s := q.size + (q.size1 - q.size) * e
	fade := fmin(1, (1 - k) * 2.4) * fmin(1, k * 9 + 0.25)
	c := core.rgba(u8(q.r), u8(q.gc), u8(q.b), u8(q.a0 * fade))
	base := pos.len / 2
	match q.shape {
		sh_rect {
			rot_quad(q.x, q.y, s, s * 0.62, q.rot, c, mut pos, mut col, mut idx)
		}
		sh_streak {
			ang := f32(math.atan2(q.vy, q.vx)) * 57.2958
			rot_quad(q.x, q.y, s, fmax(2.2, s * 0.15), ang, c, mut pos, mut col, mut idx)
		}
		sh_ring {
			seg := 18
			for i in 0 .. seg {
				a0 := f32(i) / f32(seg) * 6.2832
				a1 := f32(i + 1) / f32(seg) * 6.2832
				for pt in [[f32(math.cos(a0)), f32(math.sin(a0)) * 0.3, f32(1)],
					[f32(math.cos(a1)), f32(math.sin(a1)) * 0.3, f32(1)],
					[f32(math.cos(a1)), f32(math.sin(a1)) * 0.3, f32(0.8)],
					[f32(math.cos(a0)), f32(math.sin(a0)) * 0.3, f32(0.8)]] {
					pos << [q.x + pt[0] * s * pt[2], q.y + pt[1] * s * pt[2]]
					col << c
				}
				b := base + i * 4
				idx << [b, b + 1, b + 2, b, b + 2, b + 3]
			}
		}
		else {
			// quạt tam giác quanh tâm: tròn / sao / tim / giọt
			mut pts := []f32{}
			match q.shape {
				sh_star {
					for i in 0 .. 10 {
						a := q.rot * 0.0174533 + f32(i) * 0.6283 - 1.5708
						rr := if i % 2 == 0 { s * 0.5 } else { s * 0.22 }
						pts << [f32(math.cos(a)) * rr, f32(math.sin(a)) * rr]
					}
				}
				sh_heart {
					for i in 0 .. 16 {
						a := f32(i) / 16 * 6.2832
						sn := f32(math.sin(a))
						hx := 16 * sn * sn * sn
						hy := -(13 * f32(math.cos(a)) - 5 * f32(math.cos(2 * a)) - 2 * f32(math.cos(3 * a)) - f32(math.cos(4 * a)))
						ca := f32(math.cos(q.rot * 0.0174533))
						sa := f32(math.sin(q.rot * 0.0174533))
						pts << [(hx * ca - hy * sa) * s / 34, (hx * sa + hy * ca) * s / 34]
					}
				}
				sh_drop {
					ang := f32(math.atan2(q.vy, q.vx)) + 1.5708 // mũi giọt ngược hướng bay
					ca := f32(math.cos(ang))
					sa := f32(math.sin(ang))
					for pt in [[f32(0), -s * 0.62], [s * 0.34, s * 0.05], [s * 0.3, s * 0.34],
						[f32(0), s * 0.48], [-s * 0.3, s * 0.34], [-s * 0.34, s * 0.05]] {
						pts << [pt[0] * ca - pt[1] * sa, pt[0] * sa + pt[1] * ca]
					}
				}
				else {
					for i in 0 .. 10 {
						a := f32(i) / 10 * 6.2832
						pts << [f32(math.cos(a)) * s * 0.5, f32(math.sin(a)) * s * 0.5]
					}
				}
			}
			n := pts.len / 2
			pos << [q.x, q.y]
			col << c
			for i in 0 .. n {
				pos << [q.x + pts[i * 2], q.y + pts[i * 2 + 1]]
				col << c
			}
			for i in 0 .. n {
				idx << [base, base + 1 + i, base + 1 + (i + 1) % n]
			}
		}
	}
}

fn rot_quad(x f32, y f32, w f32, h f32, rot f32, c core.Color, mut pos []f32, mut col []core.Color, mut idx []int) {
	ca := f32(math.cos(rot * 0.0174533))
	sa := f32(math.sin(rot * 0.0174533))
	base := pos.len / 2
	for pt in [[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]] {
		pos << [x + pt[0] * ca - pt[1] * sa, y + pt[0] * sa + pt[1] * ca]
		col << c
	}
	idx << [base, base + 1, base + 2, base, base + 2, base + 3]
}
