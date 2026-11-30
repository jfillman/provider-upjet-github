# provider-upjet-github

A fork of crossplane-contrib/provider-upjet-github: the Crossplane provider for the GitHub API (repositories, files,
teams, Actions secrets and more), generated with Upjet from the native Terraform GitHub provider. Hangar's Airframe
compositions use it to create app and gitops repositories. This fork exists to publish builds from `main` and to carry
one local patch; keep the diff from upstream small.

Hangar is an internal developer platform: a Crossplane control plane, Argo CD/GitOps delivery, a Backstage portal
(the Tower plugin plus the backstage app), the Glidepath CI/CD engine, Apron (installs it onto clusters), Airframe
(XRDs, compositions and the app chart) and Autopilot (bounded AI agent workloads).

## Layout

- `config/` Upjet configuration: `provider_cluster.go`, `provider_namespaced.go`, `external_name.go`, and a folder per
  resource under `config/cluster/` and `config/namespaced/`.
- `apis/` generated Go types; `internal/` controllers and clients; `cmd/provider`, `cmd/generator`.
- `hack/` `patch-deterministic-external-name.sh` (the fork's patch) and `prepare.sh`.
- `package/` `crossplane.yaml` and generated CRDs; `examples/`, `examples-generated/`, `tests/` uptest cases.
- `build/` the Crossplane build submodule.

## Build, test, lint

The build system is Crossplane's `build` git submodule (`.gitmodules`); clone with `--recurse-submodules` or run
`make submodules`. Commands from the Makefile and `.github/workflows/ci.yml` (every push to main and release-*, every pull
request):

- `make vendor vendor.check` then `make check-diff` (regenerates code and fails if the tree changes), `make -j2 test`
  (unit tests), `make -j2 build.all` (multi-arch package), `make local-deploy` (installs into a local control plane).
- Lint is golangci-lint (`.golangci.yml`, version in the workflow's `GOLANGCI_VERSION`); `make lint` also exists.
- Pull requests also run `make crddiff` and `make schema-version-diff` (breaking CRD and native-state schema changes).
- Code generation: `go run cmd/generator/main.go "$PWD"` (README); it fetches the native Terraform provider's schema,
  so Terraform stays below 1.6 (`TERRAFORM_VERSION`, enforced by the Makefile).

## Releases and versioning

Git tags are upstream's (latest `v0.20.0`); the fork adds none. Every push to main runs `publish-provider-package.yml`,
which builds the multi-arch xpkg and pushes it to `ghcr.io/jfillman/provider-upjet-github` (the `version` input of a
manual run overrides the version). `publish-provider-package-alt.yml` is upstream's manual publish (it needs Upbound
secrets this fork does not have).

## Rules

- Open pull requests against this fork (`gh pr create -R jfillman/provider-upjet-github --base main`), never upstream.
- Work from an approved spec. Issues are disabled here: questions go to the Hangar architect through an issue labelled
  `needs-architect` in `jfillman/hangar` (decisions for the owner: `needs-james`).
- One task, one pull request. Branch from `main`, never push to `main`, do not merge your own pull request. Follow
  CONTRIBUTING.md where there is one (none here; the Hangar default is `git commit -s`).
- No hardcoded cluster names or GitHub owners in code or config: they are configuration.
- Say what is true: done means demonstrated by the acceptance criteria. Name checks you skipped or that fail, and
  separate what you verified from what you assume.
- This repository is public: no account ids, bucket names, real identifiers or business reasoning in files, commit
  messages, pull request text or issues.

## Gotchas

- `PROJECT_REPO` in the Makefile and the Go module path stay `github.com/crossplane-contrib/provider-upjet-github`
  on purpose: changing them breaks the build (the Makefile comment explains). Registry owners are `?=` and point at the fork's GHCR.
- `make generate` ends with `patch-deterministic-external-name`, which patches the RepositoryFile controllers
  (`WithDeterministicExternalName`); a regeneration that skips the hook loses the fix.
- Merging from upstream can conflict in the Makefile and `.github/workflows/publish-provider-package*.yml`; keep the fork's
  GHCR publishing.
- `test.log` is tracked in the tree; do not add more logs.
