#!/bin/sh
set -e

cd "$(dirname "$0")"
lb clean --purge
lb config
lb build
