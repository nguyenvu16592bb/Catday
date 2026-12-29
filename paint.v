module main

import math
import velo.assets
import velo.core
import velo.render

// Vẽ dây bằng dải tam giác phủ ảnh dây, đặt sau lưng nhân vật.
pub struct RopePainter {
	core.Component
pub mut:
	game &GameController = unsafe { nil } @['hide']
	tex  &assets.Texture = unsafe { nil } @['hide']
	link &assets.Texture = unsafe { nil } @['hide']
}

pub fn (p &RopePainter) meshes() []render.TexturedMesh {
	if p.game == unsafe { nil } || p.tex == unsafe { nil } {
		return []
	}
	mut out := []render.TexturedMesh{}
	for r in p.game.sim.ropes {
		mut a := f32(1)
		if r.cut >= 0 {
			a = fmax(0, fmin(1, 2.4 - r.age))
			b := p.game.sim.who[r.who]
			if b.st != .hang && b.st != .fall {
				a = fmax(0, 1 - b.t * 4)
			}
		}
		if a <= 0 {
			continue
		}
		top := if r.cut < 0 { r.pts.len - 1 } else { r.cut }
		c := if r.chain < top { r.chain } else { top }
		if c > 0 {
			out << strip(r.pts, 0, c, p.link, f32(1))
		}
		if top > c {
			out << strip(r.pts, c, top, p.tex, f32(1))
		}
		if r.cut >= 0 {
			if r.cut + 1 < r.pts.len - 1 {
				out << strip(r.pts, r.cut + 1, r.pts.len - 1, p.tex, a)
			}
		}
	}
	return out
}

fn strip(pts []Pt, from int, to int, tex &assets.Texture, alpha f32) render.TexturedMesh {
	mut pos := []f32{}
	mut uv := []f32{}
	mut idx := []int{}
	for i in from .. to {
		a := pts[i]
		b := pts[i + 1]
		dx := b.rx - a.rx
		dy := b.ry - a.ry
		l := f32(fmax(0.01, hyp(dx, dy)))
		nx := -dy / l * 5.5
		ny := dx / l * 5.5
		// mép đoạn dùng pháp tuyến trung bình với đoạn kề để dây cong liền
		mut qx := nx
		mut qy := ny
		if i > from {
			c := pts[i - 1]
			ex := a.rx - c.rx
			ey := a.ry - c.ry
			m := f32(fmax(0.01, hyp(ex, ey)))
			qx = (nx - ey / m * 5.5) / 2
			qy = (ny + ex / m * 5.5) / 2
		}
		mut sx := nx
		mut sy := ny
		if i + 1 < to {
			c := pts[i + 2]
			ex := c.rx - b.rx
			ey := c.ry - b.ry
			m := f32(fmax(0.01, hyp(ex, ey)))
			sx = (nx - ey / m * 5.5) / 2
			sy = (ny + ex / m * 5.5) / 2
		}
		k := pos.len / 2
		pos << [a.rx + qx, a.ry + qy, a.rx - qx, a.ry - qy, b.rx - sx, b.ry - sy, b.rx + sx, b.ry + sy]
		v := if i % 2 == 0 { f32(0.005) } else { f32(0.5) }
		uv << [f32(0), v, 1, v, 1, v + 0.495, 0, v + 0.495]
		idx << [k, k + 1, k + 2, k, k + 2, k + 3]
	}
	return render.TexturedMesh{
		texture:   unsafe { tex }
		positions: pos
		uvs:       uv
		indices:   idx
		color:     core.rgba(255, 255, 255, u8(alpha * 255))
	}
}

// Đường chém nét đứt với vòng tròn ở đầu ngón tay, và vệt sáng lúc chém.
pub struct LinePainter {
	core.Component
pub mut:
	light bool @['hide'] // nền tối thì vẽ nét sáng
	ring  &assets.Texture = unsafe { nil } @['hide']
	x0    f32 @['hide']
	y0    f32 @['hide']
	x1    f32 @['hide']
	y1    f32 @['hide']
	alpha f32 @['hide']
	flash f32 @['hide'] // 1 -> 0
	fx0   f32 @['hide']
	fy0   f32 @['hide']
	fx1   f32 @['hide']
	fy1   f32 @['hide']
}

fn quad(ax f32, ay f32, bx f32, by f32, w f32, c core.Color) render.TexturedMesh {
	l := f32(fmax(0.01, hyp(bx - ax, by - ay)))
	nx := -(by - ay) / l * w
	ny := (bx - ax) / l * w
	return render.TexturedMesh{
		positions: [ax + nx, ay + ny, ax - nx, ay - ny, bx - nx, by - ny, bx + nx, by + ny]
		indices:   [0, 1, 2, 0, 2, 3]
		color:     c
	}
}

pub fn (p &LinePainter) meshes() []render.TexturedMesh {
	mut out := []render.TexturedMesh{}
	if p.alpha > 0 {
		c := if p.light { core.rgba(234, 241, 248, u8(p.alpha * 255)) } else { core.rgba(61, 90, 102, u8(p.alpha * 255)) }
		l := hyp(p.x1 - p.x0, p.y1 - p.y0)
		if l > 1 {
			ux := (p.x1 - p.x0) / l
			uy := (p.y1 - p.y0) / l
			mut d := f32(0)
			end := l - 30
			for d < end {
				e := f32(fmin(end, d + 69))
				if e - d > 6 {
					out << quad(p.x0 + ux * d, p.y0 + uy * d, p.x0 + ux * e, p.y0 + uy * e,
						3.6, c)
				}
				d += 74.2
			}
		}
		if p.ring != unsafe { nil } {
			out << render.TexturedMesh{
				texture:   p.ring
				positions: [p.x1 - 22, p.y1 - 22, p.x1 + 22, p.y1 - 22, p.x1 + 22, p.y1 + 22, p.x1 - 22, p.y1 + 22]
				uvs:       [f32(0), 0, 1, 0, 1, 1, 0, 1]
				indices:   [0, 1, 2, 0, 2, 3]
				color:     core.rgba(255, 255, 255, u8(p.alpha * 255))
			}
		}
	}
	if p.flash > 0 {
		dx := p.fx1 - p.fx0
		dy := p.fy1 - p.fy0
		l := f32(fmax(0.01, hyp(dx, dy)))
		for q in [[f32(15), 111, 196, 230, 150], [f32(7), 255, 255, 255, 255]] {
			w := q[0] * p.flash
			mx := p.fx0 + dx * 0.55
			my := p.fy0 + dy * 0.55
			out << render.TexturedMesh{
				positions: [p.fx0, p.fy0, mx - dy / l * w, my + dx / l * w, p.fx1, p.fy1, mx + dy / l * w, my - dx / l * w]
				indices:   [0, 1, 2, 0, 2, 3]
				color:     core.rgba(u8(q[1]), u8(q[2]), u8(q[3]), u8(q[4] * f32(fmin(1, p.flash * 1.6))))
			}
		}
	}
	return out
}
