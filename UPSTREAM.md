# Upstream

This lab is a **faithful split** of one challenge — **Duchess** — from CI/CD Goat. It reproduces
upstream's Gitea host and repository so upstream's own
[`solutions/duchess.md`](https://github.com/cider-security-research/cicd-goat/blob/main/solutions/duchess.md)
works step for step. It is not a reinterpretation.

| What | Source | Licence |
| --- | --- | --- |
| The "Duchess" challenge (a PyPI token leaked in a repository's git history) | [CI/CD Goat](https://github.com/cider-security-research/cicd-goat) by Cider Security (now Palo Alto Networks), tag **1.2.7** (commit `0ed10925f3983857cf219b2ac1c327b861fcccca`) | Apache-2.0 |
| The `duchess` repository's content and history (upstream's copy of [PyJWT](https://github.com/jpadilla/pyjwt)) | vendored by CI/CD Goat as `gitea/repositories/duchess` | MIT (`build/gitea/repositories/duchess/LICENSE`) |
| Security class | [OWASP CICD-SEC-6: Insufficient Credential Hygiene](https://owasp.org/www-project-top-10-ci-cd-security-risks/CICD-SEC-06-Insufficient-Credential-Hygiene) | — |

## What is vendored from upstream

Duchess lives on CI/CD Goat's **Gitea** host, so this lab vendors upstream's `gitea/` directory as
`build/gitea/`, verbatim except where noted below:

- `Dockerfile` — upstream's recipe (Gitea + the Python that runs the provisioner + `run.sh` as
  entrypoint), rebuilt on the current Gitea release (see deviation 4)
- `app.ini` — Gitea's configuration, unchanged (public browsing, registration open)
- `run.sh` — the entrypoint: start Gitea, create the `red_queen` admin, run the provisioner
- `giteacasc/` — upstream's Gitea configuration-as-code provisioner, unchanged
- `check_git.py` — upstream's build guard, unchanged
- `gitea.yaml` — the provisioning file, cut down to the Duchess slice (see deviation 2)
- `repositories/duchess/` — the repository, with its full 696-commit history as upstream ships it
  (the `not.git` directory). The leak is upstream's: commit `43f216c` ("." by Asaf) adds `.pypirc`
  with the token, commit `3259534` ("remove pypi token") removes it, and 102 commits follow.

## Deviations (only what Isoloom / the launcher require)

1. **Per-player flag.** Upstream bakes one fixed PyPI token into the history. Here the flag is
   issued per player and mounted by the launcher as a file; `build/gitea/flag.sh` (new, called from
   `run.sh` before the push) replaces the `password` value of `.pypirc` in the commits that carry
   it. Authors, dates and messages are untouched; the commit ids from the leak onwards change, so
   the commit id printed in upstream's solution differs. An offline start (local, CI) mounts no
   flag and writes the lab's inert development placeholder (`.ctf/objectives.json` `dev`) the same
   way. Upstream's own token is never served; it only remains inside the vendored `not.git`.
2. **Only the Duchess slice is provisioned.** `gitea.yaml` keeps the player's account
   (`thealice` / `thealice`) and the `Wonderland` organisation with its public `duchess`
   repository. The other challenges' users, repositories, teams and webhooks are left out, and
   only `repositories/duchess` is vendored.
3. **Ports.** Gitea's web port (3000) is published on a dynamic host port (`publish: true`), so two
   labs never collide. Upstream publishes it on `localhost:3000`; where upstream's solution says
   `http://localhost:3000/`, use the address the lab page shows (the clone URL Gitea prints on the
   repository page follows the address in the browser, so it is right too).
4. **A current build.** Upstream's image (`gitea/gitea:1.16.5`, pipenv 2022.8.30, a 2023
   `Pipfile.lock`) no longer builds as written: its unpinned setuptools breaks that pipenv. The lab
   runs on the current Gitea release instead (`gitea/gitea:28.4.0`, pinned by digest) and takes the
   provisioner's four Python libraries from Alpine's packages, so `Pipfile` and `Pipfile.lock` are
   not vendored. One line of `giteacasc/gitea.py` changes with it: the provisioner's admin token
   now asks for a scope, which current Gitea requires. Upstream renames each repository's
   `not.git` to `.git` with `rename.py` before building; this lab builds from the checkout, so the
   Dockerfile does that rename. Nothing in the challenge depends on the Gitea version: the
   solution only clones the repository and reads its history.
5. **Self-check.** `build/gitea/duchess-solve.sh` (new, run as an Isoloom in-machine check) is
   upstream's `tests/test_duchess.py`: clone `Wonderland/duchess` from Gitea and assert the token
   is in the `.pypirc` of a past commit. It finds the leaking commit instead of hard-coding its id
   (per-player histories differ) and never prints the token.
6. **Brief.** `.ctf/brief.md` lists the player's starting account, as the launcher shows it.

Everything else — Gitea, its configuration, the provisioner, the organisation and
repository names, the repository's content and history, the leak and its "fix" — is upstream's.

## The upstream mechanic

Secrets pushed to an SCM by mistake are readable by anyone with read access. Removing the secret
from the branch leaves it in past commits. Clone `Wonderland/duchess`, run a secret scanner over
the history (`gitleaks detect -v`) and take the PyPI upload token it reports in `.pypirc`.
