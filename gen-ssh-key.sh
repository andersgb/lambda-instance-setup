#!/bin/bash
set -e

ssh-keygen -t ed25519 -C "andersgb@gmail.com"
echo "Public key (for github etc):"
cat ~/.ssh/id_ed25519.pub

eval $(ssh-agent -s)
ssh-add ~/.ssh/id_ed25519
