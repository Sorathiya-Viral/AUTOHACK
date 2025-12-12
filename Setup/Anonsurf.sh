#!/bin/bash
# Anonsurf.sh

# Description   : Automates the installation and management of AnonSurf on Debian-based systems
# Developer     : Sorathiya Viral (Sileosec)
# Version       : v2.0
# Date          : 12-Dec-2024


# Define color codes
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
RESET="\e[0m"

# Function to check if a command is installed
check_command_installed() {
    command -v "$1" &> /dev/null
}

# Function to check if a package is installed
check_package_installed() {
    dpkg -l | grep -qw "$1"
}

# Function to install a package if it's not installed
install_package_if_missing() {
    if ! check_package_installed "$1"; then
        echo -e "${YELLOW}[+] $1 is not installed. Would you like to install it? (Y/N)${RESET}"
        read -r response
        if [[ "$response" =~ ^[Yy]$ ]]; then
            echo -e "${CYAN}Installing $1...${RESET}"
            sudo apt install "$1"  # No -y option, will prompt for confirmation
            if ! check_package_installed "$1"; then
                echo -e "${RED}Failed to install $1. Exiting.${RESET}"
                exit 1
            fi
        else
            echo -e "${RED}$1 is required for this script to function properly. Exiting.${RESET}"
            exit 1
        fi
    else
        echo -e "${GREEN}> $1 is already installed.${RESET}"
    fi
}

# Function to check if anonsurf is installed
check_anonsurf_installed() {
    check_command_installed anonsurf
}

# Function to install anonsurf
install_anonsurf() {
    echo -e "${YELLOW}[+] Installing anonsurf...${RESET}"
    echo
    # Try to install anonsurf using apt
    if sudo apt install -y anonsurf; then
        echo -e "${GREEN}Anonsurf installed successfully using apt.${RESET}"
        echo
    else
        echo -e "${RED}Anonsurf not found in apt repositories. Please check your sources or install it manually.${RESET}"
    fi
}


# Function to start anonsurf
start_anonsurf() {
    echo
    echo -e "${YELLOW}[+] Starting anonsurf...${RESET}"
    sudo anonsurf start
}

# Function to enable anonsurf to start at boot
enable_anonsurf_boot() {
    echo -e "${RED}[+] Enabling anonsurf to start at boot...${RESET}"
    sudo anonsurf enable-boot
}

# Function to print the current IP addresses
print_ip() {
    echo -e "${CYAN}Current Private IP address ⬎ ${RESET}"
    PRIVATE_IP=$(hostname -I | awk '{print $1}')
    echo -e "${RESET}$PRIVATE_IP${RESET}"

    echo  # Blank line for spacing

    echo -e "${CYAN}Current Public IP address ⬎ ${RESET}"
    if check_command_installed curl; then
        PUBLIC_IP=$(curl -s https://api.ipify.org || curl -s https://checkip.amazonaws.com || curl -s https://ipinfo.io/ip)
    else
        echo -e "${RED}Error: curl is not installed. Cannot fetch public IP.${RESET}"
        return
    fi

    if [ -z "$PUBLIC_IP" ]; then
        echo -e "${RED}Error: Unable to fetch public IP address.${RESET}"
    else
        echo -e "${RESET}$PUBLIC_IP${RESET}"
    fi

    echo  # Blank line for spacing
}

# Function to display the menu and handle user input
display_menu() {
    echo
    echo -e "${YELLOW}[+] Select an option:${RESET}"
    echo
    echo -e "${CYAN}1. Start AnonSurf${RESET}"
    echo -e "${CYAN}2. Stop AnonSurf${RESET}"
    echo -e "${CYAN}3. Change Identity${RESET}"
    echo -e "${CYAN}4. Show Status${RESET}"
    echo -e "${CYAN}5. Check My Tor IP${RESET}"
    echo -e "${CYAN}6. Check if AnonSurf is enabled at boot${RESET}"
    echo -e "${CYAN}7. Enable AnonSurf at boot${RESET}"
    echo -e "${CYAN}8. Disable AnonSurf at boot${RESET}"
    echo -e "${CYAN}0. Exit${RESET}"
    
    echo  # Blank line for spacing

    read -p "Enter your choice [0-8]: " choice

    case $choice in
        1)
            start_anonsurf
            ;;
        2)
            echo
            echo -e "${YELLOW}[+] Stopping AnonSurf...${RESET}"
            sudo anonsurf stop
            ;;
        3)
            echo
            echo -e "${YELLOW}[+] Changing identity...${RESET}"
            sudo anonsurf changeid
            ;;
        4)
            echo
            echo -e "${YELLOW}[+] Showing status...${RESET}"
            sudo anonsurf status
            ;;
        5)
            echo
            echo -e "${YELLOW}[+] Checking public IP...${RESET}"
            sudo anonsurf myip
            ;;
        6)
            echo
            echo -e "${YELLOW}[+] Checking if AnonSurf is enabled at boot...${RESET}"
            sudo anonsurf status-boot
            ;;
        7)
            echo
            enable_anonsurf_boot
            ;;
        8)
            echo
            echo -e "${YELLOW}[+] Disabling AnonSurf at boot...${RESET}"
            sudo anonsurf disable-boot
            ;;
        0)
            echo
            echo -e "${GREEN}Exiting...${RESET}"
            exit 0
            ;;
        *)
            echo
            echo -e "${RED}Invalid choice. Please select a valid option.${RESET}"
            ;;
    esac

    echo  # Blank line for spacing
}

# Main script logic
# Check and install required tools
echo

install_package_if_missing curl
install_package_if_missing net-tools

if check_anonsurf_installed; then
    echo -e "${GREEN}> AnonSurf is already installed ..${RESET}"
    echo
    echo -e "${CYAN}Status ⬎ ${RESET}"
    echo
    sudo anonsurf status
    echo
    print_ip
else
    echo
    install_anonsurf
    echo
    start_anonsurf
    echo
    print_ip
    echo
    enable_anonsurf_boot
fi

# Display the menu after executing previous functionality
while true; do
    display_menu
done