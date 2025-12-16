# Linux Based System Configuration Wizard
Advance automation stand-alone shell script that can be used on most linux based system for initial setup and configuration OR day by day usage such as system update , firewall configuration , system personalization and required utilities/tools download by options choise and menu selection

## Major supported linux systems

1. Ubuntu
2. Parrot OS
3. Kali Linux
4. Fedora

## Major supported desktop environments

1. GNOME
2. KDE Plasma
3. XFCE
4. MATE

## Includes ..

1. **Detect Required System info + Print**
2. **Update System ( According to system packets manager )**

    + apt

        - `sudo apt update`
        - `sudo apt full-upgrade -y`
        - `command -v snap && sudo snap refresh`
        - `sudo apt autoremove -y`
        - `sudo apt autoclean`
        - `sudo apt autopurge -y`
        - `sudo apt clean`

    + dnf

        - `sudo dnf check-update`
        - `sudo dnf upgrade -y`
        - `sudo dnf autoremove -y`
        - `sudo dnf clean all`

    + pacman

        - `sudo pacman -Sy`
        - `sudo pacman -Syu --noconfirm`
        - `sudo pacman -Rns $(pacman -Qtdq) 2>/dev/null || true`
        - `sudo pacman -Sc --noconfirm`

    + zypper

        - `sudo zypper refresh`
        - `sudo zypper update -y`
        - `sudo zypper clean -a`

3. **Required Utilities/Software/Tools installation**

    - Via System's Package Managers
        
        + figlet
        + lolcat
        + zsh
        + bash
        + fish
        + python3
        + python3-pip
        + net-tools
        + curl
        + wget
        + git
        + docker.io
        + build-essential
        + apache2
        + gedit
        + gnome-tweaks
        + gnome-shell-extension-manager
        + konsole
        + kali-tweaks
    
    - Direct Downloads

        + brave browser


4. **Security Wizard**

    - Firewall Setup

        + Configure with normal rules

            ```shell
            sudo ufw enable
            sudo ufw default deny incoming
            sudo ufw default allow outgoing
            sudo ufw logging on low
            sudo ufw reload
            ```

        + Configure with harden rules

            ```shell
            sudo ufw enable
            sudo ufw default deny incoming
            sudo ufw default allow outgoing
            sudo ufw deny 22
            sudo ufw deny out 22
            sudo ufw deny 3389
            sudo ufw deny out 3389
            sudo ufw logging on low
            sudo ufw reload
            ```

        + Reset configuration

            ```shell
            sudo ufw reset
            sudo ufw reload
            ```

        + Show configuration / Check firewall status

            ```bash
            sudo ufw status verbose
            ```

        + Show systems open ports

    - Anonsurf Setup ( Only : Parrot OS )

        + Start Anonsurf : `sudo anonsurf start`
        + Stop Anonsurf : `sudo anonsurf stop`
        + Change Identity / IP : `sudo anonsurf changeid`
        + Show Status : `sudo anonsurf status`
        + Check My Tor IP : `sudo anonsurf myip`
        + Check if AnonSurf is enabled at boot : `sudo anonsurf status-boot`
        + Enable AnonSurf at boot : `sudo anonsurf enable-boot`
        + Disable AnonSurf at boot : `sudo anonsurf disable-boot`


5. **Personalization Wizard**

    - Check & Copy Assets

        + Fonts
        + Wallpapers

    - Set Fonts & size ( Differ as per detected DE )

        + Interface fonts
        + Monospace fonts
        + Titlebar fonts
        + Document fonts

    - Check Existense of banner, Ask for text & Add Terminal banner ( Default Shell , .bashrc , .zshrc )

        ```shell
        # Banner Printing
        figlet "{user_head}" | lolcat
        figlet -f term "{user_tagline}" | lolcat
        # Banner Printing Over
        ```

---

```md
## Workflow ..

1. Script Startup / Script Verification wizard

    - [Log_Satrt] - Silent log started
    - [Detect] System information (Computer name, Current username, OS distribution, Desktop environment, Package manager, System type, Version, Kernel, Disk usage, Ram usage, IP Address) [Done]/[Failed]/[Error]
    - [Print] Detected Details in rounded modern responsive table (first column text right aligned) [Done]
    - [Verify] Required utilities or tools exist to run script ? (*whiptail*,*ufw* via system package manager) [Done]/[Failed]/[Error]/[Exist]
    - [Verify] Fonts and Wallpaper exist under script directory `Assets/Fonts`, `Assets/Wallpapers` ? [Done]/[Failed]/[Error]/[Exist]
    - [Verify] Same font and Wallpaper exist under anyof the following directory ? [Done]/[Failed]/[Error]/[Exist]
        
        + `/usr/local/share/fonts/{truetype,opentype}/myFonts/`
        + `/usr/share/fonts/{truetype,opentype}/myFonts/`
        + `~/.local/share/fonts/`
        + `~/Pictures/myWall/`
    
    - [Sync] Sync wallpaper and fonts if needed ? [Done]/[Failed]/[Error]/[Exist]
    - [Verify] wallpaper and fonts sync ? [Done]/[Failed]/[Error]
    - [Over] Script verification wizard over - where these is being called
    - [Print] Staring Menu ... Animation ... ( Only show on normal startup by ./setup.sh ) (no --args)

2. Whiptail Main Menu

    - [OPT1] Update, Cleanup & Reboot System (--update)

        + [Load] Script Verification wizard [Done][Failed]/[Error][Verified] - Continue only if Pass

        + [Check] Checking for updates via system package manager [No_Update]/[Upgrading] - [Y/N]
        + [Upgrade] Updating system system package manager [Done]/[Upgraded]
        + [Clean] Cleaning system via system package manager [Done]/[Cleaned]
        + [Reboot] Restarting system [Y/N]
        + [BACK] Terminal > Press enter to return

    - [OPT2] Choose & Install Tools (--tools)

        + [Load] Script Verification wizard [Done][Failed]/[Error][Verified] - Continue only if Pass

        + Whiptail Multi-Choise Sub-menu (List of tools + description from script tool_array)

            - [OPT1] zsh - modern shell
            - [OPT2] curl ...
            - [OPTN] ...
            - [BACK] return to main menu
        
        + [Print] Terminal > Selected Tools 
        + [Ask] Want to continue with following selected tools ? [Y/N]
        + [Install] Installing {tool} via system package manager / direct setup ... [Done]/[Failed]/[Error]/[Exist]
        + [Verify] Verifying selected installtion ... [Done]
        + [BACK] Terminal > Press enter to return

    - [OPT3] Firewall Wizard (--firewall)

        + [Load] Script Verification wizard [Done][Failed]/[Error][Verified] - Continue only if Pass

        + Whiptail Sub-menu

            - [OPT1] NORMAL : Apply normal firewall rules [Done]/[Failed]/[Error] - [Reload]
            - [OPT2] HARDEN : Apply hardened firewall rules [Done]/[Failed]/[Error] - [Reload]
            - [OPT3] RESET  : Reset firewall [Done]/[Failed]/[Error] - [Reload]
            - [OPT4] STATUS : Show firewall status [Done]/[Failed]/[Error]
            - [OPT5] PORTS  : Show open ports of system [Done]/[Failed]/[Error]
            - [OPT6] BACK   : Return to main menu

        + [BACK] Terminal > Press enter to return

    - [OPT4] Personalization Wizard (--look)

        + [Load] Script Verification wizard [Done][Failed]/[Error][Verified] - Continue only if Pass

        + [OPT1] Font Configuration (Whiptail Submenu)

            - [Categories][Silent] Categories fonts from synced font directories : into `monospace` and `normal` fonts [Done]/[Error]/[Warning]
            - [Array][Silent] Prepare categorized array for normal and monospace font [Done]/[Error]/[Warning]

            - [Print] Terminal > Modern Responsive Rounded Table 1 : Normal fonts with unique specific number to choose
            - [Print] Terminal > Modern Responsive Rounded Table 2 : Monospace fonts with unique specific number to choose
            - [Print] Terminal > Modern Responsive Rounded Table 3 : Where to set (Interface, Document, Monospace, Titlebar) with unique specific number to choose
            - [Print] Terminal > Modern Responsive Rounded Table 4 : Font size from 15 to 18 with order number 15 to 18 so that user choose only from 15 to 18

            - [Ask] Font-Family (option number)
            - [Ask] Where to Apply (option number)
            - [Ask] Font Size (option number)

            - [Verify] Font-family order number with where to apply (as per system DE support) [Applicable]/[Not_Applicable]
            - [Verify] Font-size | Default 15 [Pass][Fallback]
            - [Print] Selected Font-Family_Font-Size, Where-to-Apply
            - [Ask] Want to go with following setting ? [Y/N] [Done][Error]/[Failed]
            - [BACK] Terminal > Press enter to return
        
        + [OPT2] Wallpaper Configuration (Whiptail Submenu)

            - [List] Whiptail Submenu (List wallpaper from synced wallpaper folder)
            - [Apply] Applying Wallpaper to background [Done][Failed]/[Error]
            - [BACK] Terminal > Press enter to return
        
        + [OPT3] Back to main menu


    - [OPT5] AnonSurf Wizard (Parrot OS Only) (--anonsurf)

        + [Load] Script Verification wizard [Done][Failed]/[Error][Verified] - Continue only if Pass

        + Whiptail Submenu

            - [OPT1] START     : Start Anonsurf [Done]/[Failed]/[Error]
            - [OPT2] STOP      : Stop Anonsurf [Done]/[Failed]/[Error]
            - [OPT3] CHANGE IP : Change Tor Identity [Done]/[Failed]/[Error]
            - [OPT4] STATUS    : Show Status [Done]/[Failed]/[Error]
            - [OPT5] MYIP      : Check Tor IP [Done]/[Failed]/[Error]
            - [OPT6] BOOT-ON   : Enable at boot [Done]/[Failed]/[Error]
            - [OPT7] BOOT-OFF  : Disable at boot [Done]/[Failed]/[Error]
            - [OPT8] BACK      : Return to main menu [Done]/[Failed]/[Error]

        + [BACK] Terminal > Press enter to return

    - [OPT6] View Logs (--logs) Using less
    - [OPT7] System Information (--sysinfo)

        + [Load] Script Verification wizard [Done][Failed]/[Error][Verified]
        + [BACK] Terminal > Press enter to return

    - [OPT0] Terminate Program / EXIT [Log_End]

```