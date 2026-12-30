module main

import math

// Item v1.5: vật lý thật cho 32 item, mỗi ~3 màn giới thiệu 1 cái (màn 4..97),
// màn sau dùng lại qua overlay đặt theo hình học màn (không rải ngẫu nhiên).
// Mọi item đều tác động vật lý thật: nảy, thổi, hút, dịch chuyển, trượt, khiên...

// item_hint: câu hướng dẫn khi màn giới thiệu item (key tiếng Anh, dịch ở locale_data.v).
fn item_hint(kind int) string {
	return match kind {
		it_spring { 'New: Spring — drop on it to bounce far' }
		it_fan { 'New: Fan — its wind lifts you up' }
		it_magnet { 'New: Magnet — it pulls the flowers to you' }
		it_portal { 'New: Portal — fall in one, come out the other' }
		it_ice { 'New: Ice — you slide far on it, mind the stop' }
		it_shield { 'New: Bubble shield — saves you once from water or thorns' }
		it_elastic { 'New: Elastic rope — it catches you and springs you back' }
		it_seesaw { 'New: Seesaw — land on it and slide to the low side' }
		it_elevator { 'New: Elevator — ride the moving platform' }
		it_gravity { 'New: Gravity zone — inside it you fall upward' }
		it_bomb { 'New: Bomb barrel — it blasts you away, use the push' }
		it_bubble { 'New: Lift bubble — it floats you up for a while' }
		it_glider { 'New: Glider — fall slowly and fly forward' }
		it_star { 'New: Speed star — it launches you forward fast' }
		it_conveyor { 'New: Conveyor — the belt carries you along' }
		it_rotbar { 'New: Spinning bar — it knocks you aside, time it' }
		it_honey { 'New: Honey wall — you stick and slide down slowly' }
		it_cannon { 'New: Cannon — drop in and get shot out' }
		it_cushion { 'New: Air cushion — soft bounce, safe landing' }
		it_blackhole { 'New: Black hole — it pulls you in and slings you out' }
		it_cloud { 'New: Cloud — it holds you, then melts away' }
		it_switch { 'New: Switch — touch it to drop the gate platform' }
		it_key { 'New: Key — grab it to open the locked wall' }
		it_heart { 'New: Heart — it revives you once where you started' }
		it_clock { 'New: Slow clock — time slows down for a while' }
		it_mirror { 'New: Mirror — it bounces you back the other way' }
		it_umbrella { 'New: Umbrella — fall slowly, wind pushes you harder' }
		it_tilt { 'New: Tilted plank — you slide down the slope' }
		it_swingplat { 'New: Swing platform — ride the swinging plank' }
		it_firering { 'New: Fire ring — fly through the middle for a boost' }
		it_web { 'New: Spider web — it catches your fall, then lets go' }
		it_rocket { 'New: Rocket — it blasts you straight up' }
		else { '' }
	}
}

// ItemSt: trạng thái chạy của một item trong màn.
struct ItemSt {
mut:
	used bool // đã nhặt / đã nổ / mây đã tan
	open bool // cổng công tắc đã mở / khoá đã mở
	t    f32  // mây: thời gian có người đứng; lò xo/đệm: nhịp nhún vẽ
	ang  f32  // bập bênh: góc nghiêng độ
	cd   f32  // hồi chiêu (cổng, pháo, vòng lửa, mây mọc lại)
}

// Accel: gia tốc item cộng thêm trong một substep; grav_mul != 0 thì thay hệ số trọng lực.
struct Accel {
mut:
	ax       f32
	ay       f32
	grav_mul f32
}

// ---------- Overlay đặt item cho màn 21..100 ----------

// hazard_center: tâm vùng nguy hiểm rộng nhất (hồ/gai), -1 nếu không có.
fn hazard_center(lv Level) f32 {
	mut best := f32(-1)
	mut bw := f32(0)
	for z in [lv.water, lv.thorns] {
		for q in z {
			if q[1] - q[0] > bw {
				bw = q[1] - q[0]
				best = (q[0] + q[1]) / 2
			}
		}
	}
	return best
}

// land_center: tâm dải đất an toàn rộng nhất ở mặt đất.
fn land_center(lv Level) (f32, f32) {
	mut cuts := [f32(0), f32(756)]
	for z in [lv.water, lv.thorns] {
		for q in z {
			cuts << q[0]
			cuts << q[1]
		}
	}
	cuts.sort()
	mut best := f32(378)
	mut bw := f32(0)
	for i in 0 .. cuts.len - 1 {
		mid := (cuts[i] + cuts[i + 1]) / 2
		mut bad := false
		for z in [lv.water, lv.thorns] {
			for q in z {
				if mid > q[0] && mid < q[1] {
					bad = true
				}
			}
		}
		if !bad && cuts[i + 1] - cuts[i] > bw {
			bw = cuts[i + 1] - cuts[i]
			best = mid
		}
	}
	return best, bw
}

fn clamp_x(x f32) f32 {
	return fmax(70, fmin(686, x))
}

// place_item: đặt một item theo hình học màn. intro = màn giới thiệu (đặt giữa,
// dễ gặp), reuse = màn dùng lại (item nguy hiểm đặt ở mép, tuỳ chọn).
fn place_item(kind int, i int, lv Level, intro bool, slot int) Item {
	hz := hazard_center(lv)
	hx := if hz >= 0 { hz } else { f32(378) }
	lx, lw := land_center(lv)
	off := if slot == 0 { f32(0) } else { f32(105) }
	edge := if i % 2 == 0 { f32(112) } else { f32(644) }
	fl := flowers[i]
	fp := if fl.len > 1 { fl[1] } else { [f32(378), 760] }
	// vật nhặt dùng lại đặt lệch khỏi đường rơi chính (tuỳ chọn), giới thiệu thì ngay trên đường
	px := clamp_x(fp[0] + if slot == 0 { f32(0) } else { f32(76) } + if intro { f32(0) } else { f32(108) })
	py := fmin(fp[1] + 34, 848)
	dir := if hx < 378 { f32(1) } else { f32(-1) }
	if !intro && kind in [it_glider, it_star, it_rocket] {
		// item tăng tốc dùng lại: đặt ở mép cao, tuỳ chọn lấy, không phá đường rơi chính
		return Item{ kind: kind, x: edge, y: 600, a: if edge < 378 { f32(1) } else { f32(-1) } }
	}
	return match kind {
		it_spring { Item{ kind: kind, x: clamp_x(hx + off * dir), y: ground_y, a: 368 * dir } }
		it_fan { Item{ kind: kind, x: clamp_x(hx + off * dir), y: 900, a: 56, b: 233, c: 175 * dir } }
		it_magnet, it_shield, it_bubble, it_glider, it_heart, it_clock, it_umbrella, it_rocket {
			Item{ kind: kind, x: px, y: py }
		}
		it_star { Item{ kind: kind, x: px, y: py, a: if px < 378 { f32(1) } else { f32(-1) } } }
		it_portal { Item{ kind: kind, x: 105, y: 800, a: 651, b: 800 } }
		it_ice { Item{ kind: kind, x: lx, y: ground_y, a: fmax(62, fmin(135, lw / 2 - 12)) } }
		it_elastic { Item{ kind: kind, x: if intro { f32(378) } else if edge < 378 { f32(202) } else { f32(554) }, y: 300 } } // neo dùng lại phải ở trong màn (trước: edge+90 = 734, sát mép phải, gần như không chạm tới)
		it_seesaw { Item{ kind: kind, x: clamp_x(hx - off * dir), y: 988, a: 108 } }
		it_elevator { Item{ kind: kind, x: clamp_x(hx - off * dir), y: 948, a: 70, b: 96, c: 1.1 } }
		it_gravity {
			if intro {
				Item{ kind: kind, x: 378, y: 825, a: 155, b: 195 }
			} else {
				Item{ kind: kind, x: edge, y: 825, a: 98, b: 205 }
			}
		}
		it_bomb { Item{ kind: kind, x: clamp_x(hx + off * dir), y: ground_y } }
		it_conveyor {
			// băng phải nằm trọn trong dải đất an toàn, chừa lề 28px mỗi bên:
			// trước đây nửa bề ngang tối thiểu 66 tràn khỏi đảo hẹp (màn 46/77/82/100),
			// băng chở người thẳng vào nước và tràn khỏi mép màn ở màn 82/100
			Item{ kind: kind, x: lx, y: ground_y, a: fmax(24, fmin(120, lw / 2 - 28)), b: if lx < 378 { f32(185) } else { f32(-185) } }
		}
		it_rotbar {
			if intro {
				Item{ kind: kind, x: 378, y: 785, a: 122, b: 68 }
			} else {
				Item{ kind: kind, x: edge, y: 765, a: 96, b: 86 }
			}
		}
		it_honey {
			if intro {
				Item{ kind: kind, x: 378, y: 855, a: 112, b: 175 }
			} else {
				// tường mật ong dùng lại ở mép mà che ván đáp thì dời vào giữa
				// (màn 74: vùng mật ong 552..736 che trọn ván phải 570..702,
				// tỉ lệ thắng solver 1,0% so với 11,6% khi bỏ item)
				mut hx2 := edge
				for p in lv.plats {
					if p[1] > edge - 92 && p[0] < edge + 92 && p[2] > 670 && p[2] < 1040 {
						hx2 = 378
					}
				}
				Item{ kind: kind, x: hx2, y: 855, a: 92, b: 185 }
			}
		}
		it_cannon {
			if i % 2 == 0 {
				Item{ kind: kind, x: 92, y: ground_y, a: 395, b: -985 }
			} else {
				Item{ kind: kind, x: 664, y: ground_y, a: -395, b: -985 }
			}
		}
		it_cushion { Item{ kind: kind, x: clamp_x(hx - off * dir), y: ground_y, a: 64 } }
		it_blackhole {
			if intro {
				Item{ kind: kind, x: 378, y: 610 }
			} else {
				Item{ kind: kind, x: edge, y: 575 }
			}
		}
		it_cloud { Item{ kind: kind, x: clamp_x(hx - off * dir), y: 978, a: 80 } }
		it_switch { Item{ kind: kind, x: px, y: py, a: clamp_x(hx - off * dir), b: 972, c: 88 } }
		it_key {
			Item{ kind: kind, x: px, y: py, a: if i % 2 == 0 { f32(128) } else { f32(628) }, b: 740, c: ground_y }
		}
		it_mirror {
			if intro {
				Item{ kind: kind, x: 378, y: 825, a: 195 }
			} else {
				Item{ kind: kind, x: if i % 2 == 0 { f32(155) } else { f32(601) }, y: 825, a: 195 }
			}
		}
		it_tilt { Item{ kind: kind, x: clamp_x(hx - off * dir), y: 982, a: 108, b: 0.30 * dir } }
		it_swingplat { Item{ kind: kind, x: clamp_x(hx - off * dir), y: 295, a: 625, b: 74, c: 0.95 } }
		it_firering {
			if intro {
				Item{ kind: kind, x: 378, y: 725 }
			} else {
				Item{ kind: kind, x: edge, y: 700 }
			}
		}
		it_web { Item{ kind: kind, x: clamp_x(hx + off * dir), y: 905, a: 96 } }
		else { Item{ kind: kind, x: px, y: py } }
	}
}

// overlay_items: màn 21..100 nhận item giới thiệu (nếu đúng lịch) + một item
// cũ dùng lại, chọn tất định theo số màn để rải đều mà không phá lời giải.
fn overlay_items(i int, lv Level) []Item {
	mut out := []Item{}
	n := i + 1
	introduced := if n < 4 { 0 } else if (n - 4) / 3 + 1 > item_count { item_count } else { (n - 4) / 3 + 1 }
	mut slot := 0
	if is_intro_level(i) {
		out << place_item(intro_kind(i), i, lv, true, slot)
		slot++
	}
	if introduced > 1 {
		mut reuse := (i * 23 + 41) % introduced
		if is_intro_level(i) && reuse == intro_kind(i) {
			reuse = (reuse + 3) % introduced
		}
		if i == 52 {
			reuse = it_fan // màn 53 rất chặt: quạt trên hồ đỡ đáp thuyền
		}
		if i == 89 {
			reuse = it_shield // màn 90 rất chặt: khiên dùng lại cứu một lần rơi gai
		}
		// Kiểm sâu v1.5.1 (solver seed cố định 1000 lần/màn): các màn dưới đây
		// lệch hẳn so với màn kề cùng vùng vì item dùng lại đặt theo hình học
		// gây hại hoặc không chạm tới được, nên gán item đỡ riêng như màn 53/90.
		if i == 23 || i == 38 {
			reuse = it_cushion // màn 24/39: cổng dịch chuyển ở hai mép hất người khỏi ván/đất an toàn (4,8% và 5,4% so với 16,9% và 7,1% khi bỏ item)
		}
		if i == 56 {
			reuse = it_cushion // màn 57 rất chặt (0,5%): khiên đặt trên gai không cứu nổi, đệm hơi trên bãi gai cho chỗ đáp an toàn
		}
		if i == 65 {
			reuse = it_shield // màn 66 rất chặt (1,6%): cổng dịch chuyển dùng lại phá đường rơi, khiên giữa màn cứu một lần rơi gai
		}
		// v1.5.3 kiểm hint 100 màn (lệch nhịp +-0,5s): màn 40/53/78/97 cửa sổ
		// cắt chỉ ~+-0,1s dù đã nới hình học; item dùng lại cũ (nam châm/quạt/
		// dù lượn/đảo trọng lực) không đỡ được đường rơi chính nên đổi đệm hơi
		// đặt trên vùng nguy hiểm để đáp lệch vẫn an toàn.
		if i == 39 || i == 52 || i == 77 || i == 96 {
			reuse = it_cushion
		}
		if reuse == it_ice {
			_, lw := land_center(lv)
			if lw < 80 {
				// không có dải đất an toàn (màn 62/92 gai kín màn): băng trượt
				// nằm trên gai chỉ là bẫy nhìn như chỗ đáp, thay bằng đệm hơi
				reuse = it_cushion
			}
		}
		out << place_item(reuse, i, lv, false, slot)
		// vị trí/kích thước riêng cho các màn chặt ở trên (đặt giữa đường rơi
		// chính để nhặt/đáp được thật, thay vì lệch theo hoa như item thường)
		if i == 23 {
			out[out.len - 1] = Item{ kind: it_cushion, x: hazard_center(lv), y: ground_y, a: 72 }
		}
		if i == 38 {
			out[out.len - 1] = Item{ kind: it_cushion, x: hazard_center(lv), y: ground_y, a: 80 }
		}
		if i == 56 {
			out[out.len - 1] = Item{ kind: it_cushion, x: hazard_center(lv), y: ground_y, a: 96 }
		}
		if i == 65 || i == 89 {
			out[out.len - 1] = Item{ kind: it_shield, x: 378, y: 760 }
		}
		if i == 39 || i == 52 || i == 77 || i == 96 {
			out[out.len - 1] = Item{ kind: it_cushion, x: hazard_center(lv), y: ground_y, a: 96 }
		}
	}
	return out
}

// ---------- Vật lý item ----------

fn (mut s Sim) item_event(kind int, x f32, y f32, who int) {
	s.events << Event{'item${kind}', x, y, who}
}

// tick_items: hồi chiêu, mây mọc lại, góc bập bênh, nhịp nhún lò xo/đệm.
fn (mut s Sim) tick_items(h f32) {
	for k, mut st in s.items {
		if st.cd > 0 {
			st.cd -= h
		}
		if st.t > 0 && s.lv.items[k].kind in [it_spring, it_cushion] {
			st.t = fmax(0, st.t - h * 2.2)
		}
		if s.lv.items[k].kind == it_cloud && st.used && st.cd <= 0 {
			st.used = false
			st.t = 0
		}
		if s.lv.items[k].kind == it_seesaw {
			mut target := f32(0)
			for b in s.who {
				if b.item_plat == k && (b.st == .safe || b.st == .slide) {
					target = fmax(-16, fmin(16, b.off / s.lv.items[k].a * 16))
				}
			}
			st.ang += (target - st.ang) * fmin(1, 5 * h)
		}
	}
	for mut b in s.who {
		if b.portal_cd > 0 {
			b.portal_cd -= h
		}
		if b.magnet_t > 0 {
			b.magnet_t -= h
		}
		if b.bubble_t > 0 {
			b.bubble_t -= h
		}
		if b.grav_cd > 0 {
			b.grav_cd -= h
		}
	}
}

// check_pickups: nhặt item khi treo/rơi/trượt (thùng không nhặt).
fn (mut s Sim) check_pickups(i int) {
	mut b := &s.who[i]
	if b.kind == crate || b.st == .wet || b.st == .hurt {
		return
	}
	cy := b.y + 45
	for k, it in s.lv.items {
		mut st := &s.items[k]
		if st.used {
			continue
		}
		match it.kind {
			it_magnet, it_shield, it_bubble, it_glider, it_star, it_heart, it_clock, it_umbrella, it_rocket {
				if hyp(b.x - it.x, cy - it.y) < 50 {
					st.used = true
					match it.kind {
						it_magnet { b.magnet_t = 5 }
						it_shield { b.shield = true }
						it_bubble { b.bubble_t = 2.4 }
						it_glider { b.glider = true }
						it_heart { b.heart = true }
						it_umbrella { b.umb = true }
						it_clock { s.slow_t = 3 }
						it_star {
							d := if b.vx != 0 { if b.vx > 0 { f32(1) } else { f32(-1) } } else { it.a }
							b.vx = d * fmax(math.abs(b.vx) * 1.5, 440)
							if b.st == .fall {
								b.vy = fmin(b.vy, -130)
							}
						}
						it_rocket {
							if b.st == .fall {
								b.vy = -1030
								b.vx *= 0.35
							}
						}
						else {}
					}
					s.item_event(it.kind, it.x, it.y, i)
				}
			}
			it_switch {
				if !st.open && hyp(b.x - it.x, cy - it.y) < 50 {
					st.open = true
					s.item_event(it.kind, it.x, it.y, i)
				}
			}
			it_key {
				if !st.open && hyp(b.x - it.x, cy - it.y) < 50 {
					st.open = true
					s.item_event(it.kind, it.x, it.y, i)
				}
			}
			else {}
		}
	}
}

// apply_items: lực + kích hoạt tức thì của item khi thân đang rơi.
// Trả về gia tốc cộng thêm và hệ số trọng lực thay thế (nếu có).
fn (mut s Sim) apply_items(i int, h f32) Accel {
	mut b := &s.who[i]
	mut acc := Accel{}
	cy := b.y + if b.kind == crate { f32(52) } else { f32(45) }
	if b.bubble_t > 0 && b.kind != crate {
		acc.ay += (-205 - b.vy) * 3.4
		acc.grav_mul = 0.12
		b.vx *= 1 - 1.1 * h
	}
	if b.web_t > 0 {
		b.web_t -= h
		acc.grav_mul = 0.02
		b.vx *= 1 - 9 * h
		b.vy += (26 - b.vy) * fmin(1, 9 * h)
		if b.web_t <= 0 {
			b.vy = 90
		}
	}
	for k, it in s.lv.items {
		mut st := &s.items[k]
		match it.kind {
			it_fan {
				if math.abs(b.x - it.x) < it.a && math.abs(cy - it.y) < it.b {
					acc.ay += (-430 - b.vy) * 3.1
					acc.ax += if it.c != 0 { it.c } else { if it.x < 378 { f32(160) } else { f32(-160) } }
					acc.grav_mul = 0.35
					b.vx *= 1 - 0.7 * h
					if st.cd <= 0 {
						st.cd = 0.6
						s.item_event(it.kind, it.x, it.y + it.b - 20, i)
					}
				}
			}
			it_gravity {
				if b.grav_cd <= 0 && math.abs(b.x - it.x) < it.a && math.abs(cy - it.y) < it.b {
					b.grav_t += h
					if b.grav_t > 1.15 { // ở lâu trong vùng thì trọng lực thường trở lại, không bẫy vòng lặp
						b.grav_t = 0
						b.grav_cd = 1.7
					}
					acc.grav_mul = -1.12
					if st.cd <= 0 {
						st.cd = 0.8
						s.item_event(it.kind, b.x, cy, i)
					}
				}
			}
			it_honey {
				if math.abs(b.x - it.x) < it.a && math.abs(cy - it.y) < it.b {
					acc.grav_mul = 0.16
					b.vx *= 1 - 5.5 * h
					b.vy *= 1 - 5.5 * h
					if b.vy > 95 {
						b.vy = 95
					}
					if st.cd <= 0 {
						st.cd = 0.7
						s.item_event(it.kind, b.x, cy, i)
					}
				}
			}
			it_blackhole {
				dx := it.x - b.x
				dy := it.y - cy
				d := hyp(dx, dy)
				if d < 310 && d > 1 {
					f := 520 + 2400 * (1 - d / 310)
					acc.ax += dx / d * f
					acc.ay += dy / d * f
				}
				if d < 34 && st.cd <= 0 {
					st.cd = 1.1
					// văng tiếp tuyến ra khỏi hố đen
					b.vx = -dy / fmax(d, 1) * 640 + dx / fmax(d, 1) * 120
					b.vy = dx / fmax(d, 1) * 640 - 260
					s.item_event(it.kind, it.x, it.y, i)
				}
			}
			it_elastic {
				if b.kind != crate {
					if b.bungee < 0 && st.cd <= 0 && hyp(b.x - it.x, cy - it.y) < 115 && cy > it.y + 30 {
						b.bungee = k
						b.bungee_t = 0
						s.item_event(it.kind, it.x, it.y, i)
					}
					if b.bungee == k {
						b.bungee_t += h
						dx := it.x - b.x
						dy := it.y - cy
						d := fmax(hyp(dx, dy), 1)
						stretch := d - 78
						if stretch > 0 {
							f := stretch * 10.5
							acc.ax += dx / d * f
							acc.ay += dy / d * f
						}
						b.vx *= 1 - 0.55 * h
						b.vy *= 1 - 0.55 * h
						if b.bungee_t > 1.6 {
							b.bungee = -1
							st.cd = 1.2
						}
					}
				}
			}
			it_portal {
				if b.portal_cd <= 0 {
					if hyp(b.x - it.x, cy - it.y) < 59 {
						b.x = it.a
						b.y = it.b - 45
						b.portal_cd = 0.9
						s.item_event(it.kind, it.a, it.b, i)
					} else if hyp(b.x - it.a, cy - it.b) < 59 {
						b.x = it.x
						b.y = it.y - 45
						b.portal_cd = 0.9
						s.item_event(it.kind, it.x, it.y, i)
					}
				}
			}
			it_cannon {
				if st.cd <= 0 && hyp(b.x - it.x, cy - (it.y - 46)) < 60 {
					st.cd = 1.3
					b.vx = it.a
					b.vy = it.b
					b.x = it.x
					b.y = it.y - 120
					s.item_event(it.kind, it.x, it.y - 60, i)
				}
			}
			it_bomb {
				if !st.used && hyp(b.x - it.x, cy - (it.y - 34)) < 82 {
					st.used = true
					dx := b.x - it.x
					dy := cy - (it.y - 34)
					d := fmax(hyp(dx, dy), 1)
					pow := 860 * (1 - d / 220) + 260
					b.vx += dx / d * pow
					b.vy += dy / d * pow - 300
					b.ang_v += dx * 0.25
					s.item_event(it.kind, it.x, it.y - 34, i)
				}
			}
			it_firering {
				// xét lúc băng qua mặt phẳng vòng: qua giữa thì tăng tốc, chạm vành lửa thì đau
				crossed := (b.px < it.x && b.x >= it.x) || (b.px > it.x && b.x <= it.x)
				dy := math.abs(cy - it.y)
				if st.cd <= 0 && crossed && dy < 37 {
					st.cd = 1
					b.vx *= 1.5
					b.vy = b.vy * 1.25 - 190
					s.item_event(it.kind, it.x, it.y, i)
				} else if st.cd <= 0 && crossed && dy >= 37 && dy < 58 && b.kind != crate {
					st.cd = 1
					if !s.hazard_save(i, 'thorns') {
						b.st = .hurt
						b.t = 0
						s.events << Event{'ouch', b.x, cy, i}
					}
				}
			}
			it_web {
				if b.web_t <= 0 && st.cd <= 0 && b.vy > 130 && hyp(b.x - it.x, cy - it.y) < it.a {
					b.web_t = 0.8
					b.vx *= 0.12
					b.vy = 0
					st.cd = 1.6
					s.item_event(it.kind, it.x, it.y, i)
				}
			}
			it_rotbar {
				ang := (it.c + it.b * s.time) * f32(math.pi) / 180
				ex := f32(math.cos(ang)) * it.a
				ey := f32(math.sin(ang)) * it.a
				// điểm gần nhất trên đoạn thanh
				tt := fmax(-1, fmin(1, ((b.x - it.x) * ex + (cy - it.y) * ey) / (it.a * it.a)))
				qx := it.x + ex * tt
				qy := it.y + ey * tt
				dx := b.x - qx
				dy := cy - qy
				d := hyp(dx, dy)
				if d < 36 && d > 0.01 {
					om := it.b * f32(math.pi) / 180
					// vận tốc điểm thanh tại chỗ chạm
					pvx := -ey * tt * om
					pvy := ex * tt * om
					b.x += dx / d * (36 - d)
					b.y += dy / d * (36 - d)
					b.vx = pvx + dx / d * 240
					b.vy = pvy + dy / d * 240 - 60
					b.ang_v += om * 40
					if st.cd <= 0 {
						st.cd = 0.4
						s.item_event(it.kind, qx, qy, i)
					}
				}
			}
			it_mirror {
				if st.cd <= 0 && math.abs(cy - it.y) < it.a && math.abs(b.x - it.x) < 18 && math.abs(b.vx) > 60 {
					side := if b.px < it.x { f32(-1) } else { f32(1) }
					b.x = it.x + side * 20
					b.vx = -b.vx * 0.92
					st.cd = 0.7
					s.item_event(it.kind, it.x, cy, i)
				}
			}
			it_key {
				if !st.open && math.abs(b.x - it.a) < 32 && cy > it.b && cy < it.c {
					side := if b.px < it.a { f32(-1) } else { f32(1) }
					b.x = it.a + side * 33
					if b.vx * side < 0 {
						b.vx = -b.vx * 0.38
					}
					b.ang_v += b.vx * 0.03
					if st.cd <= 0 {
						st.cd = 0.4
						s.events << Event{'clang', it.a, cy, i}
					}
				}
			}
			else {}
		}
	}
	return acc
}

// item_plat_pos: tâm x, mặt trên tại x của thân, nửa bề ngang cho item dạng ván.
// Trả hw = -1 nếu item không phải ván hoặc đang không đỡ được (mây tan/cổng mở).
fn (s &Sim) item_plat_pos(k int, x f32) (f32, f32, f32) {
	it := s.lv.items[k]
	st := s.items[k]
	match it.kind {
		it_seesaw {
			return it.x, it.y + f32(math.tan(st.ang * f32(math.pi) / 180)) * (x - it.x), it.a
		}
		it_elevator {
			return it.x, it.y + it.b * f32(math.sin(it.c * s.time)), it.a
		}
		it_cloud {
			if st.used {
				return it.x, it.y, -1
			}
			return it.x, it.y, it.a
		}
		it_tilt {
			return it.x, it.y + it.b * (x - it.x), it.a
		}
		it_swingplat {
			th := 0.55 * f32(math.sin(it.c * s.time))
			return it.x + it.a * f32(math.sin(th)), it.y + it.a * f32(math.cos(th)), it.b
		}
		it_switch {
			if st.open {
				return it.a, it.b, -1
			}
			return it.a, it.b, it.c
		}
		else {
			return it.x, it.y, -1
		}
	}
}

fn is_item_plat(kind int) bool {
	return kind in [it_seesaw, it_elevator, it_cloud, it_tilt, it_swingplat, it_switch]
}

// land_on_items: lò xo/đệm hơi/ván item đỡ thân đang rơi. true nếu đã xử lý.
fn (mut s Sim) land_on_items(i int, was f32, now f32) bool {
	mut b := &s.who[i]
	for k, it in s.lv.items {
		mut st := &s.items[k]
		if it.kind == it_spring {
			if was <= it.y + 6 && now >= it.y - 6 && math.abs(b.x - it.x) < 54 {
				b.y = it.y - foot(b.kind)
				b.vy = -1190
				b.vx = it.a + b.vx * 0.22
				b.flat = 1
				st.t = 1
				s.item_event(it.kind, it.x, it.y, i)
				return true
			}
		} else if it.kind == it_cushion {
			if was <= it.y + 6 && now >= it.y - 6 && math.abs(b.x - it.x) < it.a + 8 {
				st.t = 1
				if b.vy > 360 {
					b.y = it.y - foot(b.kind)
					b.vy = -b.vy * 0.48
					b.vx *= 0.62
					b.flat = 1
					s.item_event(it.kind, it.x, it.y, i)
					return true
				}
				if s.land_or_bounce(i, it.y, false, 620) > 0 {
					b.item_plat = k
					b.off = b.x - it.x
				}
				s.item_event(it.kind, it.x, it.y, i)
				return true
			}
		} else if is_item_plat(it.kind) {
			cx, top, hw := s.item_plat_pos(k, b.x)
			if hw > 0 && was <= top + 8 && now >= top - 4 && math.abs(b.x - cx) < hw + 10 {
				if s.land_or_bounce(i, top, false, 820) > 0 {
					b.item_plat = k
					b.off = b.x - cx
					b.plat_v = 0
				}
				s.item_event(it.kind, cx, top, i)
				return true
			}
		}
	}
	return false
}

// ground_item_fric: ma sát trượt mặt đất tại x (băng trượt ít, băng chuyền vừa).
fn (s &Sim) ground_item_fric(x f32) f32 {
	for it in s.lv.items {
		if it.kind == it_ice && math.abs(x - it.x) < it.a {
			return 300
		}
		if it.kind == it_conveyor && math.abs(x - it.x) < it.a {
			return 520
		}
	}
	return 1400
}

// conveyor_at: vận tốc băng chuyền tại x (0 nếu không có).
fn (s &Sim) conveyor_at(x f32) f32 {
	for it in s.lv.items {
		if it.kind == it_conveyor && math.abs(x - it.x) < it.a {
			return it.b
		}
	}
	return 0
}

// hazard_save: khiên bong bóng / tim cứu thân khỏi nước/gai một lần.
// kind = 'water' | 'thorns'. true nếu đã cứu (thân không chết).
fn (mut s Sim) hazard_save(i int, kind string) bool {
	mut b := &s.who[i]
	if b.kind == crate {
		return false
	}
	if b.shield {
		b.shield = false
		b.st = .fall
		b.t = 0
		b.vy = -740
		// nảy về phía bờ gần nhất / về giữa màn
		mut dir := if b.x < 378 { f32(-1) } else { f32(1) }
		if kind == 'water' {
			for q in s.lv.water {
				if b.x > q[0] && b.x < q[1] {
					dir = if b.x - q[0] < q[1] - b.x { f32(-1) } else { f32(1) }
				}
			}
		}
		b.vx = dir * 228
		b.y = fmin(b.y, ground_y - foot(b.kind) - 30)
		s.item_event(it_shield, b.x, b.y + 45, i)
		return true
	}
	if b.heart {
		b.heart = false
		b.st = .hang
		b.t = 0
		b.x = b.start_x
		b.y = b.start_y
		b.px = b.x
		b.py = b.y
		b.ox = b.x
		b.oy = b.y
		b.vx = 0
		b.vy = 0
		b.ang = 0
		b.ang_v = 0
		b.boat = -1
		b.plat = -1
		b.item_plat = -1
		for mut r in s.ropes {
			if r.who == i {
				r.cut = -1
				r.age = 0
			}
		}
		s.item_event(it_heart, b.x, b.y + 45, i)
		return true
	}
	return false
}
