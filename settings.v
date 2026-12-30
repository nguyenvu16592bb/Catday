module main

import velo.core
import velo.render

// Cài đặt: ngôn ngữ (velo-locale), âm lượng nhạc nền / hiệu ứng riêng, bật tắt hạt.
// Mọi thay đổi áp ngay và lưu store: 'lang', 'music_vol', 'sfx_vol', 'fx'.

const slider_x0 = f32(250)
const slider_x1 = f32(590)
const music_slider_y = f32(672)
const sfx_slider_y = f32(812)

fn (mut g GameController) apply_volumes() {
	for name, mut s in g.sounds {
		s.volume = if name.starts_with('music') { f32(0.34) * g.music_vol } else { f32(0.85) * g.sfx_vol }
	}
}

fn (mut g GameController) set_vol(music bool, v f32) {
	val := if v < 0 { f32(0) } else if v > 1 { f32(1) } else { v }
	mut st := g.scene().store
	if music {
		g.music_vol = val
		st.set_f32('music_vol', val)
		if val > 0 && !g.music {
			g.music = true
		}
		g.play_music()
		if g.music_knob != unsafe { nil } {
			g.music_knob.position.x = slider_x0 + (slider_x1 - slider_x0) * val
			g.music_pct.text = '${int(val * 100 + 0.5)}%'
			g.music_fill.position.x = slider_x0 + (slider_x1 - slider_x0) * val / 2
			if mut t := g.music_fill.get_component[render.UITransform]() {
				t.size.x = (slider_x1 - slider_x0) * val
			}
		}
	} else {
		g.sfx_vol = val
		st.set_f32('sfx_vol', val)
		if g.sfx_knob != unsafe { nil } {
			g.sfx_knob.position.x = slider_x0 + (slider_x1 - slider_x0) * val
			g.sfx_pct.text = '${int(val * 100 + 0.5)}%'
			g.sfx_fill.position.x = slider_x0 + (slider_x1 - slider_x0) * val / 2
			if mut t := g.sfx_fill.get_component[render.UITransform]() {
				t.size.x = (slider_x1 - slider_x0) * val
			}
		}
	}
	g.apply_volumes()
	st.set_bool('mute', g.music_vol <= 0 && g.sfx_vol <= 0)
}

fn (mut g GameController) slider_row(mut m core.Node, label string, y f32, val f32) (&core.Node, &render.Label) {
	g.label(mut m, label, 110, y - 44, 30, 'left')
	g.panel(mut m, (slider_x0 + slider_x1) / 2, y, slider_x1 - slider_x0, 14, core.rgba(224, 231, 232, 255), 7)
	mut fill := core.Node.new('Fill')
	fill.position = core.vec2(slider_x0 + (slider_x1 - slider_x0) * val / 2, y)
	fill.add_component(&render.UITransform{ size: core.vec2((slider_x1 - slider_x0) * val, 14) })
	fill.add_component(&render.Panel{ color: core.rgba(168, 217, 72, 255), radius: 7, block_input: false })
	m.add_child(mut fill)
	if y == music_slider_y {
		g.music_fill = fill
	} else {
		g.sfx_fill = fill
	}
	mut knob := core.Node.new('Knob')
	knob.position = core.vec2(slider_x0 + (slider_x1 - slider_x0) * val, y)
	knob.add_component(&render.UITransform{ size: core.vec2(46, 46) })
	knob.add_component(&render.Panel{ color: core.rgba(47, 72, 83, 255), radius: 23, block_input: false })
	m.add_child(mut knob)
	pct := g.label(mut m, '${int(val * 100 + 0.5)}%', 648, y, 28, 'center')
	return knob, pct
}

fn (mut g GameController) open_settings() {
	g.close_settings()
	g.sbtns.clear()
	g.settings = core.Node.new('Settings')
	mut root := g.node
	root.add_child(mut g.settings)
	mut m := g.settings
	keep := g.ink
	g.ink = core.rgba(47, 72, 83, 255)
	g.panel(mut m, 378, 672, 4000, 4000, core.rgba(28, 46, 56, 120), 0)
	g.panel(mut m, 378, 705, 660, 820, core.rgba(247, 250, 246, 255), 34)
	g.label(mut m, g.tr('Settings'), 378, 372, 46, 'center')
	g.label(mut m, g.tr('Language'), 110, 452, 30, 'left')
	for i, l in catalog.languages {
		x := 168 + f32(i) * 210
		g.panel(mut m, x, 522, 196, 66, if i == g.lang { core.rgba(168, 217, 72, 255) } else { core.rgba(224, 231, 232, 255) },
			33)
		g.label(mut m, l.name, x, 522, 27, 'center')
		g.sbtns << Btn{'lang${i}', x - 98, 489, 196, 66}
	}
	g.music_knob, g.music_pct = g.slider_row(mut m, g.tr('Music'), music_slider_y, g.music_vol)
	g.sfx_knob, g.sfx_pct = g.slider_row(mut m, g.tr('Sound'), sfx_slider_y, g.sfx_vol)
	g.panel(mut m, 378, 928, 340, 62, if g.fx_on { core.rgba(168, 217, 72, 255) } else { core.rgba(224, 231, 232, 255) },
		31)
	g.label(mut m, g.tr(if g.fx_on { 'Effects: On' } else { 'Effects: Off' }), 378, 928, 28, 'center')
	g.sbtns << Btn{'fx', 208, 897, 340, 62}
	g.panel(mut m, 378, 1032, 260, 62, core.rgba(47, 72, 83, 255), 31)
	keep2 := g.ink
	g.ink = core.rgba(255, 255, 255, 255)
	g.label(mut m, g.tr('Back'), 378, 1032, 30, 'center')
	g.ink = keep2
	g.sbtns << Btn{'back', 248, 1001, 260, 62}
	g.ink = keep
}

fn (mut g GameController) close_settings() {
	if g.settings != unsafe { nil } {
		g.settings.destroy()
		g.settings = unsafe { nil }
		g.music_knob = unsafe { nil }
		g.sfx_knob = unsafe { nil }
	}
}

fn (mut g GameController) press_settings(p core.Vec2) {
	for b in g.sbtns {
		if p.x < b.x || p.x > b.x + b.w || p.y < b.y || p.y > b.y + b.h {
			continue
		}
		match b.id {
			'back' {
				g.close_settings()
				g.open_menu(g.page)
			}
			'fx' {
				g.fx_on = !g.fx_on
				mut st := g.scene().store
				st.set_bool('fx', g.fx_on)
				g.parts.on = g.fx_on
				if !g.fx_on {
					g.parts.clear()
				}
				g.open_settings()
			}
			else { // langN
				i := b.id[4..].int()
				mut st := g.scene().store
				catalog.choose(mut st, i)
				g.lang = catalog.current_index(st)
				if g.level_label != unsafe { nil } {
					g.level_label.text = g.trf('Level {}', ['${g.level + 1}'])
				}
				if g.hint_label != unsafe { nil } && g.sim.lv.text != '' {
					g.hint_label.text = g.tr(g.sim.lv.text)
				}
				if g.hint_on {
					g.build_hint_panel()
				}
				g.open_menu(g.page)
				g.open_settings()
			}
		}
		g.sfx('swish')
		return
	}
}

// Kéo thanh âm lượng: trả true nếu điểm chạm nằm trên một thanh trượt.
fn (mut g GameController) drag_slider(p core.Vec2) bool {
	if p.x < slider_x0 - 30 || p.x > slider_x1 + 30 {
		return false
	}
	v := (p.x - slider_x0) / (slider_x1 - slider_x0)
	if p.y > music_slider_y - 42 && p.y < music_slider_y + 42 {
		g.set_vol(true, v)
		return true
	}
	if p.y > sfx_slider_y - 42 && p.y < sfx_slider_y + 42 {
		g.set_vol(false, v)
		return true
	}
	return false
}
