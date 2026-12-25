# turboR PCM のメモリマップド I/O（7FE0h / 7FE1h）の回帰テスト。
#
#   openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script pcm-mmio.tcl
#
# 出力先は環境変数 Y8960_TEST_OUT のディレクトリ（未設定ならカレント）。pcm-mmio.txt を書き出す。
# **判定は最終行の RESULT を見る。** openmsx は Tcl の `exit` に渡した値をプロセスの終了コードにしない。
#
# 番地と出現条件、読めるビット、振る舞いは、カートリッジの v0.9.23 の RTL（tr_pcm.v、y8960_address_decode.v とその
# テストベンチ）から取った:
# - 7FE0h / 7FE1h は A4h / A5h と同じレジスタ。メモリの側だけが読める（A4h / A5h の読みには応じない）
# - 7FE1h は b0-b4 が書いた値、b5-b6 が 0、b7 が比較器
# - 7FE0h は b0-b1 が区切りごとに 1 進む数、b2-b7 が 0。区切りはリセットから回り、書き込みでは揃え直さない
# - 出る条件は 7FF0h-7FFFh の窓と同じ（RAM モードでないか、BANK1 が ROM バンク）。外れれば RAM か SCC
#
# - b0 は 1 がダブルバッファ
# - 区切りは 3.579545MHz の 228 クロック（RTL は同じ長さを 21.47727MHz の 1368 クロックで数える）
# - 7FE0h の数は、7FE0h か A4h に書くと 0 に戻る。SEL = 1（A5h の b3、録音）の間は戻らない。turboR の
#   BIOS の再生と録音がそれぞれに頼っている
# - b7 は、D/A の値が、比べる相手の値以下なら 1。相手は、SEL = 0 なら D/A の値そのもの（いつも 1）、SEL = 1 なら
#   入力。入力は繋がっていないので 7Fh。SMPL（b4）= 1 の間は、1 にしたときの相手のまま。FILT（b2）は効かない
#
# ほかの項目で b7 を使うのは、SEL = 1・SMPL = 0 のときだけ。D/A の値が 7Fh 以下なら 1 なので、書いた値がいつ
# 2 段目に移るかが見える。
#
# スロット 1 は C-BIOS_MSX2+ に固有で、機種を変えたら調べ直すこと。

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
	if {$got == $want} {
		lappend lines [format "PASS  %-56s 0x%02X" $name $got]
	} else {
		incr fails
		lappend lines [format "FAIL  %-56s got 0x%02X want 0x%02X" $name $got $want]
	}
}
proc ctrl {} { expr {[cr 0x7FE1] & 0x7F} }
proc comp {} { expr {[cr 0x7FE1] >> 7} }

proc registers {} {
	check "7FE1h after reset, bits 0-6" [ctrl] 0x00
	cw 0x7FE1 0xFF
	check "7FE1h = FFh reads back 5 bits" [ctrl] 0x1F
	cw 0x7FE1 0x15
	check "7FE1h = 15h" [ctrl] 0x15
	io 0xA5 0x0A
	check "A5h = 0Ah shows at 7FE1h" [ctrl] 0x0A
	cw 0x7FE2 0x15
	cw 0x7FE3 0x15
	cw 0x7FEF 0x15
	check "7FE2h, 7FE3h and 7FEFh are no mirrors" [ctrl] 0x0A
	check "A4h doesn't read" [debug read ioports 0xA4] 0xFF
	check "A5h doesn't read" [debug read ioports 0xA5] 0xFF

	# シングルバッファ、SEL = 1
	cw 0x7FE1 0x0A
	foreach {v want} {0x00 1 0x7F 1 0x80 0 0xFF 0} {
		cw 0x7FE0 $v
		check "single buffer, 7FE0h = $v, bit 7" [comp] $want
		io 0xA4 [expr {$v ^ 0xFF}]
		check "single buffer, A4h = the complement, bit 7" [comp] [expr {1 - $want}]
	}
}

# 8 つの値（00 3F 40 7F 80 BF C0 FF）を書いて読んだ b7 を、左から並べる。1 が続くのは比べる相手の値まで
proc comps {} {
	set got {}
	foreach v {0x00 0x3F 0x40 0x7F 0x80 0xBF 0xC0 0xFF} { cw 0x7FE0 $v ; append got [comp] }
	scan $got %b
}
proc comparator {} {
	foreach {c want} {0x02 0xFF 0x06 0xFF 0x0A 0xF0 0x0E 0xF0} {
		cw 0x7FE1 $c
		check "7FE1h = $c, bit 7 for 8 values" [comps] $want
	}
	cw 0x7FE1 0x02
	cw 0x7FE0 0x40
	# D/A の値 40h を持ったまま、b4 以外のビットを変える
	foreach c {0x12 0x16 0x1A 0x1E 0x12} {
		cw 0x7FE1 $c
		check "  40h held from the DAC, 7FE1h = $c" [comps] 0xE0
	}
	cw 0x7FE1 0x0A
	check "  let go" [comps] 0xF0
	# 入力の 7Fh を持ったまま
	foreach c {0x1A 0x12} {
		cw 0x7FE1 $c
		check "  the input held, 7FE1h = $c" [comps] 0xF0
	}
	# b3 と b4 を一度に変えると、変える前の b3 の相手を持つ
	cw 0x7FE1 0x02
	cw 0x7FE0 0xBF
	cw 0x7FE1 0x1A
	check "BFh held from the DAC by 7FE1h = 02h, 1Ah" [comps] 0xFC
	cw 0x7FE1 0x0A
	cw 0x7FE0 0x00
	cw 0x7FE1 0x12
	check "the input held by 7FE1h = 0Ah, 12h" [comps] 0xF0
}

# RAM モードでは、BANK1 が ROM バンクのときだけ窓が出る
proc windows {} {
	cw 0x7FE1 0x0A
	cw 0x7000 0x10
	check "RAM mode off, BANK1 = #16: the window is there" [ctrl] 0x0A
	cw 0x48FB 0x01
	cw 0x7FE0 0x5A
	cw 0x7FE1 0xA5
	check "RAM mode, BANK1 = #16: 7FE0h is RAM" [cr 0x7FE0] 0x5A
	check "RAM mode, BANK1 = #16: 7FE1h is RAM" [cr 0x7FE1] 0xA5
	cw 0x48FD 0x01
	check "RAM mode, BANK1 = #1: the RAM writes didn't get through" [ctrl] 0x0A
	cw 0x7FE1 0x0B
	check "RAM mode, BANK1 = #1: 7FE1h can be written" [ctrl] 0x0B
	cw 0x48FD 0x3F
	cw 0x7FE1 0x04
	cw 0x48FD 0x01
	check "RAM mode, BANK1 = #63: a write didn't get through" [ctrl] 0x0B
	cw 0x48FB 0x00
	cw 0x7000 0x01
}

# 7FE0h の数と、ダブルバッファの値が移る時刻。どちらもリセット（電源投入、時刻 0）から数えた区切りで決まる
set TICK [expr {228.0 / 3579545}]
proc ticks {} { expr {[machine_info time] / $::TICK} }
proc near_tick {} {
	set f [expr {fmod([ticks], 1.0)}]
	expr {($f < 0.02) || ($f > 0.98)}
}

# 電源投入からの区切りの数と、7FE0h の数とのずれ。SEL = 0 で書いた後は 0 から数え直しになっている
set cnt_base 0
set cnt_n 0
set cnt_bad 0
set cnt_skip 0
set cnt_seen {}
proc count_start {} {
	# 区切りの近くを避けて 0 に戻し、SEL = 1 にして、以後の書き込みでは戻らないようにする
	if {[near_tick]} { after time 0.00001 count_start ; return }
	cw 0x7FE1 0x02
	cw 0x7FE0 0x40
	set ::cnt_base [expr {wide([ticks])}]
	cw 0x7FE1 0x0A
	count
}
proc count {} {
	if {[near_tick]} {
		incr ::cnt_skip
	} else {
		set want [expr {(wide([ticks]) - $::cnt_base) & 3}]
		set got [cr 0x7FE0]
		if {$got != $want} { incr ::cnt_bad }
		if {$got ni $::cnt_seen} { lappend ::cnt_seen $got }
	}
	# 書き込みで揃え直さないこと
	if {$::cnt_n % 3 == 0} { cw 0x7FE0 0x40 }
	if {$::cnt_n % 3 == 1} { io 0xA4 0x40 }
	if {[incr ::cnt_n] < 400} {
		after time 0.00131 count
	} else {
		check "7FE0h counts 228 clocks of 3.579545MHz, misses of 400" $::cnt_bad 0
		check "7FE0h takes all 4 values" [llength $::cnt_seen] 4
		check "few of them too near a tick to tell" [expr {$::cnt_skip < 40}] 1
		double_start
	}
}

# ダブルバッファ: 書いた値は次の区切りまで見えない
set dbl_n 0
set dbl_bad 0
set dbl_before 0
set dbl_after 0
proc double_start {} {
	cw 0x7FE1 0x0B
	cw 0x7FE0 0x00
	after time 0.001 double
}
proc double {} {
	set ::dbl_tick [expr {floor([ticks])}]
	set ::dbl_near [near_tick]
	cw 0x7FE0 0xFF
	if {!$::dbl_near && [comp] != 1} { incr ::dbl_bad }
	after time [expr {$::TICK * 0.4}] {
		if {!$::dbl_near && ![near_tick]} {
			if {floor([ticks]) > $::dbl_tick} {
				incr ::dbl_after
				if {[comp] != 0} { incr ::dbl_bad }
			} else {
				incr ::dbl_before
				if {[comp] != 1} { incr ::dbl_bad }
			}
		}
		cw 0x7FE0 0x00
		if {[incr ::dbl_n] < 100} {
			after time 0.00103 double
		} else {
			check "double buffer: the value moves on at a tick, misses" $::dbl_bad 0
			check "  with cases before and after a tick" [expr {$::dbl_before > 10 && $::dbl_after > 10}] 1
			double_hold_start
		}
	}
}

# ダブルバッファで持つのは 2 段目の値。書いた値が 2 段目に移る前と後で、40h と C0h を持つはず
proc double_hold_start {} {
	cw 0x7FE1 0x03
	cw 0x7FE0 0x40
	after time [expr {2 * $::TICK}] double_hold
}
proc double_hold {} {
	if {[near_tick]} { after time 0.00001 double_hold ; return }
	cw 0x7FE0 0xC0
	cw 0x7FE1 0x13
	cw 0x7FE1 0x12
	check "double buffer: the second stage held, before a tick" [comps] 0xE0
	cw 0x7FE1 0x03
	cw 0x7FE0 0xC0
	after time [expr {1.5 * $::TICK}] {
		cw 0x7FE1 0x13
		cw 0x7FE1 0x12
		check "  after a tick" [comps] 0xFE
		clear_start
	}
}

# SEL = 0 では、書くたびに 0 に戻り、そこから区切りごとに進む。待つ時間を区切り 0.3〜4.8 個ぶんで変える。
# 書き込みは 7FE0h と A4h を交互に使う
set clr_n 0
set clr_bad 0
set clr_seen {}
proc clear_start {} {
	cw 0x7FE1 0x02
	clear
}
proc clear {} {
	set ::clr_near [near_tick]
	set ::clr_base [expr {wide([ticks])}]
	if {$::clr_n & 1} { io 0xA4 0x40 } else { cw 0x7FE0 0x40 }
	if {[cr 0x7FE0] != 0} { incr ::clr_bad }
	after time [expr {(0.3 + ($::clr_n % 10) * 0.5) * $::TICK}] {
		if {!$::clr_near && ![near_tick]} {
			set want [expr {(wide([ticks]) - $::clr_base) & 3}]
			if {[cr 0x7FE0] != $want} { incr ::clr_bad }
			if {$want ni $::clr_seen} { lappend ::clr_seen $want }
		}
		if {[incr ::clr_n] < 200} {
			clear
		} else {
			check "7FE0h restarts from 0 at a write with bit 3 clear, misses" $::clr_bad 0
			check "  and counts on to all 4 values" [llength $::clr_seen] 4
			cpu
		}
	}
}

# F3        DI
# 3A 00 7F  LD A,(7F00h)  同じキャッシュラインの ROM を先に読む
# 3A E1 7F  LD A,(7FE1h)
# 32 80 C0  LD (C080h),A
# 3E 1D     LD A,1Dh
# 32 E1 7F  LD (7FE1h),A
# 3A E1 7F  LD A,(7FE1h)
# 32 81 C0  LD (C081h),A
# 3E 01     LD A,01h
# 32 FB 48  LD (48FBh),A  RAM モード
# 3E 10     LD A,10h
# 32 FD 48  LD (48FDh),A  6000h-7FFFh に RAM バンク #16
# 3A E1 7F  LD A,(7FE1h)
# 32 82 C0  LD (C082h),A
# AF        XOR A
# 32 FB 48  LD (48FBh),A  互換モード。窓が再び出る
# 3A E1 7F  LD A,(7FE1h)
# 32 83 C0  LD (C083h),A
# DB A5     IN A,(A5h)
# 32 84 C0  LD (C084h),A
# 18 FE     JR $
set stub {0xF3 0x3A 0x00 0x7F 0x3A 0xE1 0x7F 0x32 0x80 0xC0
          0x3E 0x1D 0x32 0xE1 0x7F 0x3A 0xE1 0x7F 0x32 0x81 0xC0
          0x3E 0x01 0x32 0xFB 0x48 0x3E 0x10 0x32 0xFD 0x48
          0x3A 0xE1 0x7F 0x32 0x82 0xC0
          0xAF 0x32 0xFB 0x48 0x3A 0xE1 0x7F 0x32 0x83 0xC0
          0xDB 0xA5 0x32 0x84 0xC0 0x18 0xFE}

proc cpu {} {
	global stub
	# ページ 1 (4000-7FFF) をスロット 1 に向ける
	set a8 [debug read ioports 0xA8]
	io 0xA8 [expr {($a8 & 0xF3) | (1 << 2)}]
	cw 0x7FE1 0x0E
	set i 0xC000
	foreach b $stub { debug write memory $i $b ; incr i }
	for {set a 0xC080} {$a < 0xC085} {incr a} { debug write memory $a 0xEE }
	reg pc 0xC000
	after time 0.05 finish
}

proc finish {} {
	global OUT lines fails stub
	check "CPU stopped at the JR \$ of the stub" [reg pc] [expr {0xC000 + [llength $stub] - 2}]
	check "CPU reads 7FE1h, bits 0-6" [expr {[debug read memory 0xC080] & 0x7F}] 0x0E
	check "CPU writes 7FE1h and reads it back, bits 0-6" [expr {[debug read memory 0xC081] & 0x7F}] 0x1D
	# 窓の試験で RAM に書いた値
	check "CPU reads RAM at 7FE1h in RAM mode" [debug read memory 0xC082] 0xA5
	check "CPU reads 7FE1h back in compat mode, bits 0-6" [expr {[debug read memory 0xC083] & 0x7F}] 0x1D
	check "CPU reads FFh from A5h" [debug read memory 0xC084] 0xFF

	if {$fails > 0} {
		lappend lines "RESULT: FAILED $fails"
	} else {
		lappend lines "RESULT: ALL PASS"
	}
	set f [open "$OUT/pcm-mmio.txt" w]
	foreach l $lines { puts $f $l }
	close $f
	exit
}

# 起動直後はまだリセットが走りきっていないので、少し進めてから測る。CPU は DI; JR $ で回しておく（C-BIOS の
# 割り込みがスロットを切り替えている間に書かないため。HALT で止めると、後で PC を書いても走り出さない）
after time 2 {
	debug write memory 0xE000 0xF3
	debug write memory 0xE001 0x18
	debug write memory 0xE002 0xFE
	reg PC 0xE000
	after time 0.01 {
		registers
		comparator
		windows
		count_start
	}
}
