#!/bin/bash
# look.sh

# Description   : Script to copy assets, set fonts, and add terminal banners for various desktop environments
# Developer     : Sorathiya Viral (Sileosec)
# Version       : v2.0
# Date          : 10-Jun-2024


# Exit immediately if a command exits with a non-zero status
set -e

# Define color codes
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
CYAN="\e[36m"
RESET="\e[0m"

# Function to log messages
log_message() {
    echo -e "$(date '+%Y-%m-%d %H:%M:%S') - $1"
}

# Function to check and create directories
create_directory() {
    local dir="$1"
    if [ ! -d "$dir" ]; then
        mkdir -p "$dir"
        echo
        log_message "${GREEN}Created directory: $dir${RESET}"
    fi
}

# Function to copy fonts
copy_fonts() {
    echo
    log_message "${CYAN}Checking for font files...${RESET}"
    if compgen -G "Assets/Fonts/*.ttf" > /dev/null; then
        log_message "${CYAN}Copying font files...${RESET}"
        create_directory "/usr/share/fonts/truetype/myFonts/"
        create_directory "/usr/share/fonts/opentype/myFonts/"
        
        if sudo cp Assets/Fonts/*.ttf /usr/share/fonts/truetype/myFonts/ && \
           sudo cp Assets/Fonts/*.ttc /usr/share/fonts/truetype/myFonts/ && \
           sudo cp Assets/Fonts/*.otf /usr/share/fonts/opentype/myFonts/; then
            log_message "${GREEN}Font files copied successfully${RESET}"
            echo
        else
            log_message "${RED}Error copying font files.${RESET}"
            exit 1
        fi
    else
        log_message "${RED}No font files found in Assets.${RESET}"
        exit 1
    fi
}

# Function to copy wallpaper
copy_wallpaper() {
    log_message "${CYAN}Copying wallpaper folder...${RESET}"
    USERNAME=$(whoami)
    TARGET_DIR="/home/$USERNAME/Pictures/Wallpapers"
    create_directory "$TARGET_DIR"

    for wallpaper in Assets/Wallpapers/*; do
        if [ -f "$wallpaper" ]; then
            BASENAME=$(basename "$wallpaper")
            if [ ! -e "$TARGET_DIR/$BASENAME" ]; then
                cp "$wallpaper" "$TARGET_DIR/"
                log_message "${GREEN}Copied wallpaper : $BASENAME${RESET}"
            else
                log_message "${RESET}Wallpaper $BASENAME Already exists , Skipping....${RESET}"
            fi
        fi
    done
    echo
    log_message "${GREEN}Wallpapers sync check completed${RESET}"
    echo
}

# Functions to set fonts for each desktop environment
set_gnome_fonts() {
    log_message "${CYAN}Setting fonts for GNOME...${RESET}"
    gsettings set org.gnome.desktop.interface font-name "$FONT_NAME $FONT_SIZE"
    gsettings set org.gnome.desktop.interface document-font-name "$MONOSPACE_FONT $FONT_SIZE"
    gsettings set org.gnome.desktop.interface monospace-font-name "$MONOSPACE_FONT $FONT_SIZE"
    gsettings set org.gnome.desktop.wm.preferences titlebar-font "$FONT_NAME $TITLEBAR_FONT_SIZE"
    log_message "${GREEN}Fonts set for GNOME${RESET}"
}

set_kde_fonts() {
    log_message "${CYAN}Setting fonts for KDE...${RESET}"
    kwriteconfig5 --file ~/.config/kdeglobals --group 'General' --key 'font' "$FONT_NAME,$FONT_SIZE,-1,5,50,0,0,0,0,0"
    kwriteconfig5 --file ~/.config/kdeglobals --group 'General' --key 'fixed' "$MONOSPACE_FONT,$FONT_SIZE,-1,5,50,0,0,0,0,0"
    log_message "${GREEN}Fonts set for KDE${RESET}"
}

set_mate_fonts() {
    log_message "${CYAN}Setting fonts for MATE...${RESET}"
    dconf write /org/mate/desktop/interface/font-name "'$FONT_NAME $FONT_SIZE'"
    dconf write /org/mate/desktop/interface/document-font-name "'$MONOSPACE_FONT $FONT_SIZE'"
    dconf write /org/mate/desktop/interface/monospace-font-name "'$MONOSPACE_FONT $FONT_SIZE'"
    dconf write /org/mate/desktop/wm/preferences/titlebar-font "'$FONT_NAME $TITLEBAR_FONT_SIZE'"
    dconf write /org/mate/caja/desktop/font "'$FONT_NAME $FONT_SIZE'"
    log_message "${GREEN}Fonts set for MATE${RESET}"
}

set_xfce_fonts() {
    log_message "${CYAN}Setting fonts for XFCE...${RESET}"
    xfconf-query -c xsettings -p /Gtk/FontName -s "$FONT_NAME $FONT_SIZE"
    xfconf-query -c xsettings -p /Gtk/MonospaceFontName -s "$MONOSPACE_FONT $FONT_SIZE"
    log_message "${GREEN}Fonts set for XFCE${RESET}"
}

# Function to print a terminal banner
print_banner() {
    echo
    read -p "Enter the Banner Head: " BANNER_HEAD
    read -p "Enter the Banner Sentence: " BANNER_SENTENCE
    echo
    # Create the code to append
    CODE=$(cat <<EOF

# Custom banner
figlet "$BANNER_HEAD" | lolcat
figlet -f term "$BANNER_SENTENCE" | lolcat
figlet -f term " "
EOF
)

    echo
    # Display the code to be added for confirmation
    echo "The following code will be added to your .bashrc:"
    echo "$CODE"

    echo
    # Ask for confirmation
    read -p "Do you want to proceed? (y/n): " CONFIRM

    if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
        # Backup the .bashrc file
        cp ~/.bashrc ~/.bashrc_backup.txt
        echo "Backup of .bashrc created as .bashrc_backup.txt"

        # Append the code to .bashrc
        echo "$CODE" >> ~/.bashrc
        log_message "${GREEN}Banner code has been added to your .bashrc file.${RESET}"
    else
        log_message "${RED}Operation canceled. No changes were made.${RESET}"
    fi
}

# Functions to revert fonts for each desktop environment
revert_gnome_fonts() {
    log_message "${RED}Reverting fonts for GNOME to default...${RESET}"
    gsettings reset org.gnome.desktop.interface font-name || true
    gsettings reset org.gnome.desktop.interface document-font-name || true
    gsettings reset org.gnome.desktop.interface monospace-font-name || true
    gsettings reset org.gnome.desktop.wm.preferences titlebar-font || true
    log_message "${GREEN}Fonts reverted for GNOME${RESET}"
}

revert_kde_fonts() {
    log_message "${RED}Reverting fonts for KDE to default...${RESET}"
    kwriteconfig5 --file ~/.config/kdeglobals --group 'General' --key 'font' '' || true
    kwriteconfig5 --file ~/.config/kdeglobals --group 'General' --key 'fixed' '' || true
    log_message "${GREEN}Fonts reverted for KDE${RESET}"
}

revert_mate_fonts() {
    log_message "${RED}Reverting fonts for MATE to default...${RESET}"
    dconf reset /org/mate/desktop/interface/font-name || true
    dconf reset /org/mate/desktop/interface/document-font-name || true
    dconf reset /org/mate/desktop/interface/monospace-font-name || true
    dconf reset /org/mate/desktop/wm/preferences/titlebar-font || true
    log_message "${GREEN}Fonts reverted for MATE${RESET}"
}

revert_xfce_fonts() {
    log_message "${RED}Reverting fonts for XFCE to default...${RESET}"
    xfconf-query -c xsettings -p /Gtk/FontName -r || true
    xfconf-query -c xsettings -p /Gtk/MonospaceFontName -r || true
    log_message "${GREEN}Fonts reverted for XFCE${RESET}"
}

# Function to revert fonts for all environments
revert_fonts() {
    log_message "${RED}Reverting all font changes...${RESET}"
    revert_gnome_fonts
    revert_kde_fonts
    revert_mate_fonts
    revert_xfce_fonts
    log_message "${GREEN}All font changes reverted.${RESET}"
}

while true; do
    echo
    # Main script execution
    echo -e "${YELLOW}[+] Choose an option :${RESET}"
    echo
    echo -e "${CYAN}1. Copy Assets"
    echo -e "2. Set Fonts"
    echo -e "3. Add Terminal Banner"
    echo -e "0. Exit ${RESET}"
    echo
    read -p "Enter your choice (0-3) : " option
    echo
    case $option in
        1)
            copy_fonts
            copy_wallpaper
            ;;
        2)
            # User input for font selection
            echo -e "${YELLOW}Available fonts ⬎${RESET}"
            available_fonts=(
                "SF Compact Text Regular"
                "SF Compact Rounded Regular"
                "IBM Plex Mono Regular"
                "SF Mono Regular"
            )

            # Display available fonts
            for index in "${!available_fonts[@]}"; do
                echo -e "${CYAN}$((index + 1))) ${available_fonts[$index]}${RESET}"
            done

            # User selects main font
            echo
            read -p "Choose an Interface font: " font_choice
            if [[ "$font_choice" =~ ^[0-9]+$ ]] && [[ "$font_choice" -ge 1 && "$font_choice" -le "${#available_fonts[@]}" ]]; then
                FONT_NAME="${available_fonts[$((font_choice - 1))]}"
            else
                echo
                log_message "${RED}Invalid font choice! Exiting...${RESET}"
                exit 1
            fi

            # User selects monospace font
            read -p "Choose a Monospace font: " monospace_choice
            if [[ "$monospace_choice" =~ ^[0-9]+$ ]] && [[ "$monospace_choice" -ge 1 && "$monospace_choice" -le "${#available_fonts[@]}" ]]; then
                MONOSPACE_FONT="${available_fonts[$((monospace_choice - 1))]}"
            else
                echo
                log_message "${RED}Invalid monospace font choice! Exiting...${RESET}"
                exit 1
            fi

            echo
            # User inputs font sizes
            read -p "Enter your preferred font size: " FONT_SIZE
            read -p "Enter your title bar font size: " TITLEBAR_FONT_SIZE
            echo

            # Display settings and ask for confirmation
            echo -e "${YELLOW}You have selected the following settings ⬎${RESET}"
            echo
            echo -e "${CYAN}Interface Font ${YELLOW}:${RESET} $FONT_NAME${RESET}"
            echo -e "${CYAN}Monospace Font ${YELLOW}:${RESET} $MONOSPACE_FONT${RESET}"
            echo -e "${CYAN}Font Size ${YELLOW}:${RESET} $FONT_SIZE${RESET}"
            echo -e "${CYAN}Title Bar Font Size ${YELLOW}:${RESET} $TITLEBAR_FONT_SIZE${RESET}"

            echo

            read -p "Do you want to proceed with these settings? (Y/N): " confirm
            if [[ "$confirm" != "Y" ]]; then
                log_message "${RED}User  chose not to proceed! Exiting...${RESET}"
                exit 0
            fi

            echo
            echo -e "${YELLOW}Choose your desktop environment:${RESET}"
            echo -e "${CYAN}1) Gnome${RESET}"
            echo -e "${CYAN}2) KDE${RESET}"
            echo -e "${CYAN}3) MATE${RESET}"
            echo -e "${CYAN}4) Xfce${RESET}"
            echo
            read -p "Enter your choice (1-4): " choice

            # Execute the appropriate function based on user choice
            echo
            case $choice in
                1)
                    set_gnome_fonts
                    ;;
                2)
                    set_kde_fonts
                    ;;
                3)
                    set_mate_fonts
                    ;;
                4)
                    set_xfce_fonts
                    ;;
                *)
                    echo
                    log_message "${RED}Invalid choice!${RESET}"
                    exit 1
                    ;;
            esac

            echo
            log_message "${GREEN}Font Personalization done successfully${RESET}"
            echo
            ;;

        3)
            print_banner
            ;;

        0)
            log_message "${GREEN}Exiting...${RESET}"
            exit 0
            ;;

        *)
            log_message "${RED}Invalid option! Exiting...${RESET}"
            exit 1
            ;;
    esac
done