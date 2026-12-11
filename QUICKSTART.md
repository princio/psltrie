# Quick start

First, download the code:

```sh
git clone https://github.com/princio/psltrie
cd psltrie
```

Then use Docker, or build it yourself.

## With Docker

Build the image. This downloads the Public Suffix List, compiles the tool and
runs its tests:

```sh
docker build -t psltrie .
```

Try it on one name (it also prints two sample names):

```sh
docker run --rm psltrie test www.bbc.co.uk
```

```
www.bbc.co.uk
	       tld	uk                  	          	www.bbc.co
	     icann	co.uk               	          	www.bbc
	   private	-                   	          	www.bbc
```

Run it on a CSV file. The file needs a header line, and `0` is the column with
the names:

```sh
printf 'dn\nwww.bbc.co.uk\nkqxvbzjwpt.ddns.net\n' > names.csv
docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/data" psltrie csv 0 names.csv results.csv
```

`results.csv` then contains:

```
dn,bdn,rcode,tld,icann,private,dn_tld,dn_icann,dn_private,is_valid
"www.bbc.co.uk","bbc.co.uk",2,"uk","co.uk","","www.bbc.co","www.bbc","www.bbc"
"kqxvbzjwpt.ddns.net","kqxvbzjwpt.ddns.net",2,"net","","ddns.net","kqxvbzjwpt.ddns","kqxvbzjwpt.ddns","kqxvbzjwpt"
```

## Without Docker

You need `gcc`, `make` and Python 3.

1. Build the suffix list from the Public Suffix List:

   ```sh
   python3 -m venv venv && . venv/bin/activate
   pip install pandas requests lxml
   mkdir -p out
   python -c "from pathlib import Path; import psl_list; out = Path('out'); etld = psl_list.etld.ETLD(out); psl_list.psl.PSL(out).parse(etld); etld.to_csv(out / 'psllist.csv')"
   ```

2. Compile the tool and run its tests:

   ```sh
   make -C psltrie
   make -C psltrie tests
   ```

3. Run it on a CSV file:

   ```sh
   printf 'dn\nwww.bbc.co.uk\nkqxvbzjwpt.ddns.net\n' > names.csv
   psltrie/bin/binary_prod out/psllist.csv csv 0 names.csv results.csv
   ```

[`psltrie/README.md`](psltrie/README.md) describes every command, every column of
the output, and the C library.
