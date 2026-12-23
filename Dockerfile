FROM rust:1-bookworm AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    cmake \
    clang \
    libclang-dev \
    ninja-build \
    perl \
    pkg-config \
    git \
    curl \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN rustup target add wasm32-unknown-unknown

RUN arch="$(uname -m)" \
    && case "$arch" in \
        x86_64) triple="x86_64-unknown-linux-gnu" ;; \
        aarch64|arm64) triple="aarch64-unknown-linux-gnu" ;; \
        *) echo "Unsupported arch: $arch" >&2; exit 1 ;; \
    esac \
    && curl -fsSL "https://github.com/trunk-rs/trunk/releases/download/v0.22.3/trunk-${triple}.tar.gz" \
    | tar -xz -C /usr/local/bin

WORKDIR /app
COPY . .

RUN cd clewdr-frontend && trunk build --release
RUN cargo build --release --locked -p clewdr --no-default-features --features embed-resource,xdg

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/clewdr/log

COPY --from=builder /app/target/release/clewdr /usr/local/bin/clewdr

ENV CLEWDR_IP=0.0.0.0 \
    CLEWDR_PORT=8484 \
    CLEWDR_CHECK_UPDATE=FALSE \
    CLEWDR_AUTO_UPDATE=FALSE

EXPOSE 8484
VOLUME ["/etc/clewdr"]

CMD ["/usr/local/bin/clewdr", "--config", "/etc/clewdr/clewdr.toml", "--log-dir", "/etc/clewdr/log"]
