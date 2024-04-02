# build container
# https://kerkour.com/rust-small-docker-image


# FROM rust
FROM rust:1.77-slim-bookworm as builder

# RUN apt update && apt install -y librust-openssl-dev libssl-dev
RUN apt update && apt install -y  musl musl-tools musl-dev clang llvm perl build-essential gcc-x86-64-linux-gnu

RUN rustup target add x86_64-unknown-linux-musl

RUN update-ca-certificates

ENV CC_x86_64_unknown_linux_musl=clang
ENV RUST_BACKTRACE=full

# Create appuser
ENV USER=crabby
ENV UID=10001

RUN adduser \
    --disabled-password \
    --gecos "" \
    --home "/nonexistent" \
    --shell "/sbin/nologin" \
    --no-create-home \
    --uid "${UID}" \
    "${USER}"

RUN mkdir /app

COPY . /app/

# RUN cd /app/ && cargo build --release
RUN   --mount=type=cache,target=/app/target,Z \
      --mount=type=cache,target=/usr/local/cargo/registry,Z \
      cd /app/ && cargo build --target x86_64-unknown-linux-musl --release \
       && cp /app/target/x86_64-unknown-linux-musl/release/rustless /app/rustless


# target container
# FROM rust:1.77-slim-bookworm
FROM alpine:latest
# FROM debian:bookworm-slim

RUN apk update \
    && apk add --no-cache ca-certificates tzdata \
    && rm -rf /var/cache/apk/*

ENV TZ=Etc/UTC

# Import from builder.
COPY --from=builder /etc/passwd /etc/passwd
COPY --from=builder /etc/group /etc/group

RUN mkdir /app

# Copy our build
# COPY --from=builder /app/target/release/rustless /app/rustless
COPY --from=builder /app/target/x86_64-unknown-linux-musl/release/rustless /app/rustless

WORKDIR /app

# Use an unprivileged user.
USER crabby:crabby

CMD ["./rustless"]
EXPOSE 8080

# ENV RUST_LOG="info"
# ENV PORT="3000"

