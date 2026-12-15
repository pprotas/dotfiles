# Machine type comes from brew.sh, which stores it in ~/.config/dotfiles/machine
machine = ENV['MACHINE_TYPE'] || (File.read(File.expand_path('~/.config/dotfiles/machine')).strip rescue nil)

# Always installed packages
# =========================
cask '1password'
cask 'adguard'
cask 'bettermouse'
cask 'firefox'
cask 'ghostty'
cask 'keepassxc'
cask 'middle'
cask 'qlmarkdown'
cask 'rex-app'
cask 'spotify'
cask 'syncthing-app'
cask 'syntax-highlight'
cask 'tailscale-app'

brew 'coreutils'
brew 'difftastic'
brew 'direnv'
brew 'duti'
brew 'fzf'
brew 'git-delta'
brew 'gh'
brew 'lazygit'
brew 'mise'
brew 'neovim', args: ['HEAD']
brew 'pi-coding-agent'
brew 'pure'
brew 'revdiff'
brew 'ripgrep'
brew 'stow'
brew 'tree-sitter-cli'
brew 'uv'
brew 'zoxide'
brew 'zsh-completions'

# Personal machine packages
# =========================
if machine == 'personal'
  cask 'antigravity-cli'
end

# Work machine packages
# =====================
if machine == 'work'
  cask 'aws-vpn-client'
  cask 'figma'
  cask 'gcloud-cli'
  cask 'linear'
  cask 'orbstack'
  cask 'slack'

  brew 'awscli'
  brew 'dagger/tap/dagger'
  brew 'glab'
  brew 'googleworkspace-cli'
  brew 'snowflake-cli'
end
