#!/usr/bin/env bash
set -euo pipefail

# Re-applies a fork-local fix `make generate` always erases: RepositoryFile's
# generated controller-setup code needs managed.WithDeterministicExternalName(true)
# added to its ReconcilerOption list. See the comment this script inserts (and
# generate.done's own hook into this script, in the top-level Makefile) for the
# full rationale - short version: RepositoryFile's external name is entirely
# self-supplied (owner/repo:path:branch), never provider-assigned, so an
# interrupted Create should be safe to retry - but upjet itself doesn't wire this
# option in yet (crossplane/upjet#682, open/unmerged). This is a manual patch to
# the generated `// DO NOT EDIT` zz_controller.go files, reapplied here so it
# survives every `make generate` run instead of needing a hand-edit each time.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

FILES=(
  "${REPO_ROOT}/internal/controller/namespaced/repo/repositoryfile/zz_controller.go"
  "${REPO_ROOT}/internal/controller/cluster/repo/repositoryfile/zz_controller.go"
)

MARKER="managed.WithDeterministicExternalName(true)"

for f in "${FILES[@]}"; do
  if [ ! -f "$f" ]; then
    echo "patch-deterministic-external-name: $f not found, skipping (upstream may have restructured this resource)" >&2
    continue
  fi
  if grep -qF "$MARKER" "$f"; then
    echo "patch-deterministic-external-name: $f already patched"
    continue
  fi
  # Insert right after the last managed.With*(...) line inside the opts slice,
  # identified by the stable "managed.WithPollInterval(o.PollInterval)," line
  # every upjet-generated controller setup emits at that position.
  if ! grep -qF "managed.WithPollInterval(o.PollInterval)," "$f"; then
    echo "patch-deterministic-external-name: anchor line not found in $f - upstream generator output changed, patch needs updating" >&2
    exit 1
  fi
  python3 - "$f" "$MARKER" <<'PYEOF'
import sys
path, marker = sys.argv[1], sys.argv[2]
anchor = "managed.WithPollInterval(o.PollInterval),"
patch = anchor + "\n\t\t// PATCHED (jfillman fork, not upstream): RepositoryFile's external name is\n\t\t// entirely self-supplied via Composition templating (owner/repo:path:branch),\n\t\t// never provider-assigned - reapplied by hack/patch-deterministic-external-name.sh\n\t\t// after every `make generate`, see that script for the full rationale.\n\t\t" + marker + ","
with open(path) as fh:
    content = fh.read()
if content.count(anchor) != 1:
    print(f"patch-deterministic-external-name: expected exactly one anchor in {path}, found {content.count(anchor)}", file=sys.stderr)
    sys.exit(1)
content = content.replace(anchor, patch, 1)
with open(path, "w") as fh:
    fh.write(content)
print(f"patch-deterministic-external-name: patched {path}")
PYEOF
done
