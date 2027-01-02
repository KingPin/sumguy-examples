# Immich Hardware Acceleration

Working compose snippets for accelerating Immich's video transcoding and ML
inference on Intel iGPU (QSV + OpenVINO), NVIDIA (NVENC + CUDA), and AMD
(VAAPI + ROCm).

Companion code for the article:
**[Immich Hardware Acceleration: Stop Cooking Your CPU](https://sumguy.com/immich-hardware-acceleration/)**

## What's here

- `intel/` — QSV transcoding + OpenVINO ML using a single Intel iGPU. The
  cheap home-lab path (works great on an N100).
- `nvidia/` — NVENC transcoding + CUDA ML on a discrete NVIDIA card.
- `amd/` — VAAPI transcoding + ROCm ML on a discrete AMD card.

Each folder contains:

- `docker-compose.yml` — the main Immich stack
- `hwaccel.transcoding.yml` — the device passthrough fragment
- `.env.example` — copy to `.env` and fill in

## Prerequisites

- Docker + Docker Compose v2
- For NVIDIA: NVIDIA Container Toolkit installed and `nvidia-smi` working
  from a `--gpus all` container
- For Intel/AMD: `/dev/dri` present on the host (`/dev/kfd` too for ROCm)
- Immich v4 (the compose files follow the v4 release layout). For an existing
  older install, read the upstream migration guide first.
- For ROCm: at least 35 GiB of free disk for the machine learning image

## Running

```bash
cp .env.example .env
# edit .env: set DB_PASSWORD (letters and digits only) and UPLOAD_LOCATION
docker compose up -d
```

Then go to **Administration → System Settings → Video Transcoding** and set
**Hardware Acceleration** to match your path (Quick Sync / NVENC / VAAPI).
Machine learning needs no setting: the image tag picks the backend.

## Verifying it works

- Intel: `sudo intel_gpu_top` — Video + Render/3D engines should light up
- NVIDIA: `watch -n 1 nvidia-smi` — see Immich processes + GPU util
- AMD: `radeontop` or `rocm-smi`

If the GPU shows 0% utilization during a transcode or smart-search job,
check `docker compose logs`. Usual causes are a missing device or an ML image
tag that does not match your GPU.

## License

MIT. Use as you like.
