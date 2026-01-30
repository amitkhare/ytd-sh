#!/usr/bin/env bash

# ─────────────────────────────────────────────────────────────────────
#   Interactive yt-dlp downloader – 1080p version
# ─────────────────────────────────────────────────────────────────────

set -u   # treat unset variables as error

# Colors for better UX
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m' # No Color

# Spinner function for smooth loading
spinner() {
    local pid=$1
    local delay=0.1
    local spinstr='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    while ps -p $pid > /dev/null 2>&1; do
        local temp=${spinstr#?}
        printf " ${CYAN}%c${NC}  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b"
    done
    printf "    \b\b\b\b"
}

clear
echo ""
echo -e "${BOLD}${CYAN}╔════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${CYAN}║                                                ║${NC}"
echo -e "${BOLD}${CYAN}║        ${NC}${BOLD}YouTube 1080p Downloader${NC}${BOLD}${CYAN}            ║${NC}"
echo -e "${BOLD}${CYAN}║                                                ║${NC}"
echo -e "${BOLD}${CYAN}╚════════════════════════════════════════════════╝${NC}"
echo ""

# ─── Check / install yt-dlp & ffmpeg ──────────────────────────────────

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
YTDLP_PATH="$SCRIPT_DIR/yt-dlp"
FFMPEG_PATH="$SCRIPT_DIR/ffmpeg"
FFPROBE_PATH="$SCRIPT_DIR/ffprobe"

# Download yt-dlp if needed
if [ ! -f "$YTDLP_PATH" ]; then
    echo -e "${YELLOW}⚙${NC}  Setting up yt-dlp..."
    
    curl -L https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp -o "$YTDLP_PATH" 2>&1 | grep -v "%" | tail -1 &
    spinner $!
    wait $!

    if [ $? -ne 0 ]; then
        echo -e "${RED}✗${NC} Could not download yt-dlp"
        exit 1
    fi

    chmod +x "$YTDLP_PATH"
    echo -e "${GREEN}✓${NC} yt-dlp ready"
else
    echo -e "${DIM}Checking for updates...${NC}"
    "$YTDLP_PATH" -U 2>&1 | grep -q "up to date" && echo -e "${GREEN}✓${NC} yt-dlp up to date" || echo -e "${GREEN}✓${NC} yt-dlp updated"
fi
echo ""

# Download ffmpeg if needed
if [ ! -f "$FFMPEG_PATH" ] || [ ! -f "$FFPROBE_PATH" ]; then
    echo -e "${YELLOW}⚙${NC}  Setting up ffmpeg..."

    # Detect architecture
    ARCH=$(uname -m)
    FFMPEG_URL="https://evermeet.cx/ffmpeg/getrelease/ffmpeg/zip"
    FFPROBE_URL="https://evermeet.cx/ffmpeg/getrelease/ffprobe/zip"

    # Download and extract ffmpeg
    (curl -L "$FFMPEG_URL" -o "$SCRIPT_DIR/ffmpeg.zip" 2>&1 | grep -v "%") &
    spinner $!
    wait $!
    
    if [ $? -ne 0 ]; then
        echo -e "${RED}✗${NC} Could not download ffmpeg"
        exit 1
    fi
    
    unzip -o "$SCRIPT_DIR/ffmpeg.zip" -d "$SCRIPT_DIR" >/dev/null 2>&1
    rm "$SCRIPT_DIR/ffmpeg.zip"
    chmod +x "$FFMPEG_PATH"

    # Download and extract ffprobe
    curl -L "$FFPROBE_URL" -o "$SCRIPT_DIR/ffprobe.zip" 2>&1 | grep -v "%" >/dev/null 2>&1
    unzip -o "$SCRIPT_DIR/ffprobe.zip" -d "$SCRIPT_DIR" >/dev/null 2>&1
    rm "$SCRIPT_DIR/ffprobe.zip"
    chmod +x "$FFPROBE_PATH"

    echo -e "${GREEN}✓${NC} ffmpeg ready"
else
    echo -e "${GREEN}✓${NC} ffmpeg ready"
fi
echo ""

# ─── Ask for URL ───────────────────────────────────────────────────────

echo -e "${BOLD}Enter Video Details${NC}"
echo -e "${DIM}────────────────────────────────────────────────${NC}"
echo ""

while true; do
    echo -ne "${CYAN}→${NC} Paste YouTube link: "
    read -r url

    # Remove surrounding spaces / quotes if user copy-pasted badly
    url=$(echo "$url" | tr -d ' "')

    if [[ -z "$url" ]]; then
        echo -e "  ${RED}✗${NC} No link entered. Try again."
        echo ""
        continue
    fi

    # Very basic check – at least looks like youtube id or url
    if [[ "$url" =~ ^[A-Za-z0-9_-]{11}$ ]] || [[ "$url" =~ youtu(\.be|be\.com) ]]; then
        echo -e "  ${GREEN}✓${NC} Valid link"
        break
    else
        echo -e "  ${RED}✗${NC} Invalid YouTube link"
        echo -e "  ${DIM}Example: https://youtu.be/dQw4w9WgXcQ${NC}"
        echo ""
    fi
done

# ─── Ask for quality preference ────────────────────────────────────────

echo ""
echo -e "${BOLD}Select Quality${NC}"
echo -e "${DIM}────────────────────────────────────────────────${NC}"
echo ""
echo -e "  ${CYAN}1${NC} → 720p   (HD)"
echo -e "  ${CYAN}2${NC} → 1080p  (Full HD) ${GREEN}[Default]${NC}"
echo -e "  ${CYAN}3${NC} → 1440p  (2K)"
echo -e "  ${CYAN}4${NC} → 2160p  (4K)"
echo ""
echo -ne "${CYAN}→${NC} Choose quality ${DIM}[1-4, default: 2]${NC}: "
read -r quality_choice

# Set quality based on choice
case "$quality_choice" in
    1)
        QUALITY="720"
        QUALITY_NAME="720p (HD)"
        FORMAT_STRING="bestvideo[height<=720][ext=mp4]+bestaudio[ext=m4a]/bestvideo[height<=720]+bestaudio/best[height<=720]/best"
        ;;
    3)
        QUALITY="1440"
        QUALITY_NAME="1440p (2K)"
        FORMAT_STRING="bestvideo[height<=1440][ext=mp4]+bestaudio[ext=m4a]/bestvideo[height<=1440]+bestaudio/best[height<=1440]/best"
        ;;
    4)
        QUALITY="2160"
        QUALITY_NAME="2160p (4K)"
        FORMAT_STRING="bestvideo[height<=2160][ext=mp4]+bestaudio[ext=m4a]/bestvideo[height<=2160]+bestaudio/best[height<=2160]/best"
        ;;
    2|"")
        QUALITY="1080"
        QUALITY_NAME="1080p (Full HD)"
        FORMAT_STRING="bestvideo[height<=1080][ext=mp4]+bestaudio[ext=m4a]/bestvideo[height<=1080]+bestaudio/best[height<=1080]/best"
        ;;
    *)
        echo -e "  ${YELLOW}⚠${NC}  Invalid choice, using 1080p"
        QUALITY="1080"
        QUALITY_NAME="1080p (Full HD)"
        FORMAT_STRING="bestvideo[height<=1080][ext=mp4]+bestaudio[ext=m4a]/bestvideo[height<=1080]+bestaudio/best[height<=1080]/best"
        ;;
esac

echo -e "  ${GREEN}✓${NC} Selected: ${BOLD}$QUALITY_NAME${NC}"

# ─── Ask for subtitle preference ──────────────────────────────────────

echo ""
echo -ne "${CYAN}→${NC} Embed subtitles? ${DIM}[y/N]${NC}: "
read -r embed_subs
embed_subs=$(echo "$embed_subs" | tr '[:upper:]' '[:lower:]')

SUBTITLE_OPTS=""
if [[ "$embed_subs" == "y" || "$embed_subs" == "yes" ]]; then
    SUBTITLE_OPTS="--embed-subs --convert-subs srt"
    echo -e "  ${GREEN}✓${NC} Subtitles enabled"
else
    echo -e "  ${DIM}Subtitles disabled${NC}"
fi

echo ""
echo -e "${DIM}────────────────────────────────────────────────${NC}"
echo ""
echo -e "${BOLD}${BLUE}⬇${NC}  ${BOLD}Downloading $QUALITY_NAME video...${NC}"
echo ""

# ─── The actual download command ───────────────────────────────────────

DOWNLOAD_STARTED=0
MERGE_STARTED=0

"$YTDLP_PATH" \
    --ffmpeg-location "$FFMPEG_PATH" \
    -S "res:$QUALITY,codec:h264:m4a" \
    -f "$FORMAT_STRING" \
    --merge-output-format mp4 \
    --postprocessor-args "ffmpeg:-movflags +faststart -progress pipe:2 -nostats -loglevel error" \
    $SUBTITLE_OPTS \
    --embed-metadata \
    --embed-thumbnail \
    --convert-thumbnails jpg \
    --no-playlist \
    --newline \
    --console-title \
    --concurrent-fragments 5 \
    --buffer-size 16K \
    --http-chunk-size 10M \
    --fixup detect_or_warn \
    -o "%(title)s.%(ext)s" \
    "$url" 2>&1 | while IFS= read -r line; do
        
        # Download progress - single line update with CYAN color
        if [[ "$line" =~ \[download\][[:space:]]+([0-9.]+)% ]]; then
            PERCENT="${BASH_REMATCH[1]}"
            # Extract speed and ETA if available
            SPEED=""
            ETA=""
            if [[ "$line" =~ at[[:space:]]+([0-9.]+[KMG]iB/s) ]]; then
                SPEED="${BASH_REMATCH[1]}"
            fi
            if [[ "$line" =~ ETA[[:space:]]+([0-9:]+) ]]; then
                ETA="${BASH_REMATCH[1]}"
            fi
            
            # Draw progress bar in CYAN for download
            BAR_WIDTH=30
            FILLED=$(printf "%.0f" $(echo "$PERCENT * $BAR_WIDTH / 100" | bc -l 2>/dev/null || echo "0"))
            EMPTY=$((BAR_WIDTH - FILLED))
            BAR=$(printf "%${FILLED}s" | tr ' ' '█')$(printf "%${EMPTY}s" | tr ' ' '░')
            
            printf "\r${CYAN}  ⬇  ${BAR} ${PERCENT}%% ${SPEED:+| $SPEED} ${ETA:+| ETA $ETA}${NC}  "
            DOWNLOAD_STARTED=1
            
        # Detect if stream copy or encoding is happening
        elif [[ "$line" =~ "Stream #".*"copy" ]] && [ $MERGE_STARTED -eq 0 ]; then
            [ $DOWNLOAD_STARTED -eq 1 ] && echo ""
            echo ""
            echo -e "${GREEN}${BOLD}  ⚡ Fast merge (no re-encoding needed)${NC}"
            MERGE_STARTED=1
            
        # Merge started - YELLOW color
        elif [[ "$line" =~ \[Merger\] ]] && [ $MERGE_STARTED -eq 0 ]; then
            [ $DOWNLOAD_STARTED -eq 1 ] && echo ""
            echo ""
            echo -e "${YELLOW}${BOLD}  ⚙  Merging streams...${NC}"
            MERGE_STARTED=1
            
        # FFmpeg progress tracking - real-time updates
        elif [[ "$line" =~ out_time_us=([0-9]+) ]]; then
            TIME_US="${BASH_REMATCH[1]}"
            TIME_SEC=$((TIME_US / 1000000))
            MINS=$((TIME_SEC / 60))
            SECS=$((TIME_SEC % 60))
            
            # Extract speed if available
            SPEED=""
            if [[ "$line" =~ speed=([0-9.]+)x ]]; then
                SPEED="${BASH_REMATCH[1]}x"
            fi
            
            # Create animated progress
            MERGE_ANIM=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")
            ANIM_INDEX=$((RANDOM % 10))
            printf "\r${YELLOW}  ${MERGE_ANIM[$ANIM_INDEX]}  Processing: %02d:%02d ${SPEED:+| $SPEED}${NC}  " $MINS $SECS
            
        elif [[ "$line" =~ progress=end ]] && [ $MERGE_STARTED -eq 1 ]; then
            echo ""
            echo -e "${GREEN}  ✓  Processing complete${NC}"
            
        # Other post-processing steps - only show once
        elif [[ "$line" =~ ^\[EmbedThumbnail\] ]] && [[ ! "$line" =~ "Destination" ]]; then
            echo ""
            echo -e "${MAGENTA}  ⚙  Embedding thumbnail...${NC}"
        elif [[ "$line" =~ ^\[Metadata\] ]] && [[ ! "$line" =~ "Destination" ]]; then
            echo -e "${MAGENTA}  ⚙  Adding metadata...${NC}"
        elif [[ "$line" =~ ^\[EmbedSubtitle\] ]] && [[ ! "$line" =~ "Destination" ]]; then
            echo -e "${MAGENTA}  ⚙  Embedding subtitles...${NC}"
        elif [[ "$line" =~ ^\[FixupM4a\] ]]; then
            echo -e "${BLUE}  ⚙  Fixing audio format...${NC}"
        elif [[ "$line" =~ "has already been downloaded" ]]; then
            echo -e "${GREEN}  ✓  Already downloaded, skipping...${NC}"
        elif [[ "$line" =~ "Deleting original file" ]]; then
            echo -e "${DIM}  Cleaning up temporary files...${NC}"
        fi
    done

EXIT_CODE=$?

# Comprehensive cleanup - remove all temporary files
echo ""
echo -e "${DIM}  Cleaning up temporary files...${NC}"

# Remove yt-dlp temp files
rm -f *.part *.ytdl *.temp.* 2>/dev/null

# Remove fragment files
rm -f *.f[0-9]*.mp4 *.f[0-9]*.m4a *.f[0-9]*.webm 2>/dev/null
rm -f *.f[0-9][0-9]*.mp4 *.f[0-9][0-9]*.m4a *.f[0-9][0-9]*.webm 2>/dev/null
rm -f *.f[0-9][0-9][0-9]*.mp4 *.f[0-9][0-9][0-9]*.m4a *.f[0-9][0-9][0-9]*.webm 2>/dev/null

# Remove other temp formats
rm -f *.webm.part *.m4a.part *.mp4.part 2>/dev/null
rm -f *.temp.mp4 *.temp.m4a *.temp.webm 2>/dev/null

# Remove subtitle temp files
rm -f *.temp.srt *.temp.vtt 2>/dev/null

# Remove thumbnail temp files  
rm -f *.temp.jpg *.temp.png *.temp.webp 2>/dev/null

echo -e "${GREEN}  ✓  Cleanup complete${NC}"

echo ""
echo -e "${DIM}────────────────────────────────────────────────${NC}"
echo ""

if [ $EXIT_CODE -eq 0 ]; then
    echo -e "${GREEN}${BOLD}✓ Download Complete!${NC}"
    echo ""
    
    # Find the downloaded file
    LATEST_FILE=$(ls -t *.mp4 2>/dev/null | head -1)
    if [ -n "$LATEST_FILE" ]; then
        # Get file size
        FILE_SIZE=$(du -h "$LATEST_FILE" | cut -f1)
        
        echo -e "${DIM}File: ${NC}${BOLD}$LATEST_FILE${NC}"
        echo -e "${DIM}Size: ${NC}${BOLD}$FILE_SIZE${NC}"
        echo ""
        
        # Verify the file is playable
        if "$FFPROBE_PATH" -v error "$LATEST_FILE" >/dev/null 2>&1; then
            # Get video info
            VIDEO_INFO=$("$FFPROBE_PATH" -v error -select_streams v:0 -show_entries stream=codec_name,width,height -of csv=p=0 "$LATEST_FILE" 2>/dev/null)
            AUDIO_INFO=$("$FFPROBE_PATH" -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 "$LATEST_FILE" 2>/dev/null)
            
            if [[ -n "$VIDEO_INFO" ]]; then
                echo -e "${GREEN}✓ Video verified and ready to play${NC}"
                echo -e "${DIM}  Format: H.264 MP4 (Mac/Windows/Android compatible)${NC}"
            fi
        else
            echo -e "${YELLOW}⚠ Video may have issues, but saved successfully${NC}"
        fi
    fi
else
    echo -e "${RED}${BOLD}✗ Download Failed${NC}"
    echo ""
    echo -e "${DIM}Check your internet connection or try again${NC}"
fi

echo ""
echo -ne "${DIM}Press any key to exit...${NC}"
read -n 1 -s -r
echo ""
