module main

import math
import velo.core
import velo.render

// Button gợi ý qua màn (v1.5.2): nút bóng đèn góc dưới phải trong màn chơi.
// Bấm bật: màn đặt lại từ đầu để canh đúng nhịp, hiện panel chữ (thứ tự/thời
// điểm cắt + cách dùng item của màn, theo ngôn ngữ) và đường cắt đứt nét bám
// theo điểm dây của lời giải solver (hint_plans.v, sinh bằng tests/gen_hint.v,
// đã kiểm chịu lệch nhịp +-0.5s, cửa sổ xanh +-0,28s đúng vùng thắng thật;
// bật gợi ý game chậm 0,8x cho dễ canh nhịp). Người chơi vẫn tự vuốt. Bấm lần nữa ẩn gợi ý.

struct HintCut {
	t  f32 // giây cắt tính từ đầu màn
	a  int // dây thứ nhất
	ia int // điểm dây đường gợi ý đi qua
	b  int // dây thứ hai (b == a: cắt một dây)
	ib int
	dx f32 // hướng vuốt khi cắt một dây
	dy f32
}

// guide_for: đường vuốt gợi ý hiện tại, bám điểm dây đang chuyển động.
fn (g &GameController) guide_for(c HintCut) (f32, f32, f32, f32) {
	pa := g.sim.ropes[c.a].pts[c.ia]
	if c.a == c.b {
		return pa.rx - c.dx * 75, pa.ry - c.dy * 75, pa.rx + c.dx * 75, pa.ry + c.dy * 75
	}
	pb := g.sim.ropes[c.b].pts[c.ib]
	dx := pb.rx - pa.rx
	dy := pb.ry - pa.ry
	l := hyp(dx, dy)
	if l < 1 {
		return pa.rx - 75, pa.ry, pa.rx + 75, pa.ry
	}
	ux := dx / l
	uy := dy / l
	return pa.rx - ux * 45, pa.ry - uy * 45, pb.rx + ux * 45, pb.ry + uy * 45
}

fn (g &GameController) hint_cut_done(c HintCut) bool {
	if g.sim.ropes[c.a].cut < 0 {
		return false
	}
	return c.a == c.b || g.sim.ropes[c.b].cut >= 0
}

// HintPainter vẽ đường cắt đứt nét: bước hiện tại đậm (vàng, xanh khi tới
// nhịp), các bước sau mờ để thấy thứ tự.
pub struct HintPainter {
	core.Component
pub mut:
	game &GameController = unsafe { nil } @['hide']
}

pub fn (p &HintPainter) meshes() []render.TexturedMesh {
	g := p.game
	if g == unsafe { nil } || !g.hint_on || g.menu != unsafe { nil } {
		return []
	}
	plan := hint_plans[g.level]
	mut out := []render.TexturedMesh{}
	for i in g.hint_step .. plan.len {
		c := plan[i]
		if g.hint_cut_done(c) {
			continue
		}
		x0, y0, x1, y1 := g.guide_for(c)
		l := hyp(x1 - x0, y1 - y0)
		if l < 1 {
			continue
		}
		ux := (x1 - x0) / l
		uy := (y1 - y0) / l
		col := if i == g.hint_step {
			if g.hint_ready { core.rgba(38, 196, 96, 255) } else { core.rgba(255, 176, 0, 255) }
		} else {
			core.rgba(38, 92, 110, 150)
		}
		w := if i == g.hint_step { f32(5.5) } else { f32(3.5) }
		mut d := -f32(math.fmod(g.time * 70, 44))
		for d < l {
			e := f32(fmin(l, d + 27))
			s0 := f32(fmax(0, d))
			if e - s0 > 5 {
				out << quad(x0 + ux * s0, y0 + uy * s0, x0 + ux * e, y0 + uy * e, w, col)
			}
			d += 44
		}
		// vòng tròn đích ở giữa đường của bước hiện tại
		if i == g.hint_step {
			mx := (x0 + x1) / 2
			my := (y0 + y1) / 2
			r := if g.hint_ready { f32(30 + 5 * math.sin(g.time * 10)) } else { f32(24) }
			for k in 0 .. 12 {
				a0 := f32(k) * math.pi / 6
				a1 := f32(k + 1) * math.pi / 6
				out << quad(mx + r * f32(math.cos(a0)), my + r * f32(math.sin(a0)),
					mx + r * f32(math.cos(a1)), my + r * f32(math.sin(a1)), 3.5, col)
			}
		}
	}
	return out
}

// wrap_hint: bẻ dòng theo từ, tối đa max ký tự mỗi dòng.
fn wrap_hint(text string, max int) []string {
	mut lines := []string{}
	mut cur := ''
	for word in text.split(' ') {
		if cur == '' {
			cur = word
		} else if cur.runes().len + 1 + word.runes().len <= max {
			cur += ' ' + word
		} else {
			lines << cur
			cur = word
		}
	}
	if cur != '' {
		lines << cur
	}
	return lines
}

fn fmt_secs(t f32) string {
	whole := int(t)
	frac := int((t - f32(whole)) * 10 + 0.5)
	return if frac >= 10 { '${whole + 1}.0' } else { '${whole}.${frac}' }
}

// hint_lines: chữ trong panel — bước cắt theo thứ tự + item của màn.
fn (g &GameController) hint_lines(max_chars int) ([]string, []int) {
	// trả về các dòng và chỉ số bước cắt của từng dòng (-1: không phải bước)
	mut lines := []string{}
	mut step_of := []int{}
	plan := hint_plans[g.level]
	if plan.len == 0 {
		lines << g.tr('Wait — no slash needed, let it play out')
		step_of << -1
	}
	for i, c in plan {
		txt := if c.a != c.b {
			g.trf('Step {}: one slash cuts both ropes at about {}s', ['${i + 1}', fmt_secs(c.t)])
		} else {
			g.trf('Step {}: slash at about {}s', ['${i + 1}', fmt_secs(c.t)])
		}
		for ln in wrap_hint(txt, max_chars) {
			lines << ln
			step_of << i
		}
	}
	// cách dùng item có trong màn (tối đa 2 loại, ưu tiên item mới của màn)
	mut kinds := []int{}
	if is_intro_level(g.level) {
		kinds << intro_kind(g.level)
	}
	for it in g.sim.lv.items {
		if it.kind !in kinds {
			kinds << it.kind
		}
	}
	for kind in kinds[..int(fmin(2, f32(kinds.len)))] {
		for ln in wrap_hint('- ' + g.tr(item_hint(kind)), max_chars) {
			lines << ln
			step_of << -1
		}
	}
	if g.sim.lv.text != '' && !is_intro_level(g.level) {
		for ln in wrap_hint('- ' + g.tr(g.sim.lv.text), max_chars) {
			lines << ln
			step_of << -1
		}
	}
	lines << g.tr('Release your slash when the line turns green')
	step_of << -1
	return lines, step_of
}

// build_hint_ui: nút bóng đèn góc dưới phải (luôn hiện trong màn chơi) +
// panel gợi ý khi đang bật. Gọi trong load_level sau khi HUD dựng lại.
fn (mut g GameController) build_hint_ui() {
	mut hud := g.hud
	vo := g.scene().view_origin
	vs := g.scene().view_size
	ins := g.scene().safe_insets
	bx := vo.x + vs.x - 66 - ins.right
	by := vo.y + vs.y - 72 - ins.bottom
	g.hint_btn_x = bx
	g.hint_btn_y = by
	// nút tròn: viền tối, nền vàng khi bật / kem khi tắt, bóng đèn vẽ code
	g.panel(mut hud, bx, by, 112, 112, core.rgba(47, 72, 83, 255), 56)
	mut inner := core.Node.new('HintBtn')
	inner.position = core.vec2(bx, by)
	inner.add_component(&render.UITransform{ size: core.vec2(100, 100) })
	g.hint_btn_panel = inner.add_component(&render.Panel{
		color: if g.hint_on { core.rgba(255, 205, 64, 255) } else { core.rgba(247, 250, 246, 235) }
		radius: 50
		block_input: false
	})
	hud.add_child(mut inner)
	// tia sáng quanh bóng đèn
	for k in 0 .. 5 {
		ang := -70 + f32(k) * 35 // độ, quạt phía trên
		rad := ang * math.pi / 180
		mut ray := core.Node.new('Ray')
		ray.position = core.vec2(bx + 34 * f32(math.sin(rad)), by - 12 - 34 * f32(math.cos(rad)))
		ray.rotation = ang
		ray.add_component(&render.UITransform{ size: core.vec2(8, 19) })
		ray.add_component(&render.Panel{ color: core.rgba(214, 120, 20, 255), radius: 3, block_input: false })
		hud.add_child(mut ray)
	}
	// bầu đèn + đế (viền tối để nổi trên nền vàng khi bật)
	g.panel(mut hud, bx, by - 12, 54, 54, core.rgba(47, 72, 83, 255), 27)
	g.panel(mut hud, bx, by - 12, 46, 46, core.rgba(255, 214, 64, 255), 23)
	g.panel(mut hud, bx - 8, by - 22, 18, 18, core.rgba(255, 244, 190, 200), 9)
	g.panel(mut hud, bx, by + 17, 26, 15, core.rgba(96, 116, 128, 255), 4)
	g.panel(mut hud, bx, by + 29, 18, 8, core.rgba(96, 116, 128, 255), 3)
	g.btns << Btn{'hint', bx - 58, by - 58, 116, 116}
	// số thứ tự bước cắt, bám đường gợi ý (vị trí cập nhật mỗi khung)
	g.hint_nums.clear()
	g.hint_num_labels.clear()
	keep := g.ink
	g.ink = core.rgba(47, 72, 83, 255)
	for i in 0 .. hint_plans[g.level].len {
		mut n := core.Node.new('HintNum')
		n.add_component(&render.UITransform{ size: core.vec2(44, 44) })
		n.add_component(&render.Panel{ color: core.rgba(255, 255, 255, 235), radius: 22, block_input: false })
		hud.add_child(mut n)
		mut tn := core.Node.new('HintNumText')
		tn.add_component(&render.UITransform{ size: core.vec2(44, 44), anchor: core.vec2(0.5, 0.5) })
		tn.add_component(&render.Label{
			text: '${i + 1}'
			size: 28
			color: core.rgba(47, 72, 83, 255)
			align: 'center'
			valign: 'middle'
		})
		hud.add_child(mut tn)
		g.hint_nums << n
		g.hint_num_labels << tn
		n.active = false
		tn.active = false
	}
	g.ink = keep
	if g.hint_on {
		g.build_hint_panel()
	}
}

// build_hint_panel: panel chữ góc dưới trái, chừa chỗ nút bóng đèn bên phải.
fn (mut g GameController) build_hint_panel() {
	if g.hint_panel != unsafe { nil } {
		g.hint_panel.destroy()
		g.hint_panel = unsafe { nil }
	}
	mut hud := g.hud
	vo := g.scene().view_origin
	vs := g.scene().view_size
	ins := g.scene().safe_insets
	width := fmin(620, vs.x - 152)
	max_chars := int(width / 13.2)
	lines, step_of := g.hint_lines(max_chars)
	line_h := f32(35)
	height := 58 + f32(lines.len) * line_h + 14
	left := vo.x + 14 + ins.left
	bottom := vo.y + vs.y - 16 - ins.bottom
	top := bottom - height
	g.hint_panel = core.Node.new('HintPanel')
	mut panel_node := g.hint_panel
	hud.add_child(mut panel_node)
	mut p := g.hint_panel
	g.panel(mut p, left + width / 2, top + height / 2, width, height, core.rgba(247, 250, 246, 242), 24)
	keep := g.ink
	g.ink = core.rgba(47, 72, 83, 255)
	g.label(mut p, g.tr('Level hint'), left + 22, top + 32, 30, 'left')
	g.hint_step_labels.clear()
	g.hint_step_texts.clear()
	g.hint_step_of.clear()
	for i, ln in lines {
		lab := g.label(mut p, ln, left + 22, top + 58 + f32(i) * line_h + line_h / 2, 25, 'left')
		g.hint_step_labels << lab
		g.hint_step_texts << ln
		g.hint_step_of << step_of[i]
	}
	g.ink = keep
	g.hint_shown_step = -1
}

// toggle_hint: bật thì đặt lại màn để nhịp cắt khớp lời giải; tắt thì ẩn ngay.
fn (mut g GameController) toggle_hint() {
	if g.hint_on {
		g.hint_on = false
		g.hint_ready = false
		if g.hint_panel != unsafe { nil } {
			g.hint_panel.destroy()
			g.hint_panel = unsafe { nil }
		}
		if g.hint_btn_panel != unsafe { nil } {
			g.hint_btn_panel.color = core.rgba(247, 250, 246, 235)
		}
		for mut n in g.hint_nums {
			n.active = false
		}
		for mut n in g.hint_num_labels {
			n.active = false
		}
	} else {
		g.hint_on = true
		g.load_level(g.level)
	}
}

// update_hint: tiến bước khi dây đã cắt, tính đường gợi ý + nhịp xanh,
// đặt số thứ tự bám đường, tô đậm dòng bước hiện tại trong panel.
fn (mut g GameController) update_hint() {
	plan := hint_plans[g.level]
	g.hint_plan_len = plan.len
	if !g.hint_on {
		g.hint_ready = false
		return
	}
	for g.hint_step < plan.len && g.hint_cut_done(plan[g.hint_step]) {
		g.hint_step++
	}
	if g.hint_step < plan.len {
		c := plan[g.hint_step]
		g.hint_x0, g.hint_y0, g.hint_x1, g.hint_y1 = g.guide_for(c)
		g.hint_ready = math.abs(g.sim.time - c.t) <= 0.28 && g.over == 0
		g.hint_t_left = c.t - g.sim.time
	} else {
		g.hint_ready = false
		g.hint_t_left = 0
	}
	for i, mut n in g.hint_nums {
		show := i >= g.hint_step && !g.hint_cut_done(plan[i]) && g.menu == unsafe { nil }
		n.active = show
		g.hint_num_labels[i].active = show
		if show {
			x0, y0, x1, y1 := g.guide_for(plan[i])
			mx := (x0 + x1) / 2
			my := (y0 + y1) / 2 - 46
			n.position = core.vec2(mx, my)
			g.hint_num_labels[i].position = core.vec2(mx, my)
		}
	}
	if g.hint_shown_step != g.hint_step {
		g.hint_shown_step = g.hint_step
		for i, mut lab in g.hint_step_labels {
			first := i == 0 || g.hint_step_of[i - 1] != g.hint_step_of[i]
			lab.text = if g.hint_step_of[i] == g.hint_step && first {
				'> ' + g.hint_step_texts[i]
			} else {
				g.hint_step_texts[i]
			}
		}
	}
}
