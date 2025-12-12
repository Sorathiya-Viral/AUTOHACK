#!/bin/bash
# Footprint/Footprint.sh

# Description   : This script automates the footprinting process by installing necessary tools, gathering target information, and executing various sub-scripts for reconnaissance.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0
# Date          : 10-Jun-2024


# Color definitions
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
RESET="\e[0m"

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to install required tools and libraries
install_tools() {
    
    echo -e "\n${YELLOW}[+] Installing required tools ⬎ ${RESET}"
    echo -e "${CYAN}[↬] python3 , pip3 , nmap , jq , theHarvester , git , recon-ng ${RESET}"
    echo
    
    # Install system packages if not already installed
    if ! command_exists python3; then
        echo "Python3 On the Way ..."
        echo
        if sudo apt-get install python3 -y; then
            echo "python3 installed successfully .."
        else
            echo -e "\n${RED}Error : Failed to install Python3 ..${RESET}\n"
            exit 1
        fi
    else
        echo "Python3 is already installed .."
    fi

    if ! command_exists pip3; then
        echo "Pip On the Way ..."
        echo
        if sudo apt-get install python3-pip -y; then
            echo "pip installed successfully .."
        else
            echo -e "${RED}Error : Failed to install pip ..${RESET}"
            exit 1
        fi
    else
        echo "pip is already installed .."
    fi

    if ! command_exists nmap; then
        echo "Nmap On the Way ..."
        echo
        if sudo apt-get install nmap -y; then
            echo "nmap installed successfully."
        else
            echo -e "${RED}Error : Failed to install nmap ..${RESET}"
            exit 1
        fi
    else
        echo "nmap is already installed .."
    fi

    if ! command_exists jq; then
        echo "jq On the Way ..."
        echo
        if sudo apt-get install jq -y; then
            echo "jq installed successfully .."
        else
            echo -e "${RED}Error : Failed to install jq ..${RESET}"
            exit 1
        fi
    else
        echo "jq is already installed .."
    fi

    if ! command_exists theHarvester; then
        echo "theHarvester On the Way ..."
        echo
        if git clone https://github.com/laramies/theHarvester.git; then
            cd theHarvester || { echo -e "${RED}Error: Failed to change directory to theHarvester.${RESET}"; exit 1; }
            if pip3 install -r requirements.txt; then
                echo "theHarvester installed successfully .."
            else
                echo -e "${RED}Error : Failed to install theHarvester requirements ..${RESET}"
                exit 1
            fi
            cd .. || { echo -e "${RED}Error : Failed to return to the previous directory ..${RESET}"; exit 1; }
        else
            echo -e "${RED}Error : Failed to clone theHarvester repository ..${RESET}"
            exit 1
        fi
    else
        echo "theHarvester is already installed .."
        echo
    fi

    if ! command_exists recon-ng; then
        echo "Recon-ng On the Way ..."
        echo
        if git clone https://github.com/lanmaster53/recon-ng.git; then
            cd recon-ng || { echo -e "${RED}Error: Failed to change directory to recon-ng.${RESET}"; exit 1; }
            if pip3 install -r requirements.txt; then
                echo "Recon-ng installed successfully .."
            else
                echo -e "${RED}Error : Failed to install Recon-ng requirements ..${RESET}"
                exit 1
            fi
            cd .. || { echo -e "${RED}Error : Failed to return to the previous directory ..${RESET}"; exit 1; }
        else
            echo -e "${RED}Error : Failed to clone theRecon-ng repository ..${RESET}"
            exit 1
        fi
    else
        echo "Recon-ng is already installed .."
        echo
    fi
}

# Main script execution
install_tools

# Prompt for user input
echo -e "${YELLOW}[+] Required Information ⬎ ${RESET}"
echo
read -p "Enter the target name or aliases : " TARGET_NAME
read -p "Enter the target domain or website : " TARGET_DOMAIN

echo
# Prompt for dork engine
echo -e "${CYAN}Select a dork engine : ${RESET}"
echo "1. Google"
echo "2. Bing"
echo "3. DuckDuckGo"
echo "0. Exit"
echo
read -p "Enter your choice (0-3): " DORK_ENGINE
echo

case $DORK_ENGINE in
    1) DORK_ENGINE="google";;
    2) DORK_ENGINE="bing";;
    3) DORK_ENGINE="duckduckgo";;
    0) exit 1;;
    *) echo -e "Invalid choice ! Setting default to Google ..\n"; DORK_ENGINE="google";;
esac

# Call sub-scripts with the target details
if ! python3 Dork.py "$TARGET_NAME" "$TARGET_DOMAIN" "$DORK_ENGINE"; then
    echo -e "${RED}Error : dork.py execution failed.${RESET}"
    exit 1
fi

if ! bash Social.sh "$TARGET_NAME" "$TARGET_DOMAIN"; then
    echo -e "${RED}Error: social.py execution failed.${RESET}"
    exit 1
fi

if ! bash Harvest.sh "$TARGET_NAME" "$TARGET_DOMAIN"; then 
    echo -e "${YELLOW}Harvesting process was skipped.${RESET}"
    echo -e "${RED}Error : Harvest.sh execution failed.${RESET}"
    exit 1
fi

if ! bash WebOS.sh "$TARGET_DOMAIN"; then
    echo -e "${RED}Error: WebOS.sh execution failed.${RESET}"
    echo
    exit 1
fi

if ! python3 Weblink.py "$TARGET_DOMAIN" "$TARGET_NAME"; then
    echo -e "${RED}Error : Weblink.py execution failed.${RESET}"
    echo
    exit 1
fi

echo
echo -e "${CYAN}Footprinting completed for "$TARGET_NAME" & "$TARGET_DOMAIN".${RESET}"
echo

unset TARGET_NAME
unset TARGET_DOMAIN
unset DORK_ENGINE