module main

import locale

// Đa ngôn ngữ theo velo-locale (github.com/velo-engine/velo-locale):
// index 0 = ngôn ngữ gốc (English, key là text trong code), mỗi ngôn ngữ khác một bảng dịch.
// Lựa chọn lưu store khóa 'lang', ngôn ngữ thiết bị 'device_lang' (detect_device lúc khởi động).
const catalog = locale.Catalog{
	languages: [
		locale.Language{ code: 'en', name: 'English' },
		locale.Language{
			code: 'vi'
			name: 'Tiếng Việt'
			table: {
				'Meadow': 'Đồng cỏ'
				'Sunset': 'Hoàng hôn'
				'Bamboo Forest': 'Rừng trúc'
				'Moonlit Night': 'Đêm trăng'
				'Snowy Mountain': 'Núi tuyết'
				'Level {}': 'Màn {}'
				'Settings': 'Cài đặt'
				'Language': 'Ngôn ngữ'
				'Music': 'Nhạc nền'
				'Sound': 'Âm thanh'
				'Effects: On': 'Hiệu ứng: Bật'
				'Effects: Off': 'Hiệu ứng: Tắt'
				'Back': 'Quay lại'
				'Everyone is rescued!': 'Đã cứu hết mọi người!'
				'Wait until the swing clears the pond, then slash': 'Canh lúc đu qua khỏi hồ rồi mới chém'
				'Cut one side to swing across, then cut the other': 'Cắt một bên cho đu sang, rồi cắt bên kia'
				'Wait for the boat to come underneath': 'Đợi thuyền tới bên dưới'
				'One slash for both of them': 'Chỉ một nhát cho cả hai'
				'Land on the mushroom to bounce over the pond': 'Rơi trúng nấm sẽ nảy qua hồ'
				'The rope runs on a beam — mind the swing': 'Dây chạy trên xà, tính cả đà văng'
				'Drop the crate to stand on it': 'Thả thùng gỗ xuống làm chỗ đứng'
				'One slash, three ropes': 'Một nhát, ba sợi dây'
				'Throw the crate onto the thorns first': 'Ném thùng đè lên bụi gai trước'
				'Bounce from this mushroom to the next': 'Nấm này nảy sang nấm kia'
				'The plank moves too': 'Tấm ván cũng biết chạy'
				"The chain can't be cut — slash the rope part": 'Đoạn xích không cắt được, chém phần dây'
				'The steel plate blocks your slash': 'Tấm sắt chặn đường chém'
				'The wind will push you as you fall': 'Gió sẽ đẩy người đang rơi'
				'With a balloon you fall slowly': 'Có bóng bay thì rơi chậm'
				"The rope is burning — don't let it snap": 'Dây đang cháy, đừng để tự đứt'
				'Final level': 'Màn cuối'
			}
		},
		locale.Language{
			code: 'es'
			name: 'Español'
			table: {
				'Meadow': 'Pradera'
				'Sunset': 'Atardecer'
				'Bamboo Forest': 'Bosque de bambú'
				'Moonlit Night': 'Noche de luna'
				'Snowy Mountain': 'Montaña nevada'
				'Level {}': 'Nivel {}'
				'Settings': 'Ajustes'
				'Language': 'Idioma'
				'Music': 'Música'
				'Sound': 'Sonido'
				'Effects: On': 'Efectos: Sí'
				'Effects: Off': 'Efectos: No'
				'Back': 'Volver'
				'Everyone is rescued!': '¡Todos están a salvo!'
				'Wait until the swing clears the pond, then slash': 'Espera a pasar el lago y corta'
				'Cut one side to swing across, then cut the other': 'Corta un lado, balancéate y corta el otro'
				'Wait for the boat to come underneath': 'Espera a que llegue el barco'
				'One slash for both of them': 'Un solo corte para los dos'
				'Land on the mushroom to bounce over the pond': 'Cae en la seta y salta el lago'
				'The rope runs on a beam — mind the swing': 'La cuerda corre por la viga: ojo al balanceo'
				'Drop the crate to stand on it': 'Suelta la caja para pararte en ella'
				'One slash, three ropes': 'Un corte, tres cuerdas'
				'Throw the crate onto the thorns first': 'Tira primero la caja sobre las espinas'
				'Bounce from this mushroom to the next': 'Salta de seta en seta'
				'The plank moves too': 'La tabla también se mueve'
				"The chain can't be cut — slash the rope part": 'La cadena no se corta: corta la cuerda'
				'The steel plate blocks your slash': 'La placa de acero bloquea el corte'
				'The wind will push you as you fall': 'El viento te empujará al caer'
				'With a balloon you fall slowly': 'Con el globo caes despacio'
				"The rope is burning — don't let it snap": 'La cuerda arde: no dejes que se rompa'
				'Final level': 'Nivel final'
			}
		},
	]
}

fn (g &GameController) tr(text string) string {
	return catalog.translate(g.lang, text)
}

fn (g &GameController) trf(text string, args []string) string {
	return catalog.translate_f(g.lang, text, args)
}
