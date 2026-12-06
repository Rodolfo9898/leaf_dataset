# shellcheck shell=bash
#
# archive.sh - the archive of the dataset (sources/leaves.zip, kept in git as sources/leaves.zip.part-NN): which one it is, what it holds,
# where each of its files goes, and a copy of it unpacked to read from. Sourced by run.sh (it only defines functions). Needs log.sh.
# Variables it sets:
#   ARCHIVE   what the archive is in sources/: sources/leaves.zip, or the parts (sources/leaves.zip.part-*); empty when there is none
#   PARTS     the files of the archive in sources/, in order (an array): the zip alone, or its parts
#   ZIP       the whole zip, ready for unzip: sources/leaves.zip itself, or the parts joined in WORK; empty until archive_join
#   LISTING   the names of its members, one per line (images/Apple_rust/image (1).JPG); empty until archive_list has read and
#             checked them
#   REL       the place of one member here (leaves/Apple_rust/image (1).JPG), set by archive_path and archive_dir
#   WORK      the temporary folder the archive is joined and unpacked in, empty when there is none
#
# GitHub refuses a file of more than 100 MB, and the zip is 119 MB: git keeps it cut in parts of 45 MB (split -b 45M), and
# sources/leaves.zip.sha256 says what the whole zip is, so that parts that do not join back into it stop everything.

# archive_find   sets ARCHIVE and PARTS from sources/. A whole sources/leaves.zip, or its parts, are expected: both are an error.
archive_find()
{
	local part

	ARCHIVE=
	PARTS=()
	for part in sources/leaves.zip.part-*; do
		[ -f "$part" ] && PARTS+=("$part")
	done
	if [ -f sources/leaves.zip ]; then
		[ "${#PARTS[@]}" -eq 0 ] || log_fail "sources/ holds both sources/leaves.zip and its parts (sources/leaves.zip.part-*): keep one"
		PARTS=(sources/leaves.zip)
		ARCHIVE=sources/leaves.zip
	elif [ "${#PARTS[@]}" -gt 0 ]; then
		ARCHIVE="sources/leaves.zip.part-* (${#PARTS[@]} parts)"
	fi
}

# archive_sum FILE   prints the sha256 of FILE, with sha256sum (Linux) or shasum (macOS). Prints nothing when neither is there.
archive_sum()
{
	if command -v sha256sum >/dev/null 2>&1; then
		sha256sum -- "$1" | cut -d ' ' -f 1
	elif command -v shasum >/dev/null 2>&1; then
		shasum -a 256 -- "$1" | cut -d ' ' -f 1
	fi
}

# archive_join   makes WORK and sets ZIP: the parts joined in WORK, or sources/leaves.zip as it is. When sources/leaves.zip.sha256 is there
# and a sha256 can be computed, a zip that is not the one it names stops everything.
archive_join()
{
	local want have

	[ -n "${WORK:-}" ] || WORK=$(mktemp -d "${TMPDIR:-/tmp}/leaf_dataset.XXXXXX") || { WORK=; log_fail "cannot make a temporary folder"; }
	if [ "$ARCHIVE" = sources/leaves.zip ]; then
		ZIP=sources/leaves.zip
	else
		ZIP=$WORK/leaves.zip
		cat -- "${PARTS[@]}" > "$ZIP" || log_fail "cannot join the parts of the archive (${PARTS[*]})"
	fi
	[ -f sources/leaves.zip.sha256 ] || return 0
	want=$(cut -d ' ' -f 1 sources/leaves.zip.sha256)
	have=$(archive_sum "$ZIP")
	[ -n "$have" ] || return 0
	[ "$have" = "$want" ] || log_fail "$ARCHIVE is not the zip that sources/leaves.zip.sha256 names (sha256 $have, not $want)"
}

# archive_list   reads the names of the archive into LISTING. A name that would leave $DATASET/ stops everything before anything is
# extracted or removed: LISTING only has names that were checked.
archive_list()
{
	local names member

	archive_join
	names=$(unzip -Z1 "$ZIP") || log_fail "cannot read $ARCHIVE"
	LISTING=
	while IFS= read -r member; do
		archive_path "$member" || :
	done <<< "$names"
	LISTING=$names
}

# archive_path MEMBER   sets REL to the place of a file of the archive here: $DATASET/ takes the place of the top folder of the zip,
# so images/Apple_rust/image (1).JPG goes to leaves/Apple_rust/image (1).JPG. Returns 1 for what is not a file of the dataset: a
# folder, the top folder, and a file outside of it. A name that is not allowed stops everything.
archive_path()
{
	REL=${1#./}
	case $REL in */*) REL=${REL#*/} ;; *) return 1 ;; esac
	case /$REL/ in
		*/../*) log_fail "$ARCHIVE holds a file that cannot be extracted here ($1): it leaves $DATASET/" ;;
	esac
	case $REL in '' | */) return 1 ;; esac
	REL=$DATASET/$REL
}

# archive_dir MEMBER   sets REL to the place of a folder of the archive here: images/Apple_rust/ goes to leaves/Apple_rust.
# Returns 1 for the rest (the top folder too: it is $DATASET itself).
archive_dir()
{
	archive_path "$1" && return 1
	case ${1#./} in */) ;; *) return 1 ;; esac
	REL=${1#./}
	REL=${REL#*/}
	REL=${REL%/}
	[ -n "$REL" ] && REL=$DATASET/$REL
}

# archive_unpack   unpacks the archive in WORK/unpacked, and makes it readable whatever the modes it holds. When it cannot, it says
# why, leaves nothing behind and returns 1.
archive_unpack()
{
	if ! unzip -qq -o "$ZIP" -d "$WORK/unpacked"; then
		log_warn "cannot extract $ARCHIVE"
		archive_forget
		return 1
	fi
	chmod -R u+rwX "$WORK/unpacked"
}

# archive_forget   removes WORK (run.sh does it when it ends, whatever way it ends).
archive_forget()
{
	[ -z "${WORK:-}" ] || rm -rf "$WORK"
	WORK=
	ZIP=
}
