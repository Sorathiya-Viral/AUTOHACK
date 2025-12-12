#!/bin/bash
# setup.sh

# Description   : Main setup script for system information, updates, software installation, and Anonsurf management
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

# Function to display system information
display_system_info() {
    echo -e "\n${YELLOW}[+] System Information :${RESET}"
    echo
    echo -e "${CYAN}System Name    ~   ${RESET}$(hostname)"
    echo -e "${CYAN}System Type    ~   ${RESET}$(uname -o)"
    echo -e "${CYAN}Version        ~   ${RESET}$(lsb_release -d | cut -f2-)"
    echo -e "${CYAN}Kernel         ~   ${RESET}$(uname -r)"
    echo -e "${CYAN}Default Shell  ~   ${RESET}$SHELL"
    echo
    echo -e "${CYAN}Device Info    ⬎   ${RESET}\n$(lsblk | awk 'NR>1 {print $1, $2, $3, $4, $5}')"
    echo
    echo -e "${CYAN}IP Info        ⬎   ${RESET}\n⮩ $(hostname -I)"
    echo
    echo -e "${CYAN}Network Info   ⬎   ${RESET}\n$(ip a | awk '/inet / {print "⮩ " $2}')"
    echo
    # List users who are either administrators or active
    echo -e "${CYAN}User information ⬎ ${RESET}"
    awk -F: '{ print $1, $3 }' /etc/passwd | while read user uid; do
        if [ "$uid" -eq 0 ]; then
            user_type="Administrator"
            highlight="${RESET}"  # Green for Administrator
            echo -e "⮩ ${highlight}$user ~ $user_type | Status ~ Active${RESET}"
        else
            # Check if the user is currently logged in
            if who | awk '{print $1}' | grep -q "^$user$"; then
                login_status="Active"
                echo -e "⮩ ${RESET}$user ~ User | Status ~ $login_status${RESET}"  # Blue for Active User
            fi
        fi
    done
    echo
    echo
}

# Function to update the system
update_system() {
    echo -e "\n${YELLOW}[+] Updating system...${RESET}"
    echo
    if sudo apt update && sudo apt full-upgrade -y && sudo apt autoremove -y && sudo apt autoclean -y && sudo apt autopurge -y; then
        echo
        echo -e "${GREEN}System updated successfully.${RESET}"
    else
        echo
        echo -e "${RED}Error updating the system! Please check your network connection or package manager....${RESET}"
    fi
    echo
}

# Function to install required software utilities
install_software() {
    echo -e "\n${YELLOW}[+] Installing required software utilities...${RESET}"
    echo
    software_list=("gedit" "ufw" "gnome-tweaks" "konsole" "net-tools" "brave" "tor" "zsh" "bash" "figlet" "lolcat")
    
    for software in "${software_list[@]}"; do
        read -p "Do you want to install [$software] ? (Y/N): " input
        echo
        if [[ "$input" =~ ^[Yy]$ ]]; then
            if [[ "$software" == "brave" ]]; then
                # Install Brave using the specific command
                if curl -fsS https://dl.brave.com/install.sh | sh; then
                    echo -e "${GREEN}Brave installed successfully.${RESET}"
                    echo
                else
                    echo -e "${RED}Error installing Brave. Please check your network connection.${RESET}"
                    echo
                fi
            else
                # Install other software using apt
                if sudo apt install -y "$software"; then
                    echo -e "${GREEN}$software installed successfully.${RESET}"
                    echo
                else
                    echo -e "${RED}Error installing $software. Please check the package name or your network connection.${RESET}"
                    echo
                fi
            fi
        fi
    done
    echo
}

# Function to run Anonsurf script
run_anonsurf() {
    echo -e "\n${YELLOW}[+] Running AnonSurf script...${RESET}"
    if [[ -f "./Anonsurf.sh" ]]; then
        bash ./Anonsurf.sh
    else
        echo -e "${RED}Error: AnonSurf script not found. Please ensure it is located in the same directory as this script.${RESET}"
    fi
    echo  # Blank line for spacing
}

# Function to show installed software utilities
show_installed_software() {
    echo -e "\n${YELLOW}[+] Installed Software Utilities:${RESET}"
    dpkg --get-selections | grep -v deinstall | column -t
    echo  # Blank line for spacing
}

# Main script execution
while true; do
    # Display system information
    display_system_info
    # Prompt user for action
    echo -e "${YELLOW}[+] Choose an option : ${RESET}"
    echo
    echo -e "${CYAN}1. Update System${RESET}"
    echo -e "${CYAN}2. Install Required Software / Utilities${RESET}"
    echo -e "${CYAN}3. Personalization Wizard${RESET}"
    echo -e "${CYAN}4. Show Installed Software Utilities${RESET}"
    echo -e "${CYAN}5. Firewall Configuration Wizard${RESET}"
    echo -e "${CYAN}6. Anonsurf Script Wizard${RESET}"
    echo -e "${CYAN}0. Exit${RESET}"
    echo
    read -p "Enter your choice (0-6): " choice

    case $choice in
        1)
            update_system
            ;;
        2)
            install_software
            ;;
        3)
            # Call the look.sh script for personalization
            bash ./look.sh
            ;;
        4)
            show_installed_software
            ;;
        5)
            # Call the UFW script
            if [[ -f "./ufw.sh" ]]; then
                bash ./ufw.sh
            else
                echo -e "${RED}Error: UFW script not found. Please ensure it is located in the same directory as this script.${RESET}"
            fi
            ;;
        6)
            run_anonsurf
            ;;
        0)
            echo -e "${GREEN}Exiting...${RESET}"
            echo
            exit 0
            ;;
        *)
            echo -e "${RED}Invalid choice. Please try again.${RESET}"
            ;;
    esac

done
