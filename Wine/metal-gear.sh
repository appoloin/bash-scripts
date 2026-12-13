#!/bin/bash

#Game        : Metal Gear
#
#Source      : GOG Installer
#
#Runner      : Faugus Launcher Wine
#
#Description : This script will install the game into a new prefix.
#              1: Get Game file
#              2: Run Winetrick
#              3: Run Installer using WIne
#              4: Update Faugus Library metadata


FAUGUS_FUNCTIONS_URL="https://raw.githubusercontent.com/appoloin/bash-scripts/refs/heads/main/Misc/faugus-wine.sh"
FAUGUS_FUNCTIONS_NAME="faugus-wine.sh"
JD_URL="https://www.dropbox.com/scl/fi/ar8imjh9n0pur72psqet9/jq-linux-amd64?rlkey=v5ila69aijosozjvgj5jdb4ue&st=95ic9b1x&dl=1"
JD_NAME="jq-linux-amd64"


#Constants
GAME_NAME="Metal Gear"
GAME_ID="metal-gear"
GAME_EXE_PATH="$WINEPREFIX/drive_c/GOG Games/Metal Gear/Launch Metal Gear.lnk"
WINETRICKS=""
FLATPAK_ID="io.github.Faugus.faugus-launcher"
UMU_RUN="$HOME/.var/app/$FLATPAK_ID/data/faugus-launcher/umu-run"
GAME_ARGS="" 
LAUNCHER_ARGS=""


export PROTONPATH="$HOME/.local/share/Steam/compatibilitytools.d/Proton-CachyOS Latest"
export WINEPREFIX="$HOME/Games/$GAME_ID"
export STORE="GOG"
export GAMEID=""


#Global
FILES=""  #Game File Location


select_exe_installer() {
    local files
    files=$(zenity --file-selection \
                   --width=800 \
                   --height=500 \
                   --filename="$HOME/Downloads" \
                   --title="Select GOG EXE Installer" \
                   --file-filter="GOG Installer | *.exe *.EXE" )

    # Exit if user cancels
    if [ $? -ne 0 ]; then
        return 1
    fi

    # Return the selected files
    FILES="$files"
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

    select_exe_installer  #Get Installer location
    if [ $? -ne 0 ]; then
        echo "Error Selecting File"
        exit 1
    fi
    INSTALLER="$FILES"
  

    zenity --notification --text="Running Wine & Winetricks" --title="Game Install"
    #Create Prefix
    "$UMU_RUN" ""

    # Run winetricks 
    if [ -n  "$WINETRICKS" ]; then
        "$UMU_RUN" winetricks $WINETRICKS
    fi


    #Run installer
    "$UMU_RUN" "$INSTALLER"
    if [ $? -ne 0 ]; then
        echo "Error runnung installer"
        zenity --notification --text="Error Running installer" --title="Game Install"
        exit 1
    fi

    # Update Faugus Launcher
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
    chmod +x "$WINEPREFIX/$FAUGUS_FUNCTIONS_NAME"    

    $WINEPREFIX/$FAUGUS_FUNCTIONS_NAME --name "$GAME_NAME" \
                                       --game_id "$GAME_ID" \
                                       --prefix "$WINEPREFIX" \
                                       --exe "$GAME_EXE_PATH" \
                                       --game_args "$GAME_ARGS" \
                                       --launcher_args "$LAUNCHER_ARGS"



    zenity --notification --text="Game install complete" --title="Game Install"
}




main

exit