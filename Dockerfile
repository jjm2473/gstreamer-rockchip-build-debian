# syntax=docker/dockerfile:1
# 建议通过 --platform=linux/arm64 构建（原生 arm64 宿主机或 x86_64 配合 qemu-user-static/buildx）
FROM --platform=linux/arm64 debian:trixie AS builder

ENV DEBIAN_FRONTEND=noninteractive
WORKDIR /src

# 1. 安装基础编译工具、Debian 打包工具链与 GStreamer 1.26 (Trixie) 开发依赖
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential cmake meson ninja-build pkg-config git ca-certificates \
    debhelper dh-cmake dh-exec devscripts fakeroot dpkg-dev equivs \
    libglib2.0-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
    libgstreamer-plugins-bad1.0-dev libdrm-dev \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /out/debs

# ==============================================================================
# 阶段一：编译 Rockchip MPP 并生成 .deb
# ==============================================================================
RUN git clone --depth=1 https://github.com/rockchip-linux/mpp.git /src/mpp
WORKDIR /src/mpp
RUN if [ -d debian ]; then \
        dpkg-buildpackage -b -us -uc -j"$(nproc)"; \
    else \
        cmake -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_INSTALL_LIBDIR=lib/aarch64-linux-gnu && \
        cmake --build build -j"$(nproc)" && \
        DESTDIR=/tmp/pkg-mpp cmake --install build && \
        mkdir -p /tmp/pkg-mpp/DEBIAN && \
        printf "Package: rockchip-mpp\nVersion: 1.0.0-trixie\nArchitecture: arm64\nMaintainer: builder <builder@local>\nDescription: Rockchip Media Process Platform\n" > /tmp/pkg-mpp/DEBIAN/control && \
        dpkg-deb --build /tmp/pkg-mpp /src/rockchip-mpp_1.0.0-trixie_arm64.deb; \
    fi && \
    cp -v /src/*.deb /out/debs/ && \
    dpkg -i /src/*.deb && \
    rm -f /src/*.deb /src/*.buildinfo /src/*.changes

# ==============================================================================
# 阶段二：编译 Rockchip RGA (librga) 并生成 .deb
# ==============================================================================
RUN git clone --depth=1 -b linux-rga-multi https://github.com/JeffyCN/mirrors.git /src/librga
WORKDIR /src/librga
RUN if [ -d debian ]; then \
        dpkg-buildpackage -b -us -uc -j"$(nproc)"; \
    else \
        meson setup build --prefix=/usr --libdir=lib/aarch64-linux-gnu --buildtype=release -Dcpp_args=-fpermissive -Dlibrga_demo=false && \
        ninja -C build && \
        DESTDIR=/tmp/pkg-rga ninja -C build install && \
        mkdir -p /tmp/pkg-rga/DEBIAN && \
        printf "Package: librga\nVersion: 2.2.0-trixie\nArchitecture: arm64\nMaintainer: builder <builder@local>\nDepends: libdrm2\nDescription: Rockchip RGA 2D graphic acceleration library\n" > /tmp/pkg-rga/DEBIAN/control && \
        dpkg-deb --build /tmp/pkg-rga /src/librga_2.2.0-trixie_arm64.deb; \
    fi && \
    cp -v /src/*.deb /out/debs/ && \
    dpkg -i /src/*.deb && \
    rm -f /src/*.deb /src/*.buildinfo /src/*.changes

# ==============================================================================
# 阶段三：编译 gstreamer-rockchip 并生成 .deb
# ==============================================================================
RUN git clone --depth=1 -b gstreamer-rockchip https://github.com/JeffyCN/mirrors.git /src/gstreamer-rockchip
WORKDIR /src/gstreamer-rockchip
COPY ./patches/gst-rockchip /src/gstreamer-rockchip/patches
RUN for p in /src/gstreamer-rockchip/patches/*; do patch -p1 -i $p; done
RUN if [ -d debian ]; then \
        # 如遇 Trixie 下个别过时构建依赖校验问题，可按需调整 debian/control 后再打包
        dpkg-buildpackage -b -us -uc -j"$(nproc)"; \
    else \
        meson setup build --prefix=/usr --libdir=lib/aarch64-linux-gnu --buildtype=release && \
        ninja -C build && \
        DESTDIR=/tmp/pkg-gst ninja -C build install && \
        mkdir -p /tmp/pkg-gst/DEBIAN && \
        printf "Package: gstreamer1.0-rockchip\nVersion: 1.14.4-trixie\nArchitecture: arm64\nMaintainer: builder <builder@local>\nDepends: libgstreamer1.0-0, libgstreamer-plugins-base1.0-0, libdrm2\nDescription: GStreamer plugin for Rockchip MPP and RGA\n" > /tmp/pkg-gst/DEBIAN/control && \
        dpkg-deb --build /tmp/pkg-gst /src/gstreamer1.0-rockchip_1.14.4-trixie_arm64.deb; \
    fi && \
    cp -v /src/*.deb /out/debs/

# ==============================================================================
# 阶段四：仅导出 .deb 产物（配合 docker build --output 使用）
# ==============================================================================
FROM scratch AS export
COPY --from=builder /out/debs /
