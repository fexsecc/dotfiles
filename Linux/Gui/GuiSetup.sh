#!/bin/sh
# -e — exit immediately if a command fails
# -u — treat unset variables as errors
# -x — print commands before executing them
set -eux

if [ "$(id -u)" -eq 0 ]; then
    echo "Error: this script must not be run as root." >&2
    exit 1
fi

# Change directory to the script's actual location
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$SCRIPT_DIR"

mkdir -p "$HOME/Downloads/" "$HOME/Documents/" "$HOME/Pictures/"
sudo mkdir -p /opt/
sudo chown -R $USER:$USER /opt/

# Make sure yay is installed
../InstallYay.sh

yay --needed -S \
    hyprland uwsm libnewt waybar \
    hyprpaper   hyprlock hypridle \
    dunst alacritty    network-manager-applet \
    pcmanfm-qt grim slurp wl-clipboard blueman \
    brightnessctl    darkman xdg-desktop-portal \
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk  \
    zathura zathura-pdf-mupdf mpv ungoogled-chromium-bin \
    pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber  \
    vesktop-bin pavucontrol pamixer otf-font-awesome gvfs-smb darkman \
    kvantum qt5-wayland  qt6-wayland papirus-icon-theme power-profiles-daemon \
    qemu-desktop libvirt virt-manager git base-devel dnsmasq edk2-ovmf nftables\
    mesa-utils libnotify mpd playerctl wayscriber-bin wayscriber-configurator

# NOTE: cannot use for root owned dirs! (e.g. /etc/conf.d)
CopyConfig() {
    TargetFile=$1
    MainPath="./${TargetFile}"
    DestinationDir=$2
    # Extracts just the filename from the path if $3 is empty
    OutputFileName=${3:-$(basename "$TargetFile")}

    mkdir -p "$DestinationDir"
    cp "$MainPath" "${DestinationDir}/${OutputFileName}"
    # Strip CRLF if needed
    sed -i 's/\r$//' "${DestinationDir}/${OutputFileName}"
}

# alacritty config
cp -r ./alacritty/ "$XDG_CONFIG_HOME/"
# set default to light
ln -sf "$XDG_CONFIG_HOME/alacritty/light.toml" "$XDG_CONFIG_HOME/alacritty/theme.toml"


# hyprland config
cp -r ./hypr/ "$XDG_CONFIG_HOME/"
cp ../../Assets/nasa.jpg "$XDG_CONFIG_HOME/hypr/"
cp ../../Assets/morfeu.jpg "$XDG_CONFIG_HOME/hypr/"
cp -r ./waybar/ "$XDG_CONFIG_HOME/"
## hyprland plugins
mkdir -p "$XDG_CONFIG_HOME/hypr/plugins/"
cd "$XDG_CONFIG_HOME/hypr/plugins/"
if [ ! -d "$XDG_CONFIG_HOME/hypr/plugins/split-monitor-workspaces" ]; then
    git clone https://github.com/zjeffer/split-monitor-workspaces
else
    cd -
    cd "$XDG_CONFIG_HOME/hypr/plugins/split-monitor-workspaces/"
    git pull
    cd -
fi
cp ./misc/zprofile "$HOME/.zprofile"
systemctl --user enable hypridle.service
systemctl --user enable hyprpaper.service
sudo usermod -aG video,input $USER
echo "[*] Reboot is required for groups to refresh"

# wayscriber drawing and screenshots
systemctl --user enable --now wayscriber.service
CopyConfig "./misc/wayscriber/config.toml" "$XDG_CONFIG_HOME/wayscriber/"

# dunst notification daemon
CopyConfig "./misc/dunstrc" "$XDG_CONFIG_HOME/dunst" "dunstrc"

# darkman - switch between light/dark mode depending on sunset
CopyConfig "./misc/darkman/config.yaml" "$XDG_CONFIG_HOME/darkman"
# For some reason uses XDG_DATA_HOME
CopyConfig "./misc/darkman/scripts/change_theme.sh" "$XDG_DATA_HOME/darkman"
systemctl --user enable darkman.service
systemctl --user restart darkman.service

# xdg-mime defaults for xdg-open
CopyConfig "./misc/mimeapps.list" "$XDG_CONFIG_HOME"

# ungoogled-chromium always incognito mode, set to 0 and restart to upgrade extensions
sudo mkdir -p /etc/chromium/policies/managed
sudo tee /etc/chromium/policies/managed/incognito.json >/dev/null <<'EOF'
{
  "IncognitoModeAvailability": 2
}
EOF

# Audio
systemctl --user enable --now pipewire pipewire-pulse wireplumber

# pcmanfm-qt config
CopyConfig "./misc/pcmanfm-qt/settings.conf" "$XDG_CONFIG_HOME/pcmanfm-qt/default/"
sed -i s/user123/$USER/g "$XDG_CONFIG_HOME/pcmanfm-qt/default/settings.conf"
# file picker bookmarks
CopyConfig "./misc/gtk-3.0/bookmarks" "$XDG_CONFIG_HOME/gtk-3.0/"
sed -i s/user123/$USER/g "$XDG_CONFIG_HOME/gtk-3.0/bookmarks"

# virt-manager QEMU/KVM setup
sudo systemctl enable libvirtd
sudo usermod -aG libvirt,kvm $USER

# udev rules for laptops
sudo cp ./misc/99-power-profiles.rules /etc/udev/rules.d/

# zathura config
CopyConfig "./misc/zathurarc" "$XDG_CONFIG_HOME/zathura/"
