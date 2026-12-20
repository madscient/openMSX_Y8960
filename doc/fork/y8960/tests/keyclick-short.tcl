# 1 ビット音の短いパルスが、カートリッジの v0.9.21 と同じ幅まで延びることの回帰テスト。
#
#   openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script keyclick-short.tcl
#
# 出力先は環境変数 Y8960_TEST_OUT のディレクトリ（未設定ならカレント）。判定は check-keyclick-short.py が行う。
#
# 1 ビット音のチャンネルの録音（Y8960 keyclick_ch1_record）に、1ms の目印のパルスと、下の組を 2ms ごとに
# 並べて出す。ABh に 0Fh（立てる）と 0Eh（落とす）を書き、書いた時刻を keyclick-short.txt に出す。
# 1 組は、立てる・落とすを交互に書く間隔（us）の並び。組の全体を 10 回繰り返す。時刻は止まった CPU の
# 1.4us の刻みに切り上がるので、判定は .txt の時刻を使う。

# 人間の並行作業とキー入力が衝突しないよう、ウィンドウを出さずに走らせる。
# この 2 行は必ず先頭に置くこと（設定が効く前にウィンドウが作られてしまう）。
set renderer none
set sound_driver null

# Y8960 は起動時にミュートされている。turboR PCM の制御（A5h）の b1 で解く。ミュート中は
# チャンネルの録音も無音になる
after time 1 { debug write ioports 0xA5 0x02 }

set OUT [expr {[info exists ::env(Y8960_TEST_OUT)] ? $::env(Y8960_TEST_OUT) : "."}]
set keyclick_volume 0

proc io {port val} { debug write ioports $port $val }

# 1 つの幅   : 1 2 5 10 は延びる、15 30 はそのまま
# 2 つの幅と間: 延びている間に次が立つもの（1 本に繋がる）と、延び終わってから立つもの（2 本）
# 3 つ       : 続けて繋がる
set GROUPS {
	{1} {2} {5} {10} {15} {30}
	{3 3 3} {3 6 3} {3 20 3} {15 3 3} {3 3 30}
	{3 5 3 5 3}
}
set REPEAT 10

set seq {}
for {set i 0} {$i < $REPEAT} {incr i} { foreach g $GROUPS { lappend seq $g } }

proc note {what} { puts $::log "$what [machine_info time]" }
proc next_group {} {
	if {[llength $::seq] == 0} {
		after time 0.01 {
			set "::Y8960 keyclick_ch1_record" ""
			close $::log
			after time 0.05 exit
		}
		return
	}
	set ::group [lindex $::seq 0]
	set ::seq [lrange $::seq 1 end]
	puts $::log "group $::group"
	set ::level 0
	edge
}
proc edge {} {
	set ::level [expr {1 - $::level}]
	io 0xAB [expr {$::level ? 0x0F : 0x0E}]
	note [expr {$::level ? "on" : "off"}]
	if {[llength $::group] == 0} {
		after time 0.002 next_group
	} else {
		set w [lindex $::group 0]
		set ::group [lrange $::group 1 end]
		after time [expr {$w * 1e-6}] edge
	}
}

# C-BIOS の割り込みは AAh を読んで書き戻すので、CPU を DI; HALT で止めてから始める
after time 2 {
	debug write memory 0xE000 0xF3
	debug write memory 0xE001 0x76
	reg PC 0xE000
	io 0xAB 0x0E
	after time 0.1 {
		set ::log [open "$::OUT/keyclick-short.txt" w]
		set "::Y8960 keyclick_ch1_record" "$::OUT/keyclick-short.wav"
		after time 0.01 {
			io 0xAB 0x0F
			note marker
			after time 0.001 {
				io 0xAB 0x0E
				note marker_end
				after time 0.005 next_group
			}
		}
	}
}
