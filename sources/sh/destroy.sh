# shellcheck shell=bash
#
# destroy.sh - the opposite of dataset.sh: takes the dataset ($DATASET/) out of this folder, so that only what git keeps is left (run.sh, sources/,
# the README). Sourced by run.sh (it only defines functions). Needs log.sh and archive.sh, and the archive read (archive_find,
# archive_list), except destroy_all, which takes all of $DATASET/ and needs only log.sh. Variables it sets:
#   REMOVED   how many files it removed
#   KEPT      the files of the dataset it did not remove (an array)

# destroy_dataset   removes every file of the dataset that is here and is still the archive's own (compared byte for byte), then the
# folders that leaves empty, $DATASET/ included (the .DS_Store files the Finder drops in them go too). It keeps, and names, a file that was changed or that
# cannot be removed, and everything the archive does not have (the images Augmentation.py writes, for one): it never deletes what
# somebody wrote. Without a read archive nothing says what is the dataset's, and nothing is removed.
destroy_dataset()
{
	local member dir dirs folders

	REMOVED=0
	KEPT=()
	[ -n "${LISTING:-}" ] || return 0
	trap '' INT TERM HUP						# (cleaning is not stopped half way)
	[ -n "${ZIP:-}" ] || archive_join
	archive_unpack || { log_warn "the dataset is left here: it cannot be compared with the archive"; return 0; }
	dirs=("$DATASET")						# (its class folders sort after it: they are removed first)
	while IFS= read -r member; do
		if archive_dir "$member"; then
			dirs+=("$REL")
		elif archive_path "$member"; then
			case $REL in */*) dirs+=("${REL%/*}") ;; esac	# (a zip does not always list its folders)
			[ -e "$REL" ] || [ -L "$REL" ] || continue
			if [ -f "$REL" ] && [ ! -L "$REL" ] && cmp -s -- "$WORK/unpacked/${member#./}" "$REL" && rm -f -- "$REL"; then
				REMOVED=$((REMOVED + 1))
			else
				KEPT+=("$REL")
			fi
		fi
	done <<< "$LISTING"
	archive_forget
	folders=$(printf '%s\n' "${dirs[@]}" | sort -ru)		# (the deepest first)
	while IFS= read -r dir; do
		[ -n "$dir" ] && [ -d "$dir" ] && [ ! -L "$dir" ] || continue
		rm -f -- "$dir/.DS_Store"
		rmdir -- "$dir" 2>/dev/null || :
	done <<< "$folders"
	[ "$REMOVED" -eq 0 ] || log_say "removed the dataset ($REMOVED files)."
	[ "${#KEPT[@]}" -eq 0 ] || log_say "kept ${#KEPT[@]} file(s) of the dataset that differ from the archive or cannot be removed: ${KEPT[*]}"
	return 0
}

# destroy_all   removes $DATASET/ whole, with everything in it: the images of the archive and what was added to them (the images
# Augmentation.py writes, the learnings of --learnings). Unlike destroy_dataset it compares nothing and needs no archive: what it removes
# comes back with ./run.sh (the dataset) and ./run.sh --learnings (the learnings). A link in place of $DATASET/ is left alone.
destroy_all()
{
	REMOVED=0
	if [ -L "$DATASET" ]; then
		log_fail "$DATASET is a link: it is not removed (remove it by hand)"
	elif [ ! -d "$DATASET" ]; then
		log_say "there is no $DATASET/ here."
		return 0
	fi
	trap '' INT TERM HUP						# (cleaning is not stopped half way)
	REMOVED=$(find "$DATASET" -type f | wc -l | tr -d ' ')
	rm -rf -- "$DATASET" || log_fail "could not remove all of $DATASET/"
	log_say "removed $DATASET/ ($REMOVED files)."
}
