# OPL2 のポートの選択と、turboR PCM のレジスタ、区切りの数、比較器が持つ値が、セーブステートを越えて残るかの回帰テスト。
#
#   T_MODE=save T_NAME=<名前> T_OUT=<dir> openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script mmio-state.tcl
#     7FFFh = 11h、7FE1h = 1Ah にし、比較器に 40h を持たせて、7FE0h の数が 2 の間に保存する
#   T_MODE=load T_NAME=<名前> T_OUT=<dir> openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script mmio-state.tcl
#     読み込んで、レジスタとポートを見る。7FE0h の数は、電源投入（時刻 0）から数えた区切りの数の下位 2 ビット
#     のまま進んでいるかを 100 回見る
#
# T_OUT の state.txt を書き出す。判定は読み込みの回の最終行の RESULT を見る。

# 人間の並行作業とキー入力が衝突しないよう、ウィンドウを出さずに走らせる。
# この 2 行は必ず先頭に置くこと（設定が効く前にウィンドウが作られてしまう）。
set renderer none
set sound_driver null

set NAME $::env(T_NAME)
set ::f [open $::env(T_OUT)/state.txt w]
set fails 0

proc cw {addr val} { debug write "slotted memory" [expr {(1 << 18) | $addr}] $val }
proc cr {addr}     { debug read  "slotted memory" [expr {(1 << 18) | $addr}] }

set TICK [expr {228.0 / 3579545}]
proc ticks {} { expr {[machine_info time] / $::TICK} }

proc check {name got want} {
	if {$got eq $want} {
		puts $::f "PASS  $name: $got"
	} else {
		incr ::fails
		puts $::f "FAIL  $name: got $got want $want"
	}
}

proc do_save {} {
	cw 0x7FFF 0x11
	cw 0x7FE1 0x0A
	cw 0x7FE0 0x40 ;# 7FE1h の b3 が 1 なので、数は 0 に戻らない
	cw 0x7FE1 0x02 ;# 比較器の相手を D/A の値 40h にして、
	cw 0x7FE1 0x1A ;# 持つ
	# 次に数が 2 になる区切りの、半分だけ後
	set t [ticks]
	set n [expr {4 * (floor($t / 4.0) + 1) + 2.5}]
	after time [expr {($n - $t) * $::TICK}] {
		puts $::f "count [cr 0x7FE0]"
		if {[catch {savestate $::NAME} msg]} { puts $::f "save ERROR: $msg" } else { puts $::f "save OK" }
		close $::f
		exit
	}
}

proc do_load {} {
	if {[catch {loadstate $::NAME} msg]} {
		puts $::f "load ERROR: $msg"
		puts $::f "RESULT: FAILED"
		close $::f
		exit
	}
	check "7FFFh" [format 0x%02X [cr 0x7FFF]] 0x11
	check "7FE1h, bits 0-6" [format 0x%02X [expr {[cr 0x7FE1] & 0x7F}]] 0x1A
	foreach {v want} {0x40 1 0x41 0} {
		cw 0x7FE0 $v
		check "7FE0h = $v against the 40h held, 7FE1h bit 7" [expr {[cr 0x7FE1] >> 7}] $want
	}
	check "Y8960 at C2h" [expr {"Y8960" in [machine_info input_port 0xC2]}] 1
	check "Y8960 at C0h" [expr {"Y8960" in [machine_info input_port 0xC0]}] 0
	set ::n 0
	set ::bad 0
	count
}
proc count {} {
	set t [ticks]
	set frac [expr {fmod($t, 1.0)}]
	if {$frac > 0.02 && $frac < 0.98 && [cr 0x7FE0] != (wide($t) & 3)} { incr ::bad }
	if {[incr ::n] < 100} {
		after time 0.00031 count
	} else {
		check "7FE0h runs on, misses of 100" $::bad 0
		puts $::f "RESULT: [expr {$::fails ? "FAILED $::fails" : "ALL PASS"}]"
		close $::f
		exit
	}
}

after time 2 [expr {$::env(T_MODE) eq "save" ? "do_save" : "do_load"}]
