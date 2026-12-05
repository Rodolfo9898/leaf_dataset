*This project has been created as part of the 42 curriculum by rperez-t.*

# leaf_dataset

## Description

The images of the Leaffliction project, as provided with the subject (`leaves.zip`), kept so
that they can be used as a git submodule. Nothing in the dataset was modified: its images are
byte for byte those of the archive.

Git keeps the archive and the launcher (`run.sh` and its modules), and none of the images.
`run.sh` extracts the archive at the root of the repository the first time it runs, and again
whenever an image is missing; `./run.sh --destroy` removes it again, and the folder is back to
what git keeps. A fresh clone is one `./run.sh` away from the dataset.

The dataset is 7221 leaf photos (JPG, 256×256) in 8 classes, one folder per class: the name of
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

The zip has one more folder above these, `images/`. `run.sh` leaves it out: the class folders
are extracted straight at the root, so `images/Apple_rust/image (1).JPG` in the zip is
`Apple_rust/image (1).JPG` here, and the folder of the repository is the dataset that the
programs of Leaffliction are given (`python3 Distribution.py data`).

What git keeps:

| File | What it is |
|---|---|
| `src/leaves.zip.part-00` ... `part-02` | The archive of the subject, untouched, cut in parts of 45 MB: GitHub refuses a file of more than 100 MB, and the zip is 119 MB. `cat src/leaves.zip.part-* > leaves.zip` gives it back |
| `src/leaves.zip.sha256` | The sha256 of the whole zip, so that parts that do not join back into it are noticed |
| `run.sh` | The main: loads the modules, makes sure the dataset is all at the root (extracting what is missing), or removes it |
| `src/sh/log.sh` | The messages, and the errors that stop everything |
| `src/sh/archive.sh` | Finds the archive in `src/`, joins its parts and checks them, reads and checks its list of files, says where each one goes, and unpacks it to read from |
| `src/sh/dataset.sh` | Checks that the dataset is all at the root, and extracts from the archive what is missing |
| `src/sh/destroy.sh` | The opposite: removes the dataset from the root, so that only what git keeps is left |
| `.gitignore` | Ignores everything at the root but `run.sh`, `src/` and the README, so the images (and what a program writes next to them) are never committed |
| `README.md` | This file |

What `run.sh` extracts at the root (and git ignores): the eight class folders of the table
above.

## Instructions

### Requirements

- `bash`, `unzip`, and the usual `cat`, `cmp`, `cp`, `mktemp`.
- `sha256sum` (Linux) or `shasum` (macOS) to check the joined zip. Without either, the check is
  skipped.
- About 240 MB free: 120 MB for the images, and as much for a while in a temporary folder.

### Running

```sh
./run.sh
```

It works in the folder it is in, so it can be started from anywhere (`./data/run.sh` from the
Leaffliction repository). In order:

1. It finds the archive in `src/`: the parts, `src/leaves.zip.part-*` (joined in their order
   in a temporary folder), or a whole `src/leaves.zip`, but not both. When
   `src/leaves.zip.sha256` is there, a joined zip that is not the one it names stops
   everything.
2. It reads the list of files of the zip, and looks for each of them at the root, without the
   zip's top folder: `images/Apple_rust/image (1).JPG` is `Apple_rust/image (1).JPG`.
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
(compared byte for byte), then the folders that leaves empty (a `.DS_Store` of the Finder in
them does not count). It says `Leaf_dataset: removed the dataset (7221 files).`, or `no file
of the dataset is here.` when there is nothing to remove.

Nothing that somebody wrote is ever removed. An image that was changed is kept and named
(`Leaf_dataset: kept 1 file(s) of the dataset that differ from the archive ...`), and so is
everything the archive does not have: the images `Augmentation.py` writes next to the
originals, your own files. Delete them by hand to get the folder back to what git keeps.

It stops, with a message, when there is no archive in `src/`, when `src/` holds both the zip
and its parts, when the parts do not join into the zip of `src/leaves.zip.sha256`, when the
zip cannot be read, or when a file in it would leave the folder or land on what git keeps
(`src/`, `.git`, `run.sh`, the README, `.gitignore`).

### How `run.sh` is organized

`run.sh` is only the main. It moves to its own folder, loads the modules of `src/sh/` in this
order (`log`, `archive`, `dataset`, `destroy`), and its `main` function does the work:
`dataset_ensure` (steps 1 to 3), or `destroy_dataset` for `--destroy`. It always removes the
temporary folder when the script ends, by an `EXIT` trap, which is why Ctrl-C and the like
clean up too.

The modules only define functions, so nothing happens when one is loaded. The functions start
with the name of their module: `log_say`, `log_warn`, `log_fail`, `archive_find`,
`archive_sum`, `archive_join`, `archive_list`, `archive_path`, `archive_dir`,
`archive_unpack`, `archive_forget`, `dataset_look`, `dataset_extract`, `dataset_ensure`,
`dataset_classes`, `destroy_dataset`. The few variables they share are in capitals
(`ARCHIVE`, `PARTS`, `ZIP`, `LISTING`, `REL`, `WORK`, `MISSING`, `TOTAL`, `REMOVED`, `KEPT`,
`QUIET`) and are listed at the top of the module that sets them. To add a module, put the file
in `src/sh/` and its name in the `for module in ...` line of `run.sh`.

### Starting over

To get the dataset back as the archive has it (after `Augmentation.py` balanced it by deleting
images, for one), run `./run.sh` again: what is missing comes back. To get rid of what was
added, delete it by hand, or `./run.sh --destroy` then delete what it kept.

To use another version of the archive, put the new zip in `src/` as `src/leaves.zip` and remove
the parts and `src/leaves.zip.sha256` (`.gitignore` keeps a whole zip out of git). To commit
it, cut it again:

```sh
split -b 45M -d -a 2 leaves.zip src/leaves.zip.part-
sha256sum leaves.zip > src/leaves.zip.sha256
```

Without `run.sh`:

```sh
cat src/leaves.zip.part-* > /tmp/leaves.zip
unzip -q /tmp/leaves.zip -d /tmp/leaves && mv /tmp/leaves/images/* . && rm -r /tmp/leaves /tmp/leaves.zip
```

## Resources

- The Leaffliction subject, and the `leaves.zip` it links to.
- The images come from the PlantVillage dataset: Hughes and Salathé, *An open access repository
  of images on plant health to enable the development of mobile disease diagnostics*,
  [arXiv:1511.08060](https://arxiv.org/abs/1511.08060).
- [`man unzip`](https://man.archlinux.org/man/unzip.1), [`man split`](https://man.archlinux.org/man/split.1), [`man sha256sum`](https://man.archlinux.org/man/sha256sum.1), [`man cmp`](https://man.archlinux.org/man/cmp.1)
