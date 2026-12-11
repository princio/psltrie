# psltrie

A C library and command-line tool that separates a domain name from its suffixes.
I wrote it during my PhD on detecting malware that uses Domain Generation
Algorithms (DGA).

## What it is for

A DGA makes malware contact a long series of generated domain names, to reach
whoever controls it. It can invent a name, but not its suffix: it has to choose
an existing one.

```
kqxvbzjwpt.ddns.net
└────────┘ └──────┘
generable   existing
            suffix
```

The goal is to recognise these names, by studying the two parts separately:

- **suffix analysis:** which suffixes malicious and normal traffic use;
- **classification** considering only the generable part: LSTM models trained on
  the name without its suffix, and on the whole name for comparison.

## Example output

A normal name, and one like those a DGA generates:

| Output | Meaning | Used for | `www.bbc.co.uk` | `kqxvbzjwpt.ddns.net` |
|---|---|---|---|---|
| `dn` | whole name | LSTM, for comparison | `www.bbc.co.uk` | `kqxvbzjwpt.ddns.net` |
| `tld` | top-level domain | suffix analysis | `uk` | `net` |
| `icann` | suffix run by a registry | suffix analysis | `co.uk` | – |
| `private` | suffix run by a private organisation | suffix analysis | – | `ddns.net` |
| `dn_tld` | name without the TLD | LSTM | `www.bbc.co` | `kqxvbzjwpt.ddns` |
| `dn_icann` | name without the ICANN suffix | LSTM | `www.bbc` | `kqxvbzjwpt.ddns` |
| `dn_private` | name without the private suffix | LSTM | `www.bbc` | `kqxvbzjwpt` |
| `bdn` | registered domain | | `bbc.co.uk` | `kqxvbzjwpt.ddns.net` |

The suffixes come from the [Public Suffix List](https://publicsuffix.org/) (PSL).
When a name has no suffix of a type, `dn_*` removes the next shorter one.

## Compared with tldextract and libpsl

[tldextract](https://github.com/john-kurkowski/tldextract) (Python) and
[libpsl](https://github.com/rockdaboot/libpsl) (C) read the same list, but answer
a different question: where the registered domain begins. This is what each one
returns:

| | `www.bbc.co.uk` | `foo.github.io` |
|---|---|---|
| **psltrie** | `tld=uk`<br>`icann=co.uk`<br>`private=`<br>`dn_tld=www.bbc.co`<br>`dn_icann=www.bbc`<br>`dn_private=www.bbc`<br>`bdn=bbc.co.uk` | `tld=io`<br>`icann=`<br>`private=github.io`<br>`dn_tld=foo.github`<br>`dn_icann=foo.github`<br>`dn_private=foo`<br>`bdn=foo.github.io` |
| **tldextract** 5.4.0 | `subdomain=www`<br>`domain=bbc`<br>`suffix=co.uk`<br>`is_private=False`<br>`registry_suffix=co.uk` | `subdomain=`<br>`domain=foo`<br>`suffix=github.io`<br>`is_private=True`<br>`registry_suffix=io` |
| **libpsl** 0.21.2 | `co.uk` (`psl_unregistrable_domain`)<br>`bbc.co.uk` (`psl_registrable_domain`) | `github.io` (`psl_unregistrable_domain`)<br>`foo.github.io` (`psl_registrable_domain`) |

Only psltrie separates `uk` from `co.uk`, and returns the name at every level,
ready to be used as model input. tldextract is shown with private suffixes
enabled; its `registry_suffix` field was added in April 2025, after psltrie was
written. For general use the other two are more complete: see the
[known limitations](#known-limitations).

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

Build the suffix list from the PSL:

```sh
pip install pandas requests lxml
python -c "
from pathlib import Path
import psl_list
out = Path('out'); out.mkdir(exist_ok=True)
etld = psl_list.etld.ETLD(out)
psl_list.psl.PSL(out).parse(etld)
etld.to_csv(out / 'psllist.csv')
"
```

Build the tool and try it:

```sh
make -C psltrie prod
psltrie/bin/binary_prod out/psllist.csv test www.bbc.co.uk foo.github.io
```

[`psltrie/README.md`](psltrie/README.md) describes the other commands, the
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
from the diffs of my commits, which I reviewed; wrote the READMEs and the main
LICENSE; tested the code and compared it with the libraries above; and made small
changes, to the suffix matching, the punycode suffixes, the wildcard rules and some
function names.

**What it was not used for:** apart from those changes, in this preparation it did
not write or modify the code, and it did not fix the limitations listed above.
