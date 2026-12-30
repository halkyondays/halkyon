# halkyone_halkyon_distribution

How published studysets travel between Halkyon's instances and the index, in pure Dart, for
both (ADR 0005, stage 5; ADR 0065, D8 to D10):

- `release_document.dart`: addresses, what a studyset's releases are and what each holds, by
  hash. **A release's hash is of its files alone; never change how it is made**, as every
  version is pinned by it.
- `checked_release.dart`: what is taken of others' word and what is refused, the same
  everywhere.
- `release_source.dart`: asking whoever has a release.
- `kept_studyset.dart`: a studyset's releases on disk, nothing unchecked.
- `release_sum.dart`: an index's signed word on a hash.
- `release_license.dart`: which licences allow passing content on.

Its refusals are tested here, in Halkyon's server (`test/integration/distribution/`) and in the
index. BSD-3-Clause, as all of the project's federation.
