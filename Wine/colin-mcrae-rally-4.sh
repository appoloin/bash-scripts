#!/bin/bash

#Game        : Colin Mcrace Rally 4
#
#Source      : Engine
#
#Runner      : Faugus Launcher Wine
#
#Description : This script will install the game into a new prefix.
#              1: Download Engine
#              2: Create prefix
#              3: Extract engine into prefix
#              4: Create ES_DE shortcut

#Constants
FAUGUS_FUNCTIONS_URL="https://raw.githubusercontent.com/appoloin/bash-scripts/refs/heads/main/Misc/faugus-wine.sh"
FAUGUS_FUNCTIONS_NAME="faugus-wine.sh"
JD_URL="https://www.dropbox.com/scl/fi/ar8imjh9n0pur72psqet9/jq-linux-amd64?rlkey=v5ila69aijosozjvgj5jdb4ue&st=95ic9b1x&dl=1"
JD_NAME="jq-linux-amd64"

GAME_NAME="Colin Mcrae Rally 4"
GAME_ID="colin-macrae-rally-4"
WINETRICKS=""
FLATPAK_ID="io.github.Faugus.faugus-launcher"
UMU_RUN="$HOME/.var/app/$FLATPAK_ID/data/faugus-launcher/umu-run"
ENGINE_URL="https://www.dropbox.com/scl/fi/7t5w7l7fn46k318bkov88/CMR4Launcher-v0.6.7.zip?rlkey=zrjh9fjzqzg7xgykb85zi6gd5&st=9qjjw2vc&dl=1"
ENGINE_NAME="CMR4Launcher-v0.6.7.zip"
ENGINE_EXE="CMR4Launcher.exe"
ENGINE_FOLDER="CMR4Launcher-v0.6.7"
FILE_FILTER=""
GAME_ARGS="" 
LAUNCHER_ARGS=""

export PROTONPATH="$HOME/.local/share/Steam/compatibilitytools.d/Proton-CachyOS Latest"
export WINEPREFIX="$HOME/Games/$GAME_ID"
export STORE="GOG"
export GAMEID=""

GAME_EXE_PATH="$WINEPREFIX/drive_c/Games"


#Global
FILES=""  #Game File Location



#extract archive  
#"$1" Archive Path
#"S2" Output Path
#"S3" Extract with (x) or Without Path (e) 
#"$4" EXtract these files OPTIONAL
#"S4" Password OPTIONAL
extract_archive() {
    local ARCHIVE_PATH="$1"
    local OUTPUT="$2"
    local EXTRACT_METHOD="$3"
    local EXTRACT_PATTERN="$4"  #OPTIONAL : -ir!pattern
    local PASSWORD="$5"  # Optional: Password for encrypted archives

    # Check if the archive file exists
    if [ ! -f "$ARCHIVE_PATH" ]; then
        zenity --error --text="Archive not found: $ARCHIVE_PATH"
        return 1
    fi

    # Extract the archive
    if [[ "${EXTRACT_METHOD,,}" == "e" ]]; then 
        #no paths
        if [ -n "$PASSWORD" ]; then
            # If a password is provided, use it for extraction
            7z e -p"$PASSWORD" "$ARCHIVE_PATH" -o"$OUTPUT" $EXTRACT_PATTERN -y
        else
            # Extract without a password
            7z e "$ARCHIVE_PATH" -o"$OUTPUT" $EXTRACT_PATTERN -y
        fi
    else       
        #extract with paths                        
        if [ -n "$PASSWORD" ]; then
            # If a password is provided, use it for extraction
            7z x -p"$PASSWORD" "$ARCHIVE_PATH" -o"$OUTPUT" $EXTRACT_PATTERN -y
        else
            # Extract without a password
            7z x "$ARCHIVE_PATH" -o"$OUTPUT" $EXTRACT_PATTERN -y
        fi
    fi

    # Check the exit status of 7z
    case $? in
        0)
            if [[ "${EXTRACT_METHOD,,}" == "e" ]]; then 
                #no paths
                #Clean up after e extract (ie empty folders)
                find "$OUTPUT" -type d -empty -delete
            fi
            ;;
        1)
            zenity --error --text="Warning: One or more files were not extracted \n$ARCHIVE_PATH"
            return 1
            ;;
        2)
            zenity --error --text="Fatal error: Archive is corrupted or not a valid 7z file. \n$ARCHIVE_PATH"
            return 1
            ;;
        7)
            zenity --error --text="Command-line error: Invalid arguments or syntax."
            return 1
            ;;
        8)
            zenity --error --text="Not enough memory for the operation."
            return 1
            ;;
        9)
            zenity --error --text="Archive is encrypted and no password was provided. \n$ARCHIVE_PATH"
            return 1
            ;;
        *)
            zenity --error --text="Unknown error occurred while extracting the archive. \n$ARCHIVE_PATH"
            return 1
            ;;
    esac
}


#"$1" URL
#"S2" Output Path
#"S3" Output filename
download_file() {
    local URL="$1"
    local OUTPUT_PATH="$2"
    local OUTPUT_NAME="$3"  # Optional: Custom output filename

    # Download the file
    if [ -n "$OUTPUT_NAME" ]; then
        # If a custom output filename is provided
        wget -q -P "$OUTPUT_PATH" -O "$OUTPUT_PATH/$OUTPUT_NAME" "$URL"
    else
        # Default: Use the original filename
        wget -q -P "$OUTPUT_PATH" "$URL"
    fi

    # Check if wget succeeded
    if [ $? -ne 0 ]; then
        zenity --error --text="Failed to download \nCheck the URL or your internet connection."
        return 1
    fi
}





main(){

    zenity --notification --text="Installing Game" --title="Game Install"

    # Check for Faugus Flatpak
    if ! flatpak info "$FLATPAK_ID" &> /dev/null; then
        zenity --notification --text="Error Faugus Launcher (Flatpak) not found." --title="Game Install"
        echo "Flatpak Faugus Launcher not found"
        exit 1
    fi

    #download help functions
    mkdir -p "$WINEPREFIX"
    zenity --notification --text="Downloading Helper Functions from Github" --title="Game Install"

    download_file "$JD_URL"  "$WINEPREFIX" "$JD_NAME"
    # Check if wget succeeded
    if [ $? -ne 0 ]; then
        echo "Failed to download: '$JD_URL'"
        zenity --error --text="Error: Conf download failed \n$JD_URL"
        exit 1
    fi
    chmod +x "$WINEPREFIX/$JD_NAME"    

    download_file "$FAUGUS_FUNCTIONS_URL"  "$WINEPREFIX" "$FAUGUS_FUNCTIONS_NAME"
    # Check if wget succeeded
    if [ $? -ne 0 ]; then
        echo "Failed to download: '$FAUGUS_FUNCTIONS_URL'"
        zenity --error --text="Error: Conf download failed \n$FAUGUS_FUNCTIONS_URL"
        exit 1
    fi
    # Update Faugus Launcher
    chmod +x "$WINEPREFIX/$FAUGUS_FUNCTIONS_NAME"    



    zenity --notification --text="Running Wine & Winetricks" --title="Game Install"
    #Create Prefix
    "$UMU_RUN" ""

    # Run winetricks 
    if [ -n  "$WINETRICKS" ]; then
        "$UMU_RUN" winetricks $WINETRICKS
    fi

    #Download Engine and Extract
    mkdir -p "$GAME_EXE_PATH"
    zenity --notification --text="Downloading and installing engine" --title="Game Install"
    download_file "$ENGINE_URL"  "$GAME_EXE_PATH" "$ENGINE_NAME"
    # Check if wget succeeded
    if [ $? -ne 0 ]; then
        echo "Failed to download: '$ENGINE_URL'"
        zenity --error --text="Error: Conf download failed \n$ENGINE_URL"
        exit 1
    fi

    extract_archive "$GAME_EXE_PATH/$ENGINE_NAME" "$GAME_EXE_PATH" "x" ""
    if [ $? -ne 0 ]; then 
        #remove Game folder
        zenity --error --text="Error: Archive extraction failed \n$FILES"
        exit 1
    fi

    $WINEPREFIX/$FAUGUS_FUNCTIONS_NAME --name "$GAME_NAME" \
                                       --game_id "$GAME_ID" \
                                       --prefix "$WINEPREFIX" \
                                       --exe "$GAME_EXE_PATH/$ENGINE_FOLDER/$GAME_EXE" \
                                       --game_args "$GAME_ARGS" \
                                       --launcher_args "$LAUNCHER_ARGS"

    zenity --notification --text="Game install complete" --title="Game Install"
}




main

exit