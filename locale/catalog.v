module locale

import velo.core
import velo.render

// Language: one language of a Catalog.
pub struct Language {
pub:
	code  string            // 'vi', 'pt-br' (matched against device codes after normalize())
	name  string            // the language's own name, for a language picker ('Tiếng Việt')
	flag  string            // optional: a sprite name for the picker ('flag_vi')
	table map[string]string // source text -> translation; empty for the source language
}

// Catalog: texts written in the source language (languages[0], usually English) in the code and the scenes,
// looked up in one table per other language. `{}` in a text is a placeholder filled by translate_f().
//
// The chosen language is saved as an index into `languages` in the scene store: `lang_key` holds the player's
// choice, `device_key` the language detected from the device (see detect_device()). The player's choice wins.
pub struct Catalog {
pub:
	languages  []Language
	lang_key   string = 'lang'
	device_key string = 'device_lang'
}

pub fn (c &Catalog) count() int {
	return c.languages.len
}

// clamp turns any saved index into a valid one (0, the source language, when out of range).
pub fn (c &Catalog) clamp(index int) int {
	return if index >= 0 && index < c.languages.len { index } else { 0 }
}

// language returns the language at `index` (clamped).
pub fn (c &Catalog) language(index int) Language {
	if c.languages.len == 0 {
		return Language{}
	}
	return c.languages[c.clamp(index)]
}

// index_of maps a language code ('vi', 'ja-JP', 'de_AT.UTF-8') to a language of the catalog: the exact code
// first ('pt-br'), then its base ('pt'); 0 (the source language) when the catalog does not have it.
pub fn (c &Catalog) index_of(code string) int {
	n := normalize(code)
	if n == '' {
		return 0
	}
	base := n.all_before('-')
	mut base_match := -1
	for i, l in c.languages {
		lc := normalize(l.code)
		if lc == n {
			return i
		}
		if base_match < 0 && lc == base {
			base_match = i
		}
	}
	return if base_match >= 0 { base_match } else { 0 }
}

// detect_device saves the device's language in `device_key` and returns its index. Call it at every start,
// so the game follows the device until the player picks a language.
pub fn (c &Catalog) detect_device(mut st core.Store) int {
	i := c.index_of(device_language())
	st.set_int(c.device_key, i)
	return i
}

// current_index: the language the player picked, else the device's, else the source language.
pub fn (c &Catalog) current_index(st &core.Store) int {
	return c.clamp(st.get_int(c.lang_key, st.get_int(c.device_key, 0)))
}

// choose saves the player's choice.
pub fn (c &Catalog) choose(mut st core.Store, index int) {
	st.set_int(c.lang_key, c.clamp(index))
}

// translate returns `text` (a source text) in the language at `index`; `text` itself when it has no translation.
pub fn (c &Catalog) translate(index int, text string) string {
	if index <= 0 || index >= c.languages.len {
		return text
	}
	return c.languages[index].table[text] or { text }
}

// translate_f translates `text` and fills its `{}` placeholders with `args`, in order.
pub fn (c &Catalog) translate_f(index int, text string, args []string) string {
	mut out := c.translate(index, text)
	for a in args {
		out = out.replace_once('{}', a)
	}
	return out
}

// is_key: `text` is a source text that some language translates.
pub fn (c &Catalog) is_key(text string) bool {
	for l in c.languages {
		if text in l.table {
			return true
		}
	}
	return false
}

// find_key returns the source text of `text`, which may be a source text or a translation in any language;
// none when the catalog does not know it.
pub fn (c &Catalog) find_key(text string) ?string {
	if c.is_key(text) {
		return text
	}
	for l in c.languages {
		for src, tr in l.table {
			if tr == text {
				return src
			}
		}
	}
	return none
}

// localize_labels re-translates every Label under `root` whose text is a known text (in any language of the
// catalog), so the texts written into scene files follow the chosen language, also after it changes.
pub fn (c &Catalog) localize_labels(index int, root &core.Node) {
	for mut ch in unsafe { root.children } {
		c.localize_labels(index, ch)
	}
	mut l := root.get_component[render.Label]() or { return }
	if key := c.find_key(l.text) {
		l.text = c.translate(index, key)
	}
}

// missing_keys lists, per language code, the source texts some other language translates but this one does
// not; empty when every table is complete. Handy in a test.
pub fn (c &Catalog) missing_keys() map[string][]string {
	if c.languages.len < 2 {
		return map[string][]string{}
	}
	mut all := map[string]bool{}
	for l in c.languages[1..] {
		for k, _ in l.table {
			all[k] = true
		}
	}
	mut out := map[string][]string{}
	for l in c.languages[1..] {
		for k, _ in all {
			if k !in l.table {
				out[l.code] << k
			}
		}
	}
	return out
}
