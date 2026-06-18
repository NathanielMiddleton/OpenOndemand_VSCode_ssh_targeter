#!/bin/bash
#
# install.sh — install the "HPC SSH Session" Open OnDemand app.
#
# Copies the app into an OnDemand apps directory and sets up the site config.
# Safe to re-run: it will not clobber an existing config.yml.
#
# Usage:
#   ./install.sh [--dest DIR] [--name NAME] [--login HOST] [--force]
#
#   --dest DIR    Where to install (default: /var/www/ood/apps/sys/<name>).
#                 For a personal sandbox app use e.g. ~/ondemand/dev/<name>.
#   --name NAME   Directory name for the app (default: hpc-ssh-session).
#   --login HOST  Pre-fill login_host in config.yml (otherwise edit it after).
#   --force       Overwrite an existing config.yml.
#   -h, --help
#
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="hpc-ssh-session"
DEST=""
LOGIN_HOST=""
FORCE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dest)  DEST="$2"; shift 2;;
    --name)  APP_NAME="$2"; shift 2;;
    --login) LOGIN_HOST="$2"; shift 2;;
    --force) FORCE=1; shift;;
    -h|--help) sed -n '2,20p' "$0"; exit 0;;
    *) echo "Unknown option: $1" >&2; exit 1;;
  esac
done

[[ -z "$DEST" ]] && DEST="/var/www/ood/apps/sys/${APP_NAME}"

echo "Installing 'HPC SSH Session' -> ${DEST}"

# 1. Create destination and copy the app files (not the installer/docs meta).
mkdir -p "${DEST}/template"
for f in manifest.yml form.yml submit.yml.erb view.html.erb config.yml.example; do
  install -m 0644 "${SRC_DIR}/${f}" "${DEST}/${f}"
done
for f in before.sh script.sh.erb after.sh; do
  install -m 0755 "${SRC_DIR}/template/${f}" "${DEST}/template/${f}"
done

# 2. Set up the live config.yml from the example (don't clobber unless --force).
if [[ -f "${DEST}/config.yml" && "${FORCE}" -ne 1 ]]; then
  echo "  Keeping existing config.yml (use --force to overwrite)."
else
  install -m 0644 "${SRC_DIR}/config.yml.example" "${DEST}/config.yml"
  echo "  Created config.yml from the example template."
fi

# 3. Optionally pre-fill the login host.
if [[ -n "${LOGIN_HOST}" ]]; then
  # Replace the login_host value line in the live config.
  sed -i "s|^login_host:.*|login_host: \"${LOGIN_HOST}\"|" "${DEST}/config.yml"
  echo "  Set login_host = ${LOGIN_HOST}"
fi

# 4. Validate ERB/YAML if the tools are present (non-fatal).
echo "Validating…"
if command -v ruby >/dev/null 2>&1; then
  if command -v erb >/dev/null 2>&1; then
    if erb -x -T - "${DEST}/view.html.erb" | ruby -c >/dev/null 2>&1; then
      echo "  view.html.erb: Ruby syntax OK"
    else
      echo "  WARNING: view.html.erb failed Ruby syntax check" >&2
    fi
  fi
  ruby -ryaml -e 'YAML.load_file(ARGV[0])' "${DEST}/config.yml" 2>/dev/null \
    && echo "  config.yml: YAML OK" || echo "  WARNING: config.yml not valid YAML" >&2
fi
for s in before.sh script.sh.erb after.sh; do
  # script.sh.erb has no ERB tags; before/after are plain bash.
  bash -n "${DEST}/template/${s}" 2>/dev/null && echo "  template/${s}: bash OK" \
    || echo "  NOTE: ${s} not checkable as-is (expected for ERB)" 
done

cat <<DONE

Installed to: ${DEST}

Next steps:
  1. Edit ${DEST}/config.yml and set 'login_host' to your jump host
     (and cluster_name, optional remote_user_override, extra_ssh_config).
  2. The tile appears under Interactive Apps -> Servers in the dashboard.
  3. Compute nodes need /usr/sbin/sshd and ssh-keygen; users must be able to
     set their job Comment (scontrol update); and the in-job sshd's port must
     be reachable from the login host (normal HPC topology).

See README.md and INSTALL.md in the package for details.
DONE
