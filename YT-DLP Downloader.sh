#!/usr/bin/env bash

BASEFOLDER="$(pwd)"
ARCHIVE_FILE=""
BROWSER_NAME=""
USE_COOKIES=0

# -------------------------------
# Functions
# -------------------------------

check_command() {
    command -v "$1" >/dev/null 2>&1
}

pause() {
    read -rp "Press Enter to continue..."
}

check_yt_dlp() {
    if ! check_command yt-dlp; then
        echo "yt-dlp not found. Installing..."
        python3 -m pip install -U yt-dlp || sudo apt install -y yt-dlp
    else
        echo "yt-dlp found."
    fi
}

check_ffmpeg() {
    if ! check_command ffmpeg || ! check_command ffplay || ! check_command ffprobe; then
        echo "FFmpeg not found. Installing..."
        sudo apt update
        sudo apt install -y ffmpeg
    else
        echo "FFmpeg found."
    fi
}

check_python() {
    if ! check_command python3; then
        echo "Python3 not found. Installing..."
        sudo apt update
        sudo apt install -y python3 python3-pip
    else
        echo "Python3 detected."
    fi
    echo "Installing/updating yt-dlp-ejs..."
    python3 -m pip install --upgrade pip
    python3 -m pip install -U yt-dlp-ejs
}

check_node() {
    if ! check_command node; then
        echo "Node.js not found. Installing..."
        curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
        sudo apt install -y nodejs
    else
        echo "Node.js detected."
    fi
}

update_script() {
    echo "Updating script from GitHub..."
    GITHUB_URL="https://raw.githubusercontent.com/BluPenDragon/YT-DLP-bat-script/main/yt-dlp-script.sh"
    TEMP_FILE="$BASEFOLDER/yt-dlp-script-new.sh"
    curl -fsSL "$GITHUB_URL" -o "$TEMP_FILE"
    if [[ -f "$TEMP_FILE" ]]; then
        cp "$0" "$BASEFOLDER/yt-dlp-script-old.sh"
        mv "$TEMP_FILE" "$0"
        chmod +x "$0"
        echo "Update applied. Restart the script to run the new version."
    else
        echo "Failed to download update."
    fi
    pause
}

download_menu() {
    read -rp "Enter subfolder to download into (leave blank for current folder): " folder
    if [[ -z "$folder" ]]; then
        TARGETFOLDER="$BASEFOLDER"
    else
        TARGETFOLDER="$BASEFOLDER/$folder"
        mkdir -p "$TARGETFOLDER"
    fi

    ARCHIVE_FILE="$TARGETFOLDER/downloaded.txt"
    [[ ! -f "$ARCHIVE_FILE" ]] && touch "$ARCHIVE_FILE"

    # Download type
    while true; do
        echo "Select download type:"
        echo "1) Audio-only (mp3)"
        echo "2) Video+Audio (mp4)"
        read -rp "> " choice
        case "$choice" in
            1) MODE="audio"; break;;
            2) MODE="video"; break;;
            *) echo "Invalid choice";;
        esac
    done

    # Cookies prompt
    if [[ "$USE_COOKIES" -eq 0 ]]; then
        echo "Include browser cookies?"
        echo "1) Yes"
        echo "2) No"
        read -rp "> " choice
        if [[ "$choice" == "1" ]]; then
            USE_COOKIES=1
            echo "Select browser:"
            echo "1) Chrome"
            echo "2) Firefox"
            echo "3) Opera"
            echo "4) Other"
            read -rp "> " bchoice
            case "$bchoice" in
                1) BROWSER_NAME="chrome";;
                2) BROWSER_NAME="firefox";;
                3) BROWSER_NAME="opera";;
                4) read -rp "Enter browser name: " BROWSER_NAME;;
            esac
        fi
    fi

    # Input loop
    while true; do
        echo
        echo "Download folder: $TARGETFOLDER"
        read -rp "Enter YT URL (or type 'exit'): " input
        [[ "$input" == "exit" ]] && break

        COOKIE_ARG=""
        [[ "$USE_COOKIES" -eq 1 ]] && COOKIE_ARG="--cookies-from-browser $BROWSER_NAME"

        if [[ "$MODE" == "audio" ]]; then
            yt-dlp -x --audio-format mp3 -P "$TARGETFOLDER" --download-archive "$ARCHIVE_FILE" $COOKIE_ARG "$input" --js-runtimes node
        else
            yt-dlp -f bestvideo+bestaudio --merge-output-format mp4 -o "$TARGETFOLDER/%(title)s.%(ext)s" --download-archive "$ARCHIVE_FILE" $COOKIE_ARG "$input" --js-runtimes node
        fi
        echo "Download complete!"
    done
}

# -------------------------------
# Main Menu
# -------------------------------
while true; do
    clear
    echo "Select an option:"
    echo "1) Download Audio/Video"
    echo "2) Update yt-dlp"
    echo "3) Update FFmpeg tools"
    echo "4) Python / Node setup"
    echo "5) Update script from GitHub"
    echo "6) Exit"
    read -rp "> " choice

    case "$choice" in
        1) download_menu ;;
        2) python3 -m pip install -U yt-dlp ;;
        3) check_ffmpeg ;;
        4) check_python; check_node ;;
        5) update_script ;;
        6) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid choice"; pause ;;
    esac
done