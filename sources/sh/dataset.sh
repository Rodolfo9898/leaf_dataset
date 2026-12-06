# shellcheck shell=bash
#
# dataset.sh - the dataset itself: is it all here, and if not, get what is missing from the archive.
# Sourced by run.sh (it only defines functions). Needs log.sh and archive.sh. Variables it sets:
#   MISSING   the files of the dataset that are not here (an array)
#   TOTAL     how many files the dataset has

# dataset_look   sets MISSING and TOTAL, from the listing of the archive.
dataset_look()
{
	local member

	MISSING=()
	TOTAL=0
	while IFS= read -r member; do
		archive_path "$member" || continue
		TOTAL=$((TOTAL + 1))
		[ -e "$REL" ] || [ -L "$REL" ] || MISSING+=("$REL")
	done <<< "$LISTING"
}

# dataset_extract   unpacks the archive in a temporary folder and copies from it the files that are not here, in $DATASET/ instead of
# the top folder of the zip (images/). A file that is already here is left as it is.
dataset_extract()
{
	local member from dir made=

	[ -n "${ZIP:-}" ] || archive_join
	archive_unpack || exit 1
	while IFS= read -r member; do
		archive_path "$member" || continue
		if [ -e "$REL" ] || [ -L "$REL" ]; then
			continue
		fi
		from=$WORK/unpacked/${member#./}
		if [ ! -f "$from" ] || [ -L "$from" ]; then
			log_fail "$member is not a plain file in $ARCHIVE"
		fi
		dir=.
		case $REL in */*) dir=${REL%/*} ;; esac
		if [ "$dir" != "$made" ]; then				# (one mkdir per folder, not one per image)
			mkdir -p -- "$dir" || log_fail "cannot make $dir"
			made=$dir
		fi
		cp -p -- "$from" "$REL" || log_fail "cannot write $REL"
	done <<< "$LISTING"
	archive_forget
}

# dataset_ensure   the whole of it: returns when the dataset is all here (extracting what was missing), stops the script when it cannot
# be. QUIET set says nothing when nothing was missing.
dataset_ensure()
{
	archive_find
	[ -n "$ARCHIVE" ] || log_fail "there is no archive to extract the dataset from (sources/leaves.zip.part-* or sources/leaves.zip)"
	archive_list
	dataset_look
	[ "$TOTAL" -gt 0 ] || log_fail "there is no image in $ARCHIVE"
	if [ "${#MISSING[@]}" -eq 0 ]; then
		[ -n "${QUIET:-}" ] || log_say "the dataset is all here ($TOTAL files)."
		return 0
	fi
	if [ "${#MISSING[@]}" -eq "$TOTAL" ]; then
		log_say "extracting the dataset ($TOTAL files) from $ARCHIVE."
	else
		log_say "${#MISSING[@]} of the $TOTAL files of the dataset are missing, restoring them from $ARCHIVE."
	fi
	dataset_extract
	dataset_look
	[ "${#MISSING[@]}" -eq 0 ] || log_fail "still missing after extracting $ARCHIVE: ${MISSING[*]}"
	log_say "done: $TOTAL files in $DATASET/: $(dataset_classes)."
}

# dataset_classes   prints the folders of $DATASET/ (one per class), with the number of files of the archive in each.
dataset_classes()
{
	local member

	while IFS= read -r member; do
		archive_path "$member" || continue
		REL=${REL#"$DATASET"/}
		case $REL in */*) echo "${REL%%/*}" ;; *) echo . ;; esac
	done <<< "$LISTING" | sort | uniq -c | awk '{ n = $1; $1 = ""; sub(/^ /, ""); printf "%s%s/ (%d)", (NR > 1 ? ", " : ""), $0, n }'
}
