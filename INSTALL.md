# Installing HPC SSH Session

## 1. Deploy the app

Run the installer from the unpacked package directory.

**System app** (visible to all users):

```bash
sudo ./install.sh
# installs to /var/www/ood/apps/sys/hpc-ssh-session
# login node is already set in config.yml.example; override with --login if needed
```

**Personal sandbox app** (for testing):

```bash
./install.sh --dest ~/ondemand/dev/hpc-ssh-session
```

Installer options:

| Option | Meaning |
|---|---|
| `--dest DIR` | install location (default `/var/www/ood/apps/sys/<name>`) |
| `--name NAME` | app directory name (default `hpc-ssh-session`) |
| `--login HOST` | override `login_host` in `config.yml` |
| `--force` | overwrite an existing `config.yml` |

The installer copies the app files, creates a live `config.yml` from
`config.yml.example` (without clobbering an existing one), optionally sets the
login host, and runs best-effort YAML/Ruby/bash syntax checks.

## 2. Configure

Edit the installed `config.yml` if the defaults need changing:

```yaml
login_host: "login_to_hpc.corp.wahooo.edu"   # the jump host users SSH through
cluster_name: "Wahooo HPC"
# remote_user_override: ""            # if compute SSH user != OOD username
# extra_ssh_config:
#   - "ForwardAgent yes"
```

## 3. Verify before publishing

On the OnDemand host, confirm the view parses as Ruby:

```bash
cd <install dir>
erb -x -T - view.html.erb | ruby -c     # expect: Syntax OK
ruby -ryaml -e 'YAML.load_file("config.yml")'   # no output = OK
```

## 4. Cluster prerequisites

- **Compute nodes** have the system `sshd` at `/usr/sbin/sshd` and `ssh-keygen`.
  The job runs `sshd` in the foreground inside the allocation. (If your
  `sshd` path differs, edit `template/script.sh.erb`.)
- **Job Comment:** the job publishes its port via `scontrol update JobId=...
  Comment=<port>`. Users must be allowed to update their own job's comment
  (standard on most clusters).
- **Networking:** the in-job `sshd` listens on a high (unprivileged) port and
  must be reachable **from the login node** (for ProxyJump). The user's machine
  reaches the node only through the login node, so only the login->node path
  needs the port open. If your site firewalls inter-node or login-to-node high
  ports, allow them (or a range).
- **Auth:** users connect with their existing SSH key; `sshd` reads the default
  `~/.ssh/authorized_keys`.

## 5. Test

1. Launch the app from the dashboard with a short walltime.
2. When it shows *Running*, open the Connect panel, copy the config block into
   your SSH config, and run `ssh <your-alias>`.
3. In the shell you land in on the node, confirm containment:
   ```bash
   cat /proc/self/cgroup        # should show the Slurm job's cgroup path
   nproc; free -g               # should reflect the allocation, not the node
   ```

## Upgrading

Re-run `install.sh` (with `--dest`/`--name` matching your prior install). It
overwrites the app files but preserves your `config.yml` unless you pass
`--force`.

## Uninstall

```bash
sudo rm -rf /var/www/ood/apps/sys/hpc-ssh-session
```
