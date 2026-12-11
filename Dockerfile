# The suffix list, built from the Public Suffix List
FROM python:3.12-slim AS list

RUN pip install --no-cache-dir pandas requests lxml

WORKDIR /build
COPY psl_list psl_list
RUN mkdir out && python -c "from pathlib import Path; import psl_list; out = Path('out'); etld = psl_list.etld.ETLD(out); psl_list.psl.PSL(out).parse(etld); etld.to_csv(out / 'psllist.csv')"


# The tool, built and tested
FROM debian:bookworm-slim AS tool

RUN apt-get update && apt-get install -y --no-install-recommends gcc libc6-dev make

WORKDIR /build
COPY psltrie .
RUN make clean tests


FROM debian:bookworm-slim

COPY --from=list /build/out/psllist.csv /psllist.csv
COPY --from=tool /build/bin/binary_prod /usr/local/bin/psltrie

WORKDIR /data
ENTRYPOINT ["psltrie", "/psllist.csv"]
CMD ["test", "www.bbc.co.uk"]
