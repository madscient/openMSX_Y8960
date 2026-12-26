#!/bin/sh
# push する前の点検。fork に push したオブジェクトは親リポジトリから
# SHA で辿れて後から消せないので、出す前に見る。
#
#   sh doc/fork/tools/check-before-push.sh
#
# 終了コード 0 なら push してよい。
#
# 探す語をこのファイルに書かないこと。ユーザー名・マシン名・ROM の置き場所は
# まさに漏らしたくないものであり、検査器に平文で書けば検査器が漏洩源になる。
# 実行時に環境とジャンクションのリンク先から組み立てる。非公開リポジトリの名前も
# 同じで、GitHub から取る。
# 副産物として、どのマシンでも書き換えずに効く。

set -u
fail=0
range="origin/main..HEAD"
paths="CLAUDE.md README doc src share build"

# フォークが自分で書いたもの。全文を見てよい。
ownpaths="CLAUDE.md doc/fork"

# upstream から来たコミットは点検の対象から外す。upstream に載せ替えた後は
# origin/main が載せ替える前の main なので、$range に upstream のコミットが
# 何百と入る。upstream の doc/manual には説明のためのホームディレクトリ例があり、
# そのままでは 3-2 がこちらの書いていない行で止まる。
if git rev-parse -q --verify upstream/master >/dev/null; then
	notup="--not upstream/master"
else
	notup=""
fi

# push するフォークのコミットが足した行を "ファイル: 内容" で出す。
#
# 作業ツリー全体を見ると upstream のファイルまで対象に入る。そこには
# 導出した語にたまたま部分一致する英文があり、こちらが書いていない行で
# 止まる。フォークのコミットに絞れば、当たった行は必ず自分が足した行になる。
# 範囲の両端の差分ではなくコミットごとの差分を見るのは、途中のコミットで
# 足して後で消した行も push するオブジェクトに入るため。
added_lines() {
	git log -p -U0 --format= $range $notup -- $paths | awk '
		/^\+\+\+ /{ f = substr($0, 7); next }
		/^\+/{ print f ": " substr($0, 2) }
	'
}

# 追加行の照合を grep ではなく awk で行う。Git for Windows の grep は
# -i と -F を併用すると UTF-8 の入力で異常終了する（-F 単独なら通る）。
# git grep は自前実装なので影響を受けない。
# 語は小文字で渡すこと。突き合わせは tolower() で行う。
match_terms() {
	awk -v terms="$1" '
		BEGIN { n = split(terms, t, " ") }
		{
			low = tolower($0)
			for (i = 1; i <= n; i++) if (index(low, t[i])) { print; next }
		}
	'
}

echo "== 1. 著者とコミッタ =="
ids=$(git log --format='%an <%ae>%n%cn <%ce>' $range $notup | sort -u)
if [ -z "$ids" ]; then
	echo "  push するコミットが無い"
else
	echo "$ids" | sed 's/^/  /'
fi

echo "== 2. コミットメッセージの trailer =="
if git log --format='%b' $range $notup | grep -i "example.invalid"; then
	echo "  NG: 不正な trailer"
	fail=1
else
	echo "  OK"
fi

echo "== 3-1. ローカル固有の文字列（環境から導出、固定文字列で照合）=="
fixed=""
terms=""
add_fixed() {
	# 短すぎる語は一般語に当たるので採らない
	[ ${#1} -ge 5 ] || return 0
	fixed="$fixed -e $1"
	terms="$terms $(printf '%s' "$1" | tr 'A-Z' 'a-z')"
}
add_fixed "${USERNAME:-}"
add_fixed "${USER:-}"
add_fixed "${COMPUTERNAME:-}"

# ROM の置き場所はジャンクションのリンク先から取る。区切りは両方の形で見る。
# リンクは名前を決め打ちにせず systemroms 直下を全部見る。ROM 置き場は
# 複数あることがあり、名前を 1 つに固定すると足したリンクを見落とす。
for romlink in derived/openmsx-user/systemroms/*; do
	[ -e "$romlink" ] || continue
	romdir=$(python -c "import os,sys;print(os.path.realpath(sys.argv[1]))" "$romlink" 2>/dev/null)
	[ -n "${romdir:-}" ] || continue
	add_fixed "$romdir"
	add_fixed "$(printf '%s' "$romdir" | tr '\\' '/')"
done

if [ -z "$fixed" ]; then
	echo "  導出できた語が無い（環境変数もジャンクションも見つからない）"
else
	hits=$(
		{
			added_lines | match_terms "$terms"
			git grep -I -n -i -F $fixed -- $ownpaths 2>/dev/null
		} 2>/dev/null
	)
	if [ -n "$hits" ]; then
		printf '%s\n' "$hits" | sed 's/^/  /'
		echo "  NG: ローカル固有の文字列が混ざっている"
		fail=1
	else
		echo "  OK"
	fi
fi

echo "== 3-2. ホームディレクトリの絶対パス（一般形）=="
# 3-1 は今のマシンの語しか知らないので、別マシンで書かれたものは捕まらない。
# 誰の名前も要らない形で網を張っておく。
#
# Program Files のような標準の導入先は個人情報を含まないので対象にしない。
# 対象はこのフォークが書いた場所だけ。upstream の doc/manual には
# 説明のためのホームディレクトリ例があり、それは事故ではない。
#
# 説明文に例示パスを書かないこと。検査器が自分に当たる。
homehits=$(
	{
		added_lines | awk 'tolower($0) ~ /:[\/\\]users[\/\\]/'
		git grep -I -n -i -e ":[/\]Users[/\]" -- $ownpaths 2>/dev/null
	} 2>/dev/null
)
if [ -n "$homehits" ]; then
	printf '%s\n' "$homehits" | sed 's/^/  /'
	echo "  NG: ホームディレクトリの絶対パスが混ざっている"
	fail=1
else
	echo "  OK"
fi

echo "== 3-3. 非公開リポジトリの名前 =="
# 一覧を取れないときと 1 件も返らないときは NG にする。権限の足りないトークンや
# 別のアカウントの gh は、非公開の分を黙って落とす。0 件を OK にすると素通しになる。
#
# origin/main に既に在る名前は、今から止めても取り消せないので知らせるだけにする。
# 公開してよいと決まった名前を初めて書くときは、PUBLIC_OK="名前" を付けて走らせる。
# 許した名前をこのファイルに書くと、このファイルが非公開の名前の一覧になる。
#
# コミットメッセージも push するオブジェクトなので対象に入れる。
owner=$(git remote get-url origin 2>/dev/null | sed -n 's#.*github\.com[:/]\([^/]*\)/.*#\1#p')
privnames=""
if [ -n "$owner" ]; then
	privnames=$(gh repo list "$owner" --visibility private --limit 1000 \
		--json name --jq '.[].name' 2>/dev/null | tr -d '\r')
fi
if [ -z "$privnames" ]; then
	echo "  NG: 非公開リポジトリの一覧を取れない（gh が無い、ログインしていない、または非公開を読めない）"
	fail=1
else
	outgoing=$(
		(paths=.; added_lines)
		git log --format=%B $range $notup | sed 's/^/コミットメッセージ: /'
	)
	allowed=" $(printf '%s' "${PUBLIC_OK:-}" | tr 'A-Z' 'a-z') "
	privbad=0
	for name in $privnames; do
		low=$(printf '%s' "$name" | tr 'A-Z' 'a-z')
		hits=$(printf '%s\n' "$outgoing" | match_terms "$low")
		[ -n "$hits" ] || continue
		case "$allowed" in *" $low "*)
			echo "  許可: $name（PUBLIC_OK）"
			continue ;;
		esac
		if git grep -q -I -i -F -e "$name" origin/main; then
			echo "  注意: $name は非公開だが、origin/main に既に在る"
			continue
		fi
		printf '%s\n' "$hits" | sed 's/^/  /'
		echo "  NG: 非公開リポジトリの名前 $name が混ざっている"
		privbad=1
	done
	if [ $privbad -eq 0 ]; then
		echo "  OK ($(printf '%s\n' "$privnames" | wc -l | tr -d ' ') 件と照合)"
	else
		fail=1
	fi
fi

echo "== 4. 作業ツリー =="
if [ -n "$(git status --porcelain)" ]; then
	git status --short | sed 's/^/  /'
	echo "  NG: 未コミットの変更がある"
	fail=1
else
	echo "  OK"
fi

echo "== 5. 上流のファイルへの変更 =="
# 上流を変えるのは、下流の都合ではなく openMSX の拡張点がその形をしている
# ときだけにする。増えたことに push の前に気づくための網であって、
# 一覧そのものは doc/fork/upstream-touched.txt にある。
#
# 比べる相手は upstream/master の先端ではなく、フォークが載っている基点。
# 先端と比べると、基点より後に upstream 自身が変えたファイルまで数えてしまい、
# upstream を fetch しただけで結果が変わる。
#
# 突き合わせは awk で行う。プロセス置換や comm を使うと sh の実装に依存する。
if git rev-parse --verify -q upstream/master >/dev/null; then
	base=$(git merge-base HEAD upstream/master)
	# 上流を取り込んだマージの第 2 親が upstream/master から辿れなければ、手元の
	# upstream/master は取り込んだ上流より古く、基点も古い。上流自身が変えた
	# ファイルを数えて NG になる。別のマシンで上流を取り込んだ後に起きる。
	# フォークの中の枝のマージにも当たるので、NG にはせず知らせるだけにする。
	# 古い基点は余分に数える向きにしか狂わないので、OK を見逃すことはない。
	unreached=$(git rev-list --merges --parents "$base..HEAD" | while read -r m p1 p2 rest; do
		git merge-base --is-ancestor "$p2" upstream/master || echo "$m"
	done)
	if [ -n "$unreached" ]; then
		echo "  注意: upstream/master から辿れない第 2 親を持つマージが $(echo "$unreached" | wc -l | tr -d ' ') 件ある（$(echo "$unreached" | head -1 | cut -c1-9) など）"
		echo "        上流を取り込んだマージなら、手元の upstream/master が古い。git fetch upstream master の後に点検し直す"
	fi
	expected=$(sed 's/#.*//' doc/fork/upstream-touched.txt | awk 'NF {print $1}' | sort)
	actual=$(git diff --name-status "$base" | awk '$1 == "M" {print $2}' | sort)
	if [ "$expected" = "$actual" ]; then
		echo "  OK ($(printf '%s
' "$actual" | awk 'NF' | wc -l | tr -d ' ') 件)"
	else
		{
			printf '%s
' "$expected" | awk 'NF {print "e " $0}'
			printf '%s
' "$actual"   | awk 'NF {print "a " $0}'
		} | awk '{ seen[$2] = seen[$2] $1 }
		    END {
		        for (f in seen) {
		            if (seen[f] == "a") print "    + " f "  一覧に無いのに変更されている"
		            if (seen[f] == "e") print "    - " f "  一覧に在るのに変更されていない"
		        }
		    }' | sort
		echo "  NG: doc/fork/upstream-touched.txt と食い違う"
		fail=1
	fi
else
	echo "  飛ばす（upstream/master が無い。git fetch upstream master で取れる）"
fi

echo "== 6. 文書の整合 =="
if python doc/fork/tools/check-docs.py; then
	:
else
	fail=1
fi

echo "== 7. annotated タグ =="
# push とは関係が無いが、リリースの手順はビルドの前にこの点検を通るのでここで見る。
# exe の版表示は git describe から作られ、ビルドした後では直せない。
# annotated タグが見えると <版>-unknown の形でなくなり、フォークのタグなら
# build/version.py が例外で止まる。
if desc=$(git describe 2>/dev/null); then
	echo "  NG: git describe が $desc を返す（annotated タグがローカルに在る）"
	fail=1
else
	echo "  OK"
fi

echo
if [ $fail -eq 0 ]; then
	echo "OK: push してよい"
else
	echo "NG: 上を直してから push する"
fi
exit $fail
