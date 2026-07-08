#!/usr/bin/env bash
set -euo pipefail

echo "==> Detecting OS/package manager..."

if command -v pacman >/dev/null 2>&1; then
  PM="pacman"
elif command -v apt >/dev/null 2>&1; then
  PM="apt"
elif command -v dnf >/dev/null 2>&1; then
  PM="dnf"
elif command -v yum >/dev/null 2>&1; then
  PM="yum"
else
  PM="unknown"
fi

echo "==> Package manager: $PM"

install_base_packages() {
  case "$PM" in
    pacman)
      sudo pacman -Syu --needed --noconfirm \
        curl git unzip fontconfig python python-pip python-pipx \
        starship fastfetch hyfetch ttf-jetbrains-mono-nerd
      ;;
    apt)
      sudo apt update
      sudo apt install -y \
        curl git unzip fontconfig python3 python3-pip pipx
      ;;
    dnf)
      sudo dnf install -y \
        curl git unzip fontconfig python3 python3-pip pipx
      ;;
    yum)
      sudo yum install -y \
        curl git unzip fontconfig python3 python3-pip
      python3 -m pip install --user pipx || true
      ;;
    *)
      echo "Unsupported package manager. Install curl, git, python3, pipx, starship, fastfetch, and hyfetch manually."
      exit 1
      ;;
  esac
}

install_starship_if_missing() {
  if ! command -v starship >/dev/null 2>&1; then
    echo "==> Installing Starship..."
    curl -sS https://starship.rs/install.sh | sh -s -- -y
  else
    echo "==> Starship already installed."
  fi
}

install_fastfetch_if_missing() {
  if command -v fastfetch >/dev/null 2>&1; then
    echo "==> Fastfetch already installed."
    return
  fi

  echo "==> Trying to install Fastfetch..."

  case "$PM" in
    pacman)
      sudo pacman -S --needed --noconfirm fastfetch
      ;;
    apt)
      sudo apt install -y fastfetch || echo "Fastfetch not available from apt on this OS."
      ;;
    dnf)
      sudo dnf install -y fastfetch || echo "Fastfetch not available from dnf on this OS."
      ;;
    yum)
      sudo yum install -y fastfetch || echo "Fastfetch not available from yum on this OS."
      ;;
  esac
}

install_hyfetch_if_missing() {
  if command -v hyfetch >/dev/null 2>&1; then
    echo "==> HyFetch already installed."
    return
  fi

  echo "==> Installing HyFetch with pipx..."
  python3 -m pipx ensurepath || true
  python3 -m pipx install hyfetch || true
}

install_nerd_font_if_missing() {
  if fc-match "JetBrainsMono Nerd Font" | grep -qi "JetBrains"; then
    echo "==> JetBrainsMono Nerd Font already available."
    return
  fi

  if [[ "$PM" == "pacman" ]]; then
    sudo pacman -S --needed --noconfirm ttf-jetbrains-mono-nerd
  else
    echo "==> Nerd Font not installed automatically on this OS."
    echo "    On remote SSH servers, this is fine."
    echo "    On a desktop/laptop, install JetBrainsMono Nerd Font manually if icons look broken."
  fi
}

write_starship_config() {
  echo "==> Writing Starship config..."

  mkdir -p "$HOME/.config"

  cat > "$HOME/.config/starship.toml" <<'EOF'
format = """
${custom.osicon}\
$username\
$hostname\
[](bg:cyan fg:black)\
$directory\
[](fg:cyan) 
"""

add_newline = true

[custom.osicon]
command = '''
. /etc/os-release 2>/dev/null
case "$ID" in
  endeavouros) echo "" ;;
  arch) echo "" ;;
  alpine) echo "" ;;
  manjaro) echo "" ;;
  raspbian|raspios) echo "" ;;
  ubuntu) echo "" ;;
  debian) echo "" ;;
  rocky|rockylinux) echo "" ;;
  almalinux) echo "" ;;
  fedora) echo "" ;;
  centos) echo "" ;;
  opensuse*|suse) echo "" ;;
  kali) echo "" ;;
  nixos) echo "" ;;
  slackware) echo "" ;;
  freebsd) echo "" ;;
  alpine) echo "" ;;
  *) echo "" ;;
esac
'''
when = "true"
style = "bg:cyan fg:purple"
format = "[ $output ]($style)"

[username]
show_always = true
style_user = "bg:cyan fg:black"
style_root = "bg:red fg:white"
format = "[$user]($style)"

[hostname]
ssh_only = false
style = "bg:cyan fg:black"
format = "[@$hostname ]($style)"

[directory]
style = "bg:cyan fg:black"
format = "[ $path ]($style)"
truncation_length = 1
truncate_to_repo = false
home_symbol = "~"

[character]
disabled = true
EOF
}

enable_starship_shells() {
  echo "==> Enabling Starship for bash..."

  touch "$HOME/.bashrc"

  if ! grep -q 'starship init bash' "$HOME/.bashrc"; then
    cat >> "$HOME/.bashrc" <<'EOF'

# Starship prompt
eval "$(starship init bash)"
EOF
  fi

  if [[ -f "$HOME/.zshrc" ]]; then
    echo "==> Enabling Starship for zsh..."
    if ! grep -q 'starship init zsh' "$HOME/.zshrc"; then
      cat >> "$HOME/.zshrc" <<'EOF'

# Starship prompt
eval "$(starship init zsh)"
EOF
    fi
  fi
}

add_fetch_aliases() {
  echo "==> Adding fetch aliases..."

  touch "$HOME/.bashrc"

  if ! grep -q "alias ff=" "$HOME/.bashrc"; then
    cat >> "$HOME/.bashrc" <<'EOF'

# Fetch aliases
alias ff='fastfetch'
alias hf='hyfetch'
alias transfetch='hyfetch --preset transgender'
EOF
  fi

  if [[ -f "$HOME/.zshrc" ]] && ! grep -q "alias ff=" "$HOME/.zshrc"; then
    cat >> "$HOME/.zshrc" <<'EOF'

# Fetch aliases
alias ff='fastfetch'
alias hf='hyfetch'
alias transfetch='hyfetch --preset transgender'
EOF
  fi
}

install_base_packages
install_starship_if_missing
install_fastfetch_if_missing
install_hyfetch_if_missing
install_nerd_font_if_missing
write_starship_config
enable_starship_shells
add_fetch_aliases

echo
echo "==> Done."
echo "Restart your terminal, or run:"
echo "source ~/.bashrc"
echo
echo "Test with:"
echo "starship explain"
echo "fastfetch"
echo "hyfetch"
