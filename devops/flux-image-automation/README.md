# Flux image automation

Example files for the post [Flux Image Automation: Tags in Git](https://sumguy.com/flux-image-automation/).

## What it does

- Scans `ghcr.io/example/app` and `ghcr.io/example/worker` for new tags.
- Picks the newest `app` tag with a numerical policy on CI tags shaped like `main-<shortsha>-<unix-timestamp>`.
- Picks the newest `worker` tag with a semver range (`>=1.0.0 <2.0.0`) and reflects its digest.
- Writes the new values into `apps/app/deployment.yaml` (setter on the `app` image line) and `apps/app/kustomization.yaml` (`name`, `tag` and `digest` setters).
- Commits to the `flux-image-updates` branch of your fleet repository. Open a pull request from that branch to `main`, and Flux deploys after the merge.

## Prerequisites

- Flux v2.10.2 bootstrapped with the image controllers (`--components-extra=image-reflector-controller,image-automation-controller`) and a read/write deploy key (`--read-write-key`).
- Kubernetes 1.35.2 or newer (the Flux 2.10 floor).
- A fleet repository where `clusters/home` is the Flux sync path and `apps/` holds the manifests. You need a `Kustomization` that applies `apps/app`.
- A `demo` namespace for the Deployment (`kubectl create namespace demo`, or a Namespace manifest in your fleet repo).

## How to apply

1. Copy `apps/app/` into `apps/app/` of your fleet repository.
2. Copy `clusters/home/image-automation.yaml` into the Flux sync path.
3. Commit and push to `main`.
4. Run `flux reconcile kustomization flux-system --with-source`.
5. Check the objects with `flux get images all --all-namespaces`.

## What to edit

- Registry and image names: `spec.image` in both `ImageRepository` objects, and the image lines in `apps/app/`.
- Git source: the `GitRepository` named in `spec.sourceRef` (`flux-system` by default). Its URL is your own fleet repository, for example `github.com/example/homelab-fleet`.
- Branches: `spec.git.checkout.ref.branch` (source branch) and `spec.git.push.branch` (where the bot commits).
- The placeholder digest in `kustomization.yaml` is all zeros. Flux replaces it on the first run.
- Private registry: add `spec.secretRef.name` to the `ImageRepository`, pointing at a `kubectl create secret docker-registry` secret in `flux-system`.

## Validation

The Flux objects and the Deployment are schema-validated with `kubectl apply --dry-run=server` against the Flux v2.10.2 image CRDs (controllers v1.3.1), and `kubectl kustomize apps/app` builds cleanly. The full registry-to-Git loop is not exercised here.
