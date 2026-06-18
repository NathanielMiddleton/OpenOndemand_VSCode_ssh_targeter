#!/bin/bash
# Runs first on the compute node (sourced by OnDemand before script.sh).
#
# Export `port` here so OnDemand writes it into the session's connection file
# and makes it available to view.html.erb as <%= port %>. This is the native
# batch_connect mechanism (host + port are default conn_params), and it avoids
# any race: the view only renders connection info once it exists.
export port
port="$(find_port "${host}")"

# Publish the port in the job's Comment too, so a client ProxyCommand or other
# automation can discover it via `scontrol show job ... | grep Comment`.
scontrol update JobId="${SLURM_JOB_ID}" Comment="${port}" 2>/dev/null \
  || echo "WARN: could not set job Comment (port=${port})" >&2
