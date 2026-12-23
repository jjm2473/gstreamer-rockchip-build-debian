FROM --platform=linux/arm64 ghcr.io/m1k1o/neko/google-chrome:3.2.0
RUN mkdir /tmp/rk && cd /tmp/rk && wget https://github.com/jjm2473/gstreamer-rockchip-build-debian/releases/download/v0.0.1/gstreamer-rockchip-trixie.tar \
  && tar -xf gstreamer-rockchip-trixie.tar && { dpkg -i *.deb || { apt update && apt install -f -y && apt install gstreamer1.0-tools; }; } && cd / && rm -rf /tmp/rk
COPY files/entrypoint.sh /
CMD /entrypoint.sh

ENV NEKO_DESKTOP_SCREEN 1280x720@30
ENV NEKO_CAPTURE_VIDEO_CODEC h264
ENV NEKO_CAPTURE_VIDEO_PIPELINE ximagesrc display-name={display} show-pointer=false use-damage=false \
  ! video/x-raw,framerate=30/1 \
  ! queue max-size-buffers=1 leaky=downstream \
  ! mpph264enc bps=4000000 rc-mode=cbr gop=15 profile=baseline \
  ! h264parse config-interval=-1 \
  ! video/x-h264,stream-format=byte-stream \
  ! appsink name=appsink

