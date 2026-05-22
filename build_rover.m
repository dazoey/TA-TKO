% Script untuk MURNI SIMULASI TANPA ARDUINO FISIK
mdl = 'TugasAkhir_Klp29_PureSimulasi';

% Tutup kalau udah kebuka
if bdIsLoaded(mdl)
    close_system(mdl, 0);
end
new_system(mdl);

% MENGHAPUS TARGET HARDWARE (Kunci biar ngga nyari COM port)
set_param(mdl, 'HardwareBoard', 'None'); 

% --- Tambah Blok Parameter Konstanta ---
add_block('simulink/Sources/Constant', [mdl '/Kp'], 'Value', '1.2', 'Position', [50, 100, 80, 130]);
add_block('simulink/Sources/Constant', [mdl '/Ki'], 'Value', '0.05', 'Position', [50, 160, 80, 190]);
add_block('simulink/Sources/Constant', [mdl '/Kd'], 'Value', '0.3', 'Position', [50, 220, 80, 250]);
add_block('simulink/Sources/Constant', [mdl '/Base_Speed'], 'Value', '50', 'Position', [50, 280, 80, 310]);

% --- Tambah Blok Sinyal Simulasi (PENGGANTI SENSOR IMU) ---
% Pakai gelombang sinus untuk mensimulasikan kemiringan jalan naik-turun (Amplitudo 30 derajat)
add_block('simulink/Sources/Sine Wave', [mdl '/Simulasi_Jalan_Miring'], 'Position', [50, 30, 90, 70], 'Amplitude', '30', 'Frequency', '1');

% --- Tambah Blok MATLAB Function ---
add_block('simulink/User-Defined Functions/MATLAB Function', [mdl '/Controller_PID'], 'Position', [300, 80, 500, 330]);

% --- Tambah Blok Scope & Mux (PENGGANTI OUTPUT HARDWARE) ---
add_block('simulink/Commonly Used Blocks/Scope', [mdl '/Grafik_Hasil_Simulasi'], 'Position', [650, 100, 680, 150]);
% MUX DIUBAH MENJADI 4 INPUT UNTUK MENGAKOMODASI SPEED KANAN
add_block('simulink/Commonly Used Blocks/Mux', [mdl '/Mux'], 'Position', [580, 80, 585, 170], 'Inputs', '4');

% --- Injeksi Script ke MATLAB Function ---
rt = sfroot;
machine = rt.find('-isa', 'Stateflow.Machine', 'Name', mdl);
chart = machine.find('-isa', 'Stateflow.EMChart', 'Path', [mdl '/Controller_PID']);

script_code = ['function [sudut_servo, speed_kiri, speed_kanan] = kontrol_terintegrasi(pitch_imu, Kp, Ki, Kd, base_speed)', newline, ...
    '    persistent integral_err prev_err', newline, ...
    '    if isempty(integral_err), integral_err = 0; prev_err = 0; end', newline, ...
    '    error = 0 - pitch_imu;', newline, ...
    '    integral_err = integral_err + error;', newline, ...
    '    derivative_err = error - prev_err;', newline, ...
    '    pid_output = (Kp * error) + (Ki * integral_err) + (Kd * derivative_err);', newline, ...
    '    sudut_servo = 90 - pid_output; ', newline, ...
    '    if sudut_servo > 180, sudut_servo = 180; elseif sudut_servo < 0, sudut_servo = 0; end', newline, ...
    '    prev_err = error;', newline, ...
    '    speed_kiri = base_speed; ', newline, ...
    '    speed_kanan = base_speed;', newline, ...
    'end'];
chart.Script = script_code;

% --- Routing Kabel ---
add_line(mdl, 'Simulasi_Jalan_Miring/1', 'Controller_PID/1', 'autorouting', 'on');
add_line(mdl, 'Kp/1', 'Controller_PID/2', 'autorouting', 'on');
add_line(mdl, 'Ki/1', 'Controller_PID/3', 'autorouting', 'on');
add_line(mdl, 'Kd/1', 'Controller_PID/4', 'autorouting', 'on');
add_line(mdl, 'Base_Speed/1', 'Controller_PID/5', 'autorouting', 'on');

% Masukkan Kemiringan Jalan, Posisi Servo, Kecepatan Kiri, dan KECEPATAN KANAN ke Scope
add_line(mdl, 'Simulasi_Jalan_Miring/1', 'Mux/1', 'autorouting', 'on');
add_line(mdl, 'Controller_PID/1', 'Mux/2', 'autorouting', 'on');
add_line(mdl, 'Controller_PID/2', 'Mux/3', 'autorouting', 'on');
add_line(mdl, 'Controller_PID/3', 'Mux/4', 'autorouting', 'on'); % ROUTING BARU UNTUK SPEED KANAN

add_line(mdl, 'Mux/1', 'Grafik_Hasil_Simulasi/1', 'autorouting', 'on');

% Atur waktu simulasi ke 10 detik biar kelihatan jelas bentuk gelombangnya
set_param(mdl, 'StopTime', '10');
save_system(mdl);
open_system(mdl);

disp('Model MURNI SIMULASI berhasil dibuat. Silakan klik tombol RUN biasa!');