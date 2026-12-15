#!/bin/bash
set -e

echo "[install] INFO: Installation started"

~/dotfiles/brew.sh

# Real dirs so stow links their children instead of folding the directory:
# AWS VPN Client rejects a symlinked log path, and rex writes generated
# runtime state (ssh_config, terminfo-hosts) alongside init.lua.
mkdir -p ~/.config/rex
stow -d ~/dotfiles -t ~ files

rex terminfo setup
rex skill setup

~/dotfiles/osconfig.sh

echo "[install] INFO: Installation finished"
