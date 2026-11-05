# Exercise data notice

`exercises.json` is derived from the exercise database of the [wger project](https://wger.de) and is
the work of wger's contributors. Upstream entries are licensed under Creative Commons
Attribution-ShareAlike, version 3.0 or 4.0, and a few entries are CC0. Each exercise in the file keeps
its upstream `license` and `licenseAuthor`.

Setwise modified the data: it filtered entries, removed duplicates, normalized names, and mapped
muscles, equipment and tracking types to its own taxonomy. The script that does this is
`tool/dataset/build_wger_dataset.dart`, and `datasetVersion` records the date of the snapshot.

This transformed data file is distributed under the
[Creative Commons Attribution-ShareAlike 4.0 International licence](https://creativecommons.org/licenses/by-sa/4.0/).
That licence covers only this data file. It does not cover the Setwise application code.

The muscle group names follow the common 17-group convention. No text or images from other datasets
are included.
