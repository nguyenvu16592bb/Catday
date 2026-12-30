# velo-locale

Module `locale` cho V / [Velo](https://github.com/velo-engine): đọc **ngôn ngữ của thiết bị** và **dịch text** theo bảng (key là text gốc, thường là tiếng Anh).

- **Android**: `AConfiguration` của NativeActivity → `vi-VN`, `ja-JP`, ...
- **iOS / macOS**: `CFLocaleCopyPreferredLanguages()` (ngôn ngữ ưu tiên đầu tiên).
- **Web / Linux / Windows**: `core.system_language()` (ngôn ngữ trình duyệt, `LANG`, ...).

Không cần Java bridge, không cần thư viện ngoài (`#flag -framework CoreFoundation` tự thêm trên Apple).

## Cài đặt

```bash
ln -s /path/to/velo-locale ~/.vmodules/locale
```

Thêm `'locale'` vào `dependencies` trong `v.mod` của game.

## Dùng

```v
import locale

const catalog = locale.Catalog{
	languages: [
		locale.Language{ code: 'en', name: 'English', flag: 'flag_en' }, // index 0 = ngôn ngữ gốc
		locale.Language{ code: 'vi', name: 'Tiếng Việt', flag: 'flag_vi', table: {
			'PLAY':     'CHƠI'
			'Level {}': 'Màn {}'
		} },
	]
}

// lúc khởi động: lưu ngôn ngữ thiết bị vào store ('device_lang')
catalog.detect_device(mut scene.store)
// ngôn ngữ hiện tại: lựa chọn của người chơi ('lang'), nếu không có thì theo thiết bị
i := catalog.current_index(scene.store)
catalog.translate(i, 'PLAY')               // 'CHƠI'
catalog.translate_f(i, 'Level {}', ['5'])  // 'Màn 5'
catalog.localize_labels(i, scene.root)     // dịch lại mọi Label có text đã biết (bằng bất kỳ ngôn ngữ nào)
catalog.choose(mut scene.store, 1)         // người chơi chọn tiếng Việt
```

Hàm lẻ: `locale.device_language()` (`'ja-JP'`), `locale.device_base_language()` (`'ja'`), `locale.normalize('pt_BR.UTF-8')` (`'pt-br'`), `locale.base_language(code)`.

`index_of(code)` ưu tiên khớp đúng (`pt-br`), rồi khớp gốc (`pt`), không có thì 0. Key lưu store đổi được qua `lang_key` / `device_key`. Trong test, `catalog.missing_keys()` liệt kê các key còn thiếu bản dịch.

## Test

```bash
VFLAGS="-path @vlib|$(dirname "$(velo home)")|@vmodules" v test .
```
