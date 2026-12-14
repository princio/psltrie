# psltrie

A C library and command-line tool that separates a domain name from its suffixes.
I wrote it during my PhD on detecting malware that uses Domain Generation
Algorithms (DGA).

## What it is for

A DGA makes malware contact a long series of generated domain names, to reach
whoever controls it. It can invent a name, but not its suffix: it has to choose
an existing one.

```
kqxvbzjwpt.no-ip.co.uk
└────────┘ └─────────┘
generable   existing suffix
```

The goal is to recognise these names, by studying the two parts separately:

- **suffix analysis:** which suffixes malicious and normal traffic use;
- **classification** considering only the generable part: LSTM models trained on
  the name without its suffix, and on the whole name for comparison.

Other libraries, such as [libpsl](https://github.com/rockdaboot/libpsl) (C) and
[tldextract](https://github.com/john-kurkowski/tldextract) (Python), find where
the registered domain begins. psltrie returns every suffix, by type, and the name
without each of them:

```
libpsl: 0.6 µs per name                       psltrie: 0.4 µs per name
kqxvbzjwpt.no-ip.co.uk                        kqxvbzjwpt.no-ip.co.uk
└────────────────────┘ registered domain      └────────────────────┘ bdn
           └─────────┘ suffix                            └─────────┘ private
                                                               └───┘ icann
tldextract: 2.3 µs per name                                       └┘ tld
kqxvbzjwpt.no-ip.co.uk                        └─────────────────┘    dn_tld
└────────┘             domain                 └──────────────┘       dn_icann
           └─────────┘ suffix                 └────────┘             dn_private
                 └───┘ registry_suffix
```

Average time over one million names (Tranco, December 2026), on one core of an AMD
Ryzen 7 7840HS.

tldextract is shown with private suffixes enabled; its `registry_suffix` was added
in April 2025, after psltrie was written.

## Example output

A normal name, and one like those a DGA generates:

| Output | Meaning | Used for | `www.bbc.co.uk` | `kqxvbzjwpt.no-ip.co.uk` |
|---|---|---|---|---|
| `dn` | whole name | LSTM, for comparison | `www.bbc.co.uk` | `kqxvbzjwpt.no-ip.co.uk` |
| `tld` | top-level domain | suffix analysis | `uk` | `uk` |
| `icann` | suffix run by a registry | suffix analysis | `co.uk` | `co.uk` |
| `private` | suffix run by a private organisation | suffix analysis | – | `no-ip.co.uk` |
| `dn_tld` | name without the TLD | LSTM | `www.bbc.co` | `kqxvbzjwpt.no-ip.co` |
| `dn_icann` | name without the ICANN suffix | LSTM | `www.bbc` | `kqxvbzjwpt.no-ip` |
| `dn_private` | name without the private suffix | LSTM | `www.bbc` | `kqxvbzjwpt` |
| `bdn` | registered domain: the longest suffix and the label before it | removing subdomains | `bbc.co.uk` | `kqxvbzjwpt.no-ip.co.uk` |

The suffixes come from the [Public Suffix List](https://publicsuffix.org/) (PSL).
When a name has no suffix of a type, `dn_*` removes the next shorter one.

## How it evolved

The existing libraries I tried, such as publicsuffixlist and tldextract, did not
return everything I needed, or were too slow. So I wrote my own, and made it
faster step by step:

1. **May 2023, Python:** regular expressions generated from the suffix list, and
   dictionaries with one level per label.
2. **July 2023, C:** still too slow, so I moved to a trie. Once a name is
   reversed, all its suffixes lie on one path: a single walk finds them all,
   however long the list is.
3. **March 2024, `psltrie`:** rewritten as a library and a command-line tool for
   CSV files, with a compacted trie. The Python part becomes `psl_list`, which
   builds the suffix list.
4. **December 2026:** punycode suffixes and the wildcard and exception rules of
   the PSL, written with Claude (see [Use of AI](#use-of-ai)).

It now processes about two million names per second on one core.

The history comes from the larger repository of my PhD analysis pipeline,
filtered to this code and without its data files.

## How it works

Names are reversed label by label (`foo.github.io` → `io.github.foo`), so that
every suffix becomes a prefix. A single walk of a trie then finds them all.

- [`psltrie/`](psltrie) (C): the trie, as a library and as a command-line tool
  for CSV files.
- [`psl_list/`](psl_list) (Python): builds the suffix list it loads.

## Quick start

```sh
docker build -t psltrie .
docker run --rm psltrie test www.bbc.co.uk foo.github.io
```

See [`QUICKSTART.md`](QUICKSTART.md) to process a CSV file or to build it without
Docker, and [`psltrie/README.md`](psltrie/README.md) for the other commands, the
library and the CSV output.

## Known limitations

- The trie takes about **330 MB** of memory.
- `psl_list` can also read the IANA and tld-list.com lists, but both sites have
  changed and those two steps no longer work (December 2026). `psl.py` downloads
  the PSL with TLS verification disabled.
- The CSV header lists an `is_valid` column that the rows do not contain.
- Some `Makefile` targets (`valgrind` and the shortcuts that run the binary)
  contain absolute paths from my machine, and `csvtest` reads a fixed path.

## License

MIT, see [`LICENSE`](LICENSE). `psltrie/` is based on
[pantuza/c-project-template](https://github.com/pantuza/c-project-template)
(MIT): [`psltrie/LICENSE`](psltrie/LICENSE) carries both copyrights. The PSL is
distributed by Mozilla under the MPL 2.0 and is not included here.

## Use of AI

In December 2026 I used Claude, an AI assistant by Anthropic, to prepare this
repository for publication.

**What it did:** extracted this code and its history from my larger repository,
leaving out data files, binaries and third-party code; wrote the commit messages
from the diffs of my commits, which I reviewed; wrote the READMEs, the quick start
guide, the tests, the Dockerfile and the main LICENSE; tested the code and compared
it with the libraries above; and made small changes, to the suffix matching, the
punycode suffixes, the wildcard rules, some function names and the Makefile.

**What it was not used for:** apart from those changes, in this preparation it did
not write or modify the code, and it did not fix the limitations listed above.
