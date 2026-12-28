# OV7670 chuyển ảnh màu sang ảnh xám trên FPGA

**Đồng Quang Đại · Đề tài 68 · Thực tập cơ sở 2**

Camera OV7670 gửi ảnh RGB565 kích thước 640 × 480. FPGA lưu khung màu trong DDR3, tính độ sáng của từng điểm ảnh khi đọc ra và cho phép chuyển giữa ảnh màu và ảnh xám bằng SW1.

## Báo cáo đề tài

[Đọc báo cáo đề tài 68 – Đồng Quang Đại (PDF, 51 trang)](docs/Bao_cao_68_Dong_Quang_Dai_DT070106.pdf)

## Video Demo dự án
https://github.com/user-attachments/assets/958453d7-832e-4899-977d-b96411ae713f

## Luồng dữ liệu

```text
OV7670 → Ghép 2 byte/pixel → FIFO → DDR3 → Bộ đệm dòng
                                                  │
                             ┌────────────────────┴────────────────┐
                             │                                     │
                        RGB565 → Y8                         Nhánh màu trễ
                             │                                     │
                             └──────────── Chọn bằng SW1 ──────────┘
                                               │
                                          VGA RGB444
```

DDR3 có ba vùng cho khung đang ghi, khung chờ và khung đang hiển thị. Một khung RGB565 cần 614.400 byte. FPGA chỉ chọn khung đã ghi xong ở ranh giới khung hiển thị. Hai bộ đệm dòng luân phiên cấp dữ liệu cho VGA.

## Phần xử lý của đề tài 68

- [rgb565_to_gray.sv](rgb565_to_gray.sv) mở rộng ba kênh lên 8 bit, nhân với trọng số rồi cộng và làm tròn. Ba tầng thanh ghi cho phép nhận một pixel mỗi chu kỳ.
- [gray_video.sv](gray_video.sv) cân bằng độ trễ hai nhánh, chốt SW0 và SW1 ở cạnh xuống VSYNC. Chế độ xám xuất cùng một mức cho R, G và B.
- [video_lines.sv](video_lines.sv) cấp pixel cho tầng xử lý. [top.sv](top.sv) kết nối camera, bộ nhớ và VGA.

```text
Y8 = (77 × R8 + 150 × G8 + 29 × B8 + 128) >> 8
```

Ví dụ màu đỏ 0xF800 cho Y8 = 77. Khi tắt làm mịn, bốn bit cao của 77 là 4, nên VGA nhận (4, 4, 4). Lõi có 256 mã xám và VGA có 16 mức xám tức thời. SW0 cho phép phân bố hai mức gần nhau theo mẫu Bayer 4 × 4.

## Chạy trên board

Dùng Digilent Arty A7-35T, OV7670, Pmod VGA và Vivado 2022.2. Xem [sơ đồ chân](pins.xdc) trước khi cắm. JA mang dữ liệu camera, JB mang tín hiệu điều khiển, JC và JD nối Pmod VGA.

1. Mở Hardware Manager, kết nối board rồi chọn Program Device với [top.bit](top.bit).
2. Đặt SW0 = 1 và SW1 = SW2 = SW3 = 0. Nhấn và thả BTN0 để cấu hình lại nếu cần.
3. LED0, LED1 và LED2 lần lượt báo đã cấu hình camera, đã hiệu chỉnh DDR3 và có khung ảnh. LED3 báo lỗi đường dữ liệu hoặc cấu hình.
4. Gạt SW1 lên 1 để xem ảnh xám. Giữ BTN1 để xem tám sọc chuẩn do FPGA tạo. Thử bật tắt SW0 trên vùng chuyển sắc bằng SW3 = 1. Trả SW3 về 0 để xem camera.
5. SW2 chọn sọc thử từ cảm biến. Nhấn BTN0 sau khi đổi SW2 để áp dụng.

## Tạo lại project từ mã nguồn

Mở Vivado 2022.2 Tcl Shell và chuyển đến thư mục chứa `create_ip.tcl`, `build.tcl` và `mig.prj`. Dùng đường dẫn ngắn, không dấu. Nếu đã có thư mục `vivado_gray68`, hãy giải nén mã nguồn vào một thư mục mới trước khi chạy.

```sh
vivado -mode batch -source create_ip.tcl
vivado -mode batch -source build.tcl
```

Lệnh đầu tạo project cho xc7a35ticsg324-1L và IP MIG 7 Series 4.2 từ mig.prj. Lệnh sau thêm RTL, XDC, tổng hợp, định tuyến và tạo file nạp trong `vivado_gray68/ov7670_gray68.runs/impl_1/top.bit`.

## Kiểm chứng

Trong Vivado 2022.2 Tcl Shell, từ thư mục gốc có thể chạy riêng [bộ kiểm thử chuyển xám](tb_gray.sv) mà không cần board.

```sh
xvlog -sv rgb565_to_gray.sv rgb565_dither.sv gray_video.sv tb_gray.sv
xelab tb_gray -s gray_test
xsim gray_test -runall
```

[Kết quả XSim đã lưu](xsim-results.txt) bao gồm 4.204.335 phép kiểm tra, với 65.536 mã RGB565, 16 vị trí mẫu, 4 chế độ và các tình huống đổi công tắc, reset, mất hiệu lực dữ liệu. Giá trị Y8 khớp công thức số nguyên. Sai số lớn nhất so với công thức 0,299R + 0,587G + 0,114B đã làm tròn là 1 mức trước lượng tử hóa VGA.

Toàn thiết kế dùng 6.054 LUT, 7.201 thanh ghi, 6 khối BRAM và 1 DSP. So với bản màu, mức tăng là 213 LUT và 132 thanh ghi. WNS đạt +1,316 ns theo ràng buộc đã khai báo. Một số trễ I/O ngoài chưa được ràng buộc đầy đủ và báo cáo CDC còn cảnh báo.

Trên board, SW1 chuyển được giữa ảnh màu và xám. Khi di chuyển nhanh có thể quan sát thấy nhòe hoặc vật bị nghiêng. Tần số quét tính từ 25 MHz / (800 × 525) xấp xỉ 59,52 Hz. Tốc độ khung mới của camera và độ trễ toàn hệ thống chưa được đo.

## Nguồn tham khảo

Thiết kế kế thừa các khối chống dội nút nhấn, giao tiếp SCCB và đồng bộ VGA từ mã tham khảo. Cấu hình bộ nhớ dựa trên preset Arty A7-35 E.0 của Vivado 2022.2. Đề tài 68 tích hợp khối chuyển ảnh xám, cân bằng độ trễ hai nhánh và kiểm thử màu/xám trên nền thu ảnh màu DDR3.

- [OmniVision OV7670/OV7171 Implementation Guide](https://web.mit.edu/6.111/www/f2017/tools/OV7670app.pdf)
- [Pmod VGA Reference Manual](https://digilent.com/reference/_media/reference/pmod/pmodvga/pmodvga_rm.pdf)
- [ITU-R BT.601-7](https://www.itu.int/rec/R-REC-BT.601-7-201103-I/en)

