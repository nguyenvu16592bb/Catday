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
	text    string
}

const level_count = 100

const levels_a = [
	// 1: đúng như ảnh mẫu
	Level{ who: [WhoDef{ kind: ninja, x: 262 }, WhoDef{ kind: girl, x: 522 }], ropes: [RopeDef{ ax: 262, who: 0 }, RopeDef{ ax: 522, who: 1 }], cuts: 2, hint: [f32(90), 511, 699, 387] },
	// 2: đu qua hồ
	Level{ who: [WhoDef{ kind: girl, x: 378, swing: 48 }], ropes: [RopeDef{ ax: 378 }], water: [[f32(250), 506]], text: 'Wait until the swing clears the pond, then slash' },
	// 3: hai dây chữ V
	Level{ who: [WhoDef{ kind: ninja, x: 378, y: 600 }], ropes: [RopeDef{ ax: 170 }, RopeDef{ ax: 586 }], water: [[f32(250), 500]], cuts: 2, text: 'Cut one side to swing across, then cut the other' },
	// 4: thuyền
	Level{ who: [WhoDef{ kind: girl, x: 378 }], ropes: [RopeDef{ ax: 378 }], water: [[f32(90), 666]], boats: [Boat{ x: 378, amp: 190, spd: 1.3 }], text: 'Wait for the boat to come underneath' },
	// 5: hai người đu ngược chiều
	Level{ who: [WhoDef{ kind: ninja, x: 215, swing: 36 }, WhoDef{ kind: girl, x: 541, swing: -36 }], ropes: [RopeDef{ ax: 215, who: 0 }, RopeDef{ ax: 541, who: 1 }], thorns: [[f32(300), 456]], cuts: 1, text: 'One slash for both of them' },
	// 6: nấm nhún
	Level{ who: [WhoDef{ kind: ninja, x: 170 }], ropes: [RopeDef{ ax: 170, move: 70, spd: 1.4 }], beams: [[f32(55), 420, 260]], water: [[f32(250), 580]], thorns: [[f32(0), 90]], shrooms: [Shroom{ x: 170, vx: 330 }], text: 'Land on the mushroom to bounce over the pond' },
	// 7: xe lăn
	Level{ who: [WhoDef{ kind: girl, x: 378 }], ropes: [RopeDef{ ax: 378, move: 250, spd: 1.1 }], thorns: [[f32(0), 270], [f32(430), 756]], text: 'The rope runs on a beam — mind the swing' },
	// 8: thả thùng gỗ làm bè
	Level{ who: [WhoDef{ kind: crate, x: 280, y: 520 }, WhoDef{ kind: girl, x: 430, y: 640 }], ropes: [RopeDef{ ax: 280, who: 0 }, RopeDef{ ax: 430, who: 1, move: 170, spd: 1.2 }], water: [[f32(130), 640]], cuts: 2, text: 'Drop the crate to stand on it' },
	// 9: ván treo trên bãi gai
	Level{ who: [WhoDef{ kind: ninja, x: 345, y: 560 }], ropes: [RopeDef{ ax: 130 }, RopeDef{ ax: 560 }], thorns: [[f32(0), 756]], plats: [[f32(60), 210, 900]], cuts: 2 },
	// 10: ba người một nhát
	Level{ who: [WhoDef{ kind: ninja, x: 180, y: 640 }, WhoDef{ kind: girl, x: 378, y: 520 }, WhoDef{ kind: ninja, x: 576, y: 700 }], ropes: [RopeDef{ ax: 180, who: 0 }, RopeDef{ ax: 378, who: 1 }, RopeDef{ ax: 576, who: 2 }], cuts: 1, text: 'One slash, three ropes' },
	// 11: hai xe lăn ngược chiều
	Level{ who: [WhoDef{ kind: girl, x: 190, y: 560 }, WhoDef{ kind: ninja, x: 566, y: 700 }], ropes: [RopeDef{ ax: 190, who: 0, move: 120, spd: 1.2 }, RopeDef{ ax: 566, who: 1, move: 120, spd: 1.2, pha: 3.14 }], thorns: [[f32(200), 556]], cuts: 2 },
	// 12: chữ V trên thuyền
	Level{ who: [WhoDef{ kind: girl, x: 378, y: 560 }], ropes: [RopeDef{ ax: 200 }, RopeDef{ ax: 556 }], water: [[f32(50), 706]], boats: [Boat{ x: 378, amp: 210, spd: 1.1 }], cuts: 2 },
	// 13: ném thùng lấp gai
	Level{ who: [WhoDef{ kind: crate, x: 260, y: 560, swing: 52 }, WhoDef{ kind: ninja, x: 560, y: 480 }], ropes: [RopeDef{ ax: 260, who: 0 }, RopeDef{ ax: 560, who: 1 }], thorns: [[f32(420), 700]], cuts: 2, text: 'Throw the crate onto the thorns first' },
	// 14: hai tấm ván xa
	Level{ who: [WhoDef{ kind: girl, x: 378, y: 600, swing: 54 }], ropes: [RopeDef{ ax: 378 }], water: [[f32(0), 756]], plats: [[f32(40), 180, 960], [f32(576), 716, 960]] },
	// 15: thuyền và hai kiểu dây
	Level{ who: [WhoDef{ kind: ninja, x: 230, y: 540 }, WhoDef{ kind: girl, x: 540, y: 660, swing: 34 }], ropes: [RopeDef{ ax: 230, who: 0, move: 90, spd: 1.5 }, RopeDef{ ax: 540, who: 1 }], water: [[f32(120), 610]], boats: [Boat{ x: 340, amp: 130, spd: 0.9 }], cuts: 2 },
	// 16: hai cây nấm nối nhau
	Level{ who: [WhoDef{ kind: girl, x: 130, y: 560 }], ropes: [RopeDef{ ax: 130, move: 60, spd: 1.3 }], beams: [[f32(45), 330, 260]], water: [[f32(190), 330], [f32(470), 620]], shrooms: [Shroom{ x: 115, vx: 205 }, Shroom{ x: 400, vx: 215 }], text: 'Bounce from this mushroom to the next' },
	// 17: hai chữ V
	Level{ who: [WhoDef{ kind: ninja, x: 205, y: 540 }, WhoDef{ kind: girl, x: 551, y: 540 }], ropes: [RopeDef{ ax: 90, who: 0 }, RopeDef{ ax: 325, who: 0 }, RopeDef{ ax: 431, who: 1 }, RopeDef{ ax: 666, who: 1 }], thorns: [[f32(150), 280], [f32(476), 606]], cuts: 3 },
	// 18: chung một thuyền
	Level{ who: [WhoDef{ kind: girl, x: 230 }, WhoDef{ kind: ninja, x: 526, y: 520 }], ropes: [RopeDef{ ax: 230, who: 0 }, RopeDef{ ax: 526, who: 1 }], water: [[f32(40), 716]], boats: [Boat{ x: 378, amp: 220, spd: 1.5 }], cuts: 2 },
	// 19: đu vào nấm
	Level{ who: [WhoDef{ kind: ninja, x: 378, y: 580, swing: 46 }], ropes: [RopeDef{ ax: 378 }], thorns: [[f32(0), 110], [f32(280), 590]], shrooms: [Shroom{ x: 190, vx: 330 }] },
	// 20: tổng hợp
	Level{ who: [WhoDef{ kind: crate, x: 160, y: 480 }, WhoDef{ kind: girl, x: 400, y: 560 }, WhoDef{ kind: ninja, x: 640, y: 600 }], ropes: [RopeDef{ ax: 160, who: 0, move: 60, spd: 1 }, RopeDef{ ax: 290, who: 1 }, RopeDef{ ax: 510, who: 1 }, RopeDef{ ax: 610, who: 2, move: 80, spd: 1.4 }], water: [[f32(110), 640]], boats: [Boat{ x: 470, amp: 100, spd: 1 }], cuts: 4 },
]

// level_at: màn thứ i (từ 0). 20 màn đầu viết tay, 80 màn sau nằm ở levels_b.v (sinh bằng gen/ và đã kiểm lời giải).
fn level_at(i int) Level {
	return if i < levels_a.len { levels_a[i] } else { levels_b[i - levels_a.len] }
}
