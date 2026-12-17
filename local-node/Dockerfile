# Node version is resolved from rust-sdk v0.19.1 Cargo.lock, not its release number.
FROM ghcr.io/0xmiden/miden-node:v0.18.4@sha256:5db9b55ed541d4751a09eba3c46055cb2f551a4581176ea5c96b0811713c27a2 AS node
FROM ghcr.io/0xmiden/miden-validator:v0.18.4@sha256:aeaf3eca1f4c236f9563204b46bdcff46e1984e81a7fce783277675062b0f52b AS validator
FROM ghcr.io/0xmiden/miden-ntx-builder:v0.18.4@sha256:0d13306a32aa37aea73d796b8db28c74f9e6d4dd3297ea80e5edf9006ba890b8 AS ntx
FROM ghcr.io/0xmiden/miden-remote-prover:v0.18.4@sha256:14cd93c3dd59baad3ee726d6768f050d62e36197ec9dc01909482b0eb52a9d2f AS prover
FROM ghcr.io/0xmiden/miden-genesis:v0.18.4@sha256:d10d4d958553801f02c68734ed66a834eddebfc6787a2038951f860e168c4093 AS genesis
FROM python:3.13-slim-trixie@sha256:70729b46c69b4f1e97c4822c1af3df53a1476cf5ddc6c087c0c10bc3a5678c2f
COPY --from=node /usr/local/bin/miden-node /usr/local/bin/
COPY --from=validator /usr/local/bin/miden-validator /usr/local/bin/
COPY --from=ntx /usr/local/bin/miden-ntx-builder /usr/local/bin/
COPY --from=prover /usr/local/bin/miden-remote-prover /usr/local/bin/
COPY --from=genesis /usr/local/bin/miden-genesis /usr/local/bin/
COPY fixtures /fixtures
COPY node.py /app/node.py
ENV PYTHONUNBUFFERED=1
ENTRYPOINT ["python3", "/app/node.py"]
