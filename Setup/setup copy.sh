#!/bin/bash

# ==========================================================================================================================================================
# Linux System Configuration Wizard v2.1 (FIXED)
# Production-ready standalone automation script
#
# Developer     : Sorathiya Viral (Sileosec)
# Version       : v2.0
# Date          : 12-Dec-2024 
# ==========================================================================================================================================================

# Color codes (POSIX compliant)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
PURPLE='\033[0;35m'
BOLD='\033[1m'
RESET='\033[0m'

# Global variables
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$HOME/.linux-config-wizard.log"
ASSETS_DIR="$SCRIPT_DIR/Assets"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Initialize log
init_log() {
    echo "=== Linux Config Wizard Started: $TIMESTAMP ===" >> "$LOG_FILE"
}

# Logging function
log() {
    echo "[$TIMESTAMP] $1" >> "$LOG_FILE"
}

# Status messages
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

# Error handling
error_exit() {
    status_msg "FAILED" "$1"
    exit 1
}

# User confirmation
confirm_action() {
    local prompt="$1"
    local default="${2:-y}"
    
    while true; do
        if [[ "$default" == "y" ]]; then
            read -p "$(echo -e "${CYAN}[ASK] $prompt [Y/n]: ${RESET}")" yn
            case $yn in
                [Yy]*|"") return 0 ;;
                [Nn]*) return 1 ;;
            esac
        else
            read -p "$(echo -e "${CYAN}[ASK] $prompt [y/N]: ${RESET}")" yn
            case $yn in
                [Yy]*) return 0 ;;
                [Nn]*|"") return 1 ;;
            esac
        fi
    done
}

# Print banner (FIXED - no backslashes)
print_banner() {
    clear
    echo -e "${BOLD}${PURPLE}"
    if command -v figlet >/dev/null 2>&1; then
        figlet "Linux Config" 2>/dev/null || echo "Linux Config Wizard"
    else
        echo "██      ██ ███    ██ ██    ██ ██   ██      ██████  ██████  ███    ██ ███████ ██  ██████  "
        echo "██      ██ ████   ██ ██    ██  ██ ██      ██      ██    ██ ████   ██ ██      ██ ██       "
        echo "██      ██ ██ ██  ██ ██    ██   ███       ██      ██    ██ ██ ██  ██ █████   ██ ██   ███ "
        echo "██      ██ ██  ██ ██ ██    ██  ██ ██      ██      ██    ██ ██  ██ ██ ██      ██ ██    ██ "
        echo "███████ ██ ██   ████  ██████  ██   ██      ██████  ██████  ██   ████ ██      ██  ██████  "
    fi
    echo "Advanced System Configuration Tool v2.1"
    echo -e "${RESET}"
    echo
}

# Detect system information (table format)
detect_system_info() {
    print_banner
    status_msg "INFO" "Detecting system information..."

    # System info detection (local variables)
    local DISTRO SYS_TYPE VERSION KERNEL SHELL DE DISK_INFO IP_INFO NET_IFACE USER_INFO
    local bold blue reset max_label=0 max_value=0 total_width border

    # Color definitions (safe fallbacks)
    bold=$(tput bold 2>/dev/null || true)
    blue=$(tput setaf 4 2>/dev/null || true)
    reset=$(tput sgr0 2>/dev/null || true)

    # Your existing detection logic (unchanged)
    DISTRO=$(lsb_release -ds 2>/dev/null || grep PRETTY_NAME /etc/os-release | cut -d'"' -f2 || hostnamectl | grep "Operating System" | cut -d':' -f2 | xargs 2>/dev/null || echo "Unknown")
    SYS_TYPE=$(uname -s)
    VERSION=$(lsb_release -rs 2>/dev/null || grep VERSION_ID /etc/os-release | cut -d'"' -f2 || echo "Unknown")
    KERNEL=$(uname -r)
    # SHELL=$(basename "$SHELL")
    SHELL=${SHELL##*/}; [[ -z "$SHELL" ]] && SHELL="-"
    
    # Desktop Environment
    DE=$(echo "$XDG_CURRENT_DESKTOP" 2>/dev/null | tr '[:lower:]' '[:upper:]')
    [[ -z "$DE" ]] && DE=$(ps -e | grep -iE "(gnome-shell|plasma|xfce4|mate)" | head -1 | awk '{print $4}' | tr '[:lower:]' '[:upper:]' 2>/dev/null || echo "CLI")
    
    # Disk info
    DISK_INFO=$(df -h / | tail -1 | awk '{printf "%s, %s/%s used (%s)", $2, $3, $2, $5}')
    
    # RAM info - Total / Used / Free
    RAM_INFO=$(free -h | grep "^Mem:" | awk '{
    printf "%s total, %s used, %s available", $2, $3, $7
    }' 2>/dev/null || echo "-")
    
    # Network info
    IP_INFO=$(hostname -I 2>/dev/null | awk '{print $1}' || ip route get 1.1.1.1 2>/dev/null | awk '{print $7;exit}' || echo "Unknown")
    NET_IFACE=$(ip route | grep default | awk '{print $5}' | head -1 2>/dev/null || echo "Unknown")
    
    # User info
    USER_INFO=$(whoami)

    # Responsive calculation
    local -a labels values
    labels=("Distribution" "System Type" "Version" "Kernel" "Default Shell" "Desktop Environment" "Ram Usage" "Disk Usage" "IP Address" "Current User")
    values=("$DISTRO" "$SYS_TYPE" "$VERSION" "$KERNEL" "$SHELL" "$DE" "$RAM_INFO" "$DISK_INFO" "$IP_INFO ($NET_IFACE)" "$USER_INFO")

    for i in "${!labels[@]}"; do
        ((max_label=${#labels[i]} > max_label ? ${#labels[i]} : max_label))
        ((max_value=${#values[i]} > max_value ? ${#values[i]} : max_value))
    done

    # Updated width: label + space + colon + space + value + space + pipes = +6
    total_width=$((max_label + max_value + 5))
    border=$(printf '─%.0s' $(seq 1 $total_width))

    # RIGHT-ALIGNED LABELS + COLON SEPARATOR
    echo
    echo -e "╭${border}╮"
    for i in "${!labels[@]}"; do
        printf "│ %*s : %-${max_value}s │\n" $((max_label)) "${labels[i]}" "${values[i]}"
    done
    echo -e "╰${border}╯"
    echo
    
    log "System detected: $DISTRO ($DE)"
}



# Package manager detection
detect_package_manager() {
    if command -v apt >/dev/null 2>&1; then echo "apt"; fi ||
    if command -v dnf >/dev/null 2>&1; then echo "dnf"; fi ||
    if command -v pacman >/dev/null 2>&1; then echo "pacman"; fi ||
    if command -v zypper >/dev/null 2>&1; then echo "zypper"; fi ||
    error_exit "Unsupported package manager"
}

# System update
update_system() {
    print_banner
    status_msg "INFO" "Starting system update process..."
    echo
    
    local pm=$(detect_package_manager)
    status_msg "INFO" "Using package manager: $pm"
    echo
    
    if confirm_action "Proceed with full system update and cleanup?"; then
        case $pm in
            "apt")
                sudo apt update || error_exit "apt update failed"
                sudo apt full-upgrade -y || error_exit "apt upgrade failed"
                command -v snap >/dev/null 2>&1 && sudo snap refresh
                sudo apt autoremove -y
                sudo apt autoclean
                sudo apt autopurge -y
                sudo apt clean
                ;;
            "dnf")
                sudo dnf check-update
                sudo dnf upgrade -y || error_exit "dnf upgrade failed"
                sudo dnf autoremove -y
                sudo dnf clean all
                ;;
            "pacman")
                sudo pacman -Sy
                sudo pacman -Syu --noconfirm || error_exit "pacman upgrade failed"
                sudo pacman -Rns $(pacman -Qtdq) 2>/dev/null || true
                sudo pacman -Sc --noconfirm
                ;;
            "zypper")
                sudo zypper refresh
                sudo zypper update -y || error_exit "zypper update failed"
                sudo zypper clean -a
                ;;
        esac
        status_msg "DONE" "System update completed successfully"
        echo
        
        if confirm_action "Reboot system now?" "n"; then
            status_msg "INFO" "Rebooting system in 5 seconds..."
            sleep 5
            sudo reboot
        fi
    else
        status_msg "INFO" "System update cancelled by user"
    fi
}

# Install essential tools
install_tools() {
    print_banner
    status_msg "INFO" "Installing essential tools and utilities..."
    echo
    
    local pm=$(detect_package_manager)
    
    if confirm_action "Install essential system tools?"; then
        case $pm in
            "apt")
                local packages=(
                    "ufw" "figlet" "lolcat" "zsh" "fish" "python3" "python3-pip"
                    "net-tools" "curl" "wget" "git" "docker.io" "tor" "build-essential"
                    "apache2"
                )
                
                # DE-specific packages (using local DE from detect_system_info if needed)
                local DE=$(echo "$XDG_CURRENT_DESKTOP" 2>/dev/null | tr '[:lower:]' '[:upper:]' || echo "CLI")
                case "${DE,,}" in
                    *gnome*) packages+=("gedit" "gnome-tweaks" "gnome-shell-extension-manager") ;;
                    *kde*|*plasma*) packages+=("konsole") ;;
                    *kali*) packages+=("kali-tweaks") ;;
                    *mate*) packages+=("pluma") ;;
                esac
                
                sudo apt update
                if sudo apt install -y "${packages[@]}"; then
                    status_msg "DONE" "All essential tools installed successfully"
                else
                    status_msg "WARNING" "Some packages may have failed to install"
                fi
                ;;
            "dnf")
                sudo dnf install -y curl wget git python3 net-tools docker tor httpd
                status_msg "DONE" "Essential tools installed (dnf)"
                ;;
        esac
    fi
    
    echo
    # Brave browser
    if confirm_action "Install Brave browser?" "n"; then
        case $pm in
            "apt")
                sudo apt install -y curl || error_exit "curl installation failed"
                curl -fsSLo /tmp/brave-keyring.gpg https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
                sudo mv /tmp/brave-keyring.gpg /usr/share/keyrings/
                echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" | sudo tee /etc/apt/sources.list.d/brave-browser-release.list
                sudo apt update
                sudo apt install -y brave-browser && status_msg "DONE" "Brave browser installed" || status_msg "FAILED" "Brave installation failed"
                ;;
        esac
    fi
}

# Firewall management (FIXED whiptail)
firewall_setup() {
    print_banner
    status_msg "INFO" "Firewall configuration wizard..."
    echo
    
    if ! command -v ufw >/dev/null 2>&1; then
        status_msg "INFO" "Installing UFW..."
        sudo apt install -y ufw || status_msg "WARNING" "UFW installation failed"
    fi
    echo
    
    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --title "Firewall Setup" --menu "Choose firewall action:" 18 60 6 \
            "NORMAL :"  "Apply normal firewall rules" \
            "HARDEN :"  "Apply hardened firewall rules" \
            "RESET  :"  "Reset UFW configuration" \
            "STATUS :"  "Show firewall status" \
            "PORTS  :"  "Show open ports" \
            "BACK   :"  "Return to main menu" 3>&1 1>&2 2>&3)
        
        if [[ $? -eq 0 && -n "$choice" ]]; then
            case "$choice" in
                "normal")
                    if confirm_action "Apply normal firewall rules?"; then
                        sudo ufw enable
                        sudo ufw default deny incoming
                        sudo ufw default allow outgoing
                        sudo ufw deny 22 && sudo ufw deny out 22
                        sudo ufw deny 3389 && sudo ufw deny out 3389
                        sudo ufw logging on low
                        sudo ufw reload
                        status_msg "DONE" "Normal firewall rules applied successfully"
                    fi
                    ;;
                "harden")
                    if confirm_action "Apply hardened firewall rules?"; then
                        sudo ufw --force enable
                        sudo ufw default deny incoming
                        sudo ufw default allow outgoing
                        sudo ufw deny 22 && sudo ufw deny out 22
                        sudo ufw deny 3389 && sudo ufw deny out 3389
                        sudo ufw deny 23 && sudo ufw deny out 23
                        sudo ufw deny 445 && sudo ufw deny out 445
                        sudo ufw logging on high
                        sudo ufw reload
                        status_msg "DONE" "Hardened firewall rules applied"
                    fi
                    ;;
                "reset")
                    if confirm_action "Reset ALL firewall rules?" "n"; then
                        sudo ufw reset
                        sudo ufw reload
                        status_msg "DONE" "Firewall configuration reset"
                    fi
                    ;;
                "status")
                    echo; sudo ufw status verbose; echo ;;
                "ports")
                    echo; ss -tuln | grep LISTEN | awk '{print $5}' | cut -d: -f2 | sort | uniq -c | sort -nr; echo ;;
            esac
        fi
    else
        # Fallback menu
        echo "Firewall Options:"
        echo "1) Normal rules"
        echo "2) Harden rules" 
        echo "3) Reset"
        echo "4) Status"
        echo "5) Open ports"
        echo -n "Choose (1-5): "; read choice
        
        case $choice in
            1) confirm_action "Apply normal rules?" && { sudo ufw enable; sudo ufw default deny incoming; sudo ufw default allow outgoing; sudo ufw deny 22; sudo ufw deny out 22; sudo ufw logging on low; sudo ufw reload; status_msg "DONE" "Normal rules applied"; } ;;
            2) status_msg "WARNING" "Harden rules - implement manually" ;;
            3) confirm_action "Reset firewall?" "n" && { sudo ufw reset; sudo ufw reload; status_msg "DONE" "Reset complete"; } ;;
            4) sudo ufw status verbose ;;
            5) ss -tuln | grep LISTEN ;;
        esac
    fi
}

# Anonsurf (Parrot OS only)
anonsurf_setup() {
    print_banner
    local DISTRO=$(lsb_release -ds 2>/dev/null || grep PRETTY_NAME /etc/os-release | cut -d'"' -f2 || echo "Unknown")
    
    if [[ "$DISTRO" != *"Parrot"* ]]; then
        status_msg "WARNING" "Anonsurf is only available on Parrot OS"
        return 1
    fi
    
    status_msg "INFO" "Anonsurf management (Parrot OS only)..."
    echo
    
    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --title "Anonsurf Management" --menu "Choose action:" 20 60 8 \
            "START      :"  "Start Anonsurf" \
            "STOP       :"  "Stop Anonsurf" \
            "CHANGE IP  :"  "Change Identity" \
            "STATUS     :"  "Show Status" \
            "MYIP       :"  "Check Tor IP" \
            "BOOT-ON    :"  "Enable at boot" \
            "BOOT-OFF   :"  "Disable at boot" \
            "BACK       :"  "Return" 3>&1 1>&2 2>&3)
        
        [[ $? -eq 0 && -n "$choice" ]] && case "$choice" in
            "start") sudo anonsurf start && status_msg "DONE" "Anonsurf started" ;;
            "stop") sudo anonsurf stop && status_msg "DONE" "Anonsurf stopped" ;;
            "changeid") sudo anonsurf changeid && status_msg "DONE" "Identity changed" ;;
            "status") sudo anonsurf status ;;
            "myip") sudo anonsurf myip ;;
            "boot-on") sudo anonsurf enable-boot && status_msg "DONE" "Boot enabled" ;;
            "boot-off") sudo anonsurf disable-boot && status_msg "DONE" "Boot disabled" ;;
        esac
    else
        echo "1) Start  2) Stop  3) Status  4) My IP  5) Change ID"
        echo -n "Choose: "; read choice
        case $choice in 1) sudo anonsurf start;; 2) sudo anonsurf stop;; 3) sudo anonsurf status;; 4) sudo anonsurf myip;; 5) sudo anonsurf changeid;; esac
    fi
}

# Personalization wizard
personalization_wizard() {
    print_banner
    status_msg "INFO" "Personalization wizard starting..."
    echo
    
    if [[ ! -d "$ASSETS_DIR" ]]; then
        status_msg "WARNING" "Assets directory not found: $ASSETS_DIR"
        status_msg "INFO" "Create Assets/Fonts/ and Assets/Wallpaper/ for custom assets"
        return 1
    fi
    
    # Fonts installation (only if not already installed with correct permissions)
    if [[ -d "$ASSETS_DIR/Fonts" ]]; then
        local fonts_installed=true
        if [[ ! -d "/usr/local/share/fonts/myFonts" ]]; then
            fonts_installed=false
        else
            # Check if any source font is missing in destination
            for font_file in "$ASSETS_DIR/Fonts"/*; do
                [[ -f "$font_file" ]] || continue
                if [[ ! -f "/usr/local/share/fonts/myFonts/$(basename "$font_file")" ]]; then
                    fonts_installed=false
                    break
                fi
            done
        fi
        
        if [[ "$fonts_installed" == false ]]; then
            if confirm_action "Install custom fonts?"; then
                sudo mkdir -p /usr/local/share/fonts/myFonts
                sudo cp "$ASSETS_DIR/Fonts/"* /usr/local/share/fonts/myFonts/ 2>/dev/null
                sudo chmod 644 /usr/local/share/fonts/myFonts/* 2>/dev/null
                sudo fc-cache -fv
                status_msg "DONE" "Custom fonts installed and cache updated"
                echo
            fi
        else
            status_msg "INFO" "Custom fonts already installed, skipping..."
            sudo fc-cache -fv 2>/dev/null
        fi

        # Robust font selection menu (ALWAYS shows your fonts)
        if command -v whiptail >/dev/null 2>&1 && [[ -d "/usr/local/share/fonts/myFonts" ]]; then
            # Method 1: fc-list (preferred)
            local custom_fonts=($(fc-list "/usr/local/share/fonts/myFonts" : family 2>/dev/null | \
                awk -F: '{gsub(/^[ \t]+|[ \t]+$/, "", $1); if($1!="") print $1}' | \
                sort -u | head -15))
            
            # Method 2: Fallback to filenames if fc-list empty
            if [[ ${#custom_fonts[@]} -eq 0 ]]; then
                custom_fonts=($(find /usr/local/share/fonts/myFonts -name "*.{ttf,otf,woff,woff2}" -type f 2>/dev/null | \
                    xargs -n1 basename | sed 's/\.[^.]*$//' | sort -u | head -15))
            fi
            
            if [[ ${#custom_fonts[@]} -gt 0 ]]; then
                local menu_items=()
                for font in "${custom_fonts[@]}"; do
                    [[ -n "$font" ]] && menu_items+=("$font" "$font")
                done
                
                if [[ ${#menu_items[@]} -gt 2 ]]; then
                    local font_choice
                    font_choice=$(whiptail --title "Select Custom Font" \
                        --menu "Choose from myFonts (${#menu_items[@]/2} fonts):" \
                        20 70 12 "${menu_items[@]}" 3>&1 1>&2 2>&3)
                    
                    [[ $? -eq 0 && -n "$font_choice" ]] && \
                        status_msg "INFO" "Font selected: $font_choice (Apply in DE Settings > Appearance)"
                else
                    status_msg "WARNING" "No valid fonts for menu"
                fi
            else
                status_msg "WARNING" "No fonts detected in myFonts directory"
            fi
        else
            [[ ! -d "/usr/local/share/fonts/myFonts" ]] && \
                status_msg "INFO" "Install fonts first to see selection menu"
        fi
    fi
    
    # Wallpapers installation (idempotent)
    if [[ -d "$ASSETS_DIR/Wallpaper" ]]; then
        local wallpapers_installed=true
        if [[ ! -d "/usr/local/share/backgrounds/myWallpaper" ]]; then
            wallpapers_installed=false
        else
            for wp_file in "$ASSETS_DIR/Wallpaper"/*; do
                [[ -f "$wp_file" ]] || continue
                if [[ ! -f "/usr/local/share/backgrounds/myWallpaper/$(basename "$wp_file")" ]]; then
                    wallpapers_installed=false
                    break
                fi
            done
        fi
        
        if [[ "$wallpapers_installed" == false ]]; then
            if confirm_action "Install custom wallpapers?"; then
                sudo mkdir -p /usr/local/share/backgrounds/myWallpaper
                sudo cp "$ASSETS_DIR/Wallpaper/"* /usr/local/share/backgrounds/myWallpaper/ 2>/dev/null
                status_msg "DONE" "Wallpapers installed to /usr/local/share/backgrounds/myWallpaper/"
            fi
        else
            status_msg "INFO" "Custom wallpapers already installed, skipping..."
        fi
    fi
    
    echo
    # Terminal banner (secure + idempotent)
    local shell_config="${HOME}/.${SHELL##*/}rc"
    [[ "$SHELL" != *"zsh"* ]] && shell_config="${HOME}/.bashrc"
    
    if [[ ! -f "$shell_config" || ! $(grep -c "figlet.*lolcat" "$shell_config" 2>/dev/null || echo 0) -gt 0 ]]; then
        if confirm_action "Setup custom terminal banner?"; then
            echo -n "$(status_msg "ASK" "Enter your name: ")"
            read -r username
            echo -n "$(status_msg "ASK" "Enter your tagline (default: Stay Secure): ")"
            read -r tagline
            tagline="${tagline:-Stay Secure}"
            
            # Ultra-secure: literal quoting + printf escape
            local safe_username=$(printf '%q' "$username" | sed "s/'/\\\\'/g")
            local safe_tagline=$(printf '%q' "$tagline" | sed "s/'/\\\\'/g")
            
            cat >> "$shell_config" << 'EOF'

# Custom terminal banner (personalization wizard)
echo ''
figlet '"$username"' | lolcat
figlet -f term '"$tagline"' | lolcat
echo --------------------------
EOF

            sed -i "s|\\"\$username\\\"|$safe_username|g; s|\\"\$tagline\\\"|$safe_tagline|g" "$shell_config"
            status_msg "DONE" "Secure banner added to $shell_config"
        fi
    else
        status_msg "INFO" "Terminal banner already configured, skipping..."
    fi
}



# Main menu
show_main_menu() {
    detect_system_info
    
    echo
    if command -v whiptail >/dev/null 2>&1; then
        local choice
        choice=$(whiptail --title "Main Menu" --menu "Select action:" 22 80 8 \
            "1"  "System Update & Upgrade" \
            "2"  "Install Essential Tools" \
            "3"  "Firewall Configuration" \
            "4"  "Anonsurf (Parrot OS)" \
            "5"  "Personalization Wizard" \
            "6"  "System Information Only" \
            "7"  "View Log File" \
            "0"  "Exit" 3>&1 1>&2 2>&3)
        
        case "$choice" in
            "1") update_system ;;
            "2") install_tools ;;
            "3") firewall_setup ;;
            "4") anonsurf_setup ;;
            "5") personalization_wizard ;;
            "6") detect_system_info; echo "Press Enter..."; read ;;
            "7") less "$LOG_FILE" ;;
            "0"|"") exit 0 ;;
        esac
    else
        # Fallback text menu
        echo "========================================"
        echo "Main Menu:"
        echo "1) System Update    2) Install Tools"
        echo "3) Firewall        4) Anonsurf (Parrot)"
        echo "5) Personalization 6) System Info"
        echo "7) View Logs       0) Exit"
        echo "========================================"
        echo -n "Choose: "; read choice
        
        case "$choice" in
            1) update_system ;;
            2) install_tools ;;
            3) firewall_setup ;;
            4) anonsurf_setup ;;
            5) personalization_wizard ;;
            6) detect_system_info; echo "Press Enter..."; read ;;
            7) less "$LOG_FILE" ;;
            0) exit 0 ;;
            *) status_msg "WARNING" "Invalid option" ;;
        esac
    fi
    
    echo
    echo "Press Enter to continue..."
    read
    show_main_menu
}

# Argument parsing
parse_args() {
    case "$1" in
        --update)    update_system ;;
        --tools)     install_tools ;;
        --ufw)       firewall_setup ;;
        --anonsurf)  anonsurf_setup ;;
        --personalize) personalization_wizard ;;
        --info|-i)   detect_system_info ;;
        --log|-l)    less "$LOG_FILE" ;;
        --help|-h)
            echo "Usage: $0 [OPTION]"
            echo "  --update      System update"
            echo "  --tools       Install tools"
            echo "  --ufw         Firewall setup"
            echo "  --anonsurf    Anonsurf (Parrot)"
            echo "  --personalize Personalization"
            echo "  --info, -i    System info"
            echo "  --log, -l     View logs"
            echo "  --help, -h    Show this help"
            ;;
        *) show_main_menu ;;
    esac
}

# Prerequisites
check_prerequisites() {
    command -v whiptail >/dev/null 2>&1 || { sudo apt install -y whiptail 2>/dev/null || sudo dnf install -y whiptail 2>/dev/null || true; }
}

# Main
main() {
    init_log
    check_prerequisites
    
    if [[ $# -gt 0 ]]; then
        parse_args "$@"
    else
        show_main_menu
    fi
}

# Traps
trap 'status_msg "INFO" "Script interrupted by user"; exit 130' INT TERM
trap 'error_exit "Script execution failed"' ERR

main "$@"