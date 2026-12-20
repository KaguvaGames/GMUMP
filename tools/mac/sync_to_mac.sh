#!/bin/bash
# Copies the repo (no build outputs) from this laptop to the Mac mini (~/Github/GMUMP).
set -e
cd "$(dirname "$0")/../../.."
tar cf - --exclude=out --exclude='_work*' --exclude='*.zip' --exclude='*.xcframework' --exclude=.git GMUMP \
  | ssh macmini 'mkdir -p ~/Github && cd ~/Github && tar xmf -'
