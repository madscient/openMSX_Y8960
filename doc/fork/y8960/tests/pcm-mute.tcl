# turboR PCM の制御（A5h / 7FE1h）の b1 が、カートリッジの音を全部ミュートすることの回帰テスト。
#
#   T_MODE=run  T_NAME=<名前> T_OUT=<dir> openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script pcm-mute.tcl
#   T_MODE=load T_NAME=<名前> T_OUT=<dir> openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script pcm-mute.tcl
#
# 判定は check-pcm-mute.py が行う。run と load の T_OUT は同じにする。
#
# b1 = 0 の間ミュートする。リセットで b1 は 0 になるので、起動してから A5h か 7FE1h に b1 = 1 を書くまでは
# 何も鳴らない（ユーザーの決定。RTL の ff_mute_off のリセット値に合わせる。計画文書 §8 の (74)）。
#
# 鳴らすのは 7 つのブロックを 1 つずつ（同時に鳴らすと、どれか 1 つだけ消し忘れても残りに紛れる）:
#   ssg scc opll opl2 opm key（1 ビット音）pcm
# それぞれ、最終ミックス（record -audioonly）で 3 本録る:
#   <音源>-before   A5h = 02h の後
#   <音源>-muted    A5h = 00h の後。音量 7FF7h-7FFAh・7FFDh とマスター 7FFEh も書き直す
#   <音源>-on       7FE1h = 02h の後
# セーブステートは、ssg を鳴らして run で 2 つ保存する:
#   <名前>-muted    A5h = 00h の後            -> 読み込んだ直後（state-muted）は無音、02h を書くと鳴る（state-on）
#   <名前>-plain    A5h = 02h の後            -> 読み込んだ直後（state-plain）から鳴る
# 最初に、電源投入から A5h に触らずに ssg を鳴らして録る（power）。最後に、b1 = 1 のままリセットし、ssg を
# 鳴らし直して録る（reset）。どちらも無音。続けて 02h を書くと鳴る（reset-on）。

# 人間の並行作業とキー入力が衝突しないよう、ウィンドウを出さずに走らせる。
# この 2 行は必ず先頭に置くこと（設定が効く前にウィンドウが作られてしまう）。
set renderer none
set sound_driver null

set OUT $::env(T_OUT)
set NAME $::env(T_NAME)
set keyclick_volume 0

proc cw {addr val} { debug write "slotted memory" [expr {(1 << 18) | $addr}] $val }
proc io {port val} { debug write ioports $port $val }
proc ssg {r v}  { cw 0x7FF0 $r ; cw 0x7FF1 $v }
proc opl2 {r v} { cw 0x7FF2 $r ; cw 0x7FF3 $v }
proc opm {r v}  { cw 0x7FFB $r ; cw 0x7FFC $v }

set steps {}
proc step {args} { lappend ::steps $args }
proc next_step {} {
	if {[llength $::steps] == 0} { exit }
	set s [lindex $::steps 0]
	set ::steps [lrange $::steps 1 end]
	eval $s
}
proc now {script} { uplevel #0 $script ; after time 0.02 next_step }
proc rec {name} {
	after time 0.1 [list rec_start $name]
}
proc rec_start {name} {
	record start -audioonly "$::OUT/$name.wav"
	after time 0.15 { record stop ; after time 0.02 next_step }
}

# OPLL は番地とデータの書き込みの間に時間が要る
proc opll_seq {l} {
	if {[llength $l] == 0} { after time 0.02 next_step ; return }
	cw 0x7FF4 [lindex $l 0]
	after time 0.0005 [list opll_data $l]
}
proc opll_data {l} {
	cw 0x7FF5 [lindex $l 1]
	after time 0.0005 [list opll_seq [lrange $l 2 end]]
}

# 1 ビット音と PCM は、時刻で打つ矩形波。止めるまで続く
set toggling 0
proc toggle_start {on off} {
	set ::toggling 1
	toggle $on $off 1
	after time 0.02 next_step
}
proc toggle {on off phase} {
	if {!$::toggling} return
	if {$phase} { eval $on } else { eval $off }
	after time 0.0005 [list toggle $on $off [expr {!$phase}]]
}

set START(ssg)  {now { ssg 0 112 ; ssg 1 0 ; ssg 7 0xBE ; ssg 8 15 }}
set STOP(ssg)   {now { ssg 8 0 }}
set START(scc)  {now {
	cw 0x9000 0x3F
	for {set i 0} {$i < 32} {incr i} { cw [expr {0x9800 + $i}] [expr {$i < 16 ? 0x7F : 0x80}] }
	cw 0x9880 112 ; cw 0x9881 0 ; cw 0x988A 15 ; cw 0x988F 1
}}
set STOP(scc)   {now { cw 0x988F 0 ; cw 0x9000 0x02 }}
# 音色 8（オルガン）は、鍵を押している間は減衰しない
set START(opll) {opll_seq {0x30 0x80 0x10 0x80 0x20 0x18}}
set STOP(opll)  {opll_seq {0x20 0x00 0x30 0x2F}}
set START(opl2) {now {
	opl2 0x20 0x21 ; opl2 0x23 0x21 ; opl2 0x40 0x3F ; opl2 0x43 0x00
	opl2 0x60 0xF0 ; opl2 0x63 0xF0 ; opl2 0x80 0x0F ; opl2 0x83 0x0F
	opl2 0xC0 0x00 ; opl2 0xA0 0x80 ; opl2 0xB0 0x31
}}
set STOP(opl2)  {now { opl2 0xB0 0x00 }}
set START(opm)  {now {
	opm 0x20 0xC7
	for {set o 0} {$o < 4} {incr o} {
		opm [expr {0x40 + 8 * $o}] 0x01 ; opm [expr {0x60 + 8 * $o}] 0x10
		opm [expr {0x80 + 8 * $o}] 0x1F ; opm [expr {0xA0 + 8 * $o}] 0x00
		opm [expr {0xC0 + 8 * $o}] 0x00 ; opm [expr {0xE0 + 8 * $o}] 0x0F
	}
	opm 0x28 0x4A ; opm 0x08 0x78
}}
set STOP(opm)   {now { opm 0x08 0x00 }}
set START(key)  {toggle_start {io 0xAB 0x0F} {io 0xAB 0x0E}}
set STOP(key)   {now { set ::toggling 0 ; io 0xAB 0x0E }}
set START(pcm)  {toggle_start {io 0xA4 0x00} {io 0xA4 0xFF}}
set STOP(pcm)   {now { set ::toggling 0 ; io 0xA4 0x7F }}

proc save {suffix} {
	set f [open "$::OUT/save-$suffix.txt" w]
	if {[catch {savestate "$::NAME-$suffix"} msg]} { puts $f "save ERROR: $msg" } else { puts $f "save OK" }
	close $f
	next_step
}
proc load {suffix} {
	set f [open "$::OUT/load-$suffix.txt" w]
	if {[catch {loadstate "$::NAME-$suffix"} msg]} { puts $f "load ERROR: $msg" ; close $f ; exit }
	puts $f "load OK"
	close $f
	next_step
}
proc halt_cpu {} {
	debug write memory 0xE000 0xF3
	debug write memory 0xE001 0x76
	reg PC 0xE000
	after time 0.05 next_step
}

if {$::env(T_MODE) eq "run"} {
	step halt_cpu
	lappend steps $START(ssg)
	step rec power
	step now { io 0xA5 0x02 }
	step save plain
	lappend steps $STOP(ssg)
	foreach s {ssg scc opll opl2 opm key pcm} {
		lappend steps $START($s)
		step rec $s-before
		step now {
			io 0xA5 0x00
			foreach a {0x7FF7 0x7FF8 0x7FF9 0x7FFA 0x7FFD 0x7FFE} { cw $a 0x80 }
		}
		step rec $s-muted
		step now { cw 0x7FE1 0x02 }
		step rec $s-on
		lappend steps $STOP($s)
	}
	lappend steps $START(ssg)
	step now { io 0xA5 0x00 }
	step save muted
	step now { io 0xA5 0x02 ; reset }
	step after time 2 next_step
	step halt_cpu
	lappend steps $START(ssg)
	step rec reset
	step now { io 0xA5 0x02 }
	step rec reset-on
} else {
	step load plain
	step rec state-plain
	step load muted
	step rec state-muted
	step now { io 0xA5 0x02 }
	step rec state-on
}
after time 2 next_step
