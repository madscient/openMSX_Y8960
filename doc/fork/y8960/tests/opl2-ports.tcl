# I/O Enabler2 (7FFFh) の b4 で OPL2 のポートを C0h/C1h と C2h/C3h から選ぶことの回帰テスト。
#
#   openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script opl2-ports.tcl
#
# 出力先は環境変数 Y8960_TEST_OUT のディレクトリ（未設定ならカレント）。opl2-ports.txt を書き出す。
# **判定は最終行の RESULT を見る。** openmsx は Tcl の `exit` に渡した値をプロセスの終了コードにしない。
#
# 期待値はカートリッジの v0.9.20 の xlsx（OPL2+ADPCM シートの 2nd Address）と、番地の解読の
# テストベンチ（y8960_address_decode/test001）から取った:
# - b0 が 1 のときだけ開く。b4 = 0 で C0h/C1h、b4 = 1 で C2h/C3h。選ばれていない方には応じない
# - 7FF2h/7FF3h は b4 によらない
# - リセットで b4 も 0 に戻る
#
# 値の組を、どの組からどの組へも 1 回は移るように並べて、閉じ忘れと二重の登録を見る。

# 人間の並行作業とキー入力が衝突しないよう、ウィンドウを出さずに走らせる。
# この 2 行は必ず先頭に置くこと（設定が効く前にウィンドウが作られてしまう）。
set renderer none
set sound_driver null

set OUT [expr {[info exists ::env(Y8960_TEST_OUT)] ? $::env(Y8960_TEST_OUT) : "."}]
set fails 0
set lines {}

proc cw {addr val} { debug write "slotted memory" [expr {(1 << 18) | $addr}] $val }
proc cr {addr}     { debug read  "slotted memory" [expr {(1 << 18) | $addr}] }
proc io {port val} { debug write ioports $port $val }

proc check {name got want} {
	global lines fails
	if {$got eq $want} {
		lappend lines [format "PASS  %-52s %s" $name $got]
	} else {
		incr fails
		lappend lines [format "FAIL  %-52s got %s want %s" $name $got $want]
	}
}

# そのポートに Y8960 が居るか。入力と出力の両方
proc open_at {port} {
	set in  [expr {"Y8960" in [machine_info input_port $port]}]
	set out [expr {"Y8960" in [machine_info output_port $port]}]
	return "$in$out"
}
proc ports {} {
	set r {}
	foreach p {0xC0 0xC1 0xC2 0xC3} { lappend r [open_at $p] }
	return $r
}
proc opl2 {reg} { format 0x%02X [debug read "Y8960 OPL2 regs" $reg] }

set CLOSED {00 00 00 00}
array set WANT [list 0x00 $CLOSED 0x10 $CLOSED 0x01 {11 11 00 00} 0x11 {00 00 11 11}]

proc run_test {} {
	global WANT CLOSED
	check "ports after reset" [ports] $CLOSED

	foreach v {0x01 0x11 0x01 0x10 0x01 0x00 0x11 0x10 0x11 0x00 0x10 0x00 0x01} {
		cw 0x7FFF $v
		check "7FFFh = $v: C0h-C3h (in, out)" [ports] $WANT($v)
		check "7FFFh = $v reads back" [format 0x%02X [cr 0x7FFF]] $v
	}

	# 書き込みが届くのは選ばれている方だけ。20h は FM のレジスタ
	cw 0x7FFF 0x01
	io 0xC0 0x20 ; io 0xC1 0x21
	check "7FFFh = 01h: C0h/C1h write OPL2 20h" [opl2 0x20] 0x21
	io 0xC2 0x20 ; io 0xC3 0x32
	check "7FFFh = 01h: C2h/C3h don't" [opl2 0x20] 0x21
	set status [debug read ioports 0xC0]
	check "7FFFh = 01h: C0h has the status" [expr {$status != 0xFF}] 1
	check "7FFFh = 01h: C2h reads FFh" [debug read ioports 0xC2] 255

	cw 0x7FFF 0x11
	io 0xC2 0x20 ; io 0xC3 0x43
	check "7FFFh = 11h: C2h/C3h write OPL2 20h" [opl2 0x20] 0x43
	io 0xC0 0x20 ; io 0xC1 0x54
	check "7FFFh = 11h: C0h/C1h don't" [opl2 0x20] 0x43
	check "7FFFh = 11h: C2h has the status" [debug read ioports 0xC2] $status
	check "7FFFh = 11h: C0h reads FFh" [debug read ioports 0xC0] 255
	cw 0x7FF2 0x20 ; cw 0x7FF3 0x65
	check "7FFFh = 11h: 7FF2h/7FF3h write OPL2 20h" [opl2 0x20] 0x65

	# ADPCM のメモリへ、C2h/C3h だけで書いて読み戻す（0Fh はデータポートから読める）
	foreach {r v} {0x07 0x01 0x08 0x00 0x09 0x00 0x0A 0x00 0x0B 0x01 0x0C 0x00 0x07 0x60 0x04 0x80} {
		io 0xC2 $r ; io 0xC3 $v
	}
	io 0xC2 0x0F
	foreach v {0x12 0x34 0x56} { io 0xC3 $v }
	check "ADPCM RAM written through C2h/C3h" \
		[format "%02X %02X %02X" [debug read "Y8960 OPL2 RAM" 0] [debug read "Y8960 OPL2 RAM" 1] [debug read "Y8960 OPL2 RAM" 2]] \
		"12 34 56"

	# F3        DI
	# 3E 11     LD A,11h
	# 32 FF 7F  LD (7FFFh),A
	# DB C2     IN A,(C2h)
	# 32 80 C0  LD (C080h),A
	# DB C0     IN A,(C0h)
	# 32 81 C0  LD (C081h),A
	# 3E 20     LD A,20h
	# D3 C2     OUT (C2h),A
	# 3E 76     LD A,76h
	# D3 C3     OUT (C3h),A
	# 18 FE     JR $
	set ::stub {0xF3 0x3E 0x11 0x32 0xFF 0x7F 0xDB 0xC2 0x32 0x80 0xC0 0xDB 0xC0 0x32 0x81 0xC0
	            0x3E 0x20 0xD3 0xC2 0x3E 0x76 0xD3 0xC3 0x18 0xFE}
	io 0xC2 0x07 ; io 0xC3 0x01
	io 0xC2 0x04 ; io 0xC3 0x80
	set ::cpu_status [debug read ioports 0xC2]
	cw 0x7FFF 0x00
	set a8 [debug read ioports 0xA8]
	io 0xA8 [expr {($a8 & 0xF3) | (1 << 2)}]
	set i 0xC000
	foreach b $::stub { debug write memory $i $b ; incr i }
	debug write memory 0xC080 0xEE
	debug write memory 0xC081 0xEE
	reg pc 0xC000
	after time 0.05 after_cpu
}

proc after_cpu {} {
	check "CPU stopped at the JR \$ of the stub" [reg pc] [expr {0xC000 + [llength $::stub] - 2}]
	check "CPU reads the status from C2h" [debug read memory 0xC080] $::cpu_status
	check "CPU reads FFh from C0h" [debug read memory 0xC081] 255
	check "CPU writes OPL2 20h through C2h/C3h" [opl2 0x20] 0x76
	reset
	after time 0.5 finish
}

proc finish {} {
	global OUT lines fails CLOSED
	check "7FFFh after a reset" [format 0x%02X [cr 0x7FFF]] 0x00
	check "ports after a reset" [ports] $CLOSED

	if {$fails > 0} {
		lappend lines "RESULT: FAILED $fails"
	} else {
		lappend lines "RESULT: ALL PASS"
	}
	set f [open "$OUT/opl2-ports.txt" w]
	foreach l $lines { puts $f $l }
	close $f
	exit
}

# 起動直後はまだリセットが走りきっていないので、少し進めてから測る
after time 2 run_test
