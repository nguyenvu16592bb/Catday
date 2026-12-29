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
