#!/bin/bash

# =================================================================================================
# Linux System Configuration Wizard v2.7
# =================================================================================================

RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m' BLUE='\033[0;34m'
CYAN='\033[0;36m' PURPLE='\033[0;35m' BOLD='\033[1m' RESET='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$HOME/.linux-config-wizard.log"
ASSETS_DIR="$SCRIPT_DIR/Assets"
ASSET_MARKER="$HOME/.linux-config-wizard.assets-synced"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
declare -A SYSTEM_INFO
declare -A TOOLS

TOOLS[zsh]="Modern Z shell"
TOOLS[fish]="User-friendly shell"
TOOLS[curl]="Transfer data tool"
TOOLS[wget]="Download files"
TOOLS[git]="Version control"
TOOLS[docker.io]="Container platform"
TOOLS[net-tools]="Network tools"
TOOLS[build-essential]="Development tools"
TOOLS[python3]="Python 3"
TOOLS[python3-pip]="Python package manager"
TOOLS[figlet]="ASCII art generator"
TOOLS[lolcat]="Rainbow text"

init_log() {
    umask 077
    echo "=== Linux Config Wizard Started: $TIMESTAMP ===" >> "$LOG_FILE"
}

log() {
    echo "[$TIMESTAMP] $1" >> "$LOG_FILE"
}

status_msg() {
    case $1 in
        "INFO")    echo -e "${BLUE}[INFO] $2${RESET}" ;;
        "DONE")    echo -e "${GREEN}[DONE] $2${RESET}" ;;
        "FAILED")  echo -e "${RED}[FAILED] $2${RESET}" ;;
        "WARNING") echo -e "${YELLOW}[WARNING] $2${RESET}" ;;
        "ASK")     echo -e "${CYAN}[ASK] $2${RESET}" ;;
    esac
    log "$1: $2"
}

error_exit() {
    status_msg "FAILED" "$1"
    exit 1
}

confirm_action() {
    local prompt="$1" default="${2:-y}" yn
    while true; do
        if [[ "$default" == "y" ]]; then
            read -p "$(echo -e "${CYAN}[ASK] $prompt [Y/n]: ${RESET}") " yn
            case $yn in [Yy]*|"") return 0 ;; [Nn]*) return 1 ;; esac
        else
            read -p "$(echo -e "${CYAN}[ASK] $prompt [y/N]: ${RESET}") " yn
            case $yn in [Yy]*) return 0 ;; [Nn]*|"") return 1 ;; esac
        fi
    done
}

print_banner() {
    clear
    echo -e "${BOLD}${PURPLE}"
    if command -v figlet >/dev/null 2>&1; then
        figlet "Linux Config" || echo "Linux Config Wizard"
    else
        echo "██      ██ ███    ██ ██    ██ ██   ██      ██████  ██████  ███    ██ ███████ ██  ██████  "
        echo "██      ██ ████   ██ ██    ██  ██ ██      ██      ██    ██ ████   ██ ██      ██ ██       "
        echo "██      ██ ██ ██  ██ ██    ██   ███       ██      ██    ██ ██ ██  ██ █████   ██ ██   ███ "
        echo "██      ██ ██  ██ ██ ██    ██  ██ ██      ██      ██    ██ ██  ██ ██ ██      ██ ██    ██ "
        echo "███████ ██ ██   ████  ██████  ██   ██      ██████  ██████  ██   ████ ██      ██  ██████  "
    fi
    echo "Advanced System Configuration Tool v2.7"
    echo -e "${RESET}"
    echo
}

print_modern_table() {
    local title="$1"; shift
    local -a labels=("$@")
    local values=()
    local line

    while IFS= read -r line; do
        values+=("$line")
    done

    local max_label=0 max_value=0 i
    for i in "${!labels[@]}"; do
        ((${#labels[i]} > max_label)) && max_label=${#labels[i]}
        ((${#values[i]} > max_value)) && max_value=${#values[i]}
    done

    local total_width=$((max_label + max_value + 7))
    local border
    border=$(printf '─%.0s' $(seq 1 "$total_width"))
    local title_padding=$(( (total_width - ${#title} - 2) / 2 ))

    echo
    printf "${BOLD}${CYAN}╭%s╮${RESET}\n" "$border"
    printf "${BOLD}${CYAN}│${RESET} %*s%s%*s${BOLD}${CYAN}│${RESET}\n" \
        "$title_padding" "" "$title" "$((total_width - ${#title} - 2 - title_padding))" ""
    printf "${BOLD}${CYAN}├%s┤${RESET}\n" "$border"

    for i in "${!labels[@]}"; do
        printf "${BOLD}${CYAN}│${RESET} %*s : %-${max_value}s ${BOLD}${CYAN}│${RESET}\n" \
            "$max_label" "${labels[i]}" "${values[i]}"
    done

    printf "${BOLD}${CYAN}╰%s╯${RESET}\n" "$border"
    echo
}

detect_system_info_silent() {
    SYSTEM_INFO[hostname]=$(hostname 2>/dev/null || echo "Unknown")
    SYSTEM_INFO[distro]=$(lsb_release -ds 2>/dev/null || grep PRETTY_NAME /etc/os-release | cut -d'"' -f2 || echo "Unknown")
    SYSTEM_INFO[sys_type]=$(uname -s)
    SYSTEM_INFO[version]=$(lsb_release -rs 2>/dev/null || grep VERSION_ID /etc/os-release | cut -d'"' -f2 || echo "Unknown")
    SYSTEM_INFO[kernel]=$(uname -r)
    SYSTEM_INFO[shell]="${SHELL##*/}"
    SYSTEM_INFO[de]=$(echo "${XDG_CURRENT_DESKTOP:-CLI}" | tr '[:lower:]' '[:upper:]')
    SYSTEM_INFO[disk]=$(df -h / | tail -1 | awk '{printf "%s, %s/%s used (%s)", $2, $3, $2, $5}')
    SYSTEM_INFO[ram]=$(free -h | awk '/^Mem:/ {printf "%s total, %s used, %s available", $2, $3, $7}')
    SYSTEM_INFO[ip]=$(hostname -I 2>/dev/null | awk '{print $1}' || ip route get 1.1.1.1 2>/dev/null | awk '{print $7;exit}' || echo "Unknown")
    SYSTEM_INFO[user]=$(whoami)
    return 0
}

detect_system_info() {
    print_banner
    local labels=(
        "Computer Name"
        "Distribution"
        "System Type"
        "Version"
        "Kernel"
        "Default Shell"
        "Desktop Environment"
        "Ram Usage"
        "Disk Usage"
        "IP Address"
        "Current User"
    )
    printf '%s\n' \
        "${SYSTEM_INFO[hostname]}" \
        "${SYSTEM_INFO[distro]}" \
        "${SYSTEM_INFO[sys_type]}" \
        "${SYSTEM_INFO[version]}" \
        "${SYSTEM_INFO[kernel]}" \
        "${SYSTEM_INFO[shell]}" \
        "${SYSTEM_INFO[de]}" \
        "${SYSTEM_INFO[ram]}" \
        "${SYSTEM_INFO[disk]}" \
        "${SYSTEM_INFO[ip]}" \
        "${SYSTEM_INFO[user]}" |
    print_modern_table "System Information" "${labels[@]}"
}

detect_package_manager() {
    if command -v apt >/dev/null 2>&1; then
        echo "apt"
    elif command -v dnf >/dev/null 2>&1; then
        echo "dnf"
    elif command -v pacman >/dev/null 2>&1; then
        echo "pacman"
    elif command -v zypper >/dev/null 2>&1; then
        echo "zypper"
    else
        echo "apt"
    fi
}

sync_assets() {
    local need_fonts_sync=false
    local need_wall_sync=false

    # Assets root must exist
    if [[ ! -d "$ASSETS_DIR" ]]; then
        status_msg "WARNING" "[Sync] No Assets directory, skipping"
        return 0
    fi

    # ----- Fonts -----
    if [[ -d "$ASSETS_DIR/Fonts" ]]; then
        # Check if there are any ttf/otf files already in ~/.local/share/fonts
        if [[ ! -d "$HOME/.local/share/fonts" ]] || \
           [[ -z "$(find "$HOME/.local/share/fonts" -type f \( -iname '*.ttf' -o -iname '*.otf' \) 2>/dev/null)" ]]; then
            need_fonts_sync=true
        fi
    fi

    # ----- Wallpapers -----
    if [[ -d "$ASSETS_DIR/Wallpapers" ]]; then
        if [[ ! -d "$HOME/Pictures/myWall" ]] || \
           [[ -z "$(find "$HOME/Pictures/myWall" -maxdepth 1 -type f 2>/dev/null)" ]]; then
            need_wall_sync=true
        fi
    fi

    # Perform font sync if needed (recursive, only font files)
    if [[ "$need_fonts_sync" == true ]]; then
        mkdir -p "$HOME/.local/share/fonts"
        find "$ASSETS_DIR/Fonts" -type f \( -iname "*.ttf" -o -iname "*.otf" \) -print0 2>/dev/null | \
            xargs -0 -I{} cp -n "{}" "$HOME/.local/share/fonts/" 2>/dev/null || true
        fc-cache -fv >/dev/null 2>&1 || true
        status_msg "DONE" "[Sync] Fonts synced to ~/.local/share/fonts"
    else
        status_msg "DONE" "[Sync] Fonts already in place"
    fi

    # Perform wallpaper sync if needed (recursive, only image files)
    if [[ "$need_wall_sync" == true ]]; then
        mkdir -p "$HOME/Pictures/myWall"
        find "$ASSETS_DIR/Wallpapers" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \) \
            -print0 2>/dev/null | xargs -0 -I{} cp -n "{}" "$HOME/Pictures/myWall/" 2>/dev/null || true
        status_msg "DONE" "[Sync] Wallpapers synced to ~/Pictures/myWall"
    else
        status_msg "DONE" "[Sync] Wallpapers already in place"
    fi

    # Marker now only indicates that at least one sync run occurred
    [[ ! -f "$ASSET_MARKER" ]] && touch "$ASSET_MARKER"
}


script_verification_wizard() {
    status_msg "INFO" "Starting Script Verification Wizard..."
    init_log

    if ! detect_system_info_silent; then
        status_msg "FAILED" "System detection failed"
        return 1
    fi
    status_msg "DONE" "[Detect] System information detected"

    local required_utils=("whiptail" "ufw")
    local pm
    pm=$(detect_package_manager 2>/dev/null || echo "apt")

    for util in "${required_utils[@]}"; do
        if ! command -v "$util" >/dev/null 2>&1; then
            status_msg "WARNING" "$util not found, attempting installation..."
            sudo "$pm" install -y "$util" >/dev/null 2>&1 || true
        fi
    done
    status_msg "DONE" "[Verify] Required utilities verified"

    sync_assets

    status_msg "DONE" "[Over] Script verification wizard completed"
    return 0
}

update_system() {
    print_banner
    script_verification_wizard || return 1

    local pm
    pm=$(detect_package_manager)
    status_msg "INFO" "Using package manager: $pm"

    case $pm in
        apt)
            sudo apt update
            if [[ $(apt list --upgradable 2>/dev/null | grep -c "/") -gt 1 ]]; then
                status_msg "INFO" "Updates available"
                confirm_action "Proceed with full upgrade?" || return 0
                sudo apt full-upgrade -y
                command -v snap >/dev/null 2>&1 && sudo snap refresh
                sudo apt autoremove -y && sudo apt autoclean
                sudo apt autopurge -y && sudo apt clean
            else
                status_msg "INFO" "System up to date"
            fi
            ;;
        dnf)
            sudo dnf check-update || true
            confirm_action "Proceed with upgrade?" && {
                sudo dnf upgrade -y
                sudo dnf autoremove -y
                sudo dnf clean all
            }
            ;;
        pacman)
            sudo pacman -Sy
            sudo pacman -Syu --noconfirm
            sudo pacman -Rns "$(pacman -Qtdq 2>/dev/null)" 2>/dev/null || true
            sudo pacman -Sc --noconfirm
            ;;
        zypper)
            sudo zypper refresh
            sudo zypper update -y
            sudo zypper clean -a
            ;;
    esac

    status_msg "DONE" "System update completed"

    confirm_action "Reboot now?" "n" && {
        status_msg "INFO" "Rebooting in 5 seconds..."
        sleep 5
        sudo reboot
    }
}

install_tools() {
    print_banner
    script_verification_wizard || return 1

    local pm
    pm=$(detect_package_manager)
    local tool_list=()

    for tool in "${!TOOLS[@]}"; do
        tool_list+=("$tool" "${TOOLS[$tool]}" "off")
    done

    if command -v whiptail >/dev/null 2>&1; then
        local selected
        selected=$(whiptail --backtitle "Linux Config Wizard v2.7" \
            --title "Select Tools" --checklist \
            "Choose tools to install:" 25 70 12 "${tool_list[@]}" 3>&1 1>&2 2>&3)

        [[ $? -ne 0 || -z "$selected" ]] && return 0

        # shellcheck disable=SC2206
        local pkgs=($selected)

        status_msg "INFO" "Installing selected tools via $pm ..."
        case $pm in
            apt)
                sudo apt update
                sudo apt install -y "${pkgs[@]}"
                ;;
            dnf)
                sudo dnf install -y "${pkgs[@]}"
                ;;
            pacman)
                sudo pacman -Syu --noconfirm "${pkgs[@]}"
                ;;
            zypper)
                sudo zypper install -y "${pkgs[@]}"
                ;;
        esac
        status_msg "DONE" "Selected tools installation completed"
    else
        status_msg "WARNING" "whiptail not available, installing full tool set"
        local all_tools=("${!TOOLS[@]}")
        case $pm in
            apt)
                sudo apt update
                sudo apt install -y "${all_tools[@]}"
                ;;
            dnf)
                sudo dnf install -y "${all_tools[@]}"
                ;;
            pacman)
                sudo pacman -Syu --noconfirm "${all_tools[@]}"
                ;;
            zypper)
                sudo zypper install -y "${all_tools[@]}"
                ;;
        esac
        status_msg "DONE" "Base tools installation completed"
    fi
}

firewall_wizard() {
    print_banner
    script_verification_wizard || return 1

    command -v ufw >/dev/null 2>&1 || {
        local pm
        pm=$(detect_package_manager)
        sudo "$pm" install -y ufw 2>/dev/null || true
    }

    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --backtitle "Linux Config Wizard v2.7" \
            --title "Firewall Wizard" --menu \
            "Choose firewall action:" 18 60 6 \
            "1" "Normal rules" \
            "2" "Harden rules" \
            "3" "Reset" \
            "4" "Status" \
            "5" "Open ports" \
            "6" "Back" 3>&1 1>&2 2>&3)

        case "$choice" in
            1)
                confirm_action "Apply normal firewall rules?" && {
                    sudo ufw --force enable
                    sudo ufw default deny incoming
                    sudo ufw default allow outgoing
                    sudo ufw logging on low
                    sudo ufw reload
                    status_msg "DONE" "Normal rules applied"
                }
                ;;
            2)
                confirm_action "Apply hardened firewall rules?" && {
                    sudo ufw --force enable
                    sudo ufw default deny incoming
                    sudo ufw default allow outgoing
                    sudo ufw deny 22 && sudo ufw deny out 22
                    sudo ufw deny 3389 && sudo ufw deny out 3389
                    sudo ufw logging on low
                    sudo ufw reload
                    status_msg "DONE" "Hardened rules applied"
                }
                ;;
            3)
                confirm_action "Reset ALL rules?" "n" && {
                    sudo ufw reset
                    sudo ufw reload
                    status_msg "DONE" "Reset complete"
                }
                ;;
            4)
                echo
                sudo ufw status verbose
                echo
                ;;
            5)
                echo
                ss -tuln | grep LISTEN | awk '{print $5}' | cut -d: -f2 | sort | uniq -c | sort -nr
                echo
                ;;
        esac
    fi
}

anonsurf_wizard() {
    print_banner
    [[ "${SYSTEM_INFO[distro]}" != *"Parrot"* ]] && {
        status_msg "WARNING" "Anonsurf available only on Parrot OS"
        return 1
    }

    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --backtitle "Linux Config Wizard v2.7" \
            --title "Anonsurf Wizard" --menu \
            "Choose action:" 20 60 8 \
            "1" "Start Anonsurf" \
            "2" "Stop Anonsurf" \
            "3" "Change IP" \
            "4" "Status" \
            "5" "My IP" \
            "6" "Boot ON" \
            "7" "Boot OFF" \
            "8" "Back" 3>&1 1>&2 2>&3)

        case "$choice" in
            1) sudo anonsurf start && status_msg "DONE" "Anonsurf started" ;;
            2) sudo anonsurf stop && status_msg "DONE" "Anonsurf stopped" ;;
            3) sudo anonsurf changeid && status_msg "DONE" "IP changed" ;;
            4) sudo anonsurf status ;;
            5) sudo anonsurf myip ;;
            6) sudo anonsurf enable-boot && status_msg "DONE" "Boot enabled" ;;
            7) sudo anonsurf disable-boot && status_msg "DONE" "Boot disabled" ;;
        esac
    fi
}

# --- SAFE FONT APPLY WITH FALLBACK ---

backup_font_settings() {
    local de="${SYSTEM_INFO[de]}"
    local backup_file="$HOME/.linux-config-wizard.font-backup"

    case "$de" in
        *GNOME*)
            local current
            current=$(gsettings get org.gnome.desktop.interface font-name 2>/dev/null || echo "")
            echo "DE=GNOME" > "$backup_file"
            echo "FONT_NAME=$current" >> "$backup_file"
            ;;
        *KDE*|*PLASMA*)
            # For KDE, backup the full general font line
            local current
            current=$(kwriteconfig5 --file kdeglobals --group General --key font 2>/dev/null || echo "")
            echo "DE=KDE" > "$backup_file"
            echo "FONT_LINE=$current" >> "$backup_file"
            ;;
        *XFCE*)
            local current
            current=$(xfconf-query -c xsettings -p /Net/FontName 2>/dev/null || echo "")
            echo "DE=XFCE" > "$backup_file"
            echo "FONT_NAME=$current" >> "$backup_file"
            ;;
        *)
            echo "DE=OTHER" > "$backup_file"
            ;;
    esac
    status_msg "DONE" "[Verify] Current font settings backed up"
}

restore_font_settings() {
    local backup_file="$HOME/.linux-config-wizard.font-backup"
    [[ ! -f "$backup_file" ]] && { status_msg "WARNING" "No font backup found"; return 1; }

    # shellcheck disable=SC1090
    source "$backup_file"

    case "$DE" in
        GNOME)
            [[ -n "$FONT_NAME" ]] && \
                gsettings set org.gnome.desktop.interface font-name "$FONT_NAME" 2>/dev/null || true
            ;;
        KDE)
            [[ -n "$FONT_LINE" ]] && \
                kwriteconfig5 --file kdeglobals --group General --key font "$FONT_LINE" 2>/dev/null || true
            ;;
        XFCE)
            [[ -n "$FONT_NAME" ]] && \
                xfconf-query -c xsettings -p /Net/FontName -s "$FONT_NAME" 2>/dev/null || true
            ;;
    esac
    status_msg "DONE" "[Verify] Font settings restored from backup"
}

font_configuration_wizard() {
    print_banner
    script_verification_wizard || return 1
    status_msg "INFO" "Font Configuration Wizard [Categories]"

    mapfile -t all_fonts < <(fc-list "$HOME/.local/share/fonts" : family 2>/dev/null | \
        awk -F: '{gsub(/^[ \t]+|[ \t]+$/, "", $1); print $1}' | sort -u | head -20)

    if [[ ${#all_fonts[@]} -eq 0 ]]; then
        status_msg "WARNING" "No fonts found in ~/.local/share/fonts. Add fonts to Assets/Fonts."
        return 1
    fi

    local normal_fonts=() mono_fonts=() font
    for font in "${all_fonts[@]}"; do
        if [[ "$font" =~ [Mm]ono|[Cc]ode|Consolas|Courier ]]; then
            mono_fonts+=("$font")
        else
            normal_fonts+=("$font")
        fi
    done

    status_msg "DONE" "[Array] Normal: ${#normal_fonts[@]}, Monospace: ${#mono_fonts[@]}"

    local normal_keys=()
    for i in "${!normal_fonts[@]}"; do normal_keys+=("$((i+1))"); done
    printf '%s\n' "${normal_fonts[@]}" |
    print_modern_table "1. Normal Fonts (choose 1-${#normal_fonts[@]})" "${normal_keys[@]}"

    local mono_keys=()
    for i in "${!mono_fonts[@]}"; do mono_keys+=("$((i+1))"); done
    if ((${#mono_fonts[@]} > 0)); then
        printf '%s\n' "${mono_fonts[@]}" |
        print_modern_table "2. Monospace Fonts (choose 1-${#mono_fonts[@]})" "${mono_keys[@]}"
    fi

    local apply_keys=("1" "2" "3" "4")
    printf '%s\n' "Interface" "Monospace" "Titlebar" "Document" |
    print_modern_table "3. Where to Apply" "${apply_keys[@]}"

    local size_keys=("15" "16" "17" "18")
    printf '%s\n' "15px" "16px" "17px" "18px" |
    print_modern_table "4. Font Size" "${size_keys[@]}"

    status_msg "ASK" "Font-Family option number:"
    read -r font_num
    status_msg "ASK" "Where to Apply option number (1-4):"
    read -r place_num
    status_msg "ASK" "Font Size (15-18):"
    read -r font_size

    local selected_font=""
    if [[ "$font_num" =~ ^[0-9]+$ ]] && ((font_num >= 1 && font_num <= ${#normal_fonts[@]})); then
        selected_font="${normal_fonts[$((font_num-1))]}"
    elif [[ "$font_num" =~ ^[0-9]+$ ]] && ((font_num >= 1 && font_num <= ${#mono_fonts[@]})); then
        selected_font="${mono_fonts[$((font_num-1))]}"
    fi

    [[ -z "$selected_font" ]] && { status_msg "FAILED" "Invalid font number"; return 1; }

    [[ "$font_size" =~ ^(15|16|17|18)$ ]] || font_size=15
    [[ "$place_num" =~ ^[1-4]$ ]] || place_num=1

    echo -e "${GREEN}Selected: $selected_font (${font_size}px) → Place ${place_num}${RESET}"

    backup_font_settings

    if ! confirm_action "Apply this font setting (with backup)?" ; then
        status_msg "INFO" "No changes applied to fonts"
        return 0
    fi

    local apply_ok=true

    case "${SYSTEM_INFO[de]}" in
        *GNOME*)
            if ! gsettings set org.gnome.desktop.interface font-name "$selected_font $font_size" 2>/dev/null; then
                apply_ok=false
            fi
            ;;
        *KDE*|*PLASMA*)
            if ! kwriteconfig5 --file kdeglobals --group General --key font \
                "$selected_font,$font_size,-1,5,50,0,0,0,0,0" 2>/dev/null; then
                apply_ok=false
            fi
            ;;
        *XFCE*)
            if ! xfconf-query -c xsettings -p /Net/FontName -s "$selected_font $font_size" 2>/dev/null; then
                apply_ok=false
            fi
            ;;
        *)
            status_msg "WARNING" "[Not_Applicable] Unknown DE, only backup stored"
            apply_ok=false
            ;;
    esac

    if [[ "$apply_ok" = true ]]; then
        status_msg "DONE" "[Verify] New font applied successfully"
        if confirm_action "Keep new font settings? (No = restore backup)" "y"; then
            status_msg "DONE" "Font change confirmed by user"
        else
            restore_font_settings
        fi
    else
        status_msg "FAILED" "Font apply command failed, restoring backup"
        restore_font_settings
    fi
}

wallpaper_configuration_wizard() {
    print_banner

    mapfile -t wallpapers < <(find "$HOME/Pictures/myWall" -maxdepth 1 -type f \
        \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \) 2>/dev/null | head -20)

    if [[ ${#wallpapers[@]} -eq 0 ]]; then
        status_msg "WARNING" "No wallpapers in ~/Pictures/myWall. Add images there."
        return 1
    fi

    local wp_keys=() wp_names=()
    for i in "${!wallpapers[@]}"; do
        wp_keys+=("$((i+1))")
        wp_names+=("$(basename "${wallpapers[i]}")")
    done

    printf '%s\n' "${wp_names[@]}" |
    print_modern_table "Wallpaper Selection (1-${#wallpapers[@]})" "${wp_keys[@]}"

    status_msg "ASK" "Select wallpaper number:"
    read -r wp_num
    local idx=$((wp_num-1))
    local selected_wp="${wallpapers[$idx]}"

    [[ -z "$selected_wp" ]] && { status_msg "FAILED" "Invalid wallpaper selection"; return 1; }

    confirm_action "Apply $(basename "$selected_wp")?" && {
        case "${SYSTEM_INFO[de]}" in
            *GNOME*)
                gsettings set org.gnome.desktop.background picture-uri "file://$selected_wp"
                gsettings set org.gnome.desktop.background picture-uri-dark "file://$selected_wp" 2>/dev/null || true
                status_msg "DONE" "Wallpaper applied (GNOME)"
                ;;
            *XFCE*)
                xfconf-query -c xfce4-desktop \
                    -p /backdrop/screen0/monitor0/workspace0/last-image \
                    --create --type string --set "$selected_wp" >/dev/null 2>&1 || true
                xfconf-query -c xfce4-desktop \
                    -p /backdrop/screen0/monitor0/workspace0/image-style \
                    --create --type int --set 3 >/dev/null 2>&1 || true
                status_msg "DONE" "Wallpaper applied (XFCE)"
                ;;
            *KDE*|*PLASMA*)
                if command -v qdbus6 >/dev/null 2>&1 || command -v qdbus >/dev/null 2>&1; then
                    local qdbus_cmd
                    qdbus_cmd=$(command -v qdbus6 || command -v qdbus)
                    "$qdbus_cmd" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
"var Desktops = desktops();
for (i=0;i<Desktops.length;i++) {
  d = Desktops[i];
  d.wallpaperPlugin = 'org.kde.image';
  d.currentConfigGroup = Array('Wallpaper','org.kde.image','General');
  d.writeConfig('Image','file://$selected_wp');
}" >/dev/null 2>&1 || true
                    status_msg "DONE" "Wallpaper applied (KDE)"
                else
                    cp "$selected_wp" "$HOME/Pictures/" 2>/dev/null || true
                    status_msg "WARNING" "KDE tools missing. Wallpaper copied to ~/Pictures/"
                fi
                ;;
            *)
                cp "$selected_wp" "$HOME/Pictures/" 2>/dev/null || true
                status_msg "DONE" "Wallpaper copied to ~/Pictures/ (set manually)"
                ;;
        esac
    }
}

setup_terminal_banner() {
    local shell_config="${HOME}/.${SYSTEM_INFO[shell]}rc"
    [[ "${SYSTEM_INFO[shell]}" != "zsh" ]] && shell_config="$HOME/.bashrc"

    local count
    count=$(grep -c "figlet.*lolcat" "$shell_config" 2>/dev/null || echo "0")

    if [[ ! -f "$shell_config" || "$count" -eq 0 ]]; then
        status_msg "ASK" "Enter your name:"
        read -r username
        status_msg "ASK" "Enter tagline (default: Stay Secure):"
        read -r tagline
        tagline="${tagline:-Stay Secure}"

        {
            echo
            echo "# Banner Start"
            echo "figlet \"$username\" | lolcat"
            echo "figlet -f term \"$tagline\" | lolcat"
            echo "# Banner Over"
            echo
        } >> "$shell_config"
        status_msg "DONE" "Terminal banner added to $shell_config"
    else
        status_msg "INFO" "Terminal banner already exists"
    fi
}

personalization_wizard() {
    print_banner
    script_verification_wizard || return 1

    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --backtitle "Linux Config Wizard v2.7" \
            --title "Personalization Wizard" --menu \
            "Complete Workflow:" 18 60 4 \
            "1" "Font Configuration" \
            "2" "Wallpaper Configuration" \
            "3" "Terminal Banner" \
            "4" "Back" 3>&1 1>&2 2>&3)

        case "$choice" in
            1) font_configuration_wizard ;;
            2) wallpaper_configuration_wizard ;;
            3) setup_terminal_banner ;;
        esac
    else
        echo "1) Font Config (4 TABLES)"
        echo "2) Wallpaper"
        echo "3) Terminal Banner"
        read -p "Choose: " choice
        case $choice in
            1) font_configuration_wizard ;;
            2) wallpaper_configuration_wizard ;;
            3) setup_terminal_banner ;;
        esac
    fi
}

show_main_menu() {
    script_verification_wizard && detect_system_info

    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --backtitle "Linux Config Wizard v2.7" \
            --title "Linux Config Wizard v2.7" --menu \
            "Select action:" 22 80 8 \
            "1" "Update System" \
            "2" "Install Tools" \
            "3" "Firewall Wizard" \
            "4" "Personalization" \
            "5" "Anonsurf (Parrot)" \
            "6" "System Info" \
            "7" "View Logs" \
            "0" "Exit" 3>&1 1>&2 2>&3)

        case "$choice" in
            1) update_system ;;
            2) install_tools ;;
            3) firewall_wizard ;;
            4) personalization_wizard ;;
            5) anonsurf_wizard ;;
            6) detect_system_info; echo "Press Enter..."; read -r ;;
            7) less "$LOG_FILE" ;;
            0|"") exit 0 ;;
        esac
    else
        echo "=== MAIN MENU ==="
        echo "1) Update System    2) Install Tools"
        echo "3) Firewall         4) Personalization"
        echo "5) Anonsurf         6) System Info"
        echo "7) View Logs        0) Exit"
        read -p "Choose: " choice
        case $choice in
            1) update_system ;;
            2) install_tools ;;
            3) firewall_wizard ;;
            4) personalization_wizard ;;
            5) anonsurf_wizard ;;
            6) detect_system_info; echo "Press Enter..."; read -r ;;
            7) less "$LOG_FILE" ;;
            0) exit 0 ;;
        esac
    fi

    echo
    echo "Press Enter to continue..."
    read -r
    show_main_menu
}

parse_args() {
    case "${1:-}" in
        --update) update_system ;;
        --tools) install_tools ;;
        --firewall) firewall_wizard ;;
        --look|--personalize) personalization_wizard ;;
        --anonsurf) anonsurf_wizard ;;
        --sysinfo|--info|-i) detect_system_info ;;
        --logs|-l) less "$LOG_FILE" ;;
        --help|-h)
            echo "Usage: $0 [OPTION]"
            echo "  --update      System update"
            echo "  --tools       Tool installer"
            echo "  --firewall    Firewall setup"
            echo "  --look        Personalization"
            echo "  --anonsurf    Anonsurf control"
            echo "  --sysinfo     System info"
            echo "  --logs        View logs"
            ;;
        *) show_main_menu ;;
    esac
}

main() {
    trap 'status_msg "INFO" "Script interrupted by user"; exit 130' INT TERM
    trap 'error_exit "Script execution failed"' ERR

    if [[ $# -gt 0 ]]; then
        parse_args "$@"
    else
        show_main_menu
    fi
}

main "$@"