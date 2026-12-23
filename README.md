# neko for rockchip

neko supports rockchip mpp

## Usage

Adjust all `NEKO_*` environment variables to fit your needs:
```bash
docker run --name neko \
    --privileged \
    --network=host \
    --restart=unless-stopped -d \
    `for dev in iep rga dri dma_heap mpp_service mpp-service vpu_service vpu-service \
        hevc_service hevc-service rkvdec rkvenc avsd vepu h265e ; do \
      [ -e "/dev/$dev" ] && echo " --device /dev/$dev"; \
    done` \
    -e NEKO_SERVER_BIND="0.0.0.0:18080" \
    -e NEKO_MEMBER_MULTIUSER_USER_PASSWORD=neko \
    -e NEKO_MEMBER_MULTIUSER_ADMIN_PASSWORD=admin \
    -e NEKO_WEBRTC_EPR=53000-53100 \
    -e NEKO_WEBRTC_NAT1TO1=192.168.1.100 \
    ghcr.io/jjm2473/neko-rk/google-chrome:3.2.0

```
