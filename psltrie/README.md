# psltrie (C)

A C library and command-line tool that loads the suffix list produced by
[`psl_list`](../psl_list) into a trie and splits domain names into their public
suffixes and registered domain.

Names are reversed label by label (`www.bbc.co.uk` becomes `uk.co.bbc.www`), so
that every suffix becomes a prefix and one walk of the trie finds them all.
Chains of nodes with a single child are compacted. Each suffix belongs to one
of three groups:

- `tld`: the top-level domain, e.g. `uk`;
- `icann`: a suffix from the ICANN section of the PSL, e.g. `co.uk`;
- `private`: a suffix from the private section of the PSL, e.g. `github.io`.

## Build

It needs `gcc` and `make`; there are no other dependencies.

```sh
make prod     # optimised build -> bin/binary_prod
make debug    # debug build     -> bin/binary_debug
```

Both also produce `lib/libpsltrie.so` and `lib/libpsltrie.a`, and copy library,
headers and binary into `export/`.

## Usage

```
binary_prod SUFFIX_LIST print
binary_prod SUFFIX_LIST test DOMAIN...
binary_prod SUFFIX_LIST csv COLUMN CSV_IN CSV_OUT
```

`SUFFIX_LIST` is the CSV written by `psl_list`. A log is written to
`/tmp/psltrie.log`.

- **`print`** prints the trie as a tree.
- **`test`** prints, for each domain, the suffix found in each group and the
  domain without it. Two sample domains are always appended.
- **`csv`** reads the domains from column `COLUMN` (0-based) of `CSV_IN`, which
  must have a header line, and writes one row per domain to `CSV_OUT`.

Example of `csv` output:

```
dn,bdn,rcode,tld,icann,private,dn_tld,dn_icann,dn_private,is_valid
"www.example.co.uk","example.co.uk",2,"uk","co.uk","","www.example.co","www.example","www.example"
"foo.github.io","foo.github.io",2,"io","","github.io","foo.github","foo.github","foo"
```

| Column | Meaning |
|---|---|
| `dn` | the input domain |
| `bdn` | the registered (base) domain |
| `rcode` | number of suffix groups found; negative if the domain is invalid (see below) |
| `tld`, `icann`, `private` | the suffix found in each group, empty if none |
| `dn_tld`, `dn_icann`, `dn_private` | the domain without that suffix |

The `is_valid` column in the header is not written in the rows.

A negative `rcode` is minus a bitmask of the checks that failed: 4, starts with
a dot; 8, ends with a dot; 16, shorter than 3 characters; 32, fewer than two
labels; 64, contains a character outside the allowed set.

## Library

The API is in [`src/psltrie.h`](src/psltrie.h):

```c
PSLT* pslt = pslt_trie_load("psllist.csv");
PSLTObject obj;
strcpy(obj.domain, "www.example.co.uk");
int rcode = pslt_domain_run(pslt, &obj);  /* obj.basedomain, obj.suffixes[g], obj.suffixless[g] */
pslt_trie_free(pslt);
```

## Credits

The build system and project layout come from
[pantuza/c-project-template](https://github.com/pantuza/c-project-template) by
Gustavo Pantuza (MIT). [`LICENSE`](LICENSE) carries both copyrights.
