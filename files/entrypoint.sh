#!/bin/sh
for dev in iep rga dri dma_heap mpp_service mpp-service vpu_service vpu-service \
    hevc_service hevc-service rkvdec rkvenc avsd vepu h265e ; do \
  [ -e "/dev/$dev" ] && chown -R neko:video "/dev/$dev" ; \
done
rm -rf /home/neko/.cache/gstreamer-1.0
exec /usr/bin/supervisord -c /etc/neko/supervisord.conf
