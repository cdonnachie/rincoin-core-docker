#!/bin/sh
# rincoin-cli in this container, pointed at the node's data directory.
#
# Without -datadir it looks for $HOME/.rincoin, which does not exist: the container runs as an
# unprivileged user and the only writable path is the mounted data volume. The directory also
# gives the CLI the chain, RPC port and credentials from the configuration. It is passed first,
# so an explicit -datadir later on the command line still wins.
exec rincoin-cli-bin -datadir="${RIN_DATA:-/data/rincoin}" -conf="${RIN_DATA:-/data/rincoin}/rincoin.conf" "$@"
