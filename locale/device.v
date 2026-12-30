module locale

import velo.core

// Bản web của device.v trong velo-locale (github.com/velo-engine/velo-locale):
// upstream dùng C (AConfiguration/CFLocale) cho Android/iOS/macOS nên v2js không dịch được
// ("module locale is not available in the WebGL runtime" khi để ở ~/.vmodules).
// Ở đây giữ nguyên nhánh web/Linux/Windows của upstream: core.system_language()
// (trên web là ngôn ngữ trình duyệt). catalog.v là nguyên bản upstream.
// Bản native gốc lưu ở device_native.v.txt để dùng khi build Android/iOS.
pub fn device_language() string {
	return core.system_language()
}

pub fn normalize(code string) string {
	return core.normalize_lang(code)
}

pub fn base_language(code string) string {
	return normalize(code).all_before('-')
}

pub fn device_base_language() string {
	return base_language(device_language())
}
