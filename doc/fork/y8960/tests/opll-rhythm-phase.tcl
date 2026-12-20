# OPLL の楽音とリズム音を逆相で混ぜることの回帰テスト。
#
#   openmsx -machine C-BIOS_MSX2+ -ext HRA_Y8960 -script opll-rhythm-phase.tcl
#
# 出力先は環境変数 Y8960_TEST_OUT のディレクトリ（未設定ならカレント）。
# 判定は check-opll-rhythm-phase.py が行う。
#
# 1 つの音だけを鳴らし、その音のチャンネルの録音（Y8960 OPLL_ch<n>_record。カートリッジの
# 定位の係数を掛ける前）と最終ミックス（record -audioonly）を同時に録る:
#   mel    ch7 の楽音（チャンネルの録音は ch7）
#   bd     リズムの BD（ch12）
#   hh     リズムの HH（ch10）
# 楽音は最終ミックスとチャンネルの録音が同じ向き、リズム音は逆向きになる。
# OPLL へはメモリマップド I/O の 7FF4h/7FF5h から書く（C-BIOS_MSX2+ の 7Ch/7Dh には本体の
# MSX-MUSIC がいる）。書き込みは 0.5ms ごとに 1 つ。

# 人間の並行作業とキー入力が衝突しないよう、ウィンドウを出さずに走らせる。
# この 2 行は必ず先頭に置くこと（設定が効く前にウィンドウが作られてしまう）。
set renderer none
set sound_driver null

# Y8960 は起動時にミュートされている。turboR PCM の制御（A5h）の b1 で解く
after time 1 { debug write ioports 0xA5 0x02 }

set OUT [expr {[info exists ::env(Y8960_TEST_OUT)] ? $::env(Y8960_TEST_OUT) : "."}]

proc mem_write {offset val} {
	for {set ps 0} {$ps < 4} {incr ps} {
		for {set ss 0} {$ss < 4} {incr ss} {
			debug write "slotted memory" [expr {($ps<<18)|($ss<<16)|$offset}] $val
		}
	}
}

set queue {}
proc q {args} { lappend ::queue $args }
proc run_queue {then} {
	if {[llength $::queue] == 0} { eval $then ; return }
	set item [lindex $::queue 0]
	set ::queue [lrange $::queue 1 end]
	eval $item
	after time 0.0005 [list run_queue $then]
}
proc r {reg val} {
	q mem_write 0x7FF4 $reg
	q mem_write 0x7FF5 $val
}

# 録り始めてから 'key' の書き込みを流し、0.2 秒録る
proc capture {name ch key} {
	record start -audioonly "$::OUT/$name.wav"
	set "::Y8960 OPLL_ch${ch}_record" "$::OUT/${name}_ch.wav"
	set ::cap_ch $ch
	foreach {reg val} $key { r $reg $val }
	run_queue {after time 0.2 cap_stop}
}
proc cap_stop {} {
	record stop
	set "::Y8960 OPLL_ch${::cap_ch}_record" ""
	after time 0.05 next_step
}

set steps {}
proc step {args} { lappend ::steps $args }
proc next_step {} {
	if {[llength $::steps] == 0} { exit }
	set s [lindex $::steps 0]
	set ::steps [lrange $::steps 1 end]
	eval $s
}
proc then_wait {secs} { run_queue [list after time $secs next_step] }

# ch7 の楽音: 音色 1、音量最大
step r 0x36 0x10 ; step r 0x16 0xAC ; step then_wait 0.01
step capture mel 7 {0x26 0x14}
step r 0x26 0x04 ; step then_wait 0.5
# リズム: ch7-9 の F-Num とブロック、音量、リズムモード
step r 0x16 0x20 ; step r 0x26 0x05
step r 0x17 0x50 ; step r 0x27 0x05
step r 0x18 0xC0 ; step r 0x28 0x01
step r 0x36 0x04 ; step r 0x37 0x44 ; step r 0x38 0x44
step r 0x0E 0x20 ; step then_wait 1.5
step capture bd 12 {0x0E 0x30}
step r 0x0E 0x20 ; step then_wait 0.5
step capture hh 10 {0x0E 0x21}
step r 0x0E 0x20 ; step then_wait 0.1

# 'r' は待ち行列に積むだけなので、続けて次を呼ぶ
proc wrap {} {
	set out {}
	foreach s $::steps {
		if {[lindex $s 0] eq "r"} {
			lappend out [concat $s {; next_step}]
		} else {
			lappend out $s
		}
	}
	set ::steps $out
}
wrap

after time 2 next_step
