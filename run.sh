#!/usr/bin/env bash

# Leaf_dataset, the images of the Leaffliction project (leaves.zip, from the subject).
#
# This is the main. The work is in the modules of sources/sh/, which only define functions (they are loaded here, in this order):
#
#   sources/sh/log.sh      the messages, and the errors that stop everything
#   sources/sh/archive.sh  finds the archive in sources/, joins its parts, checks its names and unpacks it to read from
#   sources/sh/dataset.sh  checks that the dataset is all here, and extracts from the archive what is missing
#   sources/sh/destroy.sh  removes the dataset again, so that only what git keeps is left
#
# git keeps this script, the modules and the archive (sources/leaves.zip, cut in sources/leaves.zip.part-NN because GitHub refuses a file of
# more than 100 MB, and its sha256 in sources/leaves.zip.sha256), and none of the images. They are extracted from the archive into
# leaves/, which takes the place of the top folder of the zip: images/Apple_rust/image (1).JPG is leaves/Apple_rust/image (1).JPG
# here. A file that is already here is never overwritten, and one that was changed is never removed.
#
#   ./run.sh              extract what is missing (nothing when the dataset is all here)
#   ./run.sh --quiet      the same, saying nothing when nothing is missing (for a Makefile or the tests of a project that uses this one)
#   ./run.sh --destroy    remove the dataset: every image that is still the archive's own
#   ./run.sh --purge      remove leaves/ whole, what was added to the dataset too (for make fclean: it all comes back)
#   ./run.sh --learnings [DIR]
#                         unzip the learnings of Leaffliction (sources/leaffliction-leaves.zip.part-*, checked against
#                         sources/leaffliction-leaves.zip.sha1) in DIR, the root of the project (.. by default): see sources/sh/learnings.sh

[ -n "${BASH_VERSION:-}" ] || exec bash "$0" "$@"	# started with "sh run.sh": this file needs bash

DATASET=leaves						# the folder of this one the dataset is extracted in (one folder per class in it)

CALLER=$PWD						# where the script was started from: a relative DIR of --learnings is taken from there
ROOT=$(cd -- "$(dirname -- "$0")" && pwd) || exit 1
cd -- "$ROOT" || exit 1					# the dataset is extracted in the folder of this script, wherever it is started from

for module in log archive dataset destroy learnings; do
	[ -f "$ROOT/sources/sh/$module.sh" ] || { echo "Leaf_dataset: sources/sh/$module.sh is missing" >&2; exit 1; }
	. "$ROOT/sources/sh/$module.sh"
done

main()
{
	local mode=extract usage="usage: ./run.sh [--quiet | --destroy | --purge | --learnings [DIR]]"

	case ${1:-} in
		'') ;;
		--quiet) QUIET=1 ;;
		--destroy) mode=destroy ;;
		--purge) mode=purge ;;
		--learnings) mode=learnings ;;
		*) log_fail "$usage" ;;
	esac
	if [ "$mode" = learnings ]; then
		[ $# -le 2 ] || log_fail "$usage"
	else
		[ $# -le 1 ] || log_fail "$usage"
	fi
	if [ "$mode" = purge ]; then					# (no archive to read: unzip is not needed)
		destroy_all
		return
	fi
	command -v unzip >/dev/null 2>&1 || log_fail "unzip is needed to read the archive"
	trap archive_forget EXIT				# the temporary folder never outlives the script
	case $mode in
		extract)
			dataset_ensure
			;;
		learnings)
			learnings_extract "${2:-}"
			;;
		destroy)
			archive_find
			[ -n "$ARCHIVE" ] || log_fail "no archive in sources/ (sources/leaves.zip.part-* or sources/leaves.zip) to tell what the dataset is made of"
			archive_list
			destroy_dataset
			[ "$REMOVED" -gt 0 ] || [ "${#KEPT[@]}" -gt 0 ] || log_say "no file of the dataset is here."
			;;
	esac
}

main "$@"
