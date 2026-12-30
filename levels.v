module main

// Toạ độ theo khung 756 x 1344, mặt đất ở y = 1133. Xà ngang cao 40, dây buộc ở mép dưới xà.
const ground_y = f32(1133)
const girl = 0 // bé gái (áo mèo hoặc áo hổ)
const ninja = 1 // bé trai áo hươu
const crate = 2

struct RopeDef {
	ax   f32
	ay   f32 = 277
	who  int // số thứ tự trong `who`
	move f32 // xe lăn: biên độ chạy ngang
	spd  f32 = 1 // rad/giây
	pha  f32
	chain f32 // phần trên của dây là xích, không cắt được (0..1)
	burn  f32 // giây tới lúc dây cháy đứt (0 = không cháy)
}

struct WhoDef {
	kind  int
	x     f32 // điểm buộc dây trên người
	y     f32 = 620
	swing f32 // độ, biên độ đu đưa ban đầu (chỉ khi treo một dây)
	balloon bool // có bóng bay: rơi chậm
	look  int // không còn dùng (trước là màu áo)
}

struct Wind {
	x0 f32
	y0 f32
	x1 f32
	y1 f32
	ax f32 // gia tốc đẩy ngang khi đang rơi
}

struct Boat {
	x   f32
	amp f32
	spd f32 = 1
}

struct Shroom {
	x  f32
	vx f32
}

// Item mới v1.5: cứ khoảng 3 màn giới thiệu 1 cái (màn 4,7,10,...,97 = 32 item),
// màn sau dùng lại. Vật lý thật trong items.v, vẽ bằng code trong paint_items.v.
// Quy ước tham số a,b,c theo kind (xem items.v):
//  spring/cushion: x,y mặt trên, a = vận tốc ngang khi nảy (cushion: a = nửa bề ngang)
//  fan/gravity/honey: x,y tâm vùng, a = nửa ngang, b = nửa dọc
//  magnet/shield/bubble/glider/heart/clock/umbrella/rocket: vật nhặt tại x,y (star: a = hướng)
//  portal: x,y cổng A, a,b cổng B
//  ice/conveyor: x tâm, y mặt đất, a = nửa ngang (conveyor: b = vận tốc băng)
//  elastic: x,y điểm neo dây đàn hồi
//  seesaw/cloud: x tâm, y mặt ván, a = nửa dài
//  elevator: x tâm, y tâm hành trình, a = nửa ngang, b = biên độ dọc, c = tốc độ
//  bomb/blackhole/firering: x,y tâm
//  rotbar: x,y tâm quay, a = nửa dài thanh, b = độ/giây, c = pha đầu
//  cannon: x,y miệng pháo, a = vx bắn, b = vy bắn
//  switchgate: x,y công tắc, a = tâm cổng, b = mặt cổng, c = nửa ngang cổng
//  keylock: x,y chìa khoá, a = x tường khoá, b = đỉnh tường, c = đáy tường
//  mirror: x mặt gương, y tâm, a = nửa chiều cao
//  tilt: x,y tâm ván nghiêng, a = nửa ngang, b = độ dốc dy/dx
//  swingplat: x,y điểm treo, a = dài dây, b = nửa ngang ván, c = tốc độ đu
//  web: x,y tâm lưới, a = bán kính
const it_spring = 0
const it_fan = 1
const it_magnet = 2
const it_portal = 3
const it_ice = 4
const it_shield = 5
const it_elastic = 6
const it_seesaw = 7
const it_elevator = 8
const it_gravity = 9
const it_bomb = 10
const it_bubble = 11
const it_glider = 12
const it_star = 13
const it_conveyor = 14
const it_rotbar = 15
const it_honey = 16
const it_cannon = 17
const it_cushion = 18
const it_blackhole = 19
const it_cloud = 20
const it_switch = 21
const it_key = 22
const it_heart = 23
const it_clock = 24
const it_mirror = 25
const it_umbrella = 26
const it_tilt = 27
const it_swingplat = 28
const it_firering = 29
const it_web = 30
const it_rocket = 31
const item_count = 32

struct Item {
	kind int
	x    f32
	y    f32
	a    f32
	b    f32
	c    f32
}

// item_intro_level: màn (đếm từ 1) giới thiệu item kind: 4, 7, 10, ..., 97.
fn item_intro_level(kind int) int {
	return 4 + kind * 3
}

struct Level {
	beams   [][]f32 = [[f32(55), 702, 260]]
	who     []WhoDef
	ropes   []RopeDef
	water   [][]f32
	thorns  [][]f32
	plats   [][]f32 // x0, x1, y (, biên độ chạy ngang, rad/giây)
	winds   []Wind
	guards  [][]f32 // tấm sắt chặn đường chém: x0, y0, x1, y1
	boats   []Boat
	shrooms []Shroom
	cuts    int = 1
	hint    []f32 // đường gợi ý: x0, y0, x1, y1
mut:
	items []Item // overlay v1.5 gán cho màn 21..100
	text  string
}

const level_count = 100

// 20 màn đầu v1.5: thử thách tăng dần, gai/nước/gió/item xuất hiện sớm,
// màn 1-3 vẫn dạy chơi cho người mới. Item mới ở màn 4 (lò xo), 7 (quạt),
// 10 (nam châm), 13 (cổng dịch chuyển), 16 (băng trượt), 19 (khiên bong bóng).
const levels_a = [
	// 1: dạy chém, hai người đu nhẹ ngược chiều, bụi gai nhỏ ở giữa
	Level{ who: [WhoDef{ kind: ninja, x: 262, swing: 10 }, WhoDef{ kind: girl, x: 522, swing: -10 }], ropes: [RopeDef{ ax: 262, who: 0 }, RopeDef{ ax: 522, who: 1 }], thorns: [[f32(362), 416]], cuts: 2, hint: [f32(90), 511, 699, 387] },
	// 2: đu qua hồ rộng hơn, gió nhẹ đẩy sang phải
	Level{ who: [WhoDef{ kind: girl, x: 378, swing: 48 }], ropes: [RopeDef{ ax: 378 }], water: [[f32(225), 531]], winds: [Wind{ x0: 0, y0: 700, x1: 756, y1: 1010, ax: 230 }], text: 'Wait until the swing clears the pond, then slash' },
	// 3: hai dây chữ V, hồ rộng, gai hai mép
	Level{ who: [WhoDef{ kind: ninja, x: 378, y: 600 }], ropes: [RopeDef{ ax: 170 }, RopeDef{ ax: 586 }], water: [[f32(235), 521]], thorns: [[f32(0), 70], [f32(686), 756]], cuts: 2, text: 'Cut one side to swing across, then cut the other' },
	// 4: LÒ XO mới — thả rơi trúng lò xo nảy qua bãi gai
	Level{ who: [WhoDef{ kind: girl, x: 250 }], ropes: [RopeDef{ ax: 250 }], thorns: [[f32(330), 615]], items: [Item{ kind: it_spring, x: 250, y: ground_y, a: 368 }], text: 'New: Spring — drop on it to bounce far' },
	// 5: thuyền chạy nhanh hơn, hồ rộng, người đu nhẹ phải canh nhịp
	Level{ who: [WhoDef{ kind: girl, x: 378, swing: 12 }], ropes: [RopeDef{ ax: 378 }], water: [[f32(80), 676]], boats: [Boat{ x: 378, amp: 175, spd: 1.25 }], text: 'Wait for the boat to come underneath' },
	// 6: nấm nhún + gió ngược
	Level{ who: [WhoDef{ kind: ninja, x: 170 }], ropes: [RopeDef{ ax: 170, move: 38, spd: 1.15 }], beams: [[f32(55), 420, 260]], water: [[f32(250), 590]], thorns: [[f32(0), 68]], shrooms: [Shroom{ x: 170, vx: 505 }], winds: [Wind{ x0: 0, y0: 640, x1: 756, y1: 960, ax: -120 }], text: 'Land on the mushroom to bounce over the pond' },
	// 7: QUẠT THỔI LÊN mới — đu vào cột gió quạt nâng qua hồ
	Level{ who: [WhoDef{ kind: girl, x: 340, swing: 46 }], ropes: [RopeDef{ ax: 340 }], water: [[f32(340), 600]], thorns: [[f32(0), 80]], items: [Item{ kind: it_fan, x: 470, y: 900, a: 68, b: 233, c: 265 }], text: 'New: Fan — its wind lifts you up' },
	// 8: thả thùng gỗ làm bè, gió nhẹ, gai mép phải
	Level{ who: [WhoDef{ kind: crate, x: 280, y: 520 }, WhoDef{ kind: girl, x: 430, y: 640 }], ropes: [RopeDef{ ax: 280, who: 0 }, RopeDef{ ax: 430, who: 1, move: 170, spd: 1.25 }], water: [[f32(120), 650]], thorns: [[f32(672), 756]], winds: [Wind{ x0: 0, y0: 720, x1: 756, y1: 1000, ax: 130 }], cuts: 2, text: 'Drop the crate to stand on it' },
	// 9: ván treo trên bãi gai + lò xo dùng lại ở phía phải
	Level{ who: [WhoDef{ kind: ninja, x: 345, y: 560 }], ropes: [RopeDef{ ax: 130 }, RopeDef{ ax: 560 }], thorns: [[f32(0), 756]], plats: [[f32(55), 205, 900]], items: [Item{ kind: it_spring, x: 625, y: ground_y, a: -345 }], cuts: 2 },
	// 10: NAM CHÂM mới — ba người một nhát, nam châm hút hoa
	Level{ who: [WhoDef{ kind: ninja, x: 180, y: 640, swing: 8 }, WhoDef{ kind: girl, x: 378, y: 520 }, WhoDef{ kind: ninja, x: 576, y: 700, swing: -8 }], ropes: [RopeDef{ ax: 180, who: 0 }, RopeDef{ ax: 378, who: 1 }, RopeDef{ ax: 576, who: 2 }], thorns: [[f32(258), 302], [f32(454), 498]], items: [Item{ kind: it_magnet, x: 378, y: 770 }], cuts: 1, text: 'New: Magnet — it pulls the flowers to you' },
	// 11: hai xe lăn ngược chiều + quạt dùng lại trên bãi gai
	Level{ who: [WhoDef{ kind: girl, x: 190, y: 560 }, WhoDef{ kind: ninja, x: 566, y: 700 }], ropes: [RopeDef{ ax: 190, who: 0, move: 120, spd: 1.2 }, RopeDef{ ax: 566, who: 1, move: 120, spd: 1.2, pha: 3.14 }], thorns: [[f32(195), 561]], items: [Item{ kind: it_fan, x: 378, y: 880, a: 48, b: 253, c: 165 }], cuts: 2 },
	// 12: chữ V trên thuyền + gió ngược
	Level{ who: [WhoDef{ kind: girl, x: 378, y: 560 }], ropes: [RopeDef{ ax: 200 }, RopeDef{ ax: 556 }], water: [[f32(45), 711]], boats: [Boat{ x: 378, amp: 205, spd: 1.15 }], winds: [Wind{ x0: 0, y0: 700, x1: 756, y1: 1000, ax: -270 }], cuts: 2 },
	// 13: CỔNG DỊCH CHUYỂN mới — xe lăn canh thả rơi vào cổng
	Level{ who: [WhoDef{ kind: girl, x: 250 }], ropes: [RopeDef{ ax: 250, move: 65, spd: 1.2 }], water: [[f32(335), 565]], thorns: [[f32(565), 638]], items: [Item{ kind: it_portal, x: 250, y: 790, a: 692, b: 610 }], text: 'New: Portal — fall in one, come out the other' },
	// 14: đu giữa hai ván xa + nam châm dùng lại
	Level{ who: [WhoDef{ kind: girl, x: 378, y: 600, swing: 54 }], ropes: [RopeDef{ ax: 378 }], water: [[f32(0), 756]], plats: [[f32(35), 175, 960], [f32(581), 721, 960]], items: [Item{ kind: it_magnet, x: 378, y: 710 }] },
	// 15: thuyền và hai kiểu dây + quạt dùng lại mép trái
	Level{ who: [WhoDef{ kind: ninja, x: 230, y: 540 }, WhoDef{ kind: girl, x: 540, y: 660, swing: 36 }], ropes: [RopeDef{ ax: 230, who: 0, move: 95, spd: 1.5 }, RopeDef{ ax: 540, who: 1 }], water: [[f32(110), 620]], boats: [Boat{ x: 340, amp: 135, spd: 0.95 }], items: [Item{ kind: it_fan, x: 155, y: 905, a: 46, b: 228, c: 175 }], cuts: 2 },
	// 16: BĂNG TRƯỢT mới — đáp lên băng trượt dài, gai chờ phía trước băng
	Level{ who: [WhoDef{ kind: girl, x: 300, swing: 42 }], ropes: [RopeDef{ ax: 300 }], thorns: [[f32(175), 355]], items: [Item{ kind: it_ice, x: 515, y: ground_y, a: 145 }], text: 'New: Ice — you slide far on it, mind the stop' },
	// 17: hai chữ V + cổng dịch chuyển dùng lại hai mép
	Level{ who: [WhoDef{ kind: ninja, x: 205, y: 540 }, WhoDef{ kind: girl, x: 551, y: 540 }], ropes: [RopeDef{ ax: 90, who: 0 }, RopeDef{ ax: 325, who: 0 }, RopeDef{ ax: 431, who: 1 }, RopeDef{ ax: 666, who: 1 }], thorns: [[f32(150), 280], [f32(476), 606]], items: [Item{ kind: it_portal, x: 105, y: 800, a: 651, b: 800 }], cuts: 3 },
	// 18: chung một thuyền nhanh + quạt trên hồ
	Level{ who: [WhoDef{ kind: girl, x: 230 }, WhoDef{ kind: ninja, x: 526, y: 520 }], ropes: [RopeDef{ ax: 230, who: 0 }, RopeDef{ ax: 526, who: 1 }], water: [[f32(40), 716]], boats: [Boat{ x: 378, amp: 220, spd: 1.55 }], items: [Item{ kind: it_fan, x: 378, y: 890, a: 50, b: 243, c: 155 }], cuts: 2 },
	// 19: KHIÊN BONG BÓNG mới — nhặt khiên, rơi hồ được nảy lên bờ
	Level{ who: [WhoDef{ kind: girl, x: 378, swing: 40 }], ropes: [RopeDef{ ax: 378 }], water: [[f32(290), 630]], thorns: [[f32(0), 250], [f32(635), 685]], items: [Item{ kind: it_shield, x: 475, y: 725 }], text: 'New: Bubble shield — saves you once from water or thorns' },
	// 20: tổng hợp — thùng, chữ V, xe lăn, thuyền, lò xo + nam châm + khiên, chỉ 3 nhát
	Level{ who: [WhoDef{ kind: crate, x: 160, y: 480 }, WhoDef{ kind: girl, x: 400, y: 560 }, WhoDef{ kind: ninja, x: 640, y: 600 }], ropes: [RopeDef{ ax: 160, who: 0, move: 60, spd: 1 }, RopeDef{ ax: 290, who: 1 }, RopeDef{ ax: 510, who: 1 }, RopeDef{ ax: 610, who: 2, move: 80, spd: 1.4 }], water: [[f32(105), 645]], boats: [Boat{ x: 470, amp: 105, spd: 1 }], items: [Item{ kind: it_spring, x: 208, y: ground_y, a: 370 }, Item{ kind: it_magnet, x: 400, y: 730 }, Item{ kind: it_shield, x: 615, y: 770 }], cuts: 3 },
]

// level_at: màn thứ i (từ 0). 20 màn đầu viết tay; 80 màn sau ở levels_b.v,
// cộng overlay item v1.5 (items.v) đặt có chủ đích theo hình học từng màn.
fn level_at(i int) Level {
	if i < levels_a.len {
		return levels_a[i]
	}
	mut lv := levels_b[i - levels_a.len]
	lv.items = overlay_items(i, lv)
	if is_intro_level(i) {
		lv.text = item_hint(intro_kind(i))
	}
	return lv
}

// is_intro_level: màn i (từ 0) có giới thiệu item mới không (màn 4,7,...,97).
fn is_intro_level(i int) bool {
	n := i + 1
	return n >= 4 && n <= 97 && (n - 4) % 3 == 0
}

fn intro_kind(i int) int {
	return (i + 1 - 4) / 3
}
