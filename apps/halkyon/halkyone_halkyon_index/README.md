# halkyone_halkyon_index

An index of the studysets published on Halkyon's instances, as pkg.go.dev, proxy.golang.org
and sum.golang.org are of Go's modules, in one program anyone can run (Halkyon's ADR 0065,
D8 to D10). It

- **keeps** releases, so that they are had while their instance is away: it answers the same
  requests an instance does (`/studysets/v1/…`, `halkyone_halkyon_distribution`);
- **vouches** for them: the hash it first fetched a version with is that version's for good,
  signed (`/sums/v1/<address>/<version>`);
- **finds** them: a page at `/`, and `/search/v1` as JSON (`q`, `front`, `back`, `with`,
  `license`, `adaptable`, `commercial`, `offset`), the newest release first, never by how many
  learn one.

It has no accounts and notes nothing about who asks. One domain, with all below it, has at most
20,000 studysets in it and four requests under way, so that none keeps the others out. A studyset comes into it once somebody
asks for its address, which an instance naming the index does with each release. The index
always fetches from the instance a studyset is published on, whoever asked, and is given only
what that instance gives everyone: studysets of people visible in the fediverse. What an
author takes back is no longer found from the next day at the latest; versions already fetched
stay to be had, as copies of them do.

## Running it

In Halkyon's instance kit it is `studyset-index.yaml` (`instance/README.md`). By itself, behind
a proxy that adds TLS:

```sh
docker run -d -p 127.0.0.1:8080:8080 -v studyset_index:/data \
  -e INDEX_DOMAIN=index.example.org -e INDEX_KEY=<openssl rand -hex 32> \
  ghcr.io/halkyondays/halkyon-index:<version>
```

| Variable | What |
| --- | --- |
| `INDEX_DOMAIN` | the domain it is reached at, which its signatures name |
| `INDEX_KEY` | what it signs with, 64 hexadecimal digits: secret, and kept for good |
| `INDEX_MAX_GB` | about how much it keeps (50); beyond it, what nobody asked for the longest goes, but never a hash |
| `INDEX_FILE_MAX_MB` | the largest file it takes (100) |
| `INDEX_FOLDER`, `INDEX_PORT` | where it keeps it (`/data`) and what it listens on (8080) |

Back up `studyset.json` of every studyset and `blocked.txt`: the hashes are what can't be
fetched again. `index block <domain or address>` takes something out, at once and with all
that is kept of it but its hashes; `index unblock` lets it in again, `index blocked` lists it.

## Using it

An instance names it in `STUDYSET_SOURCES` (`index.example.org,direct`: ask it first, then the
author's instance) and, to take its word on hashes, in `STUDYSET_SUMS`: what `/key` says, or
`index key`.

BSD-3-Clause, as all of the project's federation.
