module main

import math
import velo.core
import velo.render

// Vẽ 32 item v1.5 bằng hình khối/màu code (không emoji, không ảnh mới).
// layer 0: vùng/ván/bệ sau lưng nhân vật; layer 1: vật nhặt + đồ đeo trên người.
pub struct ItemPainter {
	core.Component
pub mut:
	game  &GameController = unsafe { nil } @['hide']
	layer int             @['hide']
}

fn col(r int, g int, b int, a int) core.Color {
	return core.rgba(u8(r), u8(g), u8(b), u8(a))
}

fn rect_m(cx f32, cy f32, w f32, h f32, c core.Color) render.TexturedMesh {
	return render.TexturedMesh{
		positions: [cx - w / 2, cy - h / 2, cx + w / 2, cy - h / 2, cx + w / 2, cy + h / 2, cx - w / 2, cy + h / 2]
		indices:   [0, 1, 2, 0, 2, 3]
		color:     c
	}
}

fn circle_m(cx f32, cy f32, r f32, c core.Color) render.TexturedMesh {
	seg := 20
	mut pos := [cx, cy]
	mut idx := []int{}
	for i in 0 .. seg + 1 {
		a := f32(i) / f32(seg) * 6.2832
		pos << cx + r * f32(math.cos(a))
		pos << cy + r * f32(math.sin(a))
		if i < seg {
			idx << [0, i + 1, i + 2]
		}
	}
	return render.TexturedMesh{ positions: pos, indices: idx, color: c }
}

fn ring_m(cx f32, cy f32, r f32, w f32, c core.Color, phase f32) render.TexturedMesh {
	seg := 26
	mut pos := []f32{}
	mut idx := []int{}
	for i in 0 .. seg {
		a0 := phase + f32(i) / f32(seg) * 6.2832
		a1 := phase + f32(i + 1) / f32(seg) * 6.2832
		k := pos.len / 2
		pos << [cx + (r - w) * f32(math.cos(a0)), cy + (r - w) * f32(math.sin(a0)),
			cx + r * f32(math.cos(a0)), cy + r * f32(math.sin(a0)),
			cx + r * f32(math.cos(a1)), cy + r * f32(math.sin(a1)),
			cx + (r - w) * f32(math.cos(a1)), cy + (r - w) * f32(math.sin(a1))]
		idx << [k, k + 1, k + 2, k, k + 2, k + 3]
	}
	return render.TexturedMesh{ positions: pos, indices: idx, color: c }
}

fn tri_m(ax f32, ay f32, bx f32, by f32, cx f32, cy f32, c core.Color) render.TexturedMesh {
	return render.TexturedMesh{
		positions: [ax, ay, bx, by, cx, cy]
		indices:   [0, 1, 2]
		color:     c
	}
}

fn star_m(cx f32, cy f32, r f32, c core.Color, phase f32) render.TexturedMesh {
	mut pos := [cx, cy]
	mut idx := []int{}
	for i in 0 .. 11 {
		a := phase + f32(i) / 10 * 6.2832 - 1.5708
		rr := if i % 2 == 0 { r } else { r * 0.48 }
		pos << cx + rr * f32(math.cos(a))
		pos << cy + rr * f32(math.sin(a))
		if i < 10 {
			idx << [0, i + 1, i + 2]
		}
	}
	return render.TexturedMesh{ positions: pos, indices: idx, color: c }
}

fn item_layer(kind int) int {
	// đệm hơi/băng chuyền nằm ở mặt đất trên bãi gai/mép nước: vẽ lớp trước
	// kẻo gai và nước lớp trước che mất (kiểm sâu v1.5.1, màn 24/57/62)
	return if kind in [it_magnet, it_shield, it_bubble, it_glider, it_star, it_heart, it_clock,
		it_umbrella, it_rocket, it_portal, it_firering, it_blackhole, it_cushion, it_conveyor] {
		1
	} else {
		0
	}
}

pub fn (p &ItemPainter) meshes() []render.TexturedMesh {
	if p.game == unsafe { nil } {
		return []
	}
	g := p.game
	s := &g.sim
	t := g.time
	mut out := []render.TexturedMesh{}
	for k, it in s.lv.items {
		if item_layer(it.kind) != p.layer {
			continue
		}
		st := s.items[k]
		bob := 5 * f32(math.sin(t * 2.6 + f32(k) * 1.7))
		match it.kind {
			it_spring {
				sq := 1 - st.t * 0.45
				out << rect_m(it.x, it.y - 4, 96, 10, col(70, 80, 92, 255))
				mut px := it.x - 34
				mut py := it.y - 8
				for i in 1 .. 6 {
					nx := it.x - 34 + f32(i) * 13.6
					ny := it.y - 8 - (if i % 2 == 1 { f32(30) } else { f32(6) }) * sq
					out << quad(px, py, nx, ny, 4.5, col(230, 90, 70, 255))
					px = nx
					py = ny
				}
				out << rect_m(it.x, it.y - 40 * sq, 92, 13, col(245, 120, 80, 255))
				out << tri_m(it.x + if it.a > 0 { f32(30) } else { f32(-30) }, it.y - 62 * sq,
					it.x + if it.a > 0 { f32(52) } else { f32(-52) }, it.y - 50 * sq,
					it.x + if it.a > 0 { f32(30) } else { f32(-30) }, it.y - 38 * sq, col(255, 210, 80, 255))
			}
			it_fan {
				out << rect_m(it.x, it.y, it.a * 2, it.b * 2, col(120, 215, 245, 52))
				for i in 0 .. 4 {
					yy := it.y + it.b - f32(math.fmod(t * 260 + f32(i) * 118, it.b * 2))
					out << quad(it.x - it.a * 0.55, yy, it.x - it.a * 0.2, yy - 26, 3.5, col(255, 255, 255, 150))
					out << quad(it.x + it.a * 0.2, yy - 40, it.x + it.a * 0.55, yy - 66, 3.5, col(255, 255, 255, 150))
				}
				by := it.y + it.b - 26
				out << rect_m(it.x, by + 16, 86, 30, col(66, 96, 120, 255))
				out << circle_m(it.x, by, 30, col(90, 130, 160, 255))
				for i in 0 .. 3 {
					a := t * 14 + f32(i) * 2.094
					out << quad(it.x, by, it.x + 25 * f32(math.cos(a)), by + 25 * f32(math.sin(a)), 6, col(225, 245, 255, 255))
				}
				out << circle_m(it.x, by, 8, col(255, 210, 90, 255))
			}
			it_magnet {
				if !st.used {
					y := it.y + bob
					out << rect_m(it.x - 20, y + 8, 20, 52, col(225, 60, 55, 255))
					out << rect_m(it.x + 20, y + 8, 20, 52, col(225, 60, 55, 255))
					out << rect_m(it.x, y - 20, 60, 22, col(225, 60, 55, 255))
					out << rect_m(it.x - 20, y + 30, 20, 14, col(245, 245, 245, 255))
					out << rect_m(it.x + 20, y + 30, 20, 14, col(245, 245, 245, 255))
					out << ring_m(it.x, y, 52 + 6 * f32(math.sin(t * 4)), 3, col(255, 120, 110, 130), t * 1.5)
				}
			}
			it_portal {
				for q in [[it.x, it.y, f32(165), f32(90), f32(245)], [it.a, it.b, f32(70), f32(205), f32(245)]] {
					out << circle_m(q[0], q[1], 40, col(int(q[2]), int(q[3]), int(q[4]), 70))
					out << ring_m(q[0], q[1], 47, 9, col(int(q[2]), int(q[3]), int(q[4]), 255), t * 2.2)
					out << ring_m(q[0], q[1], 30, 5, col(255, 255, 255, 200), -t * 3.1)
				}
			}
			it_ice {
				out << rect_m(it.x, ground_y - 7, it.a * 2, 15, col(175, 230, 250, 235))
				out << rect_m(it.x, ground_y - 14, it.a * 2, 4, col(255, 255, 255, 255))
				for i in 0 .. 5 {
					xx := it.x - it.a + 24 + f32(i) * (it.a * 2 - 48) / 4
					out << quad(xx - 16, ground_y - 6, xx + 16, ground_y - 10, 2.4, col(255, 255, 255, 190))
				}
			}
			it_shield, it_bubble {
				if !st.used {
					y := it.y + bob
					c := if it.kind == it_shield { col(110, 220, 250, 90) } else { col(255, 170, 220, 90) }
					out << circle_m(it.x, y, 40, c)
					out << ring_m(it.x, y, 42, 5, col(255, 255, 255, 230), t * 1.2)
					out << circle_m(it.x - 14, y - 16, 9, col(255, 255, 255, 200))
					if it.kind == it_shield {
						out << tri_m(it.x, y - 20, it.x + 17, y - 8, it.x + 17, y + 14, col(70, 160, 235, 255))
						out << tri_m(it.x, y - 20, it.x - 17, y - 8, it.x - 17, y + 14, col(70, 160, 235, 255))
						out << tri_m(it.x - 17, y + 14, it.x + 17, y + 14, it.x, y + 26, col(70, 160, 235, 255))
					}
				}
			}
			it_elastic {
				out << rect_m(it.x, it.y - 16, 74, 16, col(96, 74, 52, 255))
				out << circle_m(it.x, it.y, 13, col(245, 180, 60, 255))
				out << ring_m(it.x, it.y, 20, 5, col(200, 130, 40, 255), 0)
				for b in s.who {
					if b.bungee == k {
						out << quad(it.x, it.y, b.rx, b.ry + 40, 4, col(245, 180, 60, 255))
					}
				}
			}
			it_seesaw {
				a := st.ang * f32(math.pi) / 180
				dx := f32(math.cos(a)) * it.a
				dy := f32(math.sin(a)) * it.a
				out << tri_m(it.x - 30, ground_y, it.x + 30, ground_y, it.x, it.y + 14, col(120, 86, 56, 255))
				out << quad(it.x - dx, it.y - dy, it.x + dx, it.y + dy, 11, col(196, 132, 74, 255))
				out << quad(it.x - dx, it.y - dy - 8, it.x + dx, it.y + dy - 8, 4, col(240, 190, 120, 255))
				out << circle_m(it.x, it.y + 4, 11, col(80, 60, 44, 255))
			}
			it_elevator {
				top := it.y + it.b * f32(math.sin(it.c * s.rtime))
				out << quad(it.x - it.a - 12, it.y - it.b - 60, it.x - it.a - 12, ground_y, 4, col(90, 100, 112, 200))
				out << quad(it.x + it.a + 12, it.y - it.b - 60, it.x + it.a + 12, ground_y, 4, col(90, 100, 112, 200))
				out << quad(it.x, 300, it.x, top - 8, 3, col(70, 78, 88, 220))
				out << rect_m(it.x, top + 13, it.a * 2 + 18, 26, col(88, 140, 175, 255))
				out << rect_m(it.x, top + 2, it.a * 2 + 18, 6, col(255, 205, 80, 255))
				out << tri_m(it.x - 13, top + 34, it.x + 13, top + 34, it.x, top + 18, col(255, 255, 255, 220))
			}
			it_gravity {
				out << rect_m(it.x, it.y, it.a * 2, it.b * 2, col(150, 105, 235, 56))
				for i in 0 .. 5 {
					xx := it.x - it.a + 34 + f32(i) * (it.a * 2 - 68) / 4
					yy := it.y + it.b - 30 - f32(math.fmod(t * 150 + f32(i) * 83, it.b * 2 - 60))
					out << quad(xx, yy + 22, xx, yy, 4, col(205, 180, 255, 210))
					out << tri_m(xx - 11, yy + 4, xx + 11, yy + 4, xx, yy - 15, col(205, 180, 255, 230))
				}
			}
			it_bomb {
				if !st.used {
					out << circle_m(it.x, it.y - 36, 38, col(52, 56, 66, 255))
					out << rect_m(it.x, it.y - 36, 78, 15, col(225, 70, 55, 255))
					out << rect_m(it.x, it.y - 72, 20, 13, col(120, 86, 52, 255))
					fl := 8 + 5 * f32(math.sin(t * 17))
					out << circle_m(it.x + 12, it.y - 84, fl, col(255, 170, 50, 255))
					out << circle_m(it.x + 12, it.y - 84, fl * 0.5, col(255, 240, 160, 255))
					out << star_m(it.x, it.y - 36, 17, col(255, 230, 120, 255), 0)
				}
			}
			it_glider {
				if !st.used {
					y := it.y + bob
					out << quad(it.x - 58, y - 6, it.x, y - 24, 8, col(245, 150, 60, 255))
					out << quad(it.x, y - 24, it.x + 58, y - 6, 8, col(245, 150, 60, 255))
					out << quad(it.x, y - 20, it.x, y + 18, 5, col(120, 80, 50, 255))
					out << rect_m(it.x, y + 22, 34, 10, col(90, 140, 190, 255))
				}
			}
			it_star {
				if !st.used {
					out << star_m(it.x, it.y + bob, 40, col(255, 205, 45, 255), t * 1.8)
					out << star_m(it.x, it.y + bob, 24, col(255, 240, 150, 255), t * 1.8)
				}
			}
			it_conveyor {
				out << rect_m(it.x, ground_y - 10, it.a * 2, 21, col(62, 68, 80, 255))
				for i in 0 .. 6 {
					mut xx := it.x - it.a + 18 + f32(math.fmod(f32(i) * 42 + t * it.b, it.a * 2 - 20))
					if xx > it.x + it.a - 12 {
						xx -= it.a * 2 - 20
					}
					d := if it.b > 0 { f32(1) } else { f32(-1) }
					out << tri_m(xx - 9 * d, ground_y - 19, xx - 9 * d, ground_y - 2, xx + 11 * d, ground_y - 10, col(255, 205, 80, 255))
				}
				out << circle_m(it.x - it.a + 4, ground_y - 10, 13, col(140, 150, 165, 255))
				out << circle_m(it.x + it.a - 4, ground_y - 10, 13, col(140, 150, 165, 255))
			}
			it_rotbar {
				a := (it.c + it.b * s.rtime) * f32(math.pi) / 180
				dx := f32(math.cos(a)) * it.a
				dy := f32(math.sin(a)) * it.a
				out << quad(it.x - dx, it.y - dy, it.x + dx, it.y + dy, 13, col(150, 96, 60, 255))
				out << circle_m(it.x - dx, it.y - dy, 21, col(225, 70, 55, 255))
				out << circle_m(it.x + dx, it.y + dy, 21, col(245, 245, 245, 255))
				out << circle_m(it.x, it.y, 17, col(70, 78, 90, 255))
				out << ring_m(it.x, it.y, it.a + 24, 3, col(255, 255, 255, 90), t)
			}
			it_honey {
				out << rect_m(it.x, it.y, it.a * 2, it.b * 2, col(245, 175, 45, 105))
				for i in 0 .. 6 {
					xx := it.x - it.a + 20 + f32(i) * (it.a * 2 - 40) / 5
					dl := 26 + 18 * f32(math.sin(t * 2 + f32(i) * 2.1))
					out << quad(xx, it.y + it.b - 6, xx, it.y + it.b + dl, 7, col(245, 175, 45, 190))
					out << circle_m(xx, it.y + it.b + dl, 9, col(255, 200, 70, 220))
				}
				out << rect_m(it.x, it.y - it.b, it.a * 2 + 14, 16, col(160, 105, 40, 255))
			}
			it_cannon {
				d := if it.a > 0 { f32(1) } else { f32(-1) }
				out << rect_m(it.x, ground_y - 14, 92, 28, col(96, 74, 52, 255))
				out << circle_m(it.x - 26 * d, ground_y - 24, 24, col(70, 52, 38, 255))
				out << circle_m(it.x + 26 * d, ground_y - 24, 24, col(70, 52, 38, 255))
				out << quad(it.x - 12 * d, ground_y - 52, it.x + 58 * d, ground_y - 118, 25, col(58, 64, 78, 255))
				out << circle_m(it.x + 58 * d, ground_y - 118, 17, col(35, 38, 48, 255))
				out << star_m(it.x, ground_y - 62, 15, col(255, 205, 80, 255), 0)
			}
			it_cushion {
				sq := 1 - st.t * 0.4
				out << rect_m(it.x, it.y - 17 * sq, it.a * 2, 34 * sq, col(250, 130, 170, 255))
				out << circle_m(it.x - it.a, it.y - 17 * sq, 17 * sq, col(250, 130, 170, 255))
				out << circle_m(it.x + it.a, it.y - 17 * sq, 17 * sq, col(250, 130, 170, 255))
				out << rect_m(it.x, it.y - 30 * sq, it.a * 2 - 16, 7, col(255, 200, 220, 255))
			}
			it_blackhole {
				out << ring_m(it.x, it.y, 66, 10, col(150, 90, 235, 200), t * 2.6)
				out << ring_m(it.x, it.y, 50, 7, col(90, 200, 250, 190), -t * 3.4)
				out << circle_m(it.x, it.y, 36, col(18, 14, 34, 255))
				out << circle_m(it.x - 9, it.y - 9, 8, col(70, 55, 120, 255))
			}
			it_cloud {
				if !st.used {
					alpha := int(245 * (1 - st.t / 1.15 * 0.55))
					for q in [[f32(-52), f32(6), f32(34)], [f32(-18), f32(-10), f32(44)], [f32(22), f32(-8), f32(40)], [f32(54), f32(8), f32(30)]] {
						out << circle_m(it.x + q[0] * it.a / 80, it.y + 16 + q[1], q[2], col(255, 255, 255, alpha))
					}
					out << rect_m(it.x, it.y + 22, it.a * 2, 30, col(255, 255, 255, alpha))
				}
			}
			it_switch {
				// cổng: ván chắn, mở thì mờ đi
				ga := if st.open { 55 } else { 255 }
				out << rect_m(it.a, it.b + 13, it.c * 2, 26, col(120, 130, 145, ga))
				for i in 0 .. 5 {
					xx := it.a - it.c + 16 + f32(i) * (it.c * 2 - 32) / 4
					out << quad(xx - 10, it.b + 24, xx + 10, it.b + 2, 6, col(245, 190, 60, ga))
				}
				// công tắc
				y := it.y + bob
				out << rect_m(it.x, y + 24, 58, 16, col(80, 88, 100, 255))
				out << circle_m(it.x, y + 8, 21, if st.open { col(90, 215, 110, 255) } else { col(235, 70, 60, 255) })
				out << circle_m(it.x - 6, y + 1, 7, col(255, 255, 255, 210))
			}
			it_key {
				wa := if st.open { 60 } else { 255 }
				out << rect_m(it.a, (it.b + it.c) / 2, 34, it.c - it.b, col(105, 115, 130, wa))
				for i in 0 .. 6 {
					yy := it.b + 30 + f32(i) * (it.c - it.b - 50) / 5
					out << rect_m(it.a, yy, 40, 7, col(80, 90, 105, wa))
				}
				out << circle_m(it.a, (it.b + it.c) / 2, 21, col(245, 195, 60, wa))
				out << rect_m(it.a, (it.b + it.c) / 2 + 14, 10, 24, col(120, 88, 30, wa))
				if !st.open {
					y := it.y + bob
					out << ring_m(it.x - 22, y, 19, 8, col(245, 195, 60, 255), 0)
					out << quad(it.x - 6, y, it.x + 40, y, 8, col(245, 195, 60, 255))
					out << quad(it.x + 26, y, it.x + 26, y + 17, 7, col(245, 195, 60, 255))
					out << quad(it.x + 40, y, it.x + 40, y + 22, 7, col(245, 195, 60, 255))
				}
			}
			it_heart {
				if !st.used {
					y := it.y + bob
					out << circle_m(it.x - 17, y - 10, 20, col(240, 80, 105, 255))
					out << circle_m(it.x + 17, y - 10, 20, col(240, 80, 105, 255))
					out << tri_m(it.x - 34, y - 2, it.x + 34, y - 2, it.x, y + 38, col(240, 80, 105, 255))
					out << circle_m(it.x - 15, y - 17, 7, col(255, 255, 255, 220))
				}
			}
			it_clock {
				if !st.used {
					y := it.y + bob
					out << circle_m(it.x, y, 40, col(255, 255, 255, 255))
					out << ring_m(it.x, y, 42, 8, col(80, 130, 200, 255), 0)
					a1 := t * 0.7
					a2 := t * 3.2
					out << quad(it.x, y, it.x + 24 * f32(math.cos(a1)), y + 24 * f32(math.sin(a1)), 5, col(50, 60, 75, 255))
					out << quad(it.x, y, it.x + 32 * f32(math.cos(a2)), y + 32 * f32(math.sin(a2)), 4, col(235, 90, 70, 255))
					out << circle_m(it.x, y, 6, col(50, 60, 75, 255))
				}
			}
			it_mirror {
				out << rect_m(it.x, it.y, 20, it.a * 2, col(190, 225, 240, 235))
				out << rect_m(it.x - 13, it.y, 7, it.a * 2 + 18, col(150, 105, 60, 255))
				out << rect_m(it.x + 13, it.y, 7, it.a * 2 + 18, col(150, 105, 60, 255))
				for i in 0 .. 4 {
					yy := it.y - it.a + 44 + f32(i) * (it.a * 2 - 88) / 3
					out << quad(it.x - 7, yy + 26, it.x + 7, yy - 26, 4, col(255, 255, 255, 210))
				}
			}
			it_umbrella {
				if !st.used {
					y := it.y + bob
					for i in 0 .. 8 {
						a0 := 3.1416 + f32(i) / 8 * 3.1416
						a1 := 3.1416 + f32(i + 1) / 8 * 3.1416
						out << tri_m(it.x, y, it.x + 56 * f32(math.cos(a0)), y + 40 * f32(math.sin(a0)),
							it.x + 56 * f32(math.cos(a1)), y + 40 * f32(math.sin(a1)),
							if i % 2 == 0 { col(235, 90, 90, 255) } else { col(255, 240, 225, 255) })
					}
					out << quad(it.x, y, it.x, y + 46, 5, col(110, 80, 55, 255))
					out << quad(it.x, y + 46, it.x + 15, y + 52, 5, col(110, 80, 55, 255))
				}
			}
			it_tilt {
				dx := it.a
				dy := it.b * it.a
				out << tri_m(it.x - 26, ground_y, it.x + 26, ground_y, it.x, it.y + 16, col(120, 86, 56, 255))
				out << quad(it.x - dx, it.y - dy, it.x + dx, it.y + dy, 12, col(170, 120, 72, 255))
				out << quad(it.x - dx, it.y - dy - 9, it.x + dx, it.y + dy - 9, 4, col(240, 195, 130, 255))
			}
			it_swingplat {
				th := 0.55 * f32(math.sin(it.c * s.rtime))
				cx := it.x + it.a * f32(math.sin(th))
				cy := it.y + it.a * f32(math.cos(th))
				out << rect_m(it.x, it.y - 12, 84, 17, col(96, 74, 52, 255))
				out << quad(it.x - 30, it.y, cx - it.b + 8, cy, 4, col(120, 92, 62, 255))
				out << quad(it.x + 30, it.y, cx + it.b - 8, cy, 4, col(120, 92, 62, 255))
				out << rect_m(cx, cy + 12, it.b * 2, 24, col(196, 132, 74, 255))
				out << rect_m(cx, cy + 2, it.b * 2, 6, col(240, 190, 120, 255))
			}
			it_firering {
				out << ring_m(it.x, it.y, 56, 17, col(245, 110, 40, 255), t * 2)
				out << ring_m(it.x, it.y, 42, 8, col(255, 205, 70, 255), -t * 3)
				for i in 0 .. 8 {
					a := t * 2 + f32(i) * 0.785
					fx := it.x + 62 * f32(math.cos(a))
					fy := it.y + 62 * f32(math.sin(a))
					out << tri_m(fx - 10, fy + 8, fx + 10, fy + 8, fx, fy - 20, col(255, 140, 50, 235))
				}
			}
			it_web {
				for r in [f32(30), 58, 88] {
					out << ring_m(it.x, it.y, r * it.a / 96, 3, col(255, 255, 255, 165), 0)
				}
				for i in 0 .. 8 {
					a := f32(i) * 0.785 + 0.39
					out << quad(it.x, it.y, it.x + it.a * f32(math.cos(a)), it.y + it.a * f32(math.sin(a)), 3, col(255, 255, 255, 150))
				}
				out << circle_m(it.x, it.y, 9, col(90, 80, 110, 255))
			}
			it_rocket {
				if !st.used {
					y := it.y + bob
					fl := 22 + 9 * f32(math.sin(t * 19))
					out << tri_m(it.x - 13, y + 30, it.x + 13, y + 30, it.x, y + 30 + fl, col(255, 150, 50, 255))
					out << rect_m(it.x, y, 34, 62, col(240, 244, 248, 255))
					out << tri_m(it.x - 17, y - 30, it.x + 17, y - 30, it.x, y - 58, col(230, 70, 60, 255))
					out << tri_m(it.x - 17, y + 8, it.x - 36, y + 38, it.x - 17, y + 34, col(230, 70, 60, 255))
					out << tri_m(it.x + 17, y + 8, it.x + 36, y + 38, it.x + 17, y + 34, col(230, 70, 60, 255))
					out << circle_m(it.x, y - 8, 11, col(90, 180, 235, 255))
				}
			}
			else {}
		}
	}
	// đồ đeo trên người
	if p.layer == 1 {
		for b in s.who {
			if b.kind == crate || b.st in [.wet, .hurt] {
				continue
			}
			cx := b.rx
			cy := b.ry + 45
			if b.shield {
				out << circle_m(cx, cy, 60, col(110, 220, 250, 52))
				out << ring_m(cx, cy, 62, 5, col(190, 245, 255, 220), t * 1.6)
			}
			if b.bubble_t > 0 {
				out << circle_m(cx, cy, 66, col(255, 170, 220, 46))
				out << ring_m(cx, cy, 68, 5, col(255, 215, 240, 220), -t * 2)
			}
			if b.glider && b.st == .fall {
				out << quad(cx - 72, cy - 74, cx, cy - 96, 9, col(245, 150, 60, 255))
				out << quad(cx, cy - 96, cx + 72, cy - 74, 9, col(245, 150, 60, 255))
			}
			if b.umb && b.st == .fall {
				for i in 0 .. 8 {
					a0 := 3.1416 + f32(i) / 8 * 3.1416
					a1 := 3.1416 + f32(i + 1) / 8 * 3.1416
					out << tri_m(cx, cy - 78, cx + 66 * f32(math.cos(a0)), cy - 78 + 46 * f32(math.sin(a0)),
						cx + 66 * f32(math.cos(a1)), cy - 78 + 46 * f32(math.sin(a1)),
						if i % 2 == 0 { col(235, 90, 90, 255) } else { col(255, 240, 225, 255) })
				}
			}
			if b.magnet_t > 0 {
				out << ring_m(cx, cy, 74 + 8 * f32(math.sin(t * 5)), 4, col(255, 120, 110, 150), t * 2.4)
			}
		}
	}
	return out
}
