# Wonderland's Gitea, from upstream CI/CD Goat 1.2.7 `gitea/Dockerfile`: Gitea plus the Python that
# runs upstream's provisioner (giteacasc), with /setup/run.sh as the entrypoint. Upstream's build
# (gitea/gitea:1.16.5, pipenv 2022.8.30 and a 2023 Pipfile.lock) no longer builds as written, so
# this one runs on the current Gitea release and takes the provisioner's four Python libraries
# (requests, click, pyyaml, gitpython) from Alpine's packages. See UPSTREAM.md.
# gitea/gitea:28.4.0, pinned to its multi-arch digest as resolved on 2026-12-04.
FROM gitea/gitea:28.4.0@sha256:aa90e8f00b755b0d665214ab9c14447ea44d3190dbe6b6d0cb46cd9c4f55d309

ENV PYTHONUNBUFFERED=1

RUN apk add --no-cache python3 py3-requests py3-click py3-yaml py3-gitpython && \
    python3 --version

COPY . /setup/
# Upstream ships each repository's history as `not.git` and renames it to `.git` with its
# `rename.py git` before building the image; this lab builds straight from the checkout, so the
# rename happens here. `check_git.py` (upstream's guard) then passes as it does upstream.
RUN mv /setup/repositories/duchess/not.git /setup/repositories/duchess/.git
RUN /setup/check_git.py && chmod 755 /setup/giteacasc/askpass.py /setup/run.sh /setup/flag.sh /setup/duchess-solve.sh
COPY --chown=git:git app.ini /data/gitea/conf/

ENTRYPOINT ["/setup/run.sh"]
