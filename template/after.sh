#!/bin/bash
# Nothing extra to wait for: the session is ready once sshd is listening on the
# node. SSH reachability depends on the cluster's network (login host -> node),
# which is independent of this job.
