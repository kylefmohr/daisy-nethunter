FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    bc bison build-essential ccache curl device-tree-compiler flex git libelf-dev \
    libncurses5-dev libssl-dev lz4 xz-utils zip unzip rsync python3 python3-pip lld clang llvm \
    ca-certificates cpio kmod file gcc-arm-linux-gnueabi gcc-aarch64-linux-gnu \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /build
