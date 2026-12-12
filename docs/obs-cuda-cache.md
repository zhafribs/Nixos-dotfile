# OBS CUDA cache

The desktop's OBS uses a locally built **CUDA ONNX Runtime** for
`obs-ai-matting` and the old `obs-backgroundremoval` fallback. A CUDA PC can
skip the roughly 2.5-hour ONNX Runtime compile by downloading a small shared
cache.

The cache contains **only** the custom ONNX Runtime and the two OBS plugins.
CUDA, cuDNN and the rest of the closure come from
`cache.nixos.org`/`cache.nixos-cuda.org`, which `activate.sh` passes on the
first switch.

| Item | Value |
|---|---|
| Download | about 279 MB compressed |
| Extracted | about 422 MB in `~/obs-cuda-cache` |
| Public repository | `zhafribs/obs-cuda-cache` |
| Release tag | `obs-cuda-cache-<fingerprint>` |
| Current fingerprint | `obs-cuda-cache-9dff8c8e298d` |
| CUDA hosts | Turing and newer |

The fingerprint is based on the custom ONNX Runtime/plugin output paths, not
the flake commit. A nixpkgs, CUDA, plugin or even `glibc-locales` bump can
change it and therefore require a new release.

## Commands

Run from `~/nixos-btw`:

| Command | What it does | Where to run it |
|---|---|---|
| `check` | Computes the current fingerprint and checks whether the matching GitHub release exists. Prints `available:` or `missing:`; exits 1 if missing. | Any CUDA host, even a fresh clone |
| `save [dir]` | Copies the custom ORT/plugins from the local Nix store into a pruned cache at `~/obs-cuda-cache`, writes `paths.txt`, and reports its size. Does **not** upload. | The CUDA machine that already built the custom ORT/plugins |
| `publish [dir]` | Verifies the saved cache matches the current build, computes the fingerprint, and creates or updates the GitHub release with the tarball and `.sha256`. | Same machine, after `save`; needs authenticated `gh` |
| `fetch` | Computes the fingerprint, downloads that release, verifies the checksum, and extracts it to `~/obs-cuda-cache`. Falls back to the legacy release and Google Drive. | A new CUDA host before `activate.sh` |
| `key` | Prints the expected release tag for the current build. | Any CUDA host |
| `size` | Prints the size of the custom paths, excluding CUDA/cuDNN. | A host that has the builds in its store |
| `restore <dir>` | Sanity-checks an already extracted cache directory (`paths.txt`) and tells you to run `activate.sh`. | After manually copying a cache |

`save` and `publish` do not compile ONNX Runtime. They package an existing
build. If the host has not built OBS/ORT yet, run `activate.sh` first.

## `check`

Use it before a first install or after any update:

```bash
bash scripts/obs-cuda-cache.sh check
```

- `available: obs-cuda-cache-…` — a release exists for this exact build.
- `missing: obs-cuda-cache-…` — no release. Either compile ORT locally or run
  `save` + `publish` on the machine that has the build.

`check` only reads the release checksum URL; it needs network but not `gh`.

## `save`

On the CUDA machine that already has the custom ORT/plugins:

```bash
bash scripts/obs-cuda-cache.sh save
```

It copies the full closure to a temporary local binary cache, prunes it down to
the custom ORT/plugin narinfo and NARs, and writes:

```
~/obs-cuda-cache/paths.txt
```

The size reported should be roughly 400 MB, not the full ~5 GB closure. The
directory is local only; nothing is uploaded.

## `publish`

After `save`, on the same machine:

```bash
bash scripts/obs-cuda-cache.sh publish
```

It:

1. computes the fingerprint from the current custom plugin paths;
2. checks that `paths.txt` contains every expected plugin path;
3. creates `obs-cuda-cache-<key>` or uploads over it with `--clobber`;
4. uploads `obs-cuda-cache.tar.gz` and its `.sha256`.

It requires `gh` and a logged-in account with access to
`zhafribs/obs-cuda-cache`. No tag or hash needs editing by hand.

## `fetch`

On a new CUDA host, before the first switch:

```bash
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash scripts/obs-cuda-cache.sh fetch
bash ~/nixos-btw/activate.sh
```

`fetch` tries, in order:

1. the release matching the current fingerprint;
2. the legacy `obs-cuda-cache-61ee68f` release;
3. the fixed Google Drive snapshot.

Every download is verified against its `.sha256`. If the cache is from a
different build, `fetch` warns; `activate.sh` still uses it, but the missing
paths compile locally.

`activate.sh` detects `~/obs-cuda-cache` and passes it plus
`cache.nixos-cuda.org` to the first switch. After that first switch, the paths
are in the local Nix store and the cache directory is no longer needed.

## Situations

| Situation | What to do |
|---|---|
| New CUDA PC, fresh clone | `fetch`, then `activate.sh`. |
| `check` says `missing` | The current build has no release. Compile once, or run `save` + `publish` on the machine that built it. |
| `nix flake update` or CUDA/plugin/glibc change | The fingerprint changes. Run `check`; if missing, `save` + `publish` on the builder, then `fetch` elsewhere. |
| `fetch` warns “cache does not contain …” | The release is from another build. Let it compile, or publish the correct fingerprint. |
| `save` says “no background plugins found” | The host is not configured for the CUDA OBS plugins. Check the host profile and OBS module; the Pascal laptop uses the CPU plugin and does not need this cache. |
| `save` says “could not find the ONNX Runtime reference” | The custom ORT/plugins are not built yet. Run `activate.sh` on the CUDA host first. |
| `publish` says “cache … does not contain …” | The saved cache is stale. Run `save` again after the latest build, then `publish`. |
| `publish` says `gh not found` | Install `gh` and run `gh auth login`; or keep the cache local. |
| `check`/`fetch` cannot evaluate the fingerprint | The flake/config does not evaluate for this host. Fix the evaluation first. `fetch` falls back to the legacy cache. |
| Wrong host selected | Set `OBS_CACHE_HOST=<host>`; the default is the `current-host` file. |
| Need a different cache directory | Set `OBS_CACHE_DIR=/path`; `fetch` and `save` use it. |
| Disk space after a successful switch | `~/obs-cuda-cache` can be removed; the store already has the paths. Re-`fetch` later if needed. |
| Any CUDA host | This cache is not for the Pascal laptop; that host uses the CPU ONNX plugin. |

## Environment

| Variable | Default | Purpose |
|---|---|---|
| `OBS_CACHE_HOST` | `current-host` | NixOS configuration to evaluate |
| `OBS_CACHE_DIR` | `~/obs-cuda-cache` | Local cache directory |
| `OBS_CACHE_REPO` | `zhafribs/obs-cuda-cache` | GitHub release repository |

## Notes

- The cache is **public** and contains only store paths, narinfo and NARs. It
  has no secrets.
- The Google Drive file is a fixed legacy snapshot; `publish` does not update
  it. The GitHub release is the real cache.
- Without a usable cache, a CUDA host compiles ONNX Runtime from source
  (about 2.5 hours).
