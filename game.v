module main

import math
import velo.assets
import velo.audio
import velo.core
import velo.kine2d
import locale
import velo.render

const char_scale = f32(0.785)

struct Actor {
mut:
	node  &core.Node      = unsafe { nil }
	kine  &kine2d.Kine2D  = unsafe { nil }
	anim  string
	x     f32 // vị trí khi tự đi
	dir   f32 = 1
	leave f32 = -1 // giây từ lúc bắt đầu rời màn
	stay  bool
}

struct Btn {
	id string
	x  f32
	y  f32
	w  f32
	h  f32
}

const world_names = ['Meadow', 'Sunset', 'Bamboo Forest', 'Moonlit Night', 'Snowy Mountain']

struct Fx {
mut:
	node &core.Node      = unsafe { nil }
	spr  &render.Sprite  = unsafe { nil }
	vx   f32
	vy   f32
	g    f32
	spin f32
	t    f32
	life f32
	s0   f32
	s1   f32
}

// GameController dựng cảnh, đọc thao tác kéo chém và nối mô phỏng với hình ảnh.
pub struct GameController {
	core.Component
pub mut:
	level   int              @['hide']
	sim     Sim              @['hide']
	stage   &core.Node       = unsafe { nil } @['hide']
	front   &core.Node       = unsafe { nil } @['hide']
	hud     &core.Node       = unsafe { nil } @['hide']
	actors  []Actor          @['hide']
	fx      []Fx             @['hide']
	boats   []&core.Node     @['hide']
	carts   []&core.Node     @['hide']
	caps    []&core.Node     @['hide']
	clouds  []&core.Node     @['hide']
	waves   []&core.Node     @['hide']
	line    &LinePainter     = unsafe { nil } @['hide']
	swords  []&render.Sprite @['hide']
	tip     &render.Label    = unsafe { nil } @['hide']
	sounds  map[string]&audio.AudioSource @['hide']
	drag    bool             @['hide']
	hint    f32              @['hide']
	over    int              @['hide'] // 1 thắng, -1 thua
	over_t  f32              @['hide']
	time    f32              @['hide']
	slow    f32              @['hide']
	seed    u32 = 7 @['hide']
	bg      &core.Node       = unsafe { nil } @['hide']
	menu    &core.Node       = unsafe { nil } @['hide']
	world   int = -1 @['hide']
	page    int              @['hide']
	btns    []Btn            @['hide']
	mbtns   []Btn            @['hide']
	eaten   bool             @['hide'] // lần chạm này thuộc về nút
	plats   []&core.Node     @['hide']
	fires   []&core.Node     @['hide']
	gusts   []&core.Node     @['hide']
	fans    []&core.Node     @['hide']
	flows   []&core.Node     @['hide']
	marks   []&render.Sprite @['hide']
	bloons  []&core.Node     @['hide']
	mute    bool             @['hide']
	ink     core.Color = core.rgba(47, 72, 83, 255) @['hide']
	music   bool             @['hide']
	parts   Particles        @['hide'] // pool hạt hiệu ứng vẽ code
	parts_n &core.Node       = unsafe { nil } @['hide']
	fx_on   bool = true      @['hide'] // công tắc hiệu ứng hạt trong menu
	ember_t f32              @['hide'] // nhịp tàn lửa dây cháy
	trail_t f32              @['hide'] // nhịp vệt mờ khi đu
	drag_t  f32              @['hide'] // nhịp lấp lánh đầu ngón tay
	lang    int              @['hide'] // chỉ số ngôn ngữ trong catalog (velo-locale)
	music_vol f32 = 1        @['hide'] // âm lượng nhạc nền 0..1, lưu store
	sfx_vol   f32 = 1        @['hide'] // âm lượng hiệu ứng 0..1, lưu store
	settings  &core.Node     = unsafe { nil } @['hide']
	sbtns     []Btn          @['hide']
	music_knob &core.Node    = unsafe { nil } @['hide']
	sfx_knob   &core.Node    = unsafe { nil } @['hide']
	music_pct  &render.Label = unsafe { nil } @['hide']
	music_fill &core.Node    = unsafe { nil } @['hide']
	sfx_fill   &core.Node    = unsafe { nil } @['hide']
	sfx_pct    &render.Label = unsafe { nil } @['hide']
	level_label &render.Label = unsafe { nil } @['hide']
	hint_label  &render.Label = unsafe { nil } @['hide']
	// gợi ý qua màn v1.5.2 (hint.v)
	hint_on     bool @['hide']
	hint_step   int  @['hide']
	hint_ready  bool @['hide'] // đường gợi ý đang xanh: vuốt ngay
	hint_t_left f32  @['hide']
	hint_x0     f32  @['hide']
	hint_y0     f32  @['hide']
	hint_x1     f32  @['hide']
	hint_y1     f32  @['hide']
	hint_btn_x  f32  @['hide']
	hint_btn_y  f32  @['hide']
	hint_plan_len int @['hide']
	hint_panel  &core.Node = unsafe { nil } @['hide']
	hint_btn_panel &render.Panel = unsafe { nil } @['hide']
	hint_nums   []&core.Node @['hide']
	hint_num_labels []&core.Node @['hide']
	hint_step_labels []&render.Label @['hide']
	hint_step_texts []string @['hide']
	hint_step_of []int @['hide']
	hint_shown_step int = -1 @['hide']
}

fn (mut g GameController) rnd(a f32, b f32) f32 {
	g.seed = (g.seed * 1103 + 12347) % 65521
	return a + (b - a) * f32(g.seed) / 65521
}

fn sprite(name string, w f32, h f32) &render.Sprite {
	return &render.Sprite{
		texture: assets.ref[assets.Texture]('sp_' + name)
		size:    core.vec2(w, h)
	}
}

fn (mut g GameController) img(mut parent core.Node, name string, x f32, y f32, w f32, h f32) &core.Node {
	mut n := core.Node.new(name)
	n.position = core.vec2(x, y)
	n.add_component(sprite(name, w, h))
	parent.add_child(mut n)
	return n
}

fn (mut g GameController) texture(name string) &assets.Texture {
	mut db := g.assets()
	return db.load[assets.Texture]('sp_' + name) or { unsafe { nil } }
}

pub fn (mut g GameController) start() {
	for name in ['cut', 'land', 'splash', 'ouch', 'boing', 'win', 'happy', 'swish', 'clang', 'flower', 'fire', 'music', 'music2', 'music3'] {
		mut n := core.Node.new('Sfx_' + name)
		src := n.add_component(&audio.AudioSource{
			clip:          assets.ref[assets.AudioClip]('sfx_' + name)
			play_on_start: false
			looping:       name.starts_with('music')
			bus:           if name.starts_with('music') { 'music' } else { 'sfx' }
			volume:        if name.starts_with('music') { f32(0.34) } else { f32(0.85) }
		})
		g.node.add_child(mut n)
		g.sounds[name] = src
	}
	mut root := g.node
	g.bg = core.Node.new('Bg')
	root.add_child(mut g.bg)
	g.stage = core.Node.new('Stage')
	root.add_child(mut g.stage)
	g.front = core.Node.new('Front')
	root.add_child(mut g.front)
	mut ln := core.Node.new('Line')
	g.line = ln.add_component(&LinePainter{ ring: g.texture('ring') })
	root.add_child(mut ln)
	mut hn := core.Node.new('HintLine')
	hn.add_component(&HintPainter{ game: g })
	root.add_child(mut hn)
	g.hud = core.Node.new('Hud')
	root.add_child(mut g.hud)
	g.parts = new_particles()
	mut pn := core.Node.new('Particles')
	pn.add_component(&ParticlePainter{ game: g })
	root.add_child(mut pn)
	g.parts_n = pn
	mut st := g.scene().store
	catalog.detect_device(mut st)
	g.lang = catalog.current_index(st)
	g.mute = st.get_bool('mute', false)
	g.music_vol = st.get_f32('music_vol', if g.mute { f32(0) } else { f32(1) })
	g.sfx_vol = st.get_f32('sfx_vol', if g.mute { f32(0) } else { f32(1) })
	g.apply_volumes()
	g.fx_on = st.get_bool('fx', true)
	g.parts.on = g.fx_on
	at := st.get_int('level', 0) % level_count
	if st.get_int('open', 0) < at { // bản 20 màn chỉ lưu màn đang chơi
		st.set_int('open', at)
	}
	g.load_level(at)
}

// set_world dựng nền của một vùng; vùng đầu đúng như ảnh mẫu.
fn (mut g GameController) set_world(w int) {
	if g.world == w {
		return
	}
	g.world = w
	g.clouds.clear()
	g.bg.destroy()
	g.bg = core.Node.new('Bg')
	mut all := g.node
	all.insert_child(mut g.bg, 0)
	mut root := g.bg
	// trời, mây: đúng chỗ như ảnh mẫu
	k := if w == 0 { '' } else { '${w + 1}' }
	mut sky := g.img(mut root, 'sky' + k, 378, 350, 4000, 1500)
	sky.name = 'Sky'
	if w == 3 {
		for i in -2 .. 3 {
			g.img(mut root, 'stars', 378 + f32(i) * 755.5, 150, 756, 260)
		}
		g.img(mut root, 'moon', 590, 128, 170, 170)
	}
	if w > 0 {
		h := if w == 2 { f32(1500) } else { f32(460) }
		for i in -2 .. 3 {
			mut n := g.img(mut root, 'far' + k, 378 + f32(i) * 755.5, 1103 - h / 2, 756, h)
			if i % 2 != 0 {
				if mut sp := n.get_component[render.Sprite]() {
					sp.flip_x = true
				}
			}
		}
	}
	for c in [[f32(1), 680, 111, 300, 114], [f32(2), 39, 340, 218, 116], [f32(3), 419, 206, 78, 40], [f32(4), 660, 362, 100, 48], [f32(5), 186, 556, 132, 106], [f32(6), 525, 514, 62, 36]] {
		mut n := g.img(mut root, 'cloud${int(c[0])}', c[1], c[2], c[3], c[4])
		if mut sp := n.get_component[render.Sprite]() {
			sp.color = core.rgba(255, 255, 255, [u8(118), 120, 90, 38, 170][w])
		}
		g.clouds << n
	}
	for i in -2 .. 3 {
		mut n := g.img(mut root, 'ground' + k, 378 + f32(i) * 755.5, 1305, 756, 430)
		if i % 2 != 0 {
			if mut sp := n.get_component[render.Sprite]() {
				sp.flip_x = true
			}
		}
	}
	mut deep := core.Node.new('Deep')
	deep.position = core.vec2(378, 1518 + 500)
	deep.add_component(&render.UITransform{ size: core.vec2(4000, 1000) })
	deep.add_component(&render.Panel{ color: [core.rgba(166, 103, 59, 255), core.rgba(148, 84, 58, 255), core.rgba(131, 96, 57, 255), core.rgba(58, 54, 97, 255), core.rgba(108, 128, 152, 255)][w], block_input: false })
	root.add_child(mut deep)
	g.line.light = w == 3
	g.line.ring = g.texture(if w == 3 { 'ring_l' } else { 'ring' })
	g.ink = if w == 3 { core.rgba(234, 241, 248, 255) } else { core.rgba(47, 72, 83, 255) }
	if g.music {
		g.play_music()
	}
}

fn (mut g GameController) play_music() {
	want := ['music', 'music2', 'music', 'music3', 'music2'][g.world]
	for n in ['music', 'music2', 'music3'] {
		if mut m := g.sounds[n] {
			if n == want && g.music_vol > 0 {
				if !m.is_playing() {
					m.play()
				}
			} else if m.is_playing() {
				m.stop()
			}
		}
	}
}

fn (mut g GameController) load_level(i int) {
	g.level = i
	lv := level_at(i)
	g.sim = new_sim(lv, flowers[i])
	g.set_world(i / 20)
	g.over = 0
	g.over_t = 0
	g.drag = false
	g.hint = 0
	g.hint_step = 0
	g.hint_ready = false
	g.hint_panel = unsafe { nil }
	g.line.alpha = 0
	g.line.flash = 0
	g.actors.clear()
	g.fx.clear()
	g.parts.clear()
	g.boats.clear()
	g.carts.clear()
	g.caps.clear()
	g.waves.clear()
	g.swords.clear()
	g.btns.clear()
	g.plats.clear()
	g.fires.clear()
	g.gusts.clear()
	g.fans.clear()
	g.flows.clear()
	g.marks.clear()
	g.bloons.clear()
	mut root := g.node
	g.stage.destroy()
	g.front.destroy()
	g.hud.destroy()
	g.stage = core.Node.new('Stage')
	g.front = core.Node.new('Front')
	g.hud = core.Node.new('Hud')
	root.add_child(mut g.stage)
	root.add_child(mut g.front)
	root.add_child(mut g.hud)
	if g.parts_n != unsafe { nil } { // hạt vẽ trên cảnh và HUD, dưới menu
		g.parts_n.remove_from_parent()
		root.add_child(mut g.parts_n)
	}
	mut stage := g.stage
	// nước sau người: mép dọc THẲNG liền đúng biên hồ q[0]..q[1] (không cong,
	// không nới rộng dưới bờ), mặt sóng mềm ngang ground_y, kéo xuống đáy màn
	for q in lv.water {
		mut n := g.img(mut stage, 'water', (q[0] + q[1]) / 2, ground_y + 238, q[1] - q[0], 520)
		if mut sp := n.get_component[render.Sprite]() {
			sp.draw_mode = 'sliced'
			sp.border_top = 76
			sp.border_bottom = 30
			sp.pixel_scale = 0.5
			if g.world == 3 {
				sp.color = core.rgba(150, 165, 222, 255)
			}
		}
	}
	// dây
	mut rp := core.Node.new('Ropes')
	rp.add_component(&RopePainter{ game: g, tex: g.texture('rope'), link: g.texture('chain') })
	stage.add_child(mut rp)
	mut ip0 := core.Node.new('ItemsBack')
	ip0.add_component(&ItemPainter{ game: g, layer: 0 })
	stage.add_child(mut ip0)
	for b in lv.beams {
		mut n := g.img(mut stage, 'beam', (b[0] + b[1]) / 2, b[2], b[1] - b[0], 40)
		if mut sp := n.get_component[render.Sprite]() {
			sp.draw_mode = 'sliced'
			sp.border_left = 40
			sp.border_right = 40
			sp.pixel_scale = 0.5
		}
	}
	for r in lv.ropes {
		if r.move != 0 {
			g.carts << g.img(mut stage, 'trolley', r.ax, r.ay + 2, 46, 40)
		} else {
			g.carts << core.Node.new('none')
		}
	}
	for p in lv.plats {
		g.plats << g.img(mut stage, 'plat', (p[0] + p[1]) / 2, p[2] + 15, p[1] - p[0], 34)
	}
	for q in lv.shrooms {
		g.caps << g.img(mut stage, 'shroom', q.x, ground_y - 33, 118, 78)
	}
	for q in lv.guards {
		g.img(mut stage, 'guard', (q[0] + q[2]) / 2, (q[1] + q[3]) / 2, q[2] - q[0] + 6, q[3] - q[1] + 6)
	}
	for f in flowers[i] {
		g.flows << g.img(mut stage, 'flower', f[0], f[1], 42, 42)
	}
	mut girls := i // bé gái áo mèo và áo hổ luân phiên
	for w in lv.who {
		mut n := core.Node.new(if w.kind == crate { 'Crate' } else if w.kind == girl { 'Girl' } else { 'Boy' })
		mut a := Actor{
			node: n
		}
		if w.kind == crate {
			g.bloons << core.Node.new('none')
			mut c := g.img(mut n, 'crate', 0, 54, 104, 104)
			c.name = 'Box'
		} else {
			if w.balloon {
				mut bl := g.img(mut n, 'balloon', 26, -142, 74, 101)
				bl.rotation = 7
				g.bloons << bl
			} else {
				g.bloons << core.Node.new('none')
			}
			mut k := core.Node.new('Rig')
			name := if w.kind != girl {
				'deer'
			} else if girls % 2 == 0 {
				'cat'
			} else {
				'tiger'
			}
			if w.kind == girl {
				girls++
			}
			a.kine = k.add_component(&kine2d.Kine2D{
				data:      assets.ref[assets.TextAsset](name + '-skel')
				atlas:     assets.ref[assets.TextAsset](name + '-atlas')
				animation: 'idle'
			})
			k.scale = core.vec2(char_scale, char_scale)
			k.position = core.vec2(0, foot(w.kind))
			n.add_child(mut k)
			a.anim = 'idle'
			a.kine.time = f32(g.actors.len) * 0.7
		}
		stage.add_child(mut n)
		g.actors << a
	}
	mut front := g.front
	for r in lv.ropes {
		g.fires << if r.burn > 0 { g.img(mut front, 'flame', r.ax, r.ay + 60, 40, 54) } else { core.Node.new('none') }
	}
	for w in lv.winds {
		left := w.ax > 0
		mut fan := g.img(mut front, 'fan', if left { f32(34) } else { f32(722) }, (w.y0 + w.y1) / 2, 74, 89)
		g.fans << fan
		for q in 0 .. 7 {
			mut n := g.img(mut front, 'gust', 0, w.y0 + (w.y1 - w.y0) * (f32(q) + 0.5) / 7, 90, 26)
			if mut sp := n.get_component[render.Sprite]() {
				sp.flip_x = !left
			}
			g.gusts << n
		}
	}
	for b in lv.boats {
		g.boats << g.img(mut front, 'boat', b.x, ground_y + 12, 176, 64)
	}
	for q in lv.water {
		// lớp nước trước chỉ nhuộm chân người/đáy thuyền, mờ dần ở trên,
		// không vẽ lại đường sóng (bản cũ lệch 36px tạo sóng đôi)
		mut n := g.img(mut front, 'water_front', (q[0] + q[1]) / 2, ground_y + 252, q[1] - q[0], 480)
		if mut sp := n.get_component[render.Sprite]() {
			sp.draw_mode = 'sliced'
			sp.border_top = 96
			sp.border_bottom = 24
			sp.pixel_scale = 0.5
			if g.world == 3 {
				sp.color = core.rgba(150, 165, 222, 255)
			}
		}
		g.waves << n
		// bờ thẳng đứng liền khối đúng biên hồ, cỏ mặt đất hiện qua phần trên
		if q[0] > 0 {
			g.img(mut front, 'bank' + if g.world > 0 { '${g.world + 1}' } else { '' }, q[0] - 18, ground_y + 120, 80, 240)
		}
		if q[1] < 756 {
			mut e := g.img(mut front, 'bank' + if g.world > 0 { '${g.world + 1}' } else { '' }, q[1] + 18, ground_y + 120, 80, 240)
			if mut sp := e.get_component[render.Sprite]() {
				sp.flip_x = true
			}
		}
	}
	for q in lv.thorns {
		n := int(fmax(1, (q[1] - q[0]) / 78 + 0.5))
		step := (q[1] - q[0]) / f32(n)
		for i2 in 0 .. n {
			g.img(mut front, 'thorn', q[0] + step * (f32(i2) + 0.5), ground_y - 24, step + 12, 62)
		}
	}
	mut ip1 := core.Node.new('ItemsFront')
	ip1.add_component(&ItemPainter{ game: g, layer: 1 })
	front.add_child(mut ip1)
	// màn 1 lần đầu để trống đúng như ảnh; sau đó hiện số màn, nút, hoa và số nhát chém
	if i > 0 || g.scene().store.get_int('open', 0) > 0 {
		top := g.scene().view_origin.y + g.scene().safe_insets.top
		mut hud := g.hud
		g.icon(mut hud, 'i_menu', 42, top + 46, 42)
		g.btns << Btn{'menu', 0, top + 4, 180, 84}
		g.level_label = g.label(mut hud, g.trf('Level {}', ['${i + 1}']), 74, top + 46, 30, 'left')
		g.icon(mut hud, 'i_retry', 226, top + 46, 42)
		g.btns << Btn{'retry', 184, top + 4, 84, 84}
		for k in 0 .. flowers[i].len {
			mut n := g.img(mut hud, 'flower', 344 + f32(k) * 40, top + 46, 36, 36)
			if sp := n.get_component[render.Sprite]() {
				g.marks << sp
			}
		}
		for k in 0 .. lv.cuts {
			mut n := g.img(mut hud, 'sword', 728 - f32(k) * 42, top + 46, 36, 36)
			if sp := n.get_component[render.Sprite]() {
				g.swords << sp
			}
		}
		if lv.text != '' {
			txt := g.tr(lv.text)
			// hint dài nhất (tiếng Tây Ban Nha, 59-63 ký tự) tràn hai mép ở cỡ 26
			g.hint_label = g.label(mut hud, txt, 378, top + 116, if txt.runes().len > 57 { 23 } else if txt.runes().len > 40 { 26 } else { 32 }, 'center')
		}
	}
	g.build_hint_ui()
	if g.music {
		g.play_music()
	}
}

fn (mut g GameController) icon(mut parent core.Node, name string, x f32, y f32, size f32) &core.Node {
	mut n := g.img(mut parent, name, x, y, size, size)
	if g.world == 3 && g.menu == unsafe { nil } { // nền tối: đệm một vòng sáng sau biểu tượng
		mut c := core.Node.new('Pad')
		c.position = core.vec2(x, y)
		c.add_component(&render.UITransform{ size: core.vec2(size + 14, size + 14) })
		c.add_component(&render.Panel{ color: core.rgba(234, 241, 248, 215), radius: (size + 14) / 2, block_input: false })
		parent.insert_child(mut c, 0)
	}
	return n
}

fn (mut g GameController) panel(mut parent core.Node, x f32, y f32, w f32, h f32, c core.Color, radius f32) {
	mut n := core.Node.new('Panel')
	n.position = core.vec2(x, y)
	n.add_component(&render.UITransform{ size: core.vec2(w, h) })
	n.add_component(&render.Panel{ color: c, radius: radius, block_input: false })
	parent.add_child(mut n)
}

// open_menu: bảng 100 màn, mỗi trang một vùng 20 màn.
fn (mut g GameController) open_menu(page int) {
	if g.menu != unsafe { nil } {
		g.menu.destroy()
	}
	g.page = page
	g.mbtns.clear()
	g.menu = core.Node.new('Menu')
	mut root := g.node
	root.add_child(mut g.menu)
	mut m := g.menu
	keep := g.ink
	g.ink = core.rgba(47, 72, 83, 255)
	st := g.scene().store
	open := st.get_int('open', 0)
	g.panel(mut m, 378, 672, 4000, 4000, core.rgba(28, 46, 56, 150), 0)
	g.panel(mut m, 378, 668, 712, 1070, core.rgba(247, 250, 246, 255), 34)
	g.label(mut m, g.tr(world_names[page]), 378, 204, 46, 'center')
	mut sum := 0
	for i in 0 .. level_count {
		sum += st.get_int('f${i}', 0)
	}
	g.img(mut m, 'flower', 318, 262, 34, 34)
	g.label(mut m, '${sum}', 344, 262, 30, 'left')
	g.icon(mut m, if g.music_vol <= 0 && g.sfx_vol <= 0 { 'i_mute' } else { 'i_sound' }, 84, 200, 54)
	g.mbtns << Btn{'settings', 36, 152, 96, 96}
	g.icon(mut m, 'i_close', 672, 200, 54)
	g.mbtns << Btn{'close', 624, 152, 96, 96}
	g.panel(mut m, 545, 262, 204, 54, core.rgba(168, 217, 72, 255), 27)
	g.label(mut m, g.tr('Settings'), 545, 262, 28, 'center')
	g.mbtns << Btn{'settings', 443, 235, 204, 54}
	tint := [core.rgba(168, 217, 72, 255), core.rgba(250, 190, 130, 255), core.rgba(160, 215, 175, 255), core.rgba(160, 170, 226, 255), core.rgba(186, 214, 236, 255)][page]
	for k in 0 .. 20 {
		i := page * 20 + k
		x := 126 + f32(k % 4) * 168
		y := 378 + f32(k / 4) * 150
		ok := i <= open
		if i == g.level {
			g.panel(mut m, x, y, 150, 134, core.rgba(47, 72, 83, 255), 26)
		}
		g.panel(mut m, x, y, 138, 122, if ok { tint } else { core.rgba(224, 231, 232, 255) }, 22)
		if ok {
			g.mbtns << Btn{'go${i}', x - 78, y - 70, 156, 140}
			g.label(mut m, '${i + 1}', x, y - 18, 44, 'center')
			got := st.get_int('f${i}', 0)
			for q in 0 .. flowers[i].len {
				mut n := g.img(mut m, 'flower', x + (f32(q) - 1) * 32, y + 32, 28, 28)
				if q >= got {
					if mut sp := n.get_component[render.Sprite]() {
						sp.color = core.rgba(255, 255, 255, 70)
					}
				}
			}
		} else {
			g.icon(mut m, 'i_lock', x, y, 52)
		}
	}
	if page > 0 {
		mut n := g.icon(mut m, 'i_next', 214, 1140, 60)
		if mut sp := n.get_component[render.Sprite]() {
			sp.flip_x = true
		}
		g.mbtns << Btn{'prev', 150, 1080, 128, 120}
	}
	if page < 4 {
		g.icon(mut m, 'i_next', 542, 1140, 60)
		g.mbtns << Btn{'next', 478, 1080, 128, 120}
	}
	g.label(mut m, '${page + 1} / 5', 378, 1140, 34, 'center')
	g.ink = keep
}

fn (mut g GameController) close_menu() {
	g.close_settings()
	if g.menu != unsafe { nil } {
		g.menu.destroy()
		g.menu = unsafe { nil }
	}
}

fn (mut g GameController) press(list []Btn, p core.Vec2) bool {
	for b in list {
		if p.x < b.x || p.x > b.x + b.w || p.y < b.y || p.y > b.y + b.h {
			continue
		}
		g.sfx('swish')
		match b.id {
			'menu' { g.open_menu(g.level / 20) }
			'retry' { g.load_level(g.level) }
			'close' { g.close_menu() }
			'prev' { g.open_menu(g.page - 1) }
			'next' { g.open_menu(g.page + 1) }
			'settings' { g.open_settings() }
			'hint' { g.toggle_hint() }
			else {
				i := b.id[2..].int()
				g.hint_on = false
				mut st := g.scene().store
				st.set_int('level', i)
				g.close_menu()
				g.load_level(i)
			}
		}
		return true
	}
	return false
}

fn (mut g GameController) label(mut parent core.Node, text string, x f32, y f32, size int, align string) &render.Label {
	mut n := core.Node.new('Text')
	n.position = core.vec2(x, y)
	n.add_component(&render.UITransform{
		size:   core.vec2(700, f32(size) * 1.6)
		anchor: core.vec2(if align == 'left' { f32(0) } else { f32(0.5) }, 0.5)
	})
	l := n.add_component(&render.Label{
		text:   text
		size:   size
		color:  g.ink
		align:  align
		valign: 'middle'
	})
	parent.add_child(mut n)
	return l
}

fn (mut g GameController) sfx(name string) {
	if g.sfx_vol <= 0 {
		return
	}
	if mut s := g.sounds[name] {
		s.play()
	}
}

pub fn (mut g GameController) update(dt0 f32) {
	dt := f32(fmin(dt0, 0.05))
	g.time += dt
	g.handle_input(dt)
	g.parts.update(dt)
	if g.menu != unsafe { nil } {
		return
	}
	mut k := f32(1)
	if g.hint_on {
		k = 0.8 // bật gợi ý: chậm nhịp 0,8x cho dễ canh đường xanh (plan tính theo sim.time)
	}
	if g.slow > 0 { // khựng nhẹ khi dây đứt
		g.slow -= dt
		k = 0.25
	}
	g.sim.step(dt * k)
	for e in g.sim.events {
		g.on_event(e)
	}
	g.sim.events.clear()
	g.place(dt)
	g.update_hint()
	g.run_fx(dt)
	g.emit_ambient(dt)
	g.line.flash = f32(fmax(0, g.line.flash - dt * 4))
	for i, mut c in g.clouds {
		c.position.x += f32(math.sin(g.time * 0.25 + f32(i) * 1.7)) * 1.6 * dt
	}
	for i in 0 .. g.swords.len {
		left := g.sim.lv.cuts - g.sim.used
		g.swords[i].color = core.rgba(255, 255, 255, if i < left { u8(255) } else { u8(60) })
	}
	for i in 0 .. g.marks.len {
		g.marks[i].color = core.rgba(255, 255, 255, if g.got() > i { u8(255) } else { u8(70) })
	}
	res := g.sim.result()
	if g.over == 0 && res != 0 {
		g.over = res
		g.over_t = 0
	}
	if g.over != 0 {
		was := g.over_t
		g.over_t += dt
		if g.over > 0 && was < 0.35 && g.over_t >= 0.35 {
			g.sfx('win')
			mut st := g.scene().store
			if g.got() > st.get_int('f${g.level}', 0) {
				st.set_int('f${g.level}', g.got())
			}
			for a in g.actors {
				if a.kine != unsafe { nil } {
					for _ in 0 .. 7 {
						g.pop('heart', a.node.position.x + g.rnd(-40, 40), a.node.position.y - g.rnd(10, 110),
							26, g.rnd(-50, 50), g.rnd(-150, -60), -30, 1.5)
					}
				}
			}
			for _ in 0 .. 22 {
				g.pop('spark', g.rnd(40, 716), g.rnd(150, 520), 34, g.rnd(-40, 40), g.rnd(20, 90),
					120, 1.7)
			}
			g.parts.confetti(120, 240, 42)
			g.parts.confetti(636, 240, 42)
			g.parts.confetti(378, 170, 36)
		}
		if g.over < 0 && g.over_t > 1.7 {
			g.load_level(g.level)
		} else if g.over > 0 && (g.over_t > 5.2 || (g.over_t > 2.6 && g.all_gone())) {
			next := (g.level + 1) % level_count
			mut st := g.scene().store
			st.set_int('level', next)
			if next > st.get_int('open', 0) {
				st.set_int('open', next)
			}
			last := g.level == level_count - 1
			g.hint_on = false
			g.load_level(next)
			if last {
				g.open_menu(4)
				keep := g.ink
				g.ink = core.rgba(255, 255, 255, 255)
				g.label(mut g.menu, g.tr('Everyone is rescued!'), 378, 94, 42, 'center')
				g.ink = keep
			}
		}
	}
}

fn (g &GameController) got() int {
	mut n := 0
	for v in g.sim.got {
		if v {
			n++
		}
	}
	return n
}

fn (g &GameController) all_gone() bool {
	for a in g.actors {
		if a.kine != unsafe { nil } && !a.stay && (a.leave < 0 || (a.x > -90 && a.x < 850)) {
			return false
		}
	}
	return true
}

fn (mut g GameController) handle_input(dt f32) {
	inp := g.input()
	mut down := false
	mut held := false
	mut up := false
	mut p := core.vec2(0, 0)
	mut start := p
	for t in inp.pointers() {
		p = t.pos
		start = t.start
		down = t.phase == .began
		up = t.is_up()
		held = !up
		break
	}
	lv := g.sim.lv
	if g.settings != unsafe { nil } {
		if held {
			g.drag_slider(p)
		}
		if down && !g.eaten {
			g.eaten = true
			if !g.drag_slider(start) {
				g.press_settings(start)
			}
		}
		if !held {
			g.eaten = false
		}
		g.drag = false
		g.line.alpha = 0
		return
	}
	if down && !g.eaten {
		if g.menu != unsafe { nil } {
			g.eaten = true
			g.press(g.mbtns.clone(), start)
		} else if g.press(g.btns.clone(), start) {
			g.eaten = true
		}
	}
	if g.eaten || g.menu != unsafe { nil } {
		if !held {
			g.eaten = false
		}
		g.drag = false
		g.line.alpha = 0
		return
	}
	if down && !g.drag {
		g.drag = true
		g.line.x0 = start.x
		g.line.y0 = start.y
		g.line.x1 = p.x
		g.line.y1 = p.y
		if !g.music {
			g.music = true
			g.play_music()
		}
	}
	if g.drag {
		g.hint = -2.5
		if held || up {
			g.line.x1 = p.x
			g.line.y1 = p.y
		}
		g.line.alpha = if g.over == 0 { f32(1) } else { f32(0) }
		if up || !held {
			g.drag = false
			g.line.alpha = 0
			g.do_slash(g.line.x0, g.line.y0, g.line.x1, g.line.y1)
		}
		return
	}
	// chưa chạm: đường gợi ý như trong ảnh
	if lv.hint.len == 4 && g.sim.used == 0 && g.over == 0 && !g.hint_on {
		g.hint += dt
		if g.hint >= 0 {
			g.line.x0 = lv.hint[0]
			g.line.y0 = lv.hint[1]
			c := f32(math.fmod(g.hint, 3.4))
			t := if g.hint < 2.4 { f32(1) } else { f32(fmin(1, c / 1.1)) }
			e := t * t * (3 - 2 * t)
			g.line.x1 = lv.hint[0] + (lv.hint[2] - lv.hint[0]) * e
			g.line.y1 = lv.hint[1] + (lv.hint[3] - lv.hint[1]) * e
			g.line.alpha = 1
		} else {
			g.line.alpha = 0
		}
	} else {
		g.line.alpha = 0
	}
}

fn (mut g GameController) do_slash(x0 f32, y0 f32, x1 f32, y1 f32) {
	l := hyp(x1 - x0, y1 - y0)
	if l < 30 || g.over != 0 || g.sim.used >= g.sim.lv.cuts {
		return
	}
	g.line.fx0 = x0
	g.line.fy0 = y0
	g.line.fx1 = x1
	g.line.fy1 = y1
	g.line.flash = 1
	n := g.sim.slash(x0, y0, x1, y1)
	g.sfx(if n > 0 { 'cut' } else { 'swish' })
	if n > 0 {
		g.slow = 0.12
	}
}

fn (mut g GameController) on_event(e Event) {
	match e.kind {
		'cut' {
			g.parts.cut_burst(e.x, e.y)
			g.pop('slash', e.x, e.y, 74, 0, 0, 0, 0.28)
			for _ in 0 .. 5 {
				g.pop('fray', e.x, e.y, 20, g.rnd(-150, 150), g.rnd(-190, -30), 700, 0.7)
			}
		}
		'clang' {
			g.sfx('clang')
			g.parts.clang_burst(e.x, e.y)
			for _ in 0 .. 5 {
				g.pop('spark', e.x, e.y, 22, g.rnd(-190, 190), g.rnd(-190, 60), 500, 0.45)
			}
		}
		'burnt' {
			g.sfx('fire')
			g.parts.burnt_burst(e.x, e.y)
			for _ in 0 .. 6 {
				g.pop('flame', e.x, e.y, 22, g.rnd(-90, 90), g.rnd(-160, -30), 200, 0.6)
			}
		}
		'flower' {
			g.sfx('flower')
			g.parts.flower_burst(e.x, e.y)
			for mut f in g.flows {
				if f.active && math.abs(f.position.x - e.x) < 1 && math.abs(f.position.y - e.y) < 1 {
					f.active = false
				}
			}
			for _ in 0 .. 6 {
				g.pop('spark', e.x, e.y, 24, g.rnd(-130, 130), g.rnd(-150, 40), 220, 0.6)
			}
		}
		'land' {
			g.sfx('land')
			g.parts.land_burst(e.x, e.y, g.sim.who[e.who].kind == crate)
			if g.bloons[e.who].active && g.sim.who[e.who].balloon {
				mut bl := g.bloons[e.who]
				bl.active = false
				g.pop('balloon', e.x + 26, e.y - foot(girl) - 142, 74, 24, -170, -60, 2.6)
			}
			for i in 0 .. 6 {
				d := f32(if i % 2 == 0 { -1 } else { 1 })
				g.pop('dust', e.x + d * g.rnd(8, 30), e.y - 8, 34, d * g.rnd(30, 110), g.rnd(-40, -8),
					20, 0.55)
			}
			if g.actors[e.who].kine != unsafe { nil } { // dây trói bung ra
				g.pop('coil', e.x, e.y - 68, 74, 0, -120, 900, 0.5)
				g.pop('loose', e.x - 34, e.y - 60, 62, -120, -190, 800, 0.8)
			}
		}
		'splash' {
			g.sfx('splash')
			g.parts.splash_burst(e.x, e.y)
			for _ in 0 .. 16 {
				g.pop('drop', e.x + g.rnd(-26, 26), e.y, 18, g.rnd(-190, 190), g.rnd(-520, -200), 1200,
					0.9)
			}
		}
		'boing' {
			g.sfx('boing')
			g.parts.boing_burst(e.x, e.y)
			for mut c in g.caps {
				if math.abs(c.position.x - e.x) < 2 {
					c.kill_tweens()
					c.scale = core.vec2(1.18, 0.62)
					c.tween().scale_to(core.vec2(1, 1), 0.6, .elastic_out)
				}
			}
		}
		'ouch' {
			g.sfx('ouch')
			g.parts.thorn_burst(e.x, e.y)
			for _ in 0 .. 7 {
				g.pop('spark', e.x, e.y - 40, 28, g.rnd(-200, 200), g.rnd(-260, -60), 500, 0.7)
			}
		}
		'bounce' {
			g.sfx('land')
			g.parts.bounce_burst(e.x, e.y)
		}
		'bump' {
			g.parts.clang_burst(e.x, e.y)
		}
		'slide' {
			g.parts.slide_dust(e.x, e.y)
		}
		else {
			if e.kind.starts_with('item') {
				kind := e.kind[4..].int()
				g.parts.item_burst(e.x, e.y, kind)
				g.sfx(match kind {
					it_spring, it_cushion, it_bubble, it_web { 'boing' }
					it_bomb, it_rocket, it_cannon, it_firering { 'fire' }
					it_portal, it_mirror, it_blackhole, it_gravity { 'swish' }
					it_shield, it_heart, it_magnet, it_star, it_clock, it_key, it_switch { 'flower' }
					else { 'land' }
				})
				if kind in [it_bomb, it_cannon, it_rocket, it_spring] {
					for _ in 0 .. 8 {
						g.pop('spark', e.x, e.y, 26, g.rnd(-220, 220), g.rnd(-260, 40), 500, 0.6)
					}
				}
			}
		}
	}
}

// emit_ambient: tàn lửa từ dây đang cháy, vệt mờ khi đu nhanh, lấp lánh đầu ngón tay kéo chém.
fn (mut g GameController) emit_ambient(dt f32) {
	if !g.fx_on {
		return
	}
	g.ember_t -= dt
	if g.ember_t <= 0 {
		g.ember_t = 0.045
		for r in g.sim.ropes {
			if r.cut < 0 && r.def.burn > 0 {
				q := r.pts[burn_seg(r)]
				g.parts.ember(q.rx, q.ry - 8)
			}
		}
	}
	g.trail_t -= dt
	if g.trail_t <= 0 {
		g.trail_t = 0.035
		for b in g.sim.who {
			if b.st == .hang && b.kind != crate {
				sp := hyp(b.x - b.px, b.y - b.py) / sim_h
				if sp > 300 {
					g.parts.trail(b.rx, b.ry + 46)
				}
			}
		}
	}
	if g.drag {
		g.drag_t -= dt
		if g.drag_t <= 0 {
			g.drag_t = 0.05
			g.parts.drag_spark(g.line.x1, g.line.y1)
		}
	}
}

fn (mut g GameController) pop(name string, x f32, y f32, size f32, vx f32, vy f32, grav f32, life f32) {
	mut n := core.Node.new('fx')
	t := g.texture(name)
	mut h := size
	if t != unsafe { nil } && t.width > 0 {
		h = size * f32(t.height) / f32(t.width)
	}
	s := n.add_component(sprite(name, size, h))
	n.position = core.vec2(x, y)
	g.front.add_child(mut n)
	g.fx << Fx{
		node: n
		spr:  s
		vx:   vx
		vy:   vy
		g:    grav
		spin: if name in ['fray', 'loose', 'spark'] { g.rnd(-260, 260) } else { f32(0) }
		life: life
		s0:   if name in ['dust', 'heart', 'spark', 'slash'] { f32(0.5) } else { f32(1) }
		s1:   if name in ['dust', 'slash'] { f32(1.4) } else { f32(1) }
	}
}

fn (mut g GameController) run_fx(dt f32) {
	for i := g.fx.len - 1; i >= 0; i-- {
		mut f := &g.fx[i]
		f.t += dt
		k := f.t / f.life
		if k >= 1 {
			f.node.destroy()
			g.fx.delete(i)
			continue
		}
		f.vy += f.g * dt
		f.node.position.x += f.vx * dt
		f.node.position.y += f.vy * dt
		f.node.rotation += f.spin * dt
		s := f.s0 + (f.s1 - f.s0) * f32(fmin(1, k * 3))
		f.node.scale = core.vec2(s, s)
		f.spr.color = core.rgba(255, 255, 255, u8(255 * f32(fmin(1, (1 - k) * 2.2))))
	}
}

fn (mut a Actor) play(name string) {
	if a.anim != name {
		a.anim = name
		a.kine.play(name, true)
	}
}

// path_clear: đất liền từ x ra tới mép màn theo hướng d.
fn (g &GameController) path_clear(x f32, d f32) bool {
	lv := g.sim.lv
	for z in [lv.water, lv.thorns] {
		for q in z {
			if (d > 0 && q[1] > x) || (d < 0 && q[0] < x) {
				return false
			}
		}
	}
	for b in g.sim.who {
		if b.kind == crate && (b.x - x) * d > 0 && b.st == .safe {
			return false
		}
	}
	return true
}

fn (mut g GameController) place(dt f32) {
	s := &g.sim
	for i, mut b in g.boats {
		b.position = core.vec2(s.boat_x_at(i, s.rtime), ground_y + 12 + 3 * f32(math.sin(g.time * 2)) + s.boat_dip[i])
		b.rotation = 1.6 * f32(math.sin(g.time * 1.6))
	}
	for i, mut n in g.waves {
		n.position.y = ground_y + 252 + 1.6 * f32(math.sin(g.time * 2.2 + f32(i)))
	}
	for i in 0 .. g.plats.len {
		p := s.lv.plats[i]
		g.plats[i].position.x = (p[0] + p[1]) / 2 + s.plat_dx_at(i, s.rtime)
		g.plats[i].position.y = p[2] + 15 + s.plat_dip[i]
	}
	for i, mut f in g.flows {
		k := 1 + 0.08 * f32(math.sin(g.time * 3 + f32(i)))
		f.scale = core.vec2(k, k)
		f.rotation = 8 * f32(math.sin(g.time * 1.7 + f32(i) * 2))
	}
	for i, w in s.lv.winds {
		g.fans[i].scale = core.vec2(1 + 0.03 * f32(math.sin(g.time * 40)), 1)
		for q in 0 .. 7 {
			k := f32(math.fmod(g.time * (0.35 + math.abs(w.ax) / 2600) + f32(q) * 0.37, 1))
			mut n := g.gusts[i * 7 + q]
			n.position.x = if w.ax > 0 { 60 + k * 640 } else { 696 - k * 640 }
			if mut sp := n.get_component[render.Sprite]() {
				sp.color = core.rgba(255, 255, 255, u8(210 * math.sin(k * math.pi)))
			}
		}
	}
	for i, r in s.ropes {
		if r.def.burn > 0 {
			mut f := g.fires[i]
			f.active = r.cut < 0
			if r.cut < 0 {
				q := r.pts[burn_seg(r)]
				left := fmax(0, 1 - s.time / r.def.burn)
				k := (0.55 + 0.75 * (1 - left)) * (1 + 0.1 * f32(math.sin(g.time * 17 + f32(i))))
				f.position = core.vec2(q.rx, q.ry - 14 * k)
				f.scale = core.vec2(k, k)
			}
		}
		if r.def.move != 0 {
			g.carts[i].position.x = r.ax
		}
	}
	for i in 0 .. g.actors.len {
		mut a := &g.actors[i]
		b := s.who[i]
		if b.kind == crate {
			a.node.position = core.vec2(b.rx, b.ry)
			a.node.rotation = b.rang
			continue
		}
		a.node.rotation = b.rang
		q := b.flat * f32(math.sin(b.t * 16)) * 0.16
		a.node.scale = core.vec2(1, 1)
		a.kine.speed = 1
		match b.st {
			.hang {
				a.node.position = core.vec2(b.rx, b.ry)
			}
			.fall {
				a.node.position = core.vec2(b.rx, b.ry)
				a.kine.speed = 1.8
			}
			.slide {
				a.node.position = core.vec2(b.rx, b.ry)
				a.kine.speed = 1.5
			}
			.safe {
				mut rig := a.kine.node
				rig.scale = core.vec2(char_scale * a.dir * (1 + q), char_scale * (1 - q))
				if a.leave < 0 {
					a.x = b.rx
					if b.t > 0.18 {
						if a.anim == 'idle' {
							g.sfx('happy')
						}
						a.play('rescued')
					}
					if g.over > 0 && b.t > 1.3 && g.over_t > 1 {
						a.dir = 1
						if b.soil && g.path_clear(b.x, 1) {
							a.leave = 0
						} else if b.soil && g.path_clear(b.x, -1) {
							a.dir = -1
							a.leave = 0
						} else {
							a.stay = true
						}
					}
				} else { // bước đi rồi chạy khỏi màn
					a.leave += dt
					if a.leave < 0.9 {
						a.play('walk')
						a.x += a.dir * 74 * dt
					} else {
						a.play('run')
						a.x += a.dir * 236 * dt
					}
				}
				a.node.position = core.vec2(a.x, b.ry)
			}
			.wet {
				a.node.position = core.vec2(b.rx, b.ry)
				a.node.rotation = 5 * f32(math.sin(b.t * 5))
				a.kine.speed = 1.6
			}
			.hurt {
				hop := f32(fmax(0, f32(math.sin(b.t * 9)))) * 34 * f32(fmax(0, 1 - b.t * 0.7))
				a.node.position = core.vec2(b.rx, b.ry - hop)
				a.node.rotation = 6 * f32(math.sin(b.t * 18)) * f32(fmax(0, 1 - b.t))
				a.kine.speed = 2
			}
		}
	}
}

// solve: đánh thử ngẫu nhiên một màn, không vẽ. Trả về [số lần thắng, rồi một lời giải: giây, x0, y0, x1, y1, ...]. Dùng cho kiểm tra màn.
pub fn (mut g GameController) solve(i int, tries int) []f32 {
	mut wins := 0
	mut best := []f32{}
	for _ in 0 .. tries {
		mut s := new_sim(level_at(i), flowers[i])
		mut plan := []f32{}
		mut next := g.rnd(0.2, 5)
		for s.time < 16 {
			if s.time >= next && s.used < s.lv.cuts {
				mut open := []int{}
				for k, r in s.ropes {
					if r.cut < 0 {
						open << k
					}
				}
				if open.len > 0 {
					a := open[int(g.rnd(0, f32(open.len) - 0.01))]
					b := open[int(g.rnd(0, f32(open.len) - 0.01))]
					n := s.ropes[a].pts.len - 1
					m := s.ropes[b].pts.len - 1
					p := s.ropes[a].pts[int(fmin(f32(n) * 0.8, f32(s.ropes[a].chain) + 1 + f32(n - s.ropes[a].chain) * g.rnd(0, 0.6)))]
					q := s.ropes[b].pts[int(fmin(f32(m) * 0.8, f32(s.ropes[b].chain) + 1 + f32(m - s.ropes[b].chain) * g.rnd(0, 0.6)))]
					mut dx := q.x - p.x
					mut dy := q.y - p.y
					l := hyp(dx, dy)
					if a == b || l < 1 {
						dx = 0
						dy = 0
					} else {
						dx *= 25 / l
						dy *= 25 / l
					}
					if a == b {
						dx = 28
					}
					end := if a == b { p } else { q }
					line := [p.x - dx, p.y - dy, end.x + dx, end.y + dy]
					if s.slash(line[0], line[1], line[2], line[3]) > 0 {
						plan << s.time
						plan << line
					}
				}
				next = s.time + g.rnd(0.3, 4)
			}
			s.tick()
			s.events.clear()
			r := s.result()
			if r != 0 {
				if r > 0 {
					wins++
					if best.len == 0 {
						best = plan.clone()
					}
				}
				break
			}
		}
	}
	mut out := [f32(wins)]
	out << best
	return out
}
