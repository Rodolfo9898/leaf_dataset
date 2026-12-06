*This project has been created as part of the 42 curriculum by rperez-t.*

# leaf_dataset

## Description

The images of the Leaffliction project, as provided with the subject (`leaves.zip`), kept so
that they can be used as a git submodule. Nothing in the dataset was modified: its images are
byte for byte those of the archive.

Git keeps the archive and the launcher (`run.sh` and its modules), and none of the images.
`run.sh` extracts the archive in `leaves/` the first time it runs, and again
whenever an image is missing; `./run.sh --destroy` removes it again, and the folder is back to
what git keeps. A fresh clone is one `./run.sh` away from the dataset.

The dataset is 7221 leaf photos (JPG, 256×256) in 8 classes, one folder of `leaves/` per class: the name of
the folder is the label.

| Folder | Images |
|---|---|
| `Apple_Black_rot/` | 620 |
| `Apple_healthy/` | 1640 |
| `Apple_rust/` | 275 |
| `Apple_scab/` | 629 |
| `Grape_Black_rot/` | 1178 |
| `Grape_Esca/` | 1382 |
| `Grape_healthy/` | 422 |
| `Grape_spot/` | 1075 |

The zip has one more folder above these, `images/`. `run.sh` puts `leaves/` in its place, and
nothing more: `images/Apple_rust/image (1).JPG` in the zip is `leaves/Apple_rust/image (1).JPG`
here, and `leaves/` is the dataset that the programs of Leaffliction are given
(`python3 Distribution.py data/leaves`).

What git keeps:

| File | What it is |
|---|---|
| `sources/leaves.zip.part-00` ... `part-02` | The archive of the subject, untouched, cut in parts of 45 MB: GitHub refuses a file of more than 100 MB, and the zip is 119 MB. `cat sources/leaves.zip.part-* > leaves.zip` gives it back |
| `sources/leaves.zip.sha256` | The sha256 of the whole zip, so that parts that do not join back into it are noticed |
| `sources/leaffliction-leaves.zip.part-aa`, `-ab`, ... | The learnings of Leaffliction: the zip its `train.py` returned (the dataset with its augmented images, the model, its classes and its validation set), cut in parts of 45 MB. Made by `make learnings-pack` in the project, committed once, never rebuilt |
| `sources/leaffliction-leaves.zip.sha1` | The sha1 of that whole zip, as `sha1sum` prints it: the second line of the project's `signature.txt` |
| `run.sh` | The main: loads the modules, makes sure the dataset is all in `leaves/` (extracting what is missing), or removes it |
| `sources/sh/log.sh` | The messages, and the errors that stop everything |
| `sources/sh/archive.sh` | Finds the archive in `sources/`, joins its parts and checks them, reads and checks its list of files, says where each one goes, and unpacks it to read from |
| `sources/sh/dataset.sh` | Checks that the dataset is all in `leaves/`, and extracts from the archive what is missing |
| `sources/sh/destroy.sh` | The opposite: removes `leaves/`, so that only what git keeps is left |
| `sources/sh/learnings.sh` | Joins the parts of the learnings, checks them against their sha1, and unzips them at the root of the project (`--learnings`) |
| `.gitignore` | Ignores everything at the root but `run.sh`, `sources/` and the README, so the images (and what a program writes next to them) are never committed |
| `README.md` | This file |

What `run.sh` extracts (and git ignores): `leaves/`, with the eight class folders of the table
above.

## Instructions

### Requirements

- `bash`, `unzip`, and the usual `cat`, `cmp`, `cp`, `mktemp`.
- `sha256sum` (Linux) or `shasum` (macOS) to check the joined zip, and `sha1sum` or `shasum`
  to check the learnings. Without them, the checks are skipped.
- About 240 MB free: 120 MB for the images, and as much for a while in a temporary folder.

### Running

```sh
./run.sh
```

It works in the folder it is in, so it can be started from anywhere (`./data/run.sh` from the
Leaffliction repository). In order:

1. It finds the archive in `sources/`: the parts, `sources/leaves.zip.part-*` (joined in their order
   in a temporary folder), or a whole `sources/leaves.zip`, but not both. When
   `sources/leaves.zip.sha256` is there, a joined zip that is not the one it names stops
   everything.
2. It reads the list of files of the zip, and looks for each of them in `leaves/`, which takes
   the place of the zip's top folder: `images/Apple_rust/image (1).JPG` is
   `leaves/Apple_rust/image (1).JPG`.
3. If they are all there, nothing is extracted: `Leaf_dataset: the dataset is all here (7221
   files).` If not, it says so, unpacks the zip in the temporary folder and copies from it the
   files that are missing: `Leaf_dataset: extracting the dataset (7221 files) from ...` for a
   fresh clone, `Leaf_dataset: 2 of the 7221 files of the dataset are missing, restoring them
   from ...` for a dataset that lost a few. A file that is already there is never
   overwritten. It ends with the count of each class.

The temporary folder is removed when the script ends, however it ends. The first run takes
about twenty seconds.

`./run.sh --quiet` does the same, but says nothing when the dataset is already all there: it is
for a Makefile or the tests of a project that uses this repository as a submodule.

`./run.sh --destroy` removes the dataset: every image that is still the archive's own
(compared byte for byte), then the folders that leaves empty, `leaves/` included (a `.DS_Store` of the Finder in
them does not count). It says `Leaf_dataset: removed the dataset (7221 files).`, or `no file
of the dataset is here.` when there is nothing to remove.

Nothing that somebody wrote is ever removed. An image that was changed is kept and named
(`Leaf_dataset: kept 1 file(s) of the dataset that differ from the archive ...`), and so is
everything the archive does not have: the images `Augmentation.py` writes next to the
originals, your own files. Delete them by hand to get the folder back to what git keeps, or
use `--purge`.

`./run.sh --purge` removes `leaves/` whole, with everything in it: the images of the archive,
the ones `Augmentation.py` wrote and the learnings of `--learnings`. It compares nothing and
needs no archive, so it is quick: `make fclean` in Leaffliction uses it. It says
`Leaf_dataset: removed leaves/ (N files).`, or `there is no leaves/ here.`. Everything comes back
with `./run.sh` (the dataset) and `./run.sh --learnings` (the learnings).

It stops, with a message, when there is no archive in `sources/`, when `sources/` holds both the zip
and its parts, when the parts do not join into the zip of `sources/leaves.zip.sha256`, when the
zip cannot be read, or when a file in it would leave `leaves/` (a name with `..`).

### The learnings (`--learnings`)

```sh
./run.sh --learnings [DIR]        # make learnings, from the Leaffliction repository
```

It joins `sources/leaffliction-leaves.zip.part-*` in a temporary folder, checks the zip against
`sources/leaffliction-leaves.zip.sha1` (and stops when they differ), then unzips it in `DIR`:
the root of the project, the folder above this one by default (a relative `DIR` is taken from
where the script was started). Each file of the zip is named from that root, so everything
lands where the programs look for it: `data/leaves/<class>/...` (the dataset with its augmented
images), `training-results/model-leaves.tflite` and its classes, and
`training-results/validation-leaves/` (the images the model never learnt from). Files already
there are overwritten: the learnings that were signed win. A name with `..`, or an absolute
one, stops everything before anything is extracted. It ends with
`Leaf_dataset: the learnings are in DIR: N files from leaffliction-leaves.zip (sha1 ...)`.

The parts are made once, in the project, after the training: `make learnings-pack` cuts the
zip, writes its sha1 here and signs `signature.txt`. Commit and push them in this repository,
then the new commit of the submodule in the project. Never train again on the same dataset
afterwards: a new training is a new zip, with another sha1.

### How `run.sh` is organized

`run.sh` is only the main. It moves to its own folder, loads the modules of `sources/sh/` in this
order (`log`, `archive`, `dataset`, `destroy`, `learnings`), and its `main` function does the work:
`dataset_ensure` (steps 1 to 3), `destroy_dataset` for `--destroy`, `destroy_all` for `--purge`, or `learnings_extract` for
`--learnings`. It always removes the
temporary folder when the script ends, by an `EXIT` trap, which is why Ctrl-C and the like
clean up too.

The modules only define functions, so nothing happens when one is loaded. The functions start
with the name of their module: `log_say`, `log_warn`, `log_fail`, `archive_find`,
`archive_sum`, `archive_join`, `archive_list`, `archive_path`, `archive_dir`,
`archive_unpack`, `archive_forget`, `dataset_look`, `dataset_extract`, `dataset_ensure`,
`dataset_classes`, `destroy_dataset`, `destroy_all`, `learnings_sum`, `learnings_dir`, `learnings_extract`. The few variables they share are in capitals
(`ARCHIVE`, `PARTS`, `ZIP`, `LISTING`, `REL`, `WORK`, `MISSING`, `TOTAL`, `REMOVED`, `KEPT`,
`QUIET`, `LEARNINGS`) and are listed at the top of the module that sets them. To add a module, put the file
in `sources/sh/` and its name in the `for module in ...` line of `run.sh`.

### Starting over

To get the dataset back as the archive has it (after `Augmentation.py` balanced it by deleting
images, for one), run `./run.sh` again: what is missing comes back. To get rid of what was
added, `./run.sh --purge` removes all of `leaves/` (then `./run.sh` brings the dataset back).

To use another version of the archive, put the new zip in `sources/` as `sources/leaves.zip` and remove
the parts and `sources/leaves.zip.sha256` (`.gitignore` keeps a whole zip out of git). To commit
it, cut it again:

```sh
split -b 45M -d -a 2 leaves.zip sources/leaves.zip.part-
sha256sum leaves.zip > sources/leaves.zip.sha256
```

Without `run.sh`:

```sh
cat sources/leaves.zip.part-* > /tmp/leaves.zip
unzip -q /tmp/leaves.zip -d /tmp/leaves && mv /tmp/leaves/images leaves && rm -r /tmp/leaves /tmp/leaves.zip
```

## Resources

- The Leaffliction subject, and the `leaves.zip` it links to.
- The images come from the PlantVillage dataset: Hughes and Salathé, *An open access repository
  of images on plant health to enable the development of mobile disease diagnostics*,
  [arXiv:1511.08060](https://arxiv.org/abs/1511.08060).
- [`man unzip`](https://man.archlinux.org/man/unzip.1), [`man split`](https://man.archlinux.org/man/split.1), [`man sha256sum`](https://man.archlinux.org/man/sha256sum.1), [`man cmp`](https://man.archlinux.org/man/cmp.1)
