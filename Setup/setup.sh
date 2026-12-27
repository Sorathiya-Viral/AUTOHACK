#!/bin/bash

# =================================================================================================
# Advanced Linux System Configuration Wizard v3.1
# Category: Advance, Dynamic, Interactive & Secure Automation
# Compatible: GNOME, KDE Plasma (5/6), XFCE4, MATE
# =================================================================================================

# --- Color Configuration ---
RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m' BLUE='\033[0;34m'
CYAN='\033[0;36m' PURPLE='\033[0;35m' BOLD='\033[1m' RESET='\033[0m'

# --- Global Environment Variables (Crucial for sudo execution) ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REAL_USER=${SUDO_USER:-$USER}
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)
LOG_FILE="$REAL_HOME/.linux-config-wizard.log"
ASSETS_DIR="$SCRIPT_DIR/Assets"
ASSET_MARKER="$REAL_HOME/.linux-config-wizard.assets-synced"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

WIZARD_INITIALIZED=false 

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
TOOLS[ufw]="Uncomplicated Firewall"
TOOLS[fail2ban]="Intrusion prevention"

# =================================================================================================
# Core Logging & Interaction Functions
# =================================================================================================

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

pause_for_enter() {
    echo
    echo -e "${BOLD}${CYAN}────────────────────────────────────────────────────────────${RESET}"
    echo -e "${BOLD}${GREEN}[TASK COMPLETED]${RESET} Press [Enter] to return to the wizard..."
    read -r
}

# =================================================================================================
# DBUS & Real User Execution Wrapper (Fixes Findings #3 & #4)
# =================================================================================================

run_as_user() {
    # Extract active session variables for the real user so desktop commands succeed via sudo
    local user_pid
    user_pid=$(pgrep -u "$REAL_USER" -n -f "gnome-session|mate-session|xfce4-session|plasma|kwin" 2>/dev/null || pgrep -u "$REAL_USER" -n)
    
    local d_bus=""
    local d_disp=":0"

    if [[ -n "$user_pid" ]]; then
        d_bus=$(cat /proc/"$user_pid"/environ 2>/dev/null | tr '\0' '\n' | grep '^DBUS_SESSION_BUS_ADDRESS=' | cut -d= -f2-)
        d_disp=$(cat /proc/"$user_pid"/environ 2>/dev/null | tr '\0' '\n' | grep '^DISPLAY=' | cut -d= -f2-)
    fi

    [[ -z "$d_bus" ]] && d_bus="unix:path=/run/user/$(id -u "$REAL_USER")/bus"
    [[ -z "$d_disp" ]] && d_disp=":0"

    sudo -u "$REAL_USER" DISPLAY="$d_disp" DBUS_SESSION_BUS_ADDRESS="$d_bus" "$@"
}

# =================================================================================================
# UI & Table Engine (Fixed ANSI String Length Malformation - Finding #2)
# =================================================================================================

print_modern_table() {
    local title="$1"; shift
    local -a labels=("$@")
    local values=()
    local line

    while IFS= read -r line; do
        values+=("${line//$'\r'/}")
    done

    local max_label=0 max_value=0 i cl cv
    for i in "${!labels[@]}"; do
        cl=$(echo -ne "${labels[i]}" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
        cv=$(echo -ne "${values[i]}" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
        ((${#cl} > max_label)) && max_label=${#cl}
        ((${#cv} > max_value)) && max_value=${#cv}
    done

    local c_title
    c_title=$(echo -ne "$title" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
    
    # Bulletproof inner width math
    local inner_width=$((max_label + max_value + 5))
    (( inner_width < ${#c_title} + 2 )) && inner_width=$(( ${#c_title} + 2 ))

    local border=""
    for ((j=0; j<inner_width; j++)); do border="${border}─"; done

    local title_padding=$(( (inner_width - ${#c_title}) / 2 ))
    local title_rem=$(( inner_width - ${#c_title} - title_padding ))

    echo
    echo -e "${BOLD}${CYAN}╭${border}╮${RESET}"
    printf "${BOLD}${CYAN}│${RESET}%*s%s%*s${BOLD}${CYAN}│${RESET}\n" "$title_padding" "" "$title" "$title_rem" ""
    echo -e "${BOLD}${CYAN}├${border}┤${RESET}"

    for i in "${!labels[@]}"; do
        cl=$(echo -ne "${labels[i]}" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
        cv=$(echo -ne "${values[i]}" | sed -E 's/\x1B\[[0-9;]*[mK]//g')
        
        local l_pad=$((max_label - ${#cl}))
        local v_pad=$((max_value - ${#cv}))
        
        # Distribute remaining width if the title stretched the box
        local extra_pad=$(( inner_width - (max_label + max_value + 5) ))
        
        printf "${BOLD}${CYAN}│${RESET} %s%*s : %s%*s %*s${BOLD}${CYAN}│${RESET}\n" \
            "${labels[i]}" "$l_pad" "" "${values[i]}" "$v_pad" "" "$extra_pad" ""
    done

    echo -e "${BOLD}${CYAN}╰${border}╯${RESET}"
    echo
}

# =================================================================================================
# System Detection Engine
# =================================================================================================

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
    SYSTEM_INFO[user]=$REAL_USER
    return 0
}

detect_system_info() {
    local labels=("Computer Name" "Distribution" "System Type" "Version" "Kernel" "Default Shell" "Desktop Env." "Ram Usage" "Disk Usage" "IP Address" "Current User")
    printf '%s\n' "${SYSTEM_INFO[hostname]}" "${SYSTEM_INFO[distro]}" "${SYSTEM_INFO[sys_type]}" "${SYSTEM_INFO[version]}" "${SYSTEM_INFO[kernel]}" "${SYSTEM_INFO[shell]}" "${SYSTEM_INFO[de]}" "${SYSTEM_INFO[ram]}" "${SYSTEM_INFO[disk]}" "${SYSTEM_INFO[ip]}" "${SYSTEM_INFO[user]}" | print_modern_table "System Information" "${labels[@]}"
}

detect_package_manager() {
    if command -v apt >/dev/null 2>&1; then echo "apt"
    elif command -v dnf >/dev/null 2>&1; then echo "dnf"
    elif command -v pacman >/dev/null 2>&1; then echo "pacman"
    elif command -v zypper >/dev/null 2>&1; then echo "zypper"
    else echo "apt"
    fi
}

# =================================================================================================
# Initial Setup & Verification
# =================================================================================================

sync_assets() {
    local need_fonts_sync=false
    local need_wall_sync=false

    if [[ ! -d "$ASSETS_DIR" ]]; then
        status_msg "WARNING" "[Sync] No Assets directory found at $ASSETS_DIR, skipping sync."
        return 0
    fi

    if [[ -d "$ASSETS_DIR/Fonts" ]]; then
        if [[ ! -d "$REAL_HOME/.local/share/fonts" ]] || [[ -z "$(find "$REAL_HOME/.local/share/fonts" -type f \( -iname '*.ttf' -o -iname '*.otf' \) 2>/dev/null)" ]]; then
            need_fonts_sync=true
        fi
    fi

    # if [[ -d "$ASSETS_DIR/Wallpapers" ]]; then
    #     if [[ ! -d "$REAL_HOME/Pictures/myWall" ]] || [[ -z "$(find "$REAL_HOME/Pictures/myWall" -maxdepth 1 -type f 2>/dev/null)" ]]; then
    #         need_wall_sync=true
    #         echo "here i am"
    #     fi
    # fi

    if [[ -d "$ASSETS_DIR/Wallpapers" ]]; then
        mkdir -p "$REAL_HOME/Pictures/myWall"

        if ! diff -qr "$ASSETS_DIR/Wallpapers" "$REAL_HOME/Pictures/myWall" >/dev/null 2>&1; then
        need_wall_sync=true
        fi
    fi

    if [[ "$need_fonts_sync" == true ]]; then
        sudo -u "$REAL_USER" mkdir -p "$REAL_HOME/.local/share/fonts"
        find "$ASSETS_DIR/Fonts" -type f \( -iname "*.ttf" -o -iname "*.otf" \) -print0 2>/dev/null | xargs -0 -I{} sudo -u "$REAL_USER" cp -n "{}" "$REAL_HOME/.local/share/fonts/" 2>/dev/null || true
        run_as_user fc-cache -fv >/dev/null 2>&1 || true
        status_msg "DONE" "[Sync] Fonts synced to $REAL_HOME/.local/share/fonts"
    fi

    # if [[ "$need_wall_sync" == true ]]; then
    #     sudo -u "$REAL_USER" mkdir -p "$REAL_HOME/Pictures/myWall"
    #     find "$ASSETS_DIR/Wallpapers" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \) -print0 2>/dev/null | xargs -0 -I{} sudo -u "$REAL_USER" cp -n "{}" "$REAL_HOME/Pictures/myWall/" 2>/dev/null || true
    #     status_msg "DONE" "[Sync] Wallpapers synced to $REAL_HOME/Pictures/myWall"
    # fi

    if [[ "$need_wall_sync" == true ]]; then
        rsync -a --delete "$ASSETS_DIR/Wallpapers/" "$REAL_HOME/Pictures/myWall/"
        status_msg "DONE" "[Sync] Wallpapers synced to $REAL_HOME/Pictures/myWall"
    fi

    [[ ! -f "$ASSET_MARKER" ]] && sudo -u "$REAL_USER" touch "$ASSET_MARKER"
}

script_verification_wizard() {
    if [[ "$WIZARD_INITIALIZED" == "true" ]]; then
        return 0 
    fi

    status_msg "INFO" "Starting Script Verification Wizard..."
    init_log

    if ! detect_system_info_silent; then
        status_msg "FAILED" "System detection failed"
        return 1
    fi
    status_msg "DONE" "[Detect] System info verified. DE: ${SYSTEM_INFO[de]}"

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
    status_msg "DONE" "[Over] Verification complete."
    WIZARD_INITIALIZED=true
    return 0
}

# =================================================================================================
# Update & Package Modules
# =================================================================================================

update_system() {
    script_verification_wizard || return 1
    local pm
    pm=$(detect_package_manager)
    status_msg "INFO" "Executing comprehensive system update via: $pm"

    case $pm in
        apt)
            sudo apt update
            if [[ $(apt list --upgradable 2>/dev/null | grep -c "/") -gt 1 ]]; then
                status_msg "INFO" "Updates available"
                confirm_action "Proceed with full apt upgrade?" || return 0
                sudo apt full-upgrade -y
                command -v snap >/dev/null 2>&1 && sudo snap refresh
                sudo apt autoremove -y && sudo apt autoclean
            else
                status_msg "INFO" "System is fully up to date."
            fi
            ;;
        pacman) sudo pacman -Syu --noconfirm ;;
        dnf) sudo dnf upgrade -y ;;
        zypper) sudo zypper update -y ;;
    esac

    status_msg "DONE" "System update operations completed."
    confirm_action "Reboot system now?" "n" && { status_msg "INFO" "Rebooting in 5s..."; sleep 5; sudo reboot; }
}

# =================================================================================================
# Package Verification & Deployment Modules
# =================================================================================================

is_pkg_installed() {
    local pkg="$1"
    local pm="$2"
    
    # Query the native package database securely without triggering updates
    case "$pm" in
        apt) dpkg -l "$pkg" 2>/dev/null | grep -q "^ii" ;;
        pacman) pacman -Q "$pkg" >/dev/null 2>&1 ;;
        dnf) dnf list installed "$pkg" >/dev/null 2>&1 ;;
        zypper) rpm -q "$pkg" >/dev/null 2>&1 ;;
        *) return 1 ;; 
    esac
}

install_tools() {
    script_verification_wizard || return 1
    local pm
    pm=$(detect_package_manager)
    local tool_list=()

    status_msg "INFO" "Scanning package database for installed tools..."

    # Dynamically build the whiptail array and append [INSTALLED] tag
    for tool in "${!TOOLS[@]}"; do
        local desc="${TOOLS[$tool]}"
        local state="off"
        
        if is_pkg_installed "$tool" "$pm"; then
            desc="$desc [INSTALLED]"
        fi
        
        tool_list+=("$tool" "$desc" "$state")
    done

    if command -v whiptail >/dev/null 2>&1; then
        local selected
        selected=$(whiptail --backtitle "Linux Config Wizard v3.2" \
            --title "Package Deployment Wizard" --checklist \
            "Select tools to deploy (Installed tools are marked):" 25 75 15 "${tool_list[@]}" 3>&1 1>&2 2>&3)

        [[ $? -ne 0 || -z "$selected" ]] && return 0
        
        eval "local pkgs=($selected)"
        local to_install=()
        
        # Filter the target array to drop tools that are already installed
        for p in "${pkgs[@]}"; do
            if ! is_pkg_installed "$p" "$pm"; then
                to_install+=("$p")
            fi
        done
        
        if [[ ${#to_install[@]} -eq 0 ]]; then
            status_msg "INFO" "All selected tools are already installed on this system."
            return 0
        fi

        status_msg "INFO" "Deploying new packages via $pm: ${to_install[*]}"
        case $pm in
            apt) sudo apt update && sudo apt install -y "${to_install[@]}" ;;
            pacman) sudo pacman -Syu --noconfirm "${to_install[@]}" ;;
            dnf) sudo dnf install -y "${to_install[@]}" ;;
            zypper) sudo zypper install -y "${to_install[@]}" ;;
        esac
        status_msg "DONE" "Package deployment completed successfully."
    else
        status_msg "FAILED" "Whiptail UI engine required. Skipping."
    fi
}

# =================================================================================================
# Security & Firewall Wizards (Implementing Loops & Pauses - Finding #1)
# =================================================================================================

security_hardening_wizard() {
    script_verification_wizard || return 1
    status_msg "INFO" "Initiating Advanced Security Module..."

    if confirm_action "Apply Advanced Kernel Hardening (TCP SYN cookies, Spoof protection)?" "n"; then
        sudo cp /etc/sysctl.conf /etc/sysctl.conf.bak 2>/dev/null || true
        sudo bash -c "cat > /etc/sysctl.d/99-wizard-security.conf <<EOF
net.ipv4.tcp_syncookies = 1
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.conf.all.log_martians = 1
EOF"
        sudo sysctl --system >/dev/null 2>&1
        status_msg "DONE" "Kernel network hardening applied."
    fi

    if confirm_action "Apply SSH Hardening (Disable Root Login, Enforce Protocol 2)?" "n"; then
        sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak 2>/dev/null || true
        sudo sed -i 's/^#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
        sudo sed -i 's/^#PermitEmptyPasswords.*/PermitEmptyPasswords no/' /etc/ssh/sshd_config
        if command -v systemctl >/dev/null 2>&1; then
            sudo systemctl restart sshd 2>/dev/null || sudo systemctl restart ssh 2>/dev/null || true
        fi
        status_msg "DONE" "SSH daemon hardened and restarted."
    fi
}

firewall_wizard() {
    script_verification_wizard || return 1

    command -v ufw >/dev/null 2>&1 || sudo $(detect_package_manager) install -y ufw 2>/dev/null || true

    while true; do
        if command -v whiptail >/dev/null 2>&1; then
            local choice
            choice=$(whiptail --backtitle "Linux Config Wizard v3.1" \
                --title "UFW Firewall Wizard" --menu \
                "Choose firewall action:" 18 60 6 \
                "1" "Apply Normal Rules (Block In/Allow Out)" \
                "2" "Apply Harden Rules (Block Ports 22/3389)" \
                "3" "Reset Firewall Configuration" \
                "4" "Show Firewall Status" \
                "5" "Show Active Open Ports" \
                "6" "Back" 3>&1 1>&2 2>&3)

            case "$choice" in
                1) confirm_action "Apply normal rules?" && { sudo ufw --force enable; sudo ufw default deny incoming; sudo ufw default allow outgoing; sudo ufw reload; status_msg "DONE" "Normal rules applied."; }; pause_for_enter ;;
                2) confirm_action "Apply hardened rules (Deny SSH/RDP)?" && { sudo ufw --force enable; sudo ufw default deny incoming; sudo ufw deny 22; sudo ufw deny 3389; sudo ufw reload; status_msg "DONE" "Hardened rules applied."; }; pause_for_enter ;;
                3) confirm_action "Reset ALL firewall rules?" "n" && { sudo ufw --force reset; status_msg "DONE" "Firewall reset."; }; pause_for_enter ;;
                4) clear; echo; sudo ufw status verbose; echo; pause_for_enter ;;
                5) 
                    clear; local -a p_labels=() p_values=() line port proto state prog
                    while read -r line; do
                        proto=$(echo "$line" | awk '{print $1}')
                        state=$(echo "$line" | awk '{print $2}')
                        port=$(echo "$line" | awk '{print $5}' | awk -F: '{print $NF}')
                        prog=$(echo "$line" | awk '{print $7}' | cut -d'"' -f2 | head -n1)
                        [[ -z "$prog" ]] && prog="System/Unknown"
                        p_labels+=("Port $port ($proto)"); p_values+=("$state | $prog")
                    done < <(sudo ss -tulnp | awk 'NR>1' | sort -k5 -n)
                    [[ ${#p_labels[@]} -eq 0 ]] && status_msg "INFO" "No listening ports detected." || { printf '%s\n' "${p_values[@]}" | print_modern_table "Active Listening Ports" "${p_labels[@]}"; }
                    pause_for_enter ;;
                6|"") return 0 ;;
            esac
        else
            return 0
        fi
    done
}

anonsurf_wizard() {
    [[ "${SYSTEM_INFO[distro]}" != *"Parrot"* ]] && { status_msg "WARNING" "Anonsurf module is strictly tailored for Parrot OS."; return 1; }

    while true; do
        if command -v whiptail >/dev/null 2>&1; then
            local choice
            choice=$(whiptail --backtitle "Linux Config Wizard v3.1" \
                --title "Anonsurf Control Panel" --menu \
                "Choose routing action:" 20 60 8 \
                "1" "Start Anonsurf" "2" "Stop Anonsurf" "3" "Change Exit Node IP" \
                "4" "Check Status" "5" "Verify My IP" "6" "Enable at Boot" "7" "Disable at Boot" "8" "Back" 3>&1 1>&2 2>&3)

            case "$choice" in
                1) clear; anonsurf start && status_msg "DONE" "Anonsurf initialized."; pause_for_enter ;;
                2) clear; anonsurf stop && status_msg "DONE" "Anonsurf terminated."; pause_for_enter ;;
                3) clear; anonsurf changeid && status_msg "DONE" "Exit node IP rotated."; pause_for_enter ;;
                4) clear; anonsurf status; pause_for_enter ;;
                5) clear; anonsurf myip; pause_for_enter ;;
                6) clear; anonsurf enable-boot; pause_for_enter ;;
                7) clear; anonsurf disable-boot; pause_for_enter ;;
                8|"") return 0 ;;
            esac
        fi
    done
}

# =================================================================================================
# Advanced DE Personalization Module (Fixes via DBUS & run_as_user)
# =================================================================================================

backup_font_settings() {
    local de="${SYSTEM_INFO[de]}"
    local backup_file="$REAL_HOME/.linux-config-wizard.font-backup"
    
    echo "DE=\"$de\"" > "$backup_file"

    # Safely backup all granular UI font settings per DE
    case "$de" in
        *GNOME*)
            echo "GNOME_INT=\"$(run_as_user gsettings get org.gnome.desktop.interface font-name 2>/dev/null)\"" >> "$backup_file"
            echo "GNOME_DOC=\"$(run_as_user gsettings get org.gnome.desktop.interface document-font-name 2>/dev/null)\"" >> "$backup_file"
            echo "GNOME_MONO=\"$(run_as_user gsettings get org.gnome.desktop.interface monospace-font-name 2>/dev/null)\"" >> "$backup_file"
            echo "GNOME_TITLE=\"$(run_as_user gsettings get org.gnome.desktop.wm.preferences titlebar-font 2>/dev/null)\"" >> "$backup_file"
            ;;
        *MATE*)
            echo "MATE_INT=\"$(run_as_user gsettings get org.mate.interface font-name 2>/dev/null)\"" >> "$backup_file"
            echo "MATE_DOC=\"$(run_as_user gsettings get org.mate.interface document-font-name 2>/dev/null)\"" >> "$backup_file"
            echo "MATE_MONO=\"$(run_as_user gsettings get org.mate.interface monospace-font-name 2>/dev/null)\"" >> "$backup_file"
            echo "MATE_TITLE=\"$(run_as_user gsettings get org.mate.Marco.general titlebar-font 2>/dev/null)\"" >> "$backup_file"
            ;;
        *XFCE*)
            echo "XFCE_INT=\"$(run_as_user xfconf-query -c xsettings -p /Net/FontName 2>/dev/null)\"" >> "$backup_file"
            echo "XFCE_MONO=\"$(run_as_user xfconf-query -c xsettings -p /Gtk/MonospaceFontName 2>/dev/null)\"" >> "$backup_file"
            echo "XFCE_TITLE=\"$(run_as_user xfconf-query -c xfwm4 -p /general/title_font 2>/dev/null)\"" >> "$backup_file"
            ;;
        *KDE*|*PLASMA*)
            local kread_cmd="kreadconfig5"; command -v kreadconfig6 >/dev/null 2>&1 && kread_cmd="kreadconfig6"
            echo "KDE_INT=\"$(run_as_user "$kread_cmd" --file kdeglobals --group General --key font 2>/dev/null)\"" >> "$backup_file"
            echo "KDE_MONO=\"$(run_as_user "$kread_cmd" --file kdeglobals --group General --key fixed 2>/dev/null)\"" >> "$backup_file"
            echo "KDE_TITLE_A=\"$(run_as_user "$kread_cmd" --file kdeglobals --group WM --key activeFont 2>/dev/null)\"" >> "$backup_file"
            echo "KDE_TITLE_I=\"$(run_as_user "$kread_cmd" --file kdeglobals --group WM --key inactiveFont 2>/dev/null)\"" >> "$backup_file"
            ;;
    esac
    status_msg "DONE" "[Backup] Comprehensive font settings securely logged."
}

restore_font_settings() {
    local backup_file="$REAL_HOME/.linux-config-wizard.font-backup"
    [[ ! -f "$backup_file" ]] && { status_msg "WARNING" "No font backup found to restore."; return 1; }

    source "$backup_file"

    case "$DE" in
        *GNOME*)
            [[ -n "$GNOME_INT" ]] && run_as_user gsettings set org.gnome.desktop.interface font-name "$GNOME_INT" 2>/dev/null
            [[ -n "$GNOME_DOC" ]] && run_as_user gsettings set org.gnome.desktop.interface document-font-name "$GNOME_DOC" 2>/dev/null
            [[ -n "$GNOME_MONO" ]] && run_as_user gsettings set org.gnome.desktop.interface monospace-font-name "$GNOME_MONO" 2>/dev/null
            [[ -n "$GNOME_TITLE" ]] && run_as_user gsettings set org.gnome.desktop.wm.preferences titlebar-font "$GNOME_TITLE" 2>/dev/null
            ;;
        *MATE*)
            [[ -n "$MATE_INT" ]] && run_as_user gsettings set org.mate.interface font-name "$MATE_INT" 2>/dev/null
            [[ -n "$MATE_DOC" ]] && run_as_user gsettings set org.mate.interface document-font-name "$MATE_DOC" 2>/dev/null
            [[ -n "$MATE_MONO" ]] && run_as_user gsettings set org.mate.interface monospace-font-name "$MATE_MONO" 2>/dev/null
            [[ -n "$MATE_TITLE" ]] && run_as_user gsettings set org.mate.Marco.general titlebar-font "$MATE_TITLE" 2>/dev/null
            ;;
        *XFCE*)
            [[ -n "$XFCE_INT" ]] && run_as_user xfconf-query -c xsettings -p /Net/FontName -s "$XFCE_INT" 2>/dev/null
            [[ -n "$XFCE_MONO" ]] && run_as_user xfconf-query -c xsettings -p /Gtk/MonospaceFontName -s "$XFCE_MONO" 2>/dev/null
            [[ -n "$XFCE_TITLE" ]] && run_as_user xfconf-query -c xfwm4 -p /general/title_font -s "$XFCE_TITLE" 2>/dev/null
            ;;
        *KDE*|*PLASMA*)
            local kw_cmd="kwriteconfig5"; command -v kwriteconfig6 >/dev/null 2>&1 && kw_cmd="kwriteconfig6"
            [[ -n "$KDE_INT" ]] && run_as_user "$kw_cmd" --file kdeglobals --group General --key font "$KDE_INT" 2>/dev/null
            [[ -n "$KDE_MONO" ]] && run_as_user "$kw_cmd" --file kdeglobals --group General --key fixed "$KDE_MONO" 2>/dev/null
            [[ -n "$KDE_TITLE_A" ]] && run_as_user "$kw_cmd" --file kdeglobals --group WM --key activeFont "$KDE_TITLE_A" 2>/dev/null
            [[ -n "$KDE_TITLE_I" ]] && run_as_user "$kw_cmd" --file kdeglobals --group WM --key inactiveFont "$KDE_TITLE_I" 2>/dev/null
            ;;
    esac
    status_msg "DONE" "[Restore] Font settings successfully reverted to prior state."
}

font_configuration_wizard() {
    script_verification_wizard || return 1
    clear
    status_msg "INFO" "Advanced Granular Font Configuration Wizard"

    # Force a strict font cache update for the real user before querying
    run_as_user fc-cache -f "$REAL_HOME/.local/share/fonts" >/dev/null 2>&1
    
    # Safely extract font family names
    mapfile -t all_found_fonts < <(run_as_user fc-list 2>/dev/null | grep -i "$REAL_HOME/.local/share/fonts" | awk -F: '{print $2}' | awk -F, '{print $1}' | sed 's/^[ \t]*//;s/[ \t]*$//' | sort -u | head -20)
    
    [[ ${#all_found_fonts[@]} -eq 0 ]] && { status_msg "WARNING" "No fonts found in $REAL_HOME/.local/share/fonts."; return 1; }

    # Display 1: Unified Font Catalog
    local font_keys=()
    for ((i=1; i<=${#all_found_fonts[@]}; i++)); do font_keys+=("$i"); done
    printf '%s\n' "${all_found_fonts[@]}" | print_modern_table "1. Available Font Families" "${font_keys[@]}"

    # Display 2: Size Catalog
    local size_keys=("12" "13" "14" "15" "16" "17" "18")
    printf '%s\n' "12px" "13px" "14px" "15px" "16px" "17px" "18px" | print_modern_table "2. Font Size Options" "${size_keys[@]}"

    # Display 3: Target Placement Catalog
    local cat_keys=("1" "2" "3" "4" "5")
    local cat_vals=("Interface / General UI" "Document Typography" "Monospace / Terminal" "Window Titlebar" "Apply to ALL Categories")
    printf '%s\n' "${cat_vals[@]}" | print_modern_table "3. Target Placement" "${cat_keys[@]}"

    status_msg "ASK" "Select Font ID (from Table 1):"
    read -r font_num
    status_msg "ASK" "Select Target Size (12-18):"
    read -r font_size
    status_msg "ASK" "Select Target Placement (1-5):"
    read -r font_cat

    # Input Validation
    local selected_font=""
    if [[ "$font_num" =~ ^[0-9]+$ ]] && ((font_num >= 1 && font_num <= ${#all_found_fonts[@]})); then
        selected_font="${all_found_fonts[$((font_num-1))]}"
    fi
    [[ -z "$selected_font" ]] && { status_msg "FAILED" "Invalid Font ID selected."; return 1; }
    
    [[ "$font_size" =~ ^[0-9]+$ ]] || font_size=11
    [[ "$font_cat" =~ ^[1-5]$ ]] || font_cat=5 # Default to Apply All

    backup_font_settings
    if ! confirm_action "Inject new font settings into Desktop Environment?" ; then return 0; fi

    local apply_ok=true
    local f_str="$selected_font $font_size"
    local kde_f_str="$selected_font,$font_size,-1,5,50,0,0,0,0,0"

    # Injection Engine mapped by Desktop Environment and Selected Category
    case "${SYSTEM_INFO[de]}" in
        *GNOME*)
            [[ "$font_cat" == "1" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.gnome.desktop.interface font-name "$f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "2" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.gnome.desktop.interface document-font-name "$f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "3" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.gnome.desktop.interface monospace-font-name "$f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "4" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.gnome.desktop.wm.preferences titlebar-font "$f_str" 2>/dev/null || apply_ok=false; }
            ;;
        *MATE*)
            [[ "$font_cat" == "1" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.mate.interface font-name "$f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "2" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.mate.interface document-font-name "$f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "3" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.mate.interface monospace-font-name "$f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "4" || "$font_cat" == "5" ]] && { run_as_user gsettings set org.mate.Marco.general titlebar-font "$f_str" 2>/dev/null || apply_ok=false; }
            ;;
        *XFCE*)
            [[ "$font_cat" == "1" || "$font_cat" == "2" || "$font_cat" == "5" ]] && { run_as_user xfconf-query -c xsettings -p /Net/FontName -s "$f_str" --create -t string 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "3" || "$font_cat" == "5" ]] && { run_as_user xfconf-query -c xsettings -p /Gtk/MonospaceFontName -s "$f_str" --create -t string 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "4" || "$font_cat" == "5" ]] && { run_as_user xfconf-query -c xfwm4 -p /general/title_font -s "$f_str" --create -t string 2>/dev/null || apply_ok=false; }
            ;;
        *KDE*|*PLASMA*)
            local kw_cmd="kwriteconfig5"; command -v kwriteconfig6 >/dev/null 2>&1 && kw_cmd="kwriteconfig6"
            [[ "$font_cat" == "1" || "$font_cat" == "2" || "$font_cat" == "5" ]] && { run_as_user "$kw_cmd" --file kdeglobals --group General --key font "$kde_f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "3" || "$font_cat" == "5" ]] && { run_as_user "$kw_cmd" --file kdeglobals --group General --key fixed "$kde_f_str" 2>/dev/null || apply_ok=false; }
            [[ "$font_cat" == "4" || "$font_cat" == "5" ]] && { 
                run_as_user "$kw_cmd" --file kdeglobals --group WM --key activeFont "$kde_f_str" 2>/dev/null || apply_ok=false
                run_as_user "$kw_cmd" --file kdeglobals --group WM --key inactiveFont "$kde_f_str" 2>/dev/null || apply_ok=false
            }
            ;;
        *) apply_ok=false ;;
    esac

    if [[ "$apply_ok" = true ]]; then
        status_msg "DONE" "Typography configuration applied successfully."
        ! confirm_action "Keep new font? (No = revert to backup)" "y" && restore_font_settings
    else
        status_msg "WARNING" "Some font injections failed. This is typical if a schema is absent in your specific OS flavor."
        ! confirm_action "Keep partial font changes? (No = revert to backup)" "y" && restore_font_settings
    fi
}

wallpaper_configuration_wizard() {
    script_verification_wizard || return 1
    clear
    mapfile -t wallpapers < <(find "$REAL_HOME/Pictures/myWall" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \) 2>/dev/null | head -20)

    [[ ${#wallpapers[@]} -eq 0 ]] && { status_msg "WARNING" "No wallpaper payloads found in $REAL_HOME/Pictures/myWall."; return 1; }

    local wp_keys=() wp_names=()
    for i in "${!wallpapers[@]}"; do
        wp_keys+=("$((i+1))"); wp_names+=("$(basename "${wallpapers[i]}")")
    done

    printf '%s\n' "${wp_names[@]}" | print_modern_table "Wallpaper Catalog" "${wp_keys[@]}"

    status_msg "ASK" "Target Wallpaper ID:"
    read -r wp_num
    local idx=$((wp_num-1))
    local selected_wp="${wallpapers[$idx]}"

    [[ -z "$selected_wp" ]] && { status_msg "FAILED" "Invalid ID."; return 1; }

    confirm_action "Inject $(basename "$selected_wp") as active background?" && {
        case "${SYSTEM_INFO[de]}" in
            *GNOME*)
                run_as_user gsettings set org.gnome.desktop.background picture-uri "file://$selected_wp"
                run_as_user gsettings set org.gnome.desktop.background picture-uri-dark "file://$selected_wp" 2>/dev/null || true
                status_msg "DONE" "Wallpaper applied via GNOME protocol." ;;
            *MATE*)
                run_as_user gsettings set org.mate.background picture-filename "$selected_wp" 2>/dev/null || true
                status_msg "DONE" "Wallpaper applied via MATE protocol." ;;
            *XFCE*)
                local xfce_props
                xfce_props=$(run_as_user xfconf-query -c xfce4-desktop -p /backdrop -l 2>/dev/null | grep "last-image")
                for prop in $xfce_props; do
                    run_as_user xfconf-query -c xfce4-desktop -p "$prop" --set "$selected_wp" 2>/dev/null || true
                done
                status_msg "DONE" "Wallpaper applied across XFCE displays." ;;
            *KDE*|*PLASMA*)
                if command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
                    run_as_user plasma-apply-wallpaperimage "$selected_wp" >/dev/null 2>&1
                    status_msg "DONE" "Wallpaper applied via Plasma CLI."
                elif command -v qdbus6 >/dev/null 2>&1 || command -v qdbus >/dev/null 2>&1; then
                    local qdbus_cmd; qdbus_cmd=$(command -v qdbus6 || command -v qdbus)
                    run_as_user "$qdbus_cmd" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
                    "var Desktops = desktops(); for (i=0;i<Desktops.length;i++) { d = Desktops[i]; d.wallpaperPlugin = 'org.kde.image'; d.currentConfigGroup = Array('Wallpaper','org.kde.image','General'); d.writeConfig('Image','file://$selected_wp'); }" >/dev/null 2>&1 || true
                    status_msg "DONE" "Wallpaper applied via D-BUS."
                fi ;;
        esac
    }
}

setup_terminal_banner() {
    script_verification_wizard || return 1
    local shell_config="$REAL_HOME/.${SYSTEM_INFO[shell]}rc"
    [[ "${SYSTEM_INFO[shell]}" != "zsh" ]] && shell_config="$REAL_HOME/.bashrc"

    local count=0
    # Clean check for existing banner lines without piping error codes
    if [[ -f "$shell_config" ]]; then
        count=$(grep -c "figlet.*lolcat" "$shell_config" 2>/dev/null)
        [[ -z "$count" ]] && count=0
    fi

    if [[ ! -f "$shell_config" || "$count" -eq 0 ]]; then
        clear
        status_msg "ASK" "Enter designated alias/username:"
        read -r username
        status_msg "ASK" "Enter tagline (default: Advanced System Active):"
        read -r tagline
        tagline="${tagline:-Advanced System Active}"

        {
            echo
            echo "# --- System Banner Injection ---"
            echo "if command -v figlet >/dev/null 2>&1 && command -v lolcat >/dev/null 2>&1; then"
            echo "    clear"
            echo "    figlet \"$username\" | lolcat -a -d 1"
            echo "    figlet -f term \"$tagline\" | lolcat"
            echo "    echo"
            echo "fi"
            echo "# -------------------------------"
        } >> "$shell_config"
        sudo chown "$REAL_USER":"$REAL_USER" "$shell_config"
        status_msg "DONE" "Banner injected into $shell_config"
    else
        status_msg "INFO" "Terminal banner already present in $shell_config"
    fi
}

personalization_wizard() {
    script_verification_wizard || return 1
    
    while true; do
        if command -v whiptail >/dev/null 2>&1; then
            local choice
            choice=$(whiptail --backtitle "Linux Config Wizard v3.1" \
                --title "Aesthetic & Personalization Framework" --menu \
                "Select target element:" 18 60 5 \
                "1" "System Typography (Fonts)" \
                "2" "Desktop Wallpaper" \
                "3" "Terminal Banner" \
                "4" "Back to Main" 3>&1 1>&2 2>&3)

            case "$choice" in
                1) font_configuration_wizard; pause_for_enter ;;
                2) wallpaper_configuration_wizard; pause_for_enter ;;
                3) setup_terminal_banner; pause_for_enter ;;
                4|"") return 0 ;;
            esac
        else
            return 0
        fi
    done
}

# =================================================================================================
# Main Execution & Routing
# =================================================================================================

show_main_menu() {
    script_verification_wizard

    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --backtitle "Developed by Sileosec Privated Limited" \
            --title "Linux Config Wizard v3.1" --menu \
            "Select Option:" 22 80 9 \
            "1" "System Update & Upgrade" \
            "2" "Select & Install Tools" \
            "3" "Firewall Configuration" \
            "4" "System Hardening" \
            "5" "Personalization" \
            "6" "Anonsurf Integration (Parrot OS Only)" \
            "7" "System Information" \
            "8" "Script Logs" \
            "0" "Terminate Session" 3>&1 1>&2 2>&3)

        case "$choice" in
            1) clear; update_system; pause_for_enter ;;
            2) clear; install_tools; pause_for_enter ;;
            3) firewall_wizard ;; # has its own internal loop and pause
            4) clear; security_hardening_wizard; pause_for_enter ;;
            5) personalization_wizard ;; # has its own internal loop and pause
            6) anonsurf_wizard ;; # has its own internal loop and pause
            7) clear; detect_system_info; pause_for_enter ;;
            8) less "$LOG_FILE" ;;
            0|"") exit 0 ;;
        esac
    fi

    show_main_menu
}

main() {
    trap 'status_msg "WARNING" "Session interrupted by SIGINT/TERM"; exit 130' INT TERM
    trap 'error_exit "Critical execution failure detected."' ERR

    show_main_menu
}

main "$@"