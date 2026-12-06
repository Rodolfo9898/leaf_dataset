# shellcheck shell=bash
#
# learnings.sh - the learnings of Leaffliction: the zip its train.py returns (the dataset with its augmented images, the model, its
# classes and its validation set), frozen here so that the sha1 in the signature.txt of the project can be checked at any time. Sourced
# by run.sh (it only defines functions). Needs log.sh and archive.sh (WORK and archive_forget).
#
# git keeps it cut in parts, sources/leaffliction-leaves.zip.part-aa, -ab, ... (GitHub refuses a file of more than 100 MB), with
# its sha1 in sources/leaffliction-leaves.zip.sha1, as sha1sum prints it. The project makes them (make learnings-pack). Each file of
# the zip is named from the root of the project (data/leaves/..., training-results/...): it is unzipped there.

LEARNINGS=leaffliction-leaves.zip

# learnings_sum FILE   prints the sha1 of FILE, with sha1sum (Linux) or shasum (macOS). Prints nothing when neither is there.
learnings_sum()
{
	if command -v sha1sum >/dev/null 2>&1; then
		sha1sum -- "$1" | cut -d ' ' -f 1
	elif command -v shasum >/dev/null 2>&1; then
		shasum -a 1 -- "$1" | cut -d ' ' -f 1
	fi
}

# learnings_dir DIR   prints where to unzip: DIR (from where run.sh was started when it is relative), or the folder above this one.
learnings_dir()
{
	local dir=${1:-$ROOT/..}

	case $dir in /*) ;; *) dir=$CALLER/$dir ;; esac
	[ -d "$dir" ] || log_fail "--learnings: $1 is not a folder"
	(cd -- "$dir" && pwd)
}

# learnings_extract [DIR]   joins the parts, checks them against their sha1, and unzips them in DIR (see learnings_dir), over
# what is there: the files of the learnings are the ones that were signed. A name that would leave DIR stops everything first.
learnings_extract()
{
	local dir parts=() part zip want have names member

	dir=$(learnings_dir "${1:-}") || exit 1
	for part in sources/"$LEARNINGS".part-*; do
		[ -f "$part" ] && parts+=("$part")
	done
	[ "${#parts[@]}" -gt 0 ] || log_fail "no learnings in sources/ ($LEARNINGS.part-*): the project makes them (make learnings-pack)"
	[ -n "${WORK:-}" ] || WORK=$(mktemp -d "${TMPDIR:-/tmp}/leaf_dataset.XXXXXX") || { WORK=; log_fail "cannot make a temporary folder"; }
	zip=$WORK/$LEARNINGS
	cat -- "${parts[@]}" > "$zip" || log_fail "cannot join the parts of $LEARNINGS (${parts[*]})"
	have=$(learnings_sum "$zip")
	if [ -f "sources/$LEARNINGS.sha1" ] && [ -n "$have" ]; then
		want=$(cut -d ' ' -f 1 "sources/$LEARNINGS.sha1")
		[ "$have" = "$want" ] || log_fail "the parts of $LEARNINGS do not join into the zip of sources/$LEARNINGS.sha1 (sha1 $have, not $want)"
	fi
	names=$(unzip -Z1 "$zip") || log_fail "cannot read $LEARNINGS"
	while IFS= read -r member; do
		case /$member/ in
			//* | */../*) log_fail "$LEARNINGS holds a file that cannot be extracted in $dir ($member)" ;;
		esac
	done <<< "$names"
	unzip -qq -o "$zip" -d "$dir" || log_fail "cannot extract $LEARNINGS in $dir"
	log_say "the learnings are in $dir: $(wc -l <<< "$names" | tr -d ' ') files from $LEARNINGS (sha1 ${have:-not computed})."
}
