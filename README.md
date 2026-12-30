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
