#!/usr/bin/env bash
# Install the OpenCode skill collection permanently.
#
#   bash scripts/repo/opencode-skills.sh              # install/update + write config
#   bash scripts/repo/opencode-skills.sh --vendor-only # only clone/update skill repos
#   bash scripts/repo/opencode-skills.sh --check-vendor # exit 1 if repos are missing
#   bash scripts/repo/opencode-skills.sh --ensure      # legacy: install if missing
#
# Home Manager owns opencode.json and the skill symlinks (home/opencode.nix).
# Use --vendor-only from activation; the legacy modes remain for manual use.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
VENDOR="$HOME/.config/opencode/skills-vendor"
CFG="$HOME/.config/opencode/opencode.jsonc"
GLOBAL_AGENTS="$HOME/.config/opencode/AGENTS.md"
MANIFEST="$REPO/scripts/repo/opencode-skills.json"
PROJECT_AGENTS="$REPO/AGENTS.md"
PROJECT_SKILL="$REPO/.opencode/skills/nixos-btw/SKILL.md"

usage() {
  cat <<'EOF'
Usage: opencode-skills.sh [--vendor-only|--check-vendor|--check|--ensure]

  (no option)     clone/update every skill repo and write the legacy config
  --vendor-only   clone/update every skill repo only (Home Manager owns config)
  --check-vendor  verify the vendor repos/skills exist; exit 1 if missing
  --check         verify the legacy config + vendor install
  --ensure        legacy: install only if --check fails
EOF
}

case "${1:-}" in
  "" | install) ;;
  --vendor-only) MODE=vendor ;;
  --check-vendor) MODE=check-vendor ;;
  --check) MODE=check ;;
  --ensure) MODE=ensure ;;
  -h | --help) usage; exit 0 ;;
  *) echo "unknown option: $1" >&2; usage; exit 2 ;;
esac

[ -f "$MANIFEST" ] || { echo "missing manifest: $MANIFEST" >&2; exit 1; }

# Parse the manifest with node when present (the repo's NixOS config installs
# it), or Nix otherwise (pre-rebuild runs on stock NixOS).
manifest_lines() {
  local field="$1" expr
  if command -v node >/dev/null 2>&1; then
    node -e '
const m = require(process.argv[1]);
const field = process.argv[2];
if (field === "repos") {
  for (const r of m.repos) console.log(`${r.name}\t${r.url}`);
} else {
  for (const s of (m[field] || [])) console.log(s);
}
' "$MANIFEST" "$field"
  elif command -v nix-instantiate >/dev/null 2>&1; then
    case "$field" in
      repos)
        expr='let m = builtins.fromJSON (builtins.readFile (builtins.getEnv "OPENCODE_SKILLS_MANIFEST")); in builtins.concatStringsSep "\n" (map (r: builtins.concatStringsSep "\t" [r.name r.url]) m.repos)'
        ;;
      skills)
        expr='let m = builtins.fromJSON (builtins.readFile (builtins.getEnv "OPENCODE_SKILLS_MANIFEST")); in builtins.concatStringsSep "\n" (m.skills or [])'
        ;;
      unhide)
        expr='let m = builtins.fromJSON (builtins.readFile (builtins.getEnv "OPENCODE_SKILLS_MANIFEST")); in builtins.concatStringsSep "\n" (m.unhide or [])'
        ;;
      *) return 1 ;;
    esac
    OPENCODE_SKILLS_MANIFEST="$MANIFEST" nix-instantiate --eval --strict --raw --expr "$expr"
  else
    echo "error: node or nix-instantiate is required to parse $MANIFEST" >&2
    return 1
  fi
}

repos_text="$(manifest_lines repos)" || { echo "error: could not parse $MANIFEST" >&2; exit 1; }
mapfile -t REPO_LINES <<<"$repos_text"
[ "${#REPO_LINES[@]}" -gt 0 ] && [ -n "${REPO_LINES[0]}" ] || {
  echo "error: manifest has no repos: $MANIFEST" >&2
  exit 1
}

skills_text="$(manifest_lines skills)" || { echo "error: could not parse $MANIFEST" >&2; exit 1; }
mapfile -t SKILL_RELS <<<"$skills_text"
[ "${#SKILL_RELS[@]}" -gt 0 ] && [ -n "${SKILL_RELS[0]}" ] || {
  echo "error: manifest has no skills: $MANIFEST" >&2
  exit 1
}

unhide_text="$(manifest_lines unhide)" || { echo "error: could not parse $MANIFEST" >&2; exit 1; }
UNHIDE_RELS=()
if [ -n "$unhide_text" ]; then
  mapfile -t UNHIDE_RELS <<<"$unhide_text"
fi

SKILL_DIRS=()
for rel in "${SKILL_RELS[@]}"; do
  SKILL_DIRS+=("$VENDOR/$rel")
done

# Upstream marks some skills user-invoked only (`disable-model-invocation:
# true`), which also hides them from the model. Home Manager links a stripped
# copy from $VENDOR/.unhidden for every entry listed under "unhide"; this
# refreshes those copies. Runs at activation, because the flake cannot read
# the vendor tree while it is evaluated.
refresh_unhidden() {
  local rel name src dest
  rm -rf "$VENDOR/.unhidden"
  mkdir -p "$VENDOR/.unhidden"
  for rel in "${UNHIDE_RELS[@]}"; do
    src="$VENDOR/$rel"
    [ -f "$src/SKILL.md" ] || continue
    dest="$VENDOR/.unhidden/${rel##*/}"
    cp -r "$src" "$dest"
    sed -i '/^disable-model-invocation: true/d' "$dest/SKILL.md"
  done
}

# A skill upstream starts hiding should be added to "unhide" by hand.
note_unlisted_hidden() {
  local rel hidden=()
  for rel in "${SKILL_RELS[@]}"; do
    printf '%s\0' "${UNHIDE_RELS[@]}" | grep -qzxF "$rel" && continue
    grep -q '^disable-model-invocation: true' "$VENDOR/$rel/SKILL.md" 2>/dev/null || continue
    hidden+=("$rel")
  done
  [ "${#hidden[@]}" -eq 0 ] && return 0
  echo "note: upstream hides ${#hidden[@]} skill(s) not listed under \"unhide\":" >&2
  printf '  %s\n' "${hidden[@]}" >&2
  echo "note: add them to scripts/repo/opencode-skills.json to make them model-selectable." >&2
}

# A manifest skill whose source is gone means upstream removed or renamed it.
# That is manifest drift, not a broken install: report it and carry on.
warn_missing_skills() {
  local dir missing=()
  for dir in "${SKILL_DIRS[@]}"; do
    [ -f "$dir/SKILL.md" ] || missing+=("${dir#"$VENDOR/"}")
  done
  [ "${#missing[@]}" -eq 0 ] && return 0
  echo "note: ${#missing[@]} manifest skill(s) are gone upstream:" >&2
  printf '  %s\n' "${missing[@]}" >&2
  echo "note: delete those entries from scripts/repo/opencode-skills.json (or ask the agent to)." >&2
}

check_vendor() {
  local ok=1
  local line name dir

  for line in "${REPO_LINES[@]}"; do
    name="${line%%$'\t'*}"
    [ -d "$VENDOR/$name" ] || {
      echo "missing repo: $VENDOR/$name"
      ok=0
    }
  done

  warn_missing_skills

  [ -f "$PROJECT_AGENTS" ] || {
    echo "missing project file: $PROJECT_AGENTS"
    ok=0
  }
  [ -f "$PROJECT_SKILL" ] || {
    echo "missing project skill: $PROJECT_SKILL"
    ok=0
  }

  [ "$ok" = 1 ]
}

check_installed() {
  local ok=1

  command -v opencode >/dev/null 2>&1 || {
    echo "missing: opencode"
    ok=0
  }

  local line name dir
  for line in "${REPO_LINES[@]}"; do
    name="${line%%$'\t'*}"
    [ -d "$VENDOR/$name" ] || {
      echo "missing repo: $VENDOR/$name"
      ok=0
    }
  done

  warn_missing_skills

  [ -f "$PROJECT_AGENTS" ] || {
    echo "missing project file: $PROJECT_AGENTS"
    ok=0
  }
  [ -f "$PROJECT_SKILL" ] || {
    echo "missing project skill: $PROJECT_SKILL"
    ok=0
  }
  [ -f "$GLOBAL_AGENTS" ] || {
    echo "missing global instructions: $GLOBAL_AGENTS"
    ok=0
  }

  if [ -f "$CFG" ]; then
    if ! command -v node >/dev/null 2>&1; then
      echo "missing: node (needed to validate $CFG)" >&2
      ok=0
    else
      node -e '
const fs = require("fs");
const [file, ...skills] = process.argv.slice(1);
const cfg = JSON.parse(fs.readFileSync(file, "utf8"));
const problems = [];
if (!(cfg.plugins || []).includes("@dietrichgebert/ponytail"))
  problems.push("config: missing @dietrichgebert/ponytail plugin");
const have = new Set(cfg.skills || []);
const missing = skills.filter((s) => !have.has(s));
if (missing.length) problems.push(`config: ${missing.length} skill paths not registered`);
if (problems.length) {
  for (const p of problems) console.error(p);
  process.exit(1);
}
' "$CFG" "${SKILL_DIRS[@]}" || ok=0
    fi
  else
    echo "missing config: $CFG"
    ok=0
  fi

  [ "$ok" = 1 ]
}

if [ "${MODE:-install}" = "check-vendor" ]; then
  if check_vendor; then
    echo "OpenCode skill repositories are installed."
    exit 0
  fi
  exit 1
fi

if [ "${MODE:-install}" = "check" ]; then
  if check_installed; then
    echo "OpenCode skills are installed."
    exit 0
  fi
  exit 1
fi

if [ "${MODE:-install}" = "ensure" ]; then
  if ! command -v opencode >/dev/null 2>&1; then
    echo "opencode is not available yet; run this after the first NixOS switch." >&2
    exit 0
  fi
  if check_installed; then
    exit 0
  fi
  echo "OpenCode skills missing; installing them now."
fi

if [ "${MODE:-install}" = "vendor" ]; then
  mkdir -p "$VENDOR"
else
  if ! command -v opencode >/dev/null 2>&1; then
    echo "error: opencode is not installed yet. Rebuild first, then run this again." >&2
    exit 1
  fi
  mkdir -p "$VENDOR" "$(dirname "$CFG")"
fi

# ------------------------------------------------------------ vendor repos ----
# Abort stalled HTTPS transfers after 20 s: git has no default timeout, so a
# dead connection otherwise hangs the update forever.
git_net() {
  git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=20 "$@"
}

for line in "${REPO_LINES[@]}"; do
  name="${line%%$'\t'*}"
  url="${line#*$'\t'}"
  dest="$VENDOR/$name"
  if [ -d "$dest/.git" ]; then
    echo "Updating $name"
    if ! git_net -C "$dest" pull --ff-only --depth 1 >/dev/null 2>&1; then
      branch="$(git -C "$dest" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
      # Upstream occasionally force-pushes, which makes a shallow clone
      # "diverge". Vendor checkouts are read-only, so if the worktree is clean
      # reset it to the remote branch. Dirty checkouts are left untouched.
      if [ -n "$branch" ] && [ "$branch" != "HEAD" ] \
        && [ -z "$(git -C "$dest" status --porcelain 2>/dev/null)" ] \
        && git_net -C "$dest" fetch --depth 1 origin "$branch" >/dev/null 2>&1; then
        echo "  upstream diverged; resetting clean checkout to origin/$branch"
        git -C "$dest" reset --hard "origin/$branch" >/dev/null 2>&1 || \
          echo "  warning: could not update $name; keeping the existing checkout" >&2
      else
        echo "  warning: could not update $name; keeping the existing checkout" >&2
      fi
    fi
  elif [ -e "$dest" ]; then
    echo "Keeping existing $dest (not a git checkout)"
  else
    echo "Cloning $name"
    git_net clone --depth 1 --quiet "$url" "$dest"
  fi
done

if [ "${MODE:-install}" = "vendor" ]; then
  refresh_unhidden
  note_unlisted_hidden
  warn_missing_skills
  echo "OpenCode skill repositories are up to date."
  exit 0
fi

if ! command -v node >/dev/null 2>&1; then
  echo "error: node is required to edit $CFG; run this after the first NixOS switch." >&2
  exit 1
fi

# ------------------------------------------------------- ponytail plugin ----
if ! grep -q '@dietrichgebert/ponytail' "$CFG" 2>/dev/null; then
  opencode plugin add @dietrichgebert/ponytail
fi

# ------------------------------------------------------------- config ----
SKILLS_JSON=$(printf '"%s",' "${SKILL_DIRS[@]}")
SKILLS_JSON="[${SKILLS_JSON%,}]"
CFG="$CFG" VENDOR="$VENDOR" SKILLS_JSON="$SKILLS_JSON" node <<'EOF'
const fs = require("fs");
const file = process.env.CFG;
const vendor = process.env.VENDOR;
const extra = JSON.parse(process.env.SKILLS_JSON);

let raw = fs.readFileSync(file, "utf8");
raw = raw
  .replace(/\/\*[\s\S]*?\*\//g, "")
  .replace(/(^|[^:])\/\/.*$/gm, "$1");

const cfg = JSON.parse(raw);
cfg.$schema = "https://opencode.ai/config.json";
cfg.plugins = Array.from(new Set([...(cfg.plugins || []), "@dietrichgebert/ponytail"]));
// Replace managed vendor entries; keep user-added skill paths.
cfg.skills = Array.from(new Set([
  ...(cfg.skills || []).filter((s) => !s.startsWith(vendor)),
  ...extra,
]));

fs.writeFileSync(file, JSON.stringify(cfg, null, 2) + "\n");
EOF

# ------------------------------------------------------ global AGENTS.md ----
if [ ! -f "$GLOBAL_AGENTS" ]; then
  cat >"$GLOBAL_AGENTS" <<'EOF'
# Global OpenCode instructions

- Ponytail is the default coding style. Load the `ponytail` skill on coding
  tasks: the smallest change that fully solves the task, no unrequested
  abstraction or options.
- Installed skill sources live in `~/.config/opencode/skills-vendor/`.
- Inside `~/nixos-btw`, load the `nixos-btw` project skill and follow its
  policy. That project requires Ponytail on every coding task.
- When a task matches a skill in the available list, load it with the `skill`
  tool before acting. Do not load UI/design, desktop-automation, or spec-kit
  skills unless the task is actually about those areas.
- Tool-backed skills: `uv`, `python3`, and `pnpm` are installed. `specify` and
  `graphify` are at `~/.local/bin/`; use the full path or add that directory to
  PATH when a skill needs them.
EOF
  echo "Created $GLOBAL_AGENTS"
else
  echo "Keeping existing $GLOBAL_AGENTS"
fi

# ------------------------------------------------------------- verify ----
if check_installed; then
  echo "OpenCode skills are installed."
else
  echo "warning: verification still reports missing pieces" >&2
  exit 1
fi

echo "Vendor repos: $VENDOR"
echo "Curated skills: ${#SKILL_DIRS[@]}"
echo "Config: $CFG"
