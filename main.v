module main

import os
import velo.app
import velo.core
import velo.kine2d

// Cắt Dây Cứu Người: kéo một đường chém cắt dây, đưa người bị trói xuống chỗ an toàn. Viết bằng Velo Engine.
//   velo run webgl            chơi trên trình duyệt / điện thoại
//   velo build webgl --release
fn main() {
	mut game := app.new(
		title:      'Cắt Dây Cứu Người'
		assets_dir: os.join_path(os.dir(@FILE), 'assets')
		scene:      'scenes/main.scene'
		width:      756
		height:     1344
		scale_mode: 'expand'
		app_id:     'cat-day-cuu-nguoi'
		background: core.rgba(155, 210, 241, 255)
	) or {
		eprintln(err)
		exit(1)
	}
	kine2d.register_builtins(mut game.registry)
	game.registry.register[GameController]()
	game.registry.register[RopePainter]()
	game.registry.register[LinePainter]()
	game.registry.register[ParticlePainter]()
	game.registry.register[ItemPainter]()
	game.run()
}
