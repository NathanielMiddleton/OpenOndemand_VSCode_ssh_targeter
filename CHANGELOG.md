# Changelog

All notable changes to **HPC SSH Session**.

## 1.0.0

Initial release.

- Open OnDemand interactive (batch_connect) app that reserves a Slurm compute
  node and runs the system `sshd` on it that waits for connections.
- **In-job cgroup confinement:** the job launches `/usr/sbin/sshd` in the
  foreground inside the allocation, so shells opened through it inherit the
  job's CPU/memory/GPU limits. sshd uses a per-session host key and explicit,
  minimal options (key-only, UsePAM=no, PasswordAuthentication=no, TCP
  forwarding allowed).
- **Port discovery:** the job picks a free high port and publishes it in the
  Slurm job `Comment` via `scontrol update` (readable by a client
  `ProxyCommand`/automation), and in a `connection.info` file the view reads.
- Connect panel: a copyable `~/.ssh/config` block that tunnels through the
  login node (login_to_hpc.corp.wahooo.edu) via ProxyJump, per-OS setup tabs
  (Windows / macOS / Linux), and live job/node status with a walltime countdown.
- **Auth:** reuses the user's existing SSH key (sshd's default
  `~/.ssh/authorized_keys`). Key-only, no passwords.
- Admin `config.yml` (login host, cluster name, remote-user override, extra SSH
  lines), shipped as `config.yml.example`; `install.sh` for deployment.
