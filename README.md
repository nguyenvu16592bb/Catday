# Cắt Dây Cứu Người (Velo Engine)

Kéo một đường qua sợi dây rồi thả tay để chém. Đưa mọi người xuống chỗ an toàn, tránh hồ nước và bụi gai. 100 màn qua 5 vùng cảnh (đồng cỏ, hoàng hôn, rừng trúc, đêm trăng, núi tuyết), mỗi màn có 3 hoa vàng để nhặt (trừ màn 1), tự lưu tiến độ.

    velo run webgl                  # chơi thử trên trình duyệt
    velo build webgl --release      # ra build/webgl
    python3 scripts/pack-1file.py   # gộp thành cat-day-1file.html
    android/build-apk.sh            # đóng gói APK (cần khoá ký trong android/)

- `levels.v`: cấu trúc màn và 20 màn đầu viết tay. `levels_b.v`: 80 màn sau và vị trí hoa của cả 100 màn, do `gen-man/gen.v` sinh ra.
- `gen-man`: bộ sinh màn. Chép `levels.v`, `sim.v` vào cạnh `gen.v`, `stub.v`, biên dịch bằng `v -prod -cc gcc -o g .` rồi chạy `./g 23` (số là hạt giống), kết quả ở `levels_b.out`. Màn chỉ được giữ khi có lời giải chịu được sai lệch tay người chơi.
- `sim.v`: vật lý dây và rơi, không dính đồ hoạ. `game.v`: điều khiển, hiệu ứng. `paint.v`: vẽ dây và đường chém.
- `GameController.solve(màn, số lần)`: đánh thử ngẫu nhiên để kiểm màn có lời giải.
- `assets/rig`: ba nhân vật dạng Kine2D (`deer` bé trai áo hươu, `tiger` bé gái áo hổ, `cat` bé gái áo mèo), mỗi nhân vật 4 trạng thái idle, walk, run, rescued.
- `rig-src`: mã cắt mảnh, dựng xương, vẽ cảnh (đường dẫn ảnh gốc và thư mục nằm ở đầu tệp, chỉnh lại nếu chạy lại).

## v1.3 — Particle + vật lý tương đương Box2D (2026-12-29)

Bản v1.2 giữ nguyên ở thư mục cũ; v1.3 làm trong thư mục copy này. Giữ nguyên 100 màn,
save key (`cat-day-cuu-nguoi/save`, thêm khóa `fx` cho công tắc hiệu ứng), 3 nhân vật, âm thanh.

### Particle (`particles.v`)
Hạt vẽ bằng code (tròn/chữ nhật/vệt sáng/sao/tim/giọt nước/vòng sóng), pool cố định
tái dùng vòng tròn, trần **300 hạt**, gộp thành 2 mesh (thường + cộng sáng) nên chỉ
2 lượt vẽ. Công tắc **Hiệu ứng: Bật/Tắt** trong menu chọn màn, lưu vào save.
- Cắt dây: sợi vụn + tia sáng loé. Tiếp đất: bụi + sao/tim (thùng: dăm gỗ).
- Rơi nước: giọt bắn tung + bọt + vòng sóng. Dây cháy: tàn lửa bay liên tục, cháy đứt thì bùng tia lửa.
- Chạm gai: lóe đỏ trắng + sao choáng. Thắng: pháo giấy confetti 3 chùm + sao/tim.
- Thu hoa: sao vàng lấp lánh + cánh hoa. Đu nhanh: vệt mờ sau lưng. Kéo chém: lấp lánh đầu ngón tay.
- Chạm xích/tấm sắt/cạnh ván: tia kim loại. Nảy nấm: lá xanh + sao.

### Vật lý: tương đương Box2D, không phải Box2D thật
Đã thử đường Box2D thật và bị chặn kỹ thuật, ghi rõ để khỏi thử lại:
1. **Nhúng Box2D JS/WASM vào 1-file + cầu nối từ code V: không được.** Target webgl dịch
   code V sang JS bằng `v2js`; gọi JS từ V bị từ chối lúc build (đã thử thật:
   `v2js: error: calling js code (JS.catday_box2d_step) is not supported in WebGL builds`).
   Trạng thái game nằm trong module JS đã dịch, không có FFI để bước Box2D bên ngoài rồi ghi ngược vào sim.
2. **`velo.physics` của engine:** desktop là Box2D v3 (C), nhưng webgl là solver
   TypeScript riêng của runtime và **không có joint** (không có RopeJoint/distance constraint
   trên web), lại theo mô hình component/scene. Thay sim bằng nó sẽ đổi quỹ đạo rơi/đu của
   100 màn đã kiểm lời giải theo sim hiện tại và mất các luật riêng (an toàn/ướt/đau,
   thuyền/ván chạy, dây cháy, xích, xe lăn, bóng bay, gió, nấm nảy) mà Box2D không có.

Lớp tương đương trong `sim.v`:
- Bước cố định **120 Hz** (2 substep 240 Hz, giữ nguyên quỹ đạo đã kiểm), tích luỹ thời gian
  + **nội suy vị trí vẽ** (người, thùng, điểm dây, thuyền/ván) nên không giật theo 60/90/120 Hz.
- Va chạm **tròn/hộp**: cạnh ván bật ra (restitution 0.38 + ma sát dọc mép), tường nảy
  (0.35 người / 0.45 thùng), thân-thân đẩy + đổi vận tốc (nảy 0.4).
- **Thùng rơi gần thẳng đứng va mạnh thì nảy** (restitution 0.3, ma sát giữ 45% vận tốc ngang),
  lộn theo vận tốc góc rồi phẳng dần; ném ngang mạnh thì đáp hẳn để giữ lời giải màn ném thùng.
- Người nghiêng theo hướng văng, vận tốc góc tắt dần; dây là ràng buộc khoảng cách giải lặp 8 vòng.
- Giới hạn so với Box2D thật: không xếp chồng hộp nhiều lớp, không ma sát tĩnh/động đầy đủ,
  không CCD; thùng vẫn là hộp xấp xỉ tròn khi va cạnh ván/thân. Đủ cho cảm giác nảy/lăn của game này.

### Kiểm chứng v1.3
- Native: `tests/check_physics.v` 10/10 PASS (nảy thùng, cạnh ván, tường, thân-thân, nội suy,
  dây không giãn, quỹ đạo 60 Hz = 120 Hz lệch 0,000 px).
- Native: `tests/check_solve.v` đánh thử ngẫu nhiên 1000 lần/màn: **100/100 màn còn lời giải**.
- Headless 390x844 (`tests/play.mjs`): vuốt cắt thắng màn 1 (save lên màn 2), màn 8 thùng rơi
  nước + thắng, màn 9 đáp ván + thắng, màn 4 đáp thuyền, menu tắt/bật hiệu ứng lưu save,
  FPS ~60, **0 pageerror**. Ảnh ở `shots/`, GIF `shots/cat-day-v13.gif`.
- Chưa kiểm trên điện thoại thật, chưa đẩy GitHub. Zip giao không chứa khóa ký `.jks`/mật khẩu.

## v1.3.1 — Sửa mép nước (2026-12-30, local chưa đẩy)
Lỗi cũ: hộp nước cắt thẳng đáy/mép dọc, hai lớp nước lệch 36px tạo sóng đôi,
dải đất hở trên mặt nước. Sửa: vẽ lại `water.png` sóng bọt mềm căn mặt nước
ngang `ground_y`, kéo nước dưới bờ xuống đáy màn (hết đáy cắt), lớp trước
`water_front.png` chỉ nhuộm mờ chân/thuyền không vẽ lại sóng, bờ `bank*.png`
5 vùng vẽ lại cong dốc cỏ khớp mặt đất + bọt mép bờ. Giữ 100 màn/save.

## v1.3.2 — Mép nước thẳng liền, không cong (2026-12-30, local chưa đẩy)
Theo user "Mép nước bo thẳng liền ko cong": bỏ bờ dốc cong v1.3.1. Nước vẽ
đúng biên hồ q[0]..q[1] (không nới +70 dưới bờ), mép dọc thẳng đứng liền
khối từ mặt sóng mềm ngang ground_y xuống đáy màn; bờ `bank*.png` 5 vùng
vẽ lại tường đất thẳng đứng đúng biên hồ, gradient đất không bậc ngang,
phần trên trong suốt cho cỏ mặt đất hiện qua liền mạch, bỏ vạch bọt mép bờ.
Giữ 100 màn/save/particle/vật lý. Kiểm: chụp cận màn 2/4/22/42/62/82,
thắng màn 1, cắt rơi hồ màn 3 splash/wet, 0 pageerror.

## v1.4.0 — Đa ngôn ngữ (velo-locale) + setting âm thanh

- Đa ngôn ngữ theo [velo-locale](https://github.com/velo-engine/velo-locale): `locale.Catalog`
  (key = text gốc tiếng Anh, bảng dịch trong `locale_data.v`), English / Tiếng Việt / Español,
  đổi trong Cài đặt, lưu store `lang`, lần đầu theo ngôn ngữ thiết bị (`device_lang`).
- Module `locale` vendor ngay trong project (`locale/catalog.v` nguyên bản upstream,
  `locale/device.v` bản web dùng `core.system_language()` vì bản C native không qua được v2js
  WebGL; bản native gốc ở `locale/device_native.v.txt` cho build Android/iOS).
  Cần `v.mod` khai `dependencies: ['locale']` để V tìm module trong project.
- Cài đặt (nút trong menu chọn màn): ngôn ngữ, thanh âm lượng Nhạc nền riêng, Âm thanh riêng
  (kéo/tap, áp ngay, lưu `music_vol`/`sfx_vol`), bật/tắt Hiệu ứng hạt.

## v1.4.1 — Sửa nhân vật đè nửa nước nửa đất ở mép hồ

- Tiếp đất sát mép hồ: tâm trên đất thì lùi hẳn lên bờ, thân đứng trọn trên đất;
  rơi vào hồ sát mép: vào hẳn trong hồ rồi mới splash/ngập, trôi trong nước cũng
  không vắt mép bờ. Hết cảnh nửa thân trên đất nửa thân dưới nước bị bờ cắt dọc.
- Kiểm: thả rơi 4 vị trí sát hai mép hồ màn 2 (x 238/262/494/518 -> 216/284/472/540),
  solver 100/100 màn, physics 10/10, locale/âm thanh 16 PASS, 0 pageerror.

## v1.5.0 — Vật lý bớt ảo + 32 item mới (2026-12-30, local chưa đẩy)

Theo user: "vật lý vẫn ảo, mấy level đầu nhàn quá, khoảng 3lv thêm 1 cái mới".

### Vật lý (`sim.v`)
- Cản không khí bậc hai theo vận tốc + vận tốc rơi tối đa (1260, dù lượn/ô dù/bóng bay thấp hơn).
- Dây chỉ kéo khi căng: chùng thì võng thật (ràng buộc đoạn chỉ sửa khi giãn), không cứng như gậy.
- Đu mất năng lượng dần theo vận tốc (bỏ cơ chế giữ đà đu cũ).
- Người xoay/nghiêng theo hướng vận tốc + mô-men khi va tường/ván/thân; thùng nảy theo góc, lăn theo đà rồi phẳng.
- Tiếp đất: rơi mạnh nảy nhẹ, còn đà ngang thì trượt ma sát (đất/ván/băng khác nhau) rồi mới dừng; trượt khỏi ván/vào hồ/gai vẫn thua.
- Thuyền/ván nhún lò xo theo trọng lượng khi đáp; gió đẩy có quán tính (tăng dần, không giật).
- Giữ bước cố định 120 Hz (2 substep 240 Hz) + nội suy vẽ, save cũ, mép nước thẳng, locale, âm thanh/particle, 100 màn/5 vùng.

### 32 item mới (`items.v`, vẽ code `paint_items.v`, bảng ở `ITEMS.md`)
Giới thiệu ở màn 4, 7, 10, ..., 97 (khoảng mỗi 3 màn 1 cái), màn sau dùng lại qua overlay
đặt theo hình học màn (bệ/ván trên vùng nguy hiểm, vật nhặt gần hoa, item nguy hiểm ở mép
khi dùng lại; màn 53/57/90 rất chặt được gán item đỡ riêng). Mọi item tác động vật lý thật:
lò xo, quạt, nam châm, cổng dịch chuyển, băng trượt, khiên bong bóng, dây đàn hồi, bập bênh,
thang máy, đảo trọng lực, bom, bong bóng nâng, dù lượn, sao tăng tốc, băng chuyền, thanh quay,
mật ong, pháo, đệm hơi, hố đen, cầu mây tan, công tắc/cổng, chìa khóa/tường khóa, tim hồi sinh,
đồng hồ chậm, gương, ô dù, ván nghiêng, xích đu, vòng lửa, lưới nhện, tên lửa.
Hint giới thiệu đủ vi/en/es (`locale_data.v`), kích hoạt có particle + âm thanh.

### Màn 1-20 thiết kế lại
Thử thách tăng dần (dây lệch/đu ngược chiều, hồ rộng, gió sớm, gai sớm, thuyền nhanh,
giới hạn chém chặt hơn ở màn 20), item mới ở màn 4/7/10/13/16/19 + dùng lại xen kẽ;
màn 1-3 vẫn dạy chơi cho người mới. Hoa màn 1-20 đặt lại theo đường rơi mới.

### Kiểm chứng
- Native `tests/check_physics.v`: 53 PASS / 0 FAIL (vật lý mới + đủ 32 item).
  Chép `levels.v levels_b.v sim.v items.v` cùng tệp test rồi `v -prod -cc gcc -o t . && ./t`.
- Native `tests/check_solve.v` 1000 lần/màn: 100/100 màn còn lời giải (item tính trong sim solver).
- Headless 390x844 `tests/v15_play.mjs`: vuốt thật chơi màn 1-7, 10, 13, 16, 19 (màn canh nhịp
  được thử lại như người chơi), chụp 26 màn giới thiệu item còn lại, FPS ~58-60, 0 pageerror.
  Ảnh/GIF ở `shots-v15/`.
- Chưa kiểm điện thoại thật, chưa đẩy GitHub. Zip giao không chứa khóa ký/mật khẩu.

## v1.5.1 — Kiểm sâu + sửa màn chặt/item đặt sai (2026-12-30, local chưa đẩy)

Kiểm sâu sau v1.5.0: solver ngẫu nhiên seed cố định [20261230, màn] 1000 lần/màn
cả 100 màn + chụp cả 100 màn 390x844. Tỉ lệ thắng chặt nhất trước sửa:
màn 57 và 90 cùng 0,5%, 74: 1,0%, 100: 1,5%, 66: 1,6%, 59: 2,7%, 53: 3,5%,
77: 3,6% (trung vị vùng 41-60 là 27,2%, vùng 61-80 là 17,5%, vùng 81-100 là 13,5%).
Đối chứng bỏ item cho thấy một số item dùng lại đặt theo hình học gây hại thật
(màn 74 tường mật ong che ván đáp: 1,0% so với 11,6% khi bỏ item; màn 24 cổng
dịch chuyển: 4,8% so với 16,9%; màn 77 băng chuyền: 3,6% so với 11,7%).

Sửa tối thiểu, không đổi vật lý/item/màn 1-20/save/đa ngôn ngữ/âm thanh/particle:
- Băng chuyền thu hẹp nằm trọn trong đảo đất, chừa lề 28px (màn 46/77/82/100:
  trước đây băng rộng hơn đảo, chở người thẳng vào nước, tràn mép màn ở 82/100).
- Neo dây đàn hồi dùng lại dời vào trong màn x=202/554 (màn 30/84 trước neo
  x=734 sát mép phải, gần như không chạm tới được).
- Tường mật ong dùng lại che ván đáp thì dời vào giữa (màn 74).
- Băng trượt khi không có đất an toàn (màn 62/92 gai kín màn) thay bằng đệm hơi;
  đệm hơi/băng chuyền vẽ lớp trước để không bị gai/nước che mất.
- Gán item đỡ riêng cho màn chặt lệch hẳn màn kề: 24/39 đệm hơi thay cổng dịch
  chuyển, 57 đệm hơi rộng thay khiên, 66 khiên giữa màn thay cổng, 90 khiên
  dời về giữa đường rơi (378,760) để nhặt được thật.
- Giảm nhẹ gió 3 màn chặt do gió: 53 (683->601), 59 (-879->-809), 98 (-652->-574).
- Hint dài nhất tiếng Tây Ban Nha (59-63 ký tự) giảm cỡ chữ 26->23, hết tràn mép.

Kiểm chứng candidate: solver cùng seed 100/100 màn còn lời giải; màn sửa
24: 4,8->32,9%, 39: 5,4->18,4%, 53: 3,5->8,4%, 57: 0,5->13,6%, 59: 2,7->13,5%,
62: 30,7->39,8%, 66: 1,6->16,0%, 74: 1,0->14,9%, 77: 3,6->11,7%, 90: 0,5->24,9%,
92: 11,3->26,9%, 98: 4,7->6,4%, 100: 1,5->2,4%; các màn còn lại không đổi tỉ lệ.
`tests/check_physics.v` 53 PASS, locale/âm thanh 16 PASS, headless 390x844 vuốt
thắng màn 1, màn 4 lò xo và màn đã sửa (39/62), khổ 320 hint es không tràn,
0 pageerror. Chưa kiểm điện thoại thật, chưa đẩy GitHub.

## v1.5.2 — Button gợi ý qua màn (2026-12-30, local chưa đẩy)

- Nút bóng đèn góc dưới phải trong màn chơi (neo theo góc màn hình thật +
  safe inset, khổ 320-412 không che nhân vật/nút khác). Bấm bật: màn đặt lại
  từ đầu để canh đúng nhịp; panel góc dưới trái hiện thứ tự/thời điểm cắt +
  cách dùng item của màn (vi/en/es theo velo-locale); đường cắt đứt nét bám
  điểm dây, số thứ tự từng bước, bước sau mờ, đường chuyển xanh khi tới nhịp
  cắt (thả tay lúc xanh). Bấm lần nữa ẩn; qua màn khác tự tắt, thua/chơi lại
  cùng màn giữ gợi ý. Không tự thắng hộ — người chơi vẫn tự vuốt.
- Lời giải 100 màn ở `hint_plans.v`, sinh bằng `tests/gen_hint.v`: solver
  ngẫu nhiên như `check_solve.v`, giữ lời giải vuốt theo đường gợi ý bám dây
  vẫn thắng khi lệch nhịp +-0.3s. Kiểm: `tests/hint_play.mjs` vuốt theo gợi ý
  thắng màn khó 57/74/90 + khổ 320, 0 pageerror.

## v1.5.3 — Sửa nhiều màn không qua được (2026-12-30, local chưa đẩy)

User báo nhiều màn không qua nổi. Kiểm thật 100 màn: solver ngẫu nhiên
1000 lần/màn + replay gợi ý lệch nhịp +-0,5s (11 mốc). Lỗi gốc: 17 màn
(23/32/39/40/46/50/53/67/72/74/78/81/82/91/94/97/98) cửa sổ cắt thắng chỉ
~+-0,1s, trong khi đường gợi ý xanh +-0,35s — xanh mà vuốt vẫn thua.

- Sửa từng màn đó (không làm dễ toàn cục): thêm 1 nhát cắt cho màn 2 người
  chỉ có 1 nhát (32/72/78/94/97), thu hẹp hồ/gai, nới ván đáp, giảm gió/
  tốc độ xe lăn/thuyền, kéo dài dây cháy; màn 40/53/78/97 đổi item dùng lại
  không đỡ được đường rơi thành đệm hơi trên vùng nguy hiểm. Nới thêm
  19/37/56/60/92 (thuyền/ván chạy quá nhanh).
- Sinh lại hint 100 màn: tìm 90 lời giải thắng/màn, chấm lệch nhịp +-0,5s +
  lệch đường vuốt +-20px, tối ưu dịch nhịp; 7 màn còn chặt sinh lại bằng
  replay exact. Cửa sổ xanh thu về +-0,28s đúng vùng thắng thật; bật gợi ý
  game chậm 0,8x cho dễ canh nhịp.
- Kết quả audit exact: hint thắng đúng nhịp 100/100, 93/100 màn chịu lệch
  +-0,3s trở lên (r11>=8), màn chặt nhất r11=6/11 (~+-0,25s); solver ngẫu
  nhiên trung bình tăng, không màn nào mất lời giải. Chi tiết số đo trong
  báo cáo giao bản.
