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

## Includes / Workflow ..

1. **Detect System info + Print**

    + System Name
    + System Type
    + Version
    + Kernel
    + Default Shell
    + Desktop Environment + Version
    + Disk/Device Info
    + IP Info
    + Network Info
    + User Info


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
    
    + **After successful update always reboot**


3. **Required Utilities/Software/Tools installation**

    - Via Package Managers ( As per system info and DE )
        
        + ufw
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
        + anonsurf ( if custom needed )


4. **Security Wizard**

    - Firewall Setup

        + Configure with normal rules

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

        + Configure with harden rules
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

        From : `Assets/Fonts/`
        <br>
        To : `/usr/share/fonts/{truetype,opentype}/myFonts/` or `/usr/local/share/fonts/myFonts/` 

        + Wallpapers

        From : `Assets/Wallpaper`
        <br>
        To `/usr/share/backgrounds/myWallpaper/` or `/usr/local/share/backgrounds/myWallpaper/`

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