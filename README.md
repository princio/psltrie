# psltrie

Breaks a domain name down by its suffixes: which ones it has, of which type, and
what is left of the name without each of them.

| Output | Meaning | `www.bbc.co.uk` | `foo.github.io` |
|---|---|---|---|
| `tld` | top-level domain | `uk` | `io` |
| `icann` | suffix run by a registry | `co.uk` | – |
| `private` | suffix run by a private organisation | – | `github.io` |
| `dn_tld` | name without the TLD | `www.bbc.co` | `foo.github` |
| `dn_icann` | name without the ICANN suffix | `www.bbc` | `foo.github` |
| `dn_private` | name without the private suffix | `www.bbc` | `foo` |
| `bdn` | registered domain | `bbc.co.uk` | `foo.github.io` |

The suffixes come from the [Public Suffix List](https://publicsuffix.org/) (PSL).
When a name has no suffix of a type, `dn_*` removes the next shorter one.

## Why

I wrote it during my PhD on detecting malware that uses Domain Generation
Algorithms (DGA). A DGA can invent a name, but not its suffix: it has to choose
an existing one. I wanted to study the two parts separately:

- **suffix analysis:** which suffixes malicious and normal traffic use (`tld`,
  `icann`, `private`);
- **classification:** LSTM models fed with the whole name, or with the name
  without a suffix (`dn_*`).

### Compared with tldextract and libpsl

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

## How it works

Names are reversed label by label (`foo.github.io` → `io.github.foo`), so that
every suffix becomes a prefix. A single walk of a trie then finds them all.

- [`psltrie/`](psltrie) (C): the trie, as a library and as a command-line tool
  for CSV files.
- [`psl_list/`](psl_list) (Python): builds the suffix list it loads.

## How it evolved

1. **May 2023:** Python, with regular expressions and dictionaries (`pslregex`).
2. **July 2023:** first trie in C, next to the Python code.
3. **March 2024:** rewritten as `psltrie`, with a library, CSV processing and a
   compacted trie; the Python part becomes `psl_list`.
4. **October 2024:** domain name validation and error codes.

The history comes from the larger repository of my PhD analysis pipeline,
filtered to this code and without its data files.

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

- **Wildcard rules** of the PSL (`*.ck`) are ignored.
- **Punycode** top-level domains (`xn--p1ai`) are not recognised.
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
LICENSE; tested the code and compared it with the libraries above; and made one
small change to the suffix matching.

**What it was not used for:** apart from that change, in this preparation it did
not write or modify the code, and it did not fix the known limitations.
