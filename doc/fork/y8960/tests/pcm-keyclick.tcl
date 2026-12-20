# turboR PCM (A4h/A5h) と 1 ビット音 (AAh/ABh) の回帰テスト。
#
#   openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script pcm-keyclick.tcl
#
# 出力先は環境変数 Y8960_TEST_OUT のディレクトリ（未設定ならカレント）。
# 判定は check-pcm-keyclick.py が行う。
#
# 最終ミックス（record -audioonly）で録るもの。どれも約 999Hz の矩形波を 0.3 秒:
#   ssg          SSG 0 の ch A（音量 15、定位と音量のレジスタはリセット値）。物差し
#   pcm_sq       A5h=02h（シングルバッファ、音あり）で A4h に 00h と FFh を交互に
#   pcm_dbl      A5h=03h（ダブルバッファ）で同じ
#   pcm_mute     A5h=01h（ミュート）で同じ。無音
#   pcm_sel      A4h=7Fh（出力 0）のまま、A5h を 0Ah（SEL=1）と 02h で交互に。無音（入力は
#                繋がっていない）。実機は SEL=1 で +127 の直流を出すので、実機どおりなら矩形波になる
#   pcm_mmio     pcm_sq と同じことを、A4h / A5h の代わりに 7FE0h / 7FE1h で
#   pcm_ssgvol0  SSG の音量 7FF7h=0 で pcm_sq と同じ。PCM には掛からない
#   pcm_master   マスター 7FFEh=64 で pcm_sq と同じ。-6dB
#   key_sq       AAh の bit7 を交互に
#   key_bsr      ABh に 0Fh と 0Eh（ポート C の bit7 の設定と解除）を交互に
#   key_mode     AAh の bit7 を立て、ABh=82h（モードの設定）で落とす、を交互に
#   key_other    ABh に 0Dh と 0Ch（ポート C の bit6）を交互に。無音
#   key_master   マスター 7FFEh=64 で key_sq と同じ。-6dB
# PCM のチャンネルの録音（Y8960 PCM_ch1_record。ミキサーの手前）で録るもの:
#   pulses_single / pulses_double
#     A5h=02h / 03h で、A4h に 00h を書き、区切りの半分（約 31.85us）後に 7Fh を書く、を
#     約 1.0137ms ごとに 200 回。その前にシングルバッファで 1ms の目印のパルスを出す。
#     目印と各パルスを書いた時刻を同じ名前の .txt に出す。
#     シングルバッファでは幅が区切りの半分のパルスがそのまま出る。ダブルバッファでは、
#     2 つの書き込みの間に区切りが来たときだけ、幅が区切り 1 つのパルスが出る。
#   pulses_sel
#     A5h=03h で、A4h に 00h を書き、区切りの半分後に A5h=0Bh（SEL=1。出力は 0）にする。0.3ms 後に
#     A4h に 7Fh を、さらに 0.3ms 後に A5h=03h を書いて戻す。間隔と回数は上と同じ。切り替えの
#     時刻も .txt に出す。切り替えの前に区切りが来たときだけ、区切りから切り替えまでの幅の
#     パルスが出る。区切りを待つ値を DAC に先に書く実装が、切り替えで先の書き込みを打ち消し
#     損ねると、切り替えから区切りまでの負のパルスになる
#
# 本体の PPI のキークリック（keyclick）は音量を 0 にしておく。AAh と ABh への書き込みは
# 本体の PPI にも届く。ABh=82h は本体の PPI のスロットの選択（ポート A）も 0 にするので、
# 同じ呼び出しの中で A8h を元に戻す（CPU はその間に走らない）。

# 人間の並行作業とキー入力が衝突しないよう、ウィンドウを出さずに走らせる。
# この 2 行は必ず先頭に置くこと（設定が効く前にウィンドウが作られてしまう）。
set renderer none
set sound_driver null

# Y8960 は起動時にミュートされている。turboR PCM の制御（A5h）の b1 で解く
after time 1 { debug write ioports 0xA5 0x02 }

set OUT [expr {[info exists ::env(Y8960_TEST_OUT)] ? $::env(Y8960_TEST_OUT) : "."}]

set keyclick_volume 0

proc mem_write {offset val} {
	for {set ps 0} {$ps < 4} {incr ps} {
		for {set ss 0} {$ss < 4} {incr ss} {
			debug write "slotted memory" [expr {($ps<<18)|($ss<<16)|$offset}] $val
		}
	}
}
proc io {port val} { debug write ioports $port $val }
proc ssg {reg val} { mem_write 0x7FF0 $reg ; mem_write 0x7FF1 $val }

# SSG の矩形波の半周期: 1789772.5Hz / (16 * 112)
set HALF [expr {16.0 * 112 / (3579545 / 2.0) / 2.0}]
set COUNT 600

# PPI のポート C の下位 7 ビットは本体のもの（キーボードの行など）を残す
proc portc_low {} { expr {[debug read ioports 0xAA] & 0x7F} }
proc key_on  {} { io 0xAA [expr {[portc_low] | 0x80}] }
proc key_off {} { io 0xAA [portc_low] }
proc key_mode_off {} {
	set slot [debug read ioports 0xA8]
	io 0xAB 0x82
	io 0xA8 $slot
}

set steps {}
proc step {args} { lappend ::steps $args }
proc next_step {} {
	if {[llength $::steps] == 0} { exit }
	set s [lindex $::steps 0]
	set ::steps [lrange $::steps 1 end]
	eval $s
}

# 'on' と 'off' を半周期ごとに交互に実行しながら、最終ミックスを録る。
# 先に 'off' にして、ミキサーの直流の除去が落ち着くのを待ってから録り始める。
proc square {name on off} {
	eval $off
	set ::sq_n 0
	set ::sq_on $on
	set ::sq_off $off
	after time 0.3 [list sq_start $name]
}
proc sq_start {name} {
	record start -audioonly "$::OUT/$name.wav"
	sq_tick
}
proc sq_tick {} {
	if {$::sq_n % 2 == 0} { eval $::sq_on } else { eval $::sq_off }
	incr ::sq_n
	if {$::sq_n < $::COUNT} {
		after time $::HALF sq_tick
	} else {
		after time 0.02 sq_end
	}
}
proc sq_end {} {
	record stop
	after time 0.2 next_step
}

proc capture_ssg {} {
	ssg 0 112 ; ssg 1 0 ; ssg 7 0xBE ; ssg 8 15
	after time 0.1 {
		record start -audioonly "$::OUT/ssg.wav"
		after time [expr {$::HALF * $::COUNT}] {
			record stop
			ssg 8 0
			after time 0.2 next_step
		}
	}
}

# PCM の区切り: 3.579545MHz の 228 クロック
set TICK [expr {228.0 / 3579545}]
set PULSES 200
set PULSE_INTERVAL 0.0010137

# 録音の位置合わせと物差しに、先にシングルバッファで 1ms の目印のパルスを出す。
# 判定は目印の立ち上がりで位置を、高さで振幅を取る（ダブルバッファの回は、モードを
# 切り替えた後に目印の後ろが区切り 1 つぶんまで延びることがある）。
set MUTE_WAIT 0.0003

proc pulses {name control {mute 0}} {
	set ::pl_control $control
	set ::pl_mute $mute
	io 0xA5 0x02
	io 0xA4 0x7F
	set ::pl_log [open "$::OUT/$name.txt" w]
	set "::Y8960 PCM_ch1_record" "$::OUT/$name.wav"
	set ::pl_i 0
	after time 0.01 {
		io 0xA4 0x00
		puts $::pl_log "marker [machine_info time]"
		after time 0.001 {
			io 0xA4 0x7F
			io 0xA5 $::pl_control
			after time 0.005 pl_tick
		}
	}
}
proc pl_tick {} {
	io 0xA4 0x00
	puts $::pl_log "pulse [machine_info time]"
	after time [expr {$::TICK / 2.0}] {
		if {$::pl_mute} {
			io 0xA5 0x0B
			puts $::pl_log "switch [machine_info time]"
			after time $::MUTE_WAIT {
				io 0xA4 0x7F
				after time $::MUTE_WAIT {
					io 0xA5 $::pl_control
					pl_next [expr {$::PULSE_INTERVAL - $::TICK / 2.0 - 2 * $::MUTE_WAIT}]
				}
			}
		} else {
			io 0xA4 0x7F
			pl_next [expr {$::PULSE_INTERVAL - $::TICK / 2.0}]
		}
	}
}
proc pl_next {wait} {
	incr ::pl_i
	if {$::pl_i < $::PULSES} {
		after time $wait pl_tick
	} else {
		after time 0.01 pl_end
	}
}
proc pl_end {} {
	set "::Y8960 PCM_ch1_record" ""
	close $::pl_log
	after time 0.2 next_step
}

step capture_ssg
step io 0xA5 0x02
step square pcm_sq {io 0xA4 0x00} {io 0xA4 0xFF}
step io 0xA5 0x00
step mem_write 0x7FE1 0x02
step square pcm_mmio {mem_write 0x7FE0 0x00} {mem_write 0x7FE0 0xFF}
step io 0xA5 0x03
step square pcm_dbl {io 0xA4 0x00} {io 0xA4 0xFF}
step io 0xA5 0x01
step square pcm_mute {io 0xA4 0x00} {io 0xA4 0xFF}
step io 0xA4 0x7F
step square pcm_sel {io 0xA5 0x0A} {io 0xA5 0x02}
step io 0xA5 0x02
step mem_write 0x7FF7 0
step square pcm_ssgvol0 {io 0xA4 0x00} {io 0xA4 0xFF}
step mem_write 0x7FF7 0x80
step mem_write 0x7FFE 64
step square pcm_master {io 0xA4 0x00} {io 0xA4 0xFF}
step mem_write 0x7FFE 0x80
step io 0xA4 0x7F
step square key_sq key_on key_off
step square key_bsr {io 0xAB 0x0F} {io 0xAB 0x0E}
step square key_mode key_on key_mode_off
step square key_other {io 0xAB 0x0D} {io 0xAB 0x0C}
step mem_write 0x7FFE 64
step square key_master key_on key_off
step mem_write 0x7FFE 0x80
step key_off
step pulses pulses_single 0x02
step pulses pulses_double 0x03
step pulses pulses_sel 0x03 1

# 'step' に積んだうち、自分で次を呼ばないもの（io、mem_write、key_off）は、ここで続けて呼ぶ
proc wrap {} {
	set out {}
	foreach s $::steps {
		set cmd [lindex $s 0]
		if {$cmd in {io mem_write key_off}} {
			lappend out [concat $s {; next_step}]
		} else {
			lappend out $s
		}
	}
	set ::steps $out
}
wrap

# C-BIOS の起動を待ってから、CPU を DI; HALT で止めて始める。C-BIOS の割り込みは
# AAh を読んで書き戻すので、その間に入ったこちらの書き込みを古い値で上書きする。
proc halt_cpu {} {
	debug write memory 0xE000 0xF3
	debug write memory 0xE001 0x76
	reg PC 0xE000
	after time 0.1 next_step
}
after time 2 halt_cpu
