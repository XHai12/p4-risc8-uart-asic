# Project 4 CPU RISC 8 bit và UART



Chạy:

```bash
cd ~/p4-risc8-uart-asic
pwd
explorer.exe .
```

Trong File Explorer vừa mở, dán file ZIP vào thư mục project. Quay lại terminal Ubuntu:

```bash
unzip -n P4_Code_Mau_Shiv.zip
ls src
ls tb
```

`-n` giữ nguyên các file đã có. `src` cần có 8 file `.v` và `tb` có `tb_risc8_uart.v`. Nếu terminal báo thiếu `unzip`, chạy `sudo apt update` rồi `sudo apt install -y unzip`.

## 2. Biên dịch ALU và mô phỏng toàn mạch

Kiểm tra simulator:

```bash
iverilog -V
```

Nếu Ubuntu báo `iverilog: command not found`, cài các công cụ cho phần mô phỏng:

```bash
sudo apt update
sudo apt install -y iverilog gtkwave make g++ unzip
```

Biên dịch riêng ALU trước, sau đó chạy testbench toàn mạch:

```bash
iverilog -g2005 -Wall -s alu -t null src/alu.v
echo $?
make sim
```

Biên dịch ALU thành công khi mã trả về là `0`. Kết quả toàn mạch phải có các byte `4f 4b 21 0d 0a 41 7a` và `TEST PASSED`. Năm byte đầu là `OK!\r\n`. Hai byte cuối là `A` và `z` được echo. Nếu thiếu `make`, có thể chạy `bash scripts/run_sim.sh`.

## 3. Xem waveform thường và waveform jitter

```bash
cp sim/tb_risc8_uart.vcd sim/nominal.vcd
gtkwave sim/nominal.vcd &
make sim_jitter
cp sim/tb_risc8_uart.vcd sim/jitter.vcd
gtkwave sim/jitter.vcd &
```

Trong waveform thường, chọn `uart_tx`, `uart_rx`, `tx_busy`, `mem_addr`, `mem_wdata`, `mem_we`, `rx_done` và `rx_valid`. Lần gửi chữ `O` có `mem_addr = F0`, `mem_wdata = 4F` và một xung `mem_we`. Ở phía nhận, xem chuỗi `uart_rx → rx_meta → rx_sync` trong nhánh `dut.u_uart_rx`. Trong waveform jitter, thêm `clk`, `state` và `pc` để so sánh chu kỳ clock và tiến trình CPU. Script mẫu mong đợi `TEST PASSED` ở cả hai lượt.

## 4. Tổng hợp Sky130 và kiểm tra STA

Bước này dùng Docker Desktop đang chạy và môi trường LibreLane của khóa học tại `~/ll-venv`. Trong terminal Ubuntu, kiểm tra môi trường bằng:

```bash
source ~/ll-venv/bin/activate
librelane --dockerized --smoke-test
```

Sau khi smoke test thành công, mở tool shell từ thư mục project:

```bash
cd ~/p4-risc8-uart-asic
librelane --dockerized
```

Trong tool shell LibreLane, chạy theo thứ tự:

```bash
bash scripts/run_synth.sh
bash scripts/run_sta.sh
bash scripts/run_sta_jitter.sh
bash scripts/run_lec.sh
```

Giữ log và báo cáo trong `reports/`. OpenSTA trước layout dùng chu kỳ 5 ns và uncertainty cơ sở 0.25 ns. Kết quả mẫu có setup worst slack khoảng +1.026 ns và hold worst slack khoảng +0.115 ns. Số đo có thể khác theo phiên bản công cụ. Kết quả LEC cần có `LEC PASSED`.

Gõ `exit` để quay về Ubuntu, rồi chạy mô phỏng mức cổng:

```bash
bash scripts/run_gls.sh
```

Kết quả mong đợi là `TEST PASSED`.

## 5. Làm thí nghiệm giữ nguyên mức uncertainty

`scripts/run_sta_jitter.sh` chạy thí nghiệm mẫu. Script thử riêng setup và hold rồi đưa uncertainty về 0.25 ns. Ở lần chạy tham chiếu, setup bị vi phạm tại 1.50 ns và hold tại 0.40 ns.

Để đối chiếu trước và sau theo yêu cầu của Shiv, chọn một mức gây vi phạm trên thiết kế của bạn. Ví dụ, nếu hold fail ở 0.40 ns, giữ setup ở 0.25 ns và hold ở 0.40 ns trong cả hai lần đo. Trong một bản sao riêng của script STA, đặt hai dòng sau sau `read_sdc` và trước các lệnh báo cáo:

```tcl
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold 0.40 [get_clocks clk]
```

Giữ cùng clock 5 ns, corner và giai đoạn phân tích. Lưu lại đường vi phạm và slack ban đầu. Sau khi thử thay đổi thiết kế hoặc tối ưu layout, lấy lại báo cáo ở cùng điều kiện và kiểm tra cả setup lẫn hold. Kết quả do bạn đo quyết định mức thử tiếp theo.

## 6. Làm layout và signoff

Từ terminal Ubuntu trong thư mục project, kiểm tra Docker Desktop đang chạy rồi gõ:

```bash
source ~/ll-venv/bin/activate
make flow
make summary
```

`make flow` chạy LibreLane với `config.json`. `make summary` đọc báo cáo của lần chạy mới nhất. Đối chiếu `P4 SIGNOFF: ALL TARGETS MET` và các chỉ tiêu của mẫu tại corner `tt`. Setup và hold slack cần đạt, clock skew thực tối đa 0.100 ns, DRC/LVS/antenna đều 0 lỗi. Xem đường dẫn GDSII ở cuối báo cáo.

Để mở layout:

```bash
librelane --dockerized --last-run --flow OpenInKLayout config.json
```


