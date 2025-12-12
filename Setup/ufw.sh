#!/bin/bash
# ufw.sh

# Description   : Script to configure and manage UFW firewall settings on Debian-based systems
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

# Function to configure UFW
configure_ufw() {
    echo -e "\n${YELLOW}[+] Configuring UFW ... ${RESET}"
    echo
    
    # List of rules to apply
    echo -e "${CYAN}The following UFW rules will be applied ⬎ ${RESET}"
    echo
    echo "1. Block all incoming and outgoing traffic by default"
    echo "2. Deny SSH (port 22) incoming and outgoing"
    echo "3. Deny RDP (port 3389) incoming and outgoing"
    echo "4. Allow outgoing DNS (port 53) when required"
    echo "5. Allow outgoing HTTP (port 80) and HTTPS (port 443) when required"
    echo
    
    # Ask for confirmation
    read -p "Do you want to apply these rules? (Y/N): " confirm
    if [[ $confirm == [yY] || $confirm == [yY][eE][sS] ]]; then
        
        # Apply UFW rules
        echo -e "${RED}Applying Rules ...${RESET}"
        sudo ufw default deny incoming
        sudo ufw default deny outgoing
        sudo ufw deny 22
        sudo ufw deny out 22
        sudo ufw deny 3389
        sudo ufw deny out 3389
        # sudo ufw allow out 53/udp
        # sudo ufw allow out 80/tcp
        # sudo ufw allow out 443/tcp
        sudo ufw logging on low
        
        # Enable UFW
        if sudo ufw enable; then
            echo
            sudo ufw reload
            echo -e "${GREEN}UFW enabled successfully with the specified rules.${RESET}"
        else
            echo
            echo -e "${RED}Error enabling UFW. Please check your permissions.${RESET}"
        fi
    else
        echo
        echo -e "${RED}Applying Default Rules ...${RESET}"
        sudo ufw enable
        sudo ufw default deny incoming
        sudo ufw default allow outgoing
        sudo ufw deny 22
        sudo ufw deny out 22
        sudo ufw deny 3389
        sudo ufw deny out 3389
        sudo ufw logging on low
        sudo ufw reload
    fi
    echo  # Blank line for spacing
}

rst_firewall(){
    echo -e "\n${RED}[+] You're Going to Reset Firewall ...${RESET}"
    echo
    read -p "Do you want to reset the firewall? (Y/N): " confirm
    echo
    if [[ $confirm == [yY] || $confirm == [yY][eE][sS] ]]; then
        # Reset UFW with automatic confirmation
        # Use a subshell to capture the output and check the exit status
        if (echo "y" | sudo ufw reset); then
            sudo ufw reload
            echo -e "${GREEN}Firewall Reset Successful ... ${RESET}"
        else
            echo -e "${RED}Firewall Reset Aborted or Failed !${RESET}"
        fi
    else
        echo
        echo -e "${CYAN}Doing Nothing ....${RESET}"
    fi
    echo
}

# Function to show UFW status
show_ufw_status() {
    echo -e "\n${YELLOW}[+] UFW Status : ${RESET}"
    echo
    sudo ufw status verbose
}

# Function to show open ports
show_open_ports() {
    echo -e "\n${YELLOW}[+] Open Ports : ${RESET}"
    echo
    sudo ss -tuln | awk 'NR>1 {print $5}' | cut -d: -f2 | sort -u
    echo  # Blank line for spacing
}

# Function to display the UFW menu and handle user input
display_ufw_menu() {
    while true; do
        echo -e "\n${YELLOW}[+] Firewall Configuration Menu : ${RESET}"
        echo
        echo -e "${CYAN}1. Configure Firewall ${RESET}"
        echo -e "${CYAN}2. Show Firewall Status ${RESET}"
        echo -e "${CYAN}3. Reset Firewall ${RESET}"
        echo -e "${CYAN}4. Show Open Ports ${RESET}"
        echo -e "${CYAN}0. Exit to Main Menu ${RESET}"
        echo
        read -p "Enter your choice [0-4]: " choice

        case $choice in
            1)
                configure_ufw
                ;;
            2)
                show_ufw_status
                ;;
            3)
                rst_firewall
                ;;
            4)
                show_open_ports
                ;;
            0)
                echo -e "${GREEN}Exiting to main menu...${RESET}"
                return
                ;;
            *)
                echo -e "${RED}Invalid choice. Please select a valid option.${RESET}"
                ;;
        esac
    done
}

# Main script logic
display_ufw_menu