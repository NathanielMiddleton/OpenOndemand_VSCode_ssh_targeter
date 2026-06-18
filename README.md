# HPC SSH Session

An Open OnDemand interactive app that reserves a Slurm compute node and opens an
**SSH server on it that waits for your connection**. The server (`sshd`) runs
*inside* the Slurm job, so any shell you open through it is bound by the job's
CPU, memory, and GPU limits.

When the session is running, the app shows a ready-to-paste `~/.ssh/config`
block that tunnels through the login node, with per-OS setup steps (macOS,
Linux, Windows) and live job/node status.

```
 your machine --ssh--> Host <alias>
                         | ProxyJump <alias>-login
                +--------v------------------+     +--------------------------+
                |  login_to_hpc.corp.        |----> compute node             |
                |       wahooo.edu           |     | Slurm job -> sshd        |
                +----------------------------+     |   -> your shell (cgroup) |
                                                    +--------------------------+
```

## How it works

The job launches the system **`/usr/sbin/sshd`** in the foreground, inside the
allocation, on a free high port. Because `sshd` is a child of the job step and
the shell it spawns is a child of `sshd`, every shell and process you open
through it inherits the job's cgroup automatically -- no `pam_slurm_adopt`, no
extra daemon. `sshd` is started with a per-session host key and a minimal,
explicit set of options (key-only auth, `UsePAM=no`, `PasswordAuthentication=no`,
TCP forwarding allowed). It stays in the foreground (`-D`) so the batch_connect
session lives for the walltime.

The job publishes its chosen port two ways: in the Slurm job **`Comment`** (via
`scontrol update`, so a client `ProxyCommand`/automation can read it back with
`scontrol show job`) and in a small `connection.info` file the OnDemand view
reads to render the config block.

**Authentication.** `sshd` uses its default `~/.ssh/authorized_keys`, so the
same key/agent that gets you to the login node also authenticates the final hop
-- nothing extra lands on your machine and the generated config block needs no
`IdentityFile`. Key-only; no passwords, no PAM.

## Contents

```
hpc-ssh-session/
|-- manifest.yml          dashboard tile metadata
|-- form.yml              resources + SSH host alias
|-- submit.yml.erb        batch_connect submit config -> Slurm directives
|-- view.html.erb         connect panel: config block, per-OS tabs, status
|-- config.yml.example    site config template (login node, etc.)
|-- template/
|   |-- before.sh         minimal pre-hook
|   |-- script.sh.erb     pick port, publish in job Comment, run sshd
|   +-- after.sh          (no-op; readiness is the listening sshd)
|-- install.sh            deploy into an OnDemand apps directory
|-- INSTALL.md
|-- README.md
|-- CHANGELOG.md
|-- VERSION
+-- LICENSE
```

## Quick start

```bash
# login node is already set in config.yml.example
sudo ./install.sh
# or a personal sandbox app:
./install.sh --dest ~/ondemand/dev/hpc-ssh-session
```

The tile appears under **Interactive Apps -> Servers**.

## Using it (end user)

1. Open **HPC SSH Session**, choose resources and an SSH host alias, and launch.
2. When the card shows *Running*, open the connect panel.
3. Paste the `~/.ssh/config` block into your SSH config (the Windows / macOS /
   Linux tabs give the exact path and commands).
4. Run `ssh <your-alias>` -- or point any SSH-based tool at that host.

The session ends when you release it or the walltime expires.

## Configuration (`config.yml`)

| Key | Meaning | Default |
|---|---|---|
| `login_host` | the jump host users SSH through | `login_to_hpc.corp.wahooo.edu` |
| `cluster_name` | friendly name shown in instructions | `Wahooo HPC` |
| `remote_user_override` | use if compute SSH user != OOD username | (OOD user) |
| `extra_ssh_config` | extra lines added to the host block | none |

## Requirements

- Open OnDemand with batch_connect and a Slurm cluster.
- Compute nodes have the system `sshd` at `/usr/sbin/sshd` and `ssh-keygen`,
  and `sshd` can run from inside a job (your cluster's setup). Users must be able
  to set their own job `Comment` (`scontrol update`), which is standard.
- The in-job `sshd`'s (high) port must be reachable **from the login node** (for
  ProxyJump) -- only the login->node path needs it, not the user's machine.
- Users authenticate with their existing SSH key (the one that reaches the login
  node); `sshd` reads the default `~/.ssh/authorized_keys`.

## Validation done

YAML parses (`manifest`, `form`, `config`); shell scripts are valid bash; the
view's JavaScript passes a syntax check and the ERB config-block logic was
verified to emit a correct block (login-node ProxyJump + the in-job port). The
session script was exercised end-to-end against stubbed `scontrol`/`sshd`: it
picks a port, publishes it in the job `Comment`, writes `connection.info`, and
exec's `sshd` with the exact intended option set. Live behavior -- `sshd`
running inside the job and cgroup inheritance -- depends on your cluster; confirm
with `cat /proc/self/cgroup` in a shell opened through the session.
