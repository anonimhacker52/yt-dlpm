#!/usr/bin/env bash

# ==============================================================================
# yt-dlpm v1.5.0
# Universal Interactive Multi-Language Media Downloader
#
# Download engine:
#     yt-dlp -> aria2c
#
# Post-processing:
#     ffmpeg
#
# YouTube challenge solving:
#     JavaScript runtime (deno / node / bun / quickjs)
#
# IMPORTANT:
#     This script NEVER performs a full system upgrade.
#
# It only checks/installs/updates:
#     - yt-dlp
#     - aria2
#     - ffmpeg
#     - a JavaScript runtime (deno, or nodejs as fallback)
#
# Supported environments:
#     - Termux
#     - Debian / Ubuntu / Kali
#     - Arch Linux
#     - Fedora
#     - openSUSE
#     - Alpine
#     - Other Linux systems when dependencies already exist
# ==============================================================================

set +e

VERSION="1.5.0"

# ==============================================================================
# COLORS
# ==============================================================================

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
WHITE='\033[1;37m'
NC='\033[0m'

# ==============================================================================
# GLOBAL VARIABLES
# ==============================================================================

CONFIG_DIR="${HOME}/.config/yt-dlpm"
CONFIG_FILE="${CONFIG_DIR}/config"
HISTORY_FILE="${CONFIG_DIR}/history.log"
COOKIES_FILE="${CONFIG_DIR}/cookies.txt"

mkdir -p "$CONFIG_DIR"

BASE_DIR=""
TARGET_DIR=""

FINAL_FORMAT=""
QUALITY_NAME=""

ARIA2_CONNECTIONS="16"
ARIA2_SPLIT="16"
ARIA2_MIN_SPLIT="1M"
SPEED_LIMIT="0"

DEFAULT_SUB_LANG="en"
AUDIO_FORMAT="mp3"
AUDIO_QUALITY="192K"

USE_COOKIES="no"
OUTPUT_ROOT=""

# v1.5.0: YouTube options
REMOTE_EJS="no"
PLAYER_CLIENT=""

PACKAGE_MANAGER=""
PLATFORM="unknown"

JS_RUNTIME=""

# NOTE: the interface language is kept in UI_LANG.
# (Older versions overwrote the system LANG variable, which could break
#  locale handling for child processes such as yt-dlp.)
UI_LANG="ENG"

# ==============================================================================
# CONFIGURATION
# ==============================================================================

load_config() {

    if [ -f "$CONFIG_FILE" ]; then
        # shellcheck disable=SC1090
        source "$CONFIG_FILE" 2>/dev/null
    fi

    [ -z "$ARIA2_CONNECTIONS" ] && ARIA2_CONNECTIONS="16"
    [ -z "$ARIA2_SPLIT" ] && ARIA2_SPLIT="16"
    [ -z "$ARIA2_MIN_SPLIT" ] && ARIA2_MIN_SPLIT="1M"
    [ -z "$SPEED_LIMIT" ] && SPEED_LIMIT="0"
    [ -z "$DEFAULT_SUB_LANG" ] && DEFAULT_SUB_LANG="en"
    [ -z "$AUDIO_FORMAT" ] && AUDIO_FORMAT="mp3"
    [ -z "$AUDIO_QUALITY" ] && AUDIO_QUALITY="192K"
    [ -z "$USE_COOKIES" ] && USE_COOKIES="no"
    [ -z "$REMOTE_EJS" ] && REMOTE_EJS="no"
}

save_config() {

    mkdir -p "$CONFIG_DIR"

    cat > "$CONFIG_FILE" <<EOF
ARIA2_CONNECTIONS="$ARIA2_CONNECTIONS"
ARIA2_SPLIT="$ARIA2_SPLIT"
ARIA2_MIN_SPLIT="$ARIA2_MIN_SPLIT"
SPEED_LIMIT="$SPEED_LIMIT"
DEFAULT_SUB_LANG="$DEFAULT_SUB_LANG"
AUDIO_FORMAT="$AUDIO_FORMAT"
AUDIO_QUALITY="$AUDIO_QUALITY"
USE_COOKIES="$USE_COOKIES"
OUTPUT_ROOT="$OUTPUT_ROOT"
REMOTE_EJS="$REMOTE_EJS"
PLAYER_CLIENT="$PLAYER_CLIENT"
EOF
}

load_config

# ==============================================================================
# LANGUAGE SELECTION
# ==============================================================================

while true; do

    clear

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}             yt-dlpm v${VERSION}${NC}"
    echo -e "${GREEN}       SELECT LANGUAGE / TILNI TANLANG${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo
    echo -e "  ${YELLOW}1)${NC} Русский"
    echo -e "  ${YELLOW}2)${NC} English"
    echo -e "  ${YELLOW}3)${NC} O'zbekcha"
    echo -e "  ${YELLOW}4)${NC} Türkçe"
    echo -e "  ${YELLOW}5)${NC} Español"
    echo
    echo -e "${BLUE}===================================================${NC}"
    echo -n "  👉 (1-5): "

    read -r LANG_CHOICE

    case "$LANG_CHOICE" in
        1) UI_LANG="RUS"; break ;;
        2) UI_LANG="ENG"; break ;;
        3) UI_LANG="UZB"; break ;;
        4) UI_LANG="TRK"; break ;;
        5) UI_LANG="ISP"; break ;;
        *)
            echo -e "${RED}[!] Invalid selection.${NC}"
            sleep 1
            ;;
    esac

done

# ==============================================================================
# TRANSLATIONS
# ==============================================================================

if [ "$UI_LANG" = "RUS" ]; then

    T_MAIN="ГЛАВНОЕ МЕНЮ"
    T_VIDEO="Видео"
    T_AUDIO="Аудио"
    T_SUB="Субтитры"
    T_BATCH="Пакетная загрузка"
    T_HISTORY="История загрузок"
    T_SETTINGS="Настройки"
    T_UPDATE="Проверка / обновление компонентов"
    T_ABOUT="О программе"
    T_EXIT="Выход"
    T_SELECT="Выберите действие"
    T_URL="Введите URL"
    T_EMPTY="URL не может быть пустым."
    T_FETCH="Получение форматов..."
    T_DOWNLOAD="Запуск загрузки через aria2c..."
    T_SUCCESS="Загрузка успешно завершена."
    T_FAILED="Загрузка не удалась."
    T_STORAGE="Выберите место сохранения"
    T_INTERNAL="Внутренняя память"
    T_EXTERNAL="SD Card"
    T_CUSTOM="Другой путь"
    T_FORMAT="Выбор качества"
    T_SUB_LANG="Введите код языка субтитров"
    T_AUDIO_FORMAT="Выберите аудиоформат"
    T_BACK="Назад"

elif [ "$UI_LANG" = "ENG" ]; then

    T_MAIN="MAIN MENU"
    T_VIDEO="Video"
    T_AUDIO="Audio"
    T_SUB="Subtitles"
    T_BATCH="Batch Download"
    T_HISTORY="Download History"
    T_SETTINGS="Settings"
    T_UPDATE="Check / Update Components"
    T_ABOUT="About"
    T_EXIT="Exit"
    T_SELECT="Select an action"
    T_URL="Enter URL"
    T_EMPTY="URL cannot be empty."
    T_FETCH="Fetching formats..."
    T_DOWNLOAD="Starting download through aria2c..."
    T_SUCCESS="Download completed successfully."
    T_FAILED="Download failed."
    T_STORAGE="Select storage"
    T_INTERNAL="Internal Storage"
    T_EXTERNAL="SD Card"
    T_CUSTOM="Custom Path"
    T_FORMAT="Quality Selection"
    T_SUB_LANG="Enter subtitle language code"
    T_AUDIO_FORMAT="Select audio format"
    T_BACK="Back"

elif [ "$UI_LANG" = "UZB" ]; then

    T_MAIN="ASOSIY MENYU"
    T_VIDEO="Video"
    T_AUDIO="Audio"
    T_SUB="Subtitr"
    T_BATCH="Ommaviy yuklash"
    T_HISTORY="Yuklash tarixi"
    T_SETTINGS="Sozlamalar"
    T_UPDATE="Komponentlarni tekshirish / yangilash"
    T_ABOUT="Dastur haqida"
    T_EXIT="Chiqish"
    T_SELECT="Amaliyotni tanlang"
    T_URL="URL kiriting"
    T_EMPTY="URL bo'sh bo'lishi mumkin emas."
    T_FETCH="Formatlar olinmoqda..."
    T_DOWNLOAD="aria2c orqali yuklash boshlanmoqda..."
    T_SUCCESS="Yuklash muvaffaqiyatli yakunlandi."
    T_FAILED="Yuklash amalga oshmadi."
    T_STORAGE="Saqlash joyini tanlang"
    T_INTERNAL="Ichki xotira"
    T_EXTERNAL="SD Card"
    T_CUSTOM="Maxsus yo'l"
    T_FORMAT="Sifatni tanlash"
    T_SUB_LANG="Subtitr tili kodini kiriting"
    T_AUDIO_FORMAT="Audio formatini tanlang"
    T_BACK="Orqaga"

elif [ "$UI_LANG" = "TRK" ]; then

    T_MAIN="ANA MENÜ"
    T_VIDEO="Video"
    T_AUDIO="Ses"
    T_SUB="Altyazı"
    T_BATCH="Toplu İndirme"
    T_HISTORY="İndirme Geçmişi"
    T_SETTINGS="Ayarlar"
    T_UPDATE="Bileşenleri kontrol et / güncelle"
    T_ABOUT="Hakkında"
    T_EXIT="Çıkış"
    T_SELECT="İşlem seçin"
    T_URL="URL girin"
    T_EMPTY="URL boş olamaz."
    T_FETCH="Formatlar alınıyor..."
    T_DOWNLOAD="aria2c üzerinden indirme başlatılıyor..."
    T_SUCCESS="İndirme başarıyla tamamlandı."
    T_FAILED="İndirme başarısız."
    T_STORAGE="Kayıt yerini seçin"
    T_INTERNAL="Dahili Depolama"
    T_EXTERNAL="SD Kart"
    T_CUSTOM="Özel Yol"
    T_FORMAT="Kalite Seçimi"
    T_SUB_LANG="Altyazı dil kodu"
    T_AUDIO_FORMAT="Ses formatını seçin"
    T_BACK="Geri"

else

    T_MAIN="MENÚ PRINCIPAL"
    T_VIDEO="Video"
    T_AUDIO="Audio"
    T_SUB="Subtítulos"
    T_BATCH="Descarga por lotes"
    T_HISTORY="Historial"
    T_SETTINGS="Configuración"
    T_UPDATE="Comprobar / Actualizar componentes"
    T_ABOUT="Acerca de"
    T_EXIT="Salir"
    T_SELECT="Seleccione una acción"
    T_URL="Ingrese URL"
    T_EMPTY="La URL no puede estar vacía."
    T_FETCH="Obteniendo formatos..."
    T_DOWNLOAD="Iniciando descarga mediante aria2c..."
    T_SUCCESS="Descarga completada correctamente."
    T_FAILED="La descarga falló."
    T_STORAGE="Seleccione almacenamiento"
    T_INTERNAL="Almacenamiento interno"
    T_EXTERNAL="Tarjeta SD"
    T_CUSTOM="Ruta personalizada"
    T_FORMAT="Selección de calidad"
    T_SUB_LANG="Código de idioma de subtítulos"
    T_AUDIO_FORMAT="Seleccione formato de audio"
    T_BACK="Atrás"

fi

# ==============================================================================
# BASIC FUNCTIONS
# ==============================================================================

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

pause_screen() {
    echo
    read -r -p "Press ENTER..."
}

# ==============================================================================
# JAVASCRIPT RUNTIME DETECTION
#
# Since yt-dlp 2025.11.12 a JavaScript runtime is needed for full YouTube
# support. deno is enabled by default in yt-dlp; node / bun / quickjs must be
# enabled explicitly with --js-runtimes (handled in build_js_args).
# ==============================================================================

detect_js_runtime() {

    JS_RUNTIME=""

    if command_exists deno; then
        JS_RUNTIME="deno"
    elif command_exists node; then
        JS_RUNTIME="node"
    elif command_exists bun; then
        JS_RUNTIME="bun"
    elif command_exists qjs; then
        JS_RUNTIME="quickjs"
    fi
}

# ==============================================================================
# PLATFORM DETECTION
# ==============================================================================

detect_platform() {

    if [ -n "$PREFIX" ] && [ -d "$PREFIX" ] && command_exists pkg; then

        PLATFORM="termux"
        PACKAGE_MANAGER="pkg"

        return 0
    fi

    if [ -f "/etc/os-release" ]; then

        # shellcheck disable=SC1091
        . /etc/os-release

        case "$ID" in

            debian|ubuntu|kali|linuxmint|pop)
                PLATFORM="debian"
                PACKAGE_MANAGER="apt"
                ;;

            arch|manjaro|endeavouros)
                PLATFORM="arch"
                PACKAGE_MANAGER="pacman"
                ;;

            fedora)
                PLATFORM="fedora"
                PACKAGE_MANAGER="dnf"
                ;;

            opensuse*|sles)
                PLATFORM="opensuse"
                PACKAGE_MANAGER="zypper"
                ;;

            alpine)
                PLATFORM="alpine"
                PACKAGE_MANAGER="apk"
                ;;

            *)
                PLATFORM="$ID"

                if command_exists apt-get; then
                    PACKAGE_MANAGER="apt"
                elif command_exists pacman; then
                    PACKAGE_MANAGER="pacman"
                elif command_exists dnf; then
                    PACKAGE_MANAGER="dnf"
                elif command_exists zypper; then
                    PACKAGE_MANAGER="zypper"
                elif command_exists apk; then
                    PACKAGE_MANAGER="apk"
                else
                    PACKAGE_MANAGER=""
                fi
                ;;

        esac

    else

        PLATFORM="linux"

        if command_exists apt-get; then
            PACKAGE_MANAGER="apt"
        elif command_exists pacman; then
            PACKAGE_MANAGER="pacman"
        elif command_exists dnf; then
            PACKAGE_MANAGER="dnf"
        elif command_exists zypper; then
            PACKAGE_MANAGER="zypper"
        elif command_exists apk; then
            PACKAGE_MANAGER="apk"
        fi

    fi
}

# ==============================================================================
# VERSION DISPLAY
# ==============================================================================

get_version() {

    local tool="$1"

    case "$tool" in

        yt-dlp)
            if command_exists yt-dlp; then
                yt-dlp --version 2>/dev/null | head -n 1
            else
                echo "not installed"
            fi
            ;;

        aria2c)
            if command_exists aria2c; then
                aria2c -v 2>/dev/null | head -n 1
            else
                echo "not installed"
            fi
            ;;

        ffmpeg)
            if command_exists ffmpeg; then
                ffmpeg -version 2>/dev/null | head -n 1
            else
                echo "not installed"
            fi
            ;;

        js)
            detect_js_runtime

            case "$JS_RUNTIME" in
                deno)
                    deno --version 2>/dev/null | head -n 1
                    ;;
                node)
                    echo "node $(node --version 2>/dev/null)"
                    ;;
                bun)
                    echo "bun $(bun --version 2>/dev/null)"
                    ;;
                quickjs)
                    echo "quickjs ($(command -v qjs))"
                    ;;
                *)
                    echo "not installed"
                    ;;
            esac
            ;;

    esac
}

# ==============================================================================
# LIVE STATUS
# ==============================================================================

status_line() {

    local number="$1"
    local total="$2"
    local name="$3"
    local state="$4"

    printf "\r${CYAN}[%s/%s]${NC} %-10s : %s\033[K" \
        "$number" "$total" "$name" "$state"

    echo
}

# ==============================================================================
# TARGETED PACKAGE INSTALLATION
#
# IMPORTANT:
# No system upgrade is performed here.
# Only the requested package is installed.
# ==============================================================================

install_targeted_package() {

    local pkg_name="$1"

    case "$PACKAGE_MANAGER" in

        pkg)

            echo -e "${CYAN}[+] Installing only: $pkg_name${NC}"
            pkg install "$pkg_name" -y
            ;;

        apt)

            echo -e "${CYAN}[+] Installing only: $pkg_name${NC}"

            if command_exists sudo; then
                sudo apt-get install "$pkg_name" -y
            elif [ "$(id -u)" -eq 0 ]; then
                apt-get install "$pkg_name" -y
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        pacman)

            echo -e "${CYAN}[+] Installing only: $pkg_name${NC}"

            if command_exists sudo; then
                sudo pacman -S --needed "$pkg_name"
            elif [ "$(id -u)" -eq 0 ]; then
                pacman -S --needed "$pkg_name"
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        dnf)

            echo -e "${CYAN}[+] Installing only: $pkg_name${NC}"

            if command_exists sudo; then
                sudo dnf install -y "$pkg_name"
            elif [ "$(id -u)" -eq 0 ]; then
                dnf install -y "$pkg_name"
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        zypper)

            echo -e "${CYAN}[+] Installing only: $pkg_name${NC}"

            if command_exists sudo; then
                sudo zypper --non-interactive install "$pkg_name"
            elif [ "$(id -u)" -eq 0 ]; then
                zypper --non-interactive install "$pkg_name"
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        apk)

            echo -e "${CYAN}[+] Installing only: $pkg_name${NC}"

            if [ "$(id -u)" -eq 0 ]; then
                apk add "$pkg_name"
            elif command_exists doas; then
                doas apk add "$pkg_name"
            else
                echo -e "${RED}[!] Root/doas permission is required.${NC}"
                return 1
            fi
            ;;

        *)

            echo -e "${RED}[!] No supported package manager detected.${NC}"
            return 1
            ;;

    esac
}

# ==============================================================================
# TARGETED UPDATE
#
# IMPORTANT:
# We DO NOT run:
#     apt upgrade
#     pkg upgrade
#     pacman -Su
#
# Only individual packages are upgraded.
# ==============================================================================

update_targeted_package() {

    local pkg_name="$1"

    echo
    echo -e "${YELLOW}[+] Updating only: $pkg_name${NC}"

    case "$PACKAGE_MANAGER" in

        pkg)

            pkg upgrade "$pkg_name" -y
            ;;

        apt)

            if command_exists sudo; then
                sudo apt-get install --only-upgrade "$pkg_name" -y
            elif [ "$(id -u)" -eq 0 ]; then
                apt-get install --only-upgrade "$pkg_name" -y
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        pacman)

            if command_exists sudo; then
                sudo pacman -S "$pkg_name"
            elif [ "$(id -u)" -eq 0 ]; then
                pacman -S "$pkg_name"
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        dnf)

            if command_exists sudo; then
                sudo dnf upgrade -y "$pkg_name"
            elif [ "$(id -u)" -eq 0 ]; then
                dnf upgrade -y "$pkg_name"
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        zypper)

            if command_exists sudo; then
                sudo zypper --non-interactive update "$pkg_name"
            elif [ "$(id -u)" -eq 0 ]; then
                zypper --non-interactive update "$pkg_name"
            else
                echo -e "${RED}[!] Root/sudo permission is required.${NC}"
                return 1
            fi
            ;;

        apk)

            if [ "$(id -u)" -eq 0 ]; then
                apk upgrade "$pkg_name"
            elif command_exists doas; then
                doas apk upgrade "$pkg_name"
            else
                echo -e "${RED}[!] Root/doas permission is required.${NC}"
                return 1
            fi
            ;;

        *)

            echo -e "${RED}[!] Unsupported package manager.${NC}"
            return 1
            ;;

    esac
}

# ==============================================================================
# PACKAGE NAME MAPPING
# ==============================================================================

package_name_for() {

    local tool="$1"

    case "$tool" in

        yt-dlp)
            echo "yt-dlp"
            ;;

        aria2)
            echo "aria2"
            ;;

        ffmpeg)
            echo "ffmpeg"
            ;;

        deno)
            echo "deno"
            ;;

        node)
            echo "nodejs"
            ;;

        *)
            echo "$tool"
            ;;

    esac
}

# ==============================================================================
# JAVASCRIPT RUNTIME INSTALL / UPDATE
#
# Tries deno first (yt-dlp default), then nodejs as a fallback.
# Only the runtime package itself is touched. No system upgrade.
# ==============================================================================

install_js_runtime() {

    detect_platform

    echo -e "${CYAN}[+] Trying to install deno...${NC}"

    install_targeted_package "$(package_name_for deno)"

    detect_js_runtime

    if [ -z "$JS_RUNTIME" ]; then

        echo
        echo -e "${YELLOW}[!] deno is unavailable here. Trying nodejs...${NC}"

        install_targeted_package "$(package_name_for node)"

        detect_js_runtime

    fi

    if [ -z "$JS_RUNTIME" ]; then

        echo
        echo -e "${RED}[✗] No JavaScript runtime could be installed.${NC}"
        echo -e "${YELLOW}    Install deno, node, bun or quickjs manually.${NC}"

        return 1

    fi

    echo
    echo -e "${GREEN}[✓] JavaScript runtime ready: $JS_RUNTIME${NC}"

    return 0
}

update_js_runtime() {

    detect_js_runtime

    case "$JS_RUNTIME" in

        deno)
            update_targeted_package "$(package_name_for deno)"
            ;;

        node)
            update_targeted_package "$(package_name_for node)"
            ;;

        "")
            install_js_runtime
            ;;

        *)
            echo -e "${YELLOW}[!] Update $JS_RUNTIME with the tool you used to install it.${NC}"
            ;;

    esac
}

# ==============================================================================
# YT-DLP SMART UPDATE
#
# Package managers are often behind YouTube changes, so yt-dlp is updated with
# the method that matches how it was installed:
#     1) pip           -> pip install -U (stable or nightly/pre-release)
#     2) release binary-> yt-dlp --update-to stable|nightly
#     3) otherwise     -> targeted package manager update
# ==============================================================================

update_ytdlp() {

    detect_platform

    local channel="stable"
    local ch=""
    local pip_cmd=""

    echo
    echo "  1) Stable"
    echo "  2) Nightly (newest YouTube fixes)"
    echo

    read -r -p "👉 " ch

    if [ "$ch" = "2" ]; then
        channel="nightly"
    fi

    if command_exists pip; then
        pip_cmd="pip"
    elif command_exists pip3; then
        pip_cmd="pip3"
    fi

    # --- 1) pip ---------------------------------------------------------------

    if [ -n "$pip_cmd" ] && "$pip_cmd" show yt-dlp >/dev/null 2>&1; then

        echo
        echo -e "${CYAN}[+] yt-dlp was installed with pip. Updating ($channel)...${NC}"

        if [ "$channel" = "nightly" ]; then
            "$pip_cmd" install -U --pre "yt-dlp[default]"
        else
            "$pip_cmd" install -U "yt-dlp[default]"
        fi

        if [ $? -eq 0 ]; then
            echo -e "${GREEN}[✓] yt-dlp: $(get_version yt-dlp)${NC}"
            return 0
        fi

        echo -e "${YELLOW}[!] pip update failed. Trying other methods...${NC}"

    fi

    # --- 2) release binary / self-update -------------------------------------

    if command_exists yt-dlp; then

        echo
        echo -e "${CYAN}[+] Trying yt-dlp self-update ($channel)...${NC}"

        if yt-dlp --update-to "$channel"; then
            echo -e "${GREEN}[✓] yt-dlp: $(get_version yt-dlp)${NC}"
            return 0
        fi

    fi

    # --- 3) package manager ---------------------------------------------------

    echo
    echo -e "${YELLOW}[!] Using the package manager. Distribution packages${NC}"
    echo -e "${YELLOW}    can lag behind YouTube changes.${NC}"

    if command_exists yt-dlp; then
        update_targeted_package "$(package_name_for yt-dlp)"
    else
        install_targeted_package "$(package_name_for yt-dlp)"
    fi
}

# ==============================================================================
# DEPENDENCY STATUS
# ==============================================================================

dependency_status() {

    clear

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}       yt-dlpm v${VERSION} - STARTUP CHECK${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo

    detect_platform

    echo -e "${CYAN}[0/4] Environment${NC}"
    echo "      Platform        : $PLATFORM"
    echo "      Package manager : ${PACKAGE_MANAGER:-not detected}"
    echo

    if [ "$PLATFORM" = "termux" ]; then
        echo -e "${CYAN}      Termux storage permission check...${NC}"

        if command_exists termux-setup-storage; then
            termux-setup-storage
            sleep 1
            echo -e "      ${GREEN}✓ Storage command completed${NC}"
        else
            echo -e "      ${YELLOW}! termux-api storage helper unavailable${NC}"
        fi
    fi

    echo

    local total=4
    local n=0

    # --------------------------------------------------------------------------
    # yt-dlp
    # --------------------------------------------------------------------------

    n=$((n + 1))

    status_line "$n" "$total" "yt-dlp" "checking..."

    if command_exists yt-dlp; then

        local YTDLP_VERSION
        YTDLP_VERSION=$(get_version yt-dlp)

        echo -e "      ${GREEN}✓ Installed: $YTDLP_VERSION${NC}"

    else

        echo -e "      ${RED}✗ yt-dlp is not installed${NC}"

        read -r -p "      Install yt-dlp now? (y/n): " answer

        answer=$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]')

        if [ "$answer" = "y" ] || [ "$answer" = "yes" ]; then

            install_targeted_package "yt-dlp"

        fi

    fi

    # --------------------------------------------------------------------------
    # aria2
    # --------------------------------------------------------------------------

    n=$((n + 1))

    status_line "$n" "$total" "aria2c" "checking..."

    if command_exists aria2c; then

        local ARIA_VERSION
        ARIA_VERSION=$(get_version aria2c)

        echo -e "      ${GREEN}✓ Installed: $ARIA_VERSION${NC}"

    else

        echo -e "      ${RED}✗ aria2c is not installed${NC}"
        echo -e "      ${YELLOW}yt-dlpm requires aria2c for downloading.${NC}"

        read -r -p "      Install aria2 now? (y/n): " answer

        answer=$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]')

        if [ "$answer" = "y" ] || [ "$answer" = "yes" ]; then

            install_targeted_package "aria2"

        fi

    fi

    # --------------------------------------------------------------------------
    # ffmpeg
    # --------------------------------------------------------------------------

    n=$((n + 1))

    status_line "$n" "$total" "ffmpeg" "checking..."

    if command_exists ffmpeg; then

        local FFMPEG_VERSION
        FFMPEG_VERSION=$(get_version ffmpeg)

        echo -e "      ${GREEN}✓ Installed: $FFMPEG_VERSION${NC}"

    else

        echo -e "      ${YELLOW}! ffmpeg is not installed${NC}"
        echo -e "      ${YELLOW}Required for merging/conversion.${NC}"

        read -r -p "      Install ffmpeg now? (y/n): " answer

        answer=$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]')

        if [ "$answer" = "y" ] || [ "$answer" = "yes" ]; then

            install_targeted_package "ffmpeg"

        fi

    fi

    # --------------------------------------------------------------------------
    # JavaScript runtime (YouTube)
    # --------------------------------------------------------------------------

    n=$((n + 1))

    status_line "$n" "$total" "js" "checking..."

    detect_js_runtime

    if [ -n "$JS_RUNTIME" ]; then

        echo -e "      ${GREEN}✓ Installed: $(get_version js)${NC}"

    else

        echo -e "      ${YELLOW}! No JavaScript runtime found${NC}"
        echo -e "      ${YELLOW}Required for full YouTube support${NC}"
        echo -e "      ${YELLOW}(deno / node / bun / quickjs).${NC}"

        read -r -p "      Install a JavaScript runtime now? (y/n): " answer

        answer=$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]')

        if [ "$answer" = "y" ] || [ "$answer" = "yes" ]; then

            install_js_runtime

        fi

    fi

    detect_js_runtime

    echo
    echo -e "${BLUE}===================================================${NC}"

    if command_exists yt-dlp &&
       command_exists aria2c &&
       command_exists ffmpeg &&
       [ -n "$JS_RUNTIME" ]; then

        echo -e "${GREEN}       ✓ ALL COMPONENTS ARE READY${NC}"

    elif command_exists yt-dlp &&
         command_exists aria2c; then

        echo -e "${YELLOW}       ! yt-dlp + aria2c ready${NC}"

        if ! command_exists ffmpeg; then
            echo -e "${YELLOW}       ffmpeg is missing${NC}"
        fi

        if [ -z "$JS_RUNTIME" ]; then
            echo -e "${YELLOW}       JS runtime is missing (YouTube may fail)${NC}"
        fi

    else

        echo -e "${RED}       ✗ REQUIRED COMPONENTS MISSING${NC}"

    fi

    echo -e "${BLUE}===================================================${NC}"
    echo

    sleep 2
}

# ==============================================================================
# REQUIRED COMPONENT VALIDATION
#
# aria2c is mandatory.
# There is NO fallback to yt-dlp's internal downloader.
# ==============================================================================

require_download_engine() {

    if ! command_exists yt-dlp; then

        echo -e "${RED}[✗] yt-dlp is not installed.${NC}"
        echo

        read -r -p "Install yt-dlp now? (y/n): " answer

        answer=$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]')

        if [ "$answer" = "y" ] || [ "$answer" = "yes" ]; then
            install_targeted_package "yt-dlp"
        fi

    fi

    if ! command_exists aria2c; then

        echo
        echo -e "${RED}[✗] aria2c is not installed.${NC}"
        echo -e "${YELLOW}yt-dlpm is configured to use aria2c only.${NC}"
        echo

        read -r -p "Install aria2 now? (y/n): " answer

        answer=$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]')

        if [ "$answer" = "y" ] || [ "$answer" = "yes" ]; then
            install_targeted_package "aria2"
        fi

    fi

    if ! command_exists yt-dlp; then
        echo -e "${RED}[✗] yt-dlp is still unavailable.${NC}"
        return 1
    fi

    if ! command_exists aria2c; then
        echo -e "${RED}[✗] aria2c is still unavailable.${NC}"
        echo -e "${RED}Download cannot continue because yt-dlpm requires aria2c.${NC}"
        return 1
    fi

    # A missing JS runtime does not block non-YouTube sites, so only warn.
    detect_js_runtime

    if [ -z "$JS_RUNTIME" ]; then
        echo -e "${YELLOW}[!] No JavaScript runtime found.${NC}"
        echo -e "${YELLOW}    YouTube downloads may fail or miss formats.${NC}"
        echo -e "${YELLOW}    Use the update menu to install one.${NC}"
        echo
        sleep 2
    fi

    return 0
}

# ==============================================================================
# STORAGE SELECTION
# ==============================================================================

select_storage() {

    while true; do

        clear

        echo -e "${BLUE}===================================================${NC}"
        echo -e "${GREEN}$T_STORAGE${NC}"
        echo -e "${BLUE}===================================================${NC}"
        echo
        echo -e "  ${YELLOW}1)${NC} $T_INTERNAL"
        echo -e "  ${YELLOW}2)${NC} $T_EXTERNAL"
        echo -e "  ${YELLOW}3)${NC} $T_CUSTOM"
        echo

        read -r -p "👉 " STORE_CHOICE

        case "$STORE_CHOICE" in

            1)

                if [ -n "$OUTPUT_ROOT" ]; then

                    BASE_DIR="$OUTPUT_ROOT"

                elif [ -d "$HOME/storage/shared" ]; then

                    BASE_DIR="$HOME/storage/shared/myt-dlp"

                else

                    BASE_DIR="$HOME/myt-dlp"

                fi

                break
                ;;

            2)

                if [ -d "/storage/external_SD" ]; then

                    BASE_DIR="/storage/external_SD/myt-dlp"

                elif [ -d "/mnt/media_rw" ]; then

                    BASE_DIR="/mnt/media_rw/myt-dlp"

                else

                    echo -e "${YELLOW}[!] SD Card path was not detected.${NC}"
                    echo -e "${YELLOW}    Falling back to home directory.${NC}"

                    BASE_DIR="$HOME/myt-dlp_SD_Fallback"

                    sleep 2

                fi

                break
                ;;

            3)

                read -r -p "Path: " CUSTOM_PATH

                if [ -n "$CUSTOM_PATH" ]; then

                    BASE_DIR="$CUSTOM_PATH"

                    break

                fi

                ;;

            *)

                echo -e "${RED}[!] Invalid selection.${NC}"
                sleep 1
                ;;

        esac

    done
}

# ==============================================================================
# TARGET DIRECTORY
# ==============================================================================

create_target_dir() {

    local type="$1"

    local CURRENT_TIME
    CURRENT_TIME=$(date +"%Y-%m-%d_%H-%M-%S")

    case "$type" in

        video)
            TARGET_DIR="$BASE_DIR/video/$CURRENT_TIME"
            ;;

        audio)
            TARGET_DIR="$BASE_DIR/audio/$CURRENT_TIME"
            ;;

        txt)
            TARGET_DIR="$BASE_DIR/txt/$CURRENT_TIME"
            ;;

        *)
            TARGET_DIR="$BASE_DIR/misc/$CURRENT_TIME"
            ;;

    esac

    mkdir -p "$TARGET_DIR"

    if [ ! -d "$TARGET_DIR" ]; then

        echo -e "${RED}[✗] Cannot create directory:${NC}"
        echo "$TARGET_DIR"

        return 1

    fi

    return 0
}

# ==============================================================================
# COOKIE ARGUMENTS
# ==============================================================================

build_cookie_args() {

    COOKIE_ARGS=()

    if [ "$USE_COOKIES" = "yes" ] &&
       [ -f "$COOKIES_FILE" ]; then

        COOKIE_ARGS=(
            --cookies
            "$COOKIES_FILE"
        )

    fi
}

# ==============================================================================
# ARIA2 ARGUMENTS
#
# IMPORTANT:
# aria2c is mandatory for all media downloads.
# ==============================================================================

build_aria2_args() {

    ARIA2_ARGS=(
        --downloader
        aria2c
        --downloader-args
        "aria2c:-x ${ARIA2_CONNECTIONS} -s ${ARIA2_SPLIT} -k ${ARIA2_MIN_SPLIT}"
    )

    if [ "$SPEED_LIMIT" != "0" ] &&
       [ -n "$SPEED_LIMIT" ]; then

        ARIA2_ARGS[3]="aria2c:-x ${ARIA2_CONNECTIONS} -s ${ARIA2_SPLIT} -k ${ARIA2_MIN_SPLIT} --max-overall-download-limit=${SPEED_LIMIT}"

    fi
}

# ==============================================================================
# JAVASCRIPT RUNTIME ARGUMENTS
#
# deno is enabled by default in yt-dlp, so no flag is needed for it.
# node / bun / quickjs are enabled explicitly.
# ==============================================================================

build_js_args() {

    JS_ARGS=()

    detect_js_runtime

    case "$JS_RUNTIME" in

        node)
            JS_ARGS=(--js-runtimes node)
            ;;

        bun)
            JS_ARGS=(--js-runtimes bun)
            ;;

        quickjs)
            JS_ARGS=(--js-runtimes "quickjs:$(command -v qjs)")
            ;;

    esac

    # Optional: let yt-dlp fetch the challenge-solver component from GitHub
    # (useful when yt-dlp was installed without yt-dlp-ejs).
    if [ "$REMOTE_EJS" = "yes" ]; then
        JS_ARGS+=(--remote-components ejs:github)
    fi
}

# ==============================================================================
# YOUTUBE EXTRACTOR
#
# v1.5.0: the player client is no longer forced. YouTube changes which clients
# work from week to week, so yt-dlp's own defaults are the safest choice.
# A client can still be forced from the settings menu if really needed.
# ==============================================================================

build_extractor_args() {

    EXTRACTOR_ARGS=()

    if [ -n "$PLAYER_CLIENT" ]; then

        EXTRACTOR_ARGS=(
            --extractor-args
            "youtube:player_client=${PLAYER_CLIENT}"
        )

    fi
}

# ==============================================================================
# COMMON ARGUMENTS
#
# A broken / members-only / unavailable video must not stop the whole job.
# ==============================================================================

build_common_args() {

    COMMON_ARGS=(
        --continue
        --part
        --no-overwrites
        --ignore-errors
        --ignore-no-formats-error
        --retries 3
        --fragment-retries 3
        --extractor-retries 3
        --socket-timeout 30
    )
}

# ==============================================================================
# HISTORY
# ==============================================================================

add_history() {

    local type="$1"
    local url="$2"
    local status="$3"

    mkdir -p "$CONFIG_DIR"

    printf '%s | %s | %s | %s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" \
        "$type" \
        "$status" \
        "$url" >> "$HISTORY_FILE"
}

show_history() {

    clear

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}$T_HISTORY${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo

    if [ ! -f "$HISTORY_FILE" ]; then

        echo "No downloads yet."

    else

        tail -n 100 "$HISTORY_FILE"

    fi

    echo
    pause_screen
}

clear_history() {

    rm -f "$HISTORY_FILE"

    echo -e "${GREEN}[✓] History cleared.${NC}"

    sleep 1
}

# ==============================================================================
# FORMAT LIST
# ==============================================================================

show_formats() {

    local url="$1"

    build_cookie_args
    build_js_args
    build_extractor_args

    clear

    echo -e "${CYAN}$T_FETCH${NC}"
    echo

    yt-dlp -F \
        "${JS_ARGS[@]}" \
        "${EXTRACTOR_ARGS[@]}" \
        "${COOKIE_ARGS[@]}" \
        "$url"

    echo
    echo -e "${BLUE}---------------------------------------------------${NC}"
}

# ==============================================================================
# QUALITY MENU
# ==============================================================================

quality_menu() {

    clear

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}$T_FORMAT${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo
    echo "1) Best"
    echo "2) 2160p / 4K"
    echo "3) 1440p / 2K"
    echo "4) 1080p"
    echo "5) 720p"
    echo "6) 480p"
    echo "7) 360p"
    echo "8) Custom format ID"
    echo

    read -r -p "👉 " QUALITY_CHOICE

    case "$QUALITY_CHOICE" in

        1)

            FINAL_FORMAT="bv*+ba/b"
            QUALITY_NAME="Best"

            ;;

        2)

            FINAL_FORMAT="bv*[height<=2160]+ba/b[height<=2160]"
            QUALITY_NAME="2160p"

            ;;

        3)

            FINAL_FORMAT="bv*[height<=1440]+ba/b[height<=1440]"
            QUALITY_NAME="1440p"

            ;;

        4)

            FINAL_FORMAT="bv*[height<=1080]+ba/b[height<=1080]"
            QUALITY_NAME="1080p"

            ;;

        5)

            FINAL_FORMAT="bv*[height<=720]+ba/b[height<=720]"
            QUALITY_NAME="720p"

            ;;

        6)

            FINAL_FORMAT="bv*[height<=480]+ba/b[height<=480]"
            QUALITY_NAME="480p"

            ;;

        7)

            FINAL_FORMAT="bv*[height<=360]+ba/b[height<=360]"
            QUALITY_NAME="360p"

            ;;

        8)

            read -r -p "Format ID: " USER_FORMAT

            if [ -z "$USER_FORMAT" ]; then

                FINAL_FORMAT="bv*+ba/b"
                QUALITY_NAME="Best"

            else

                FINAL_FORMAT="$USER_FORMAT+ba/$USER_FORMAT"
                QUALITY_NAME="Custom: $USER_FORMAT"

            fi

            ;;

        *)

            FINAL_FORMAT="bv*+ba/b"
            QUALITY_NAME="Best"

            ;;

    esac
}

# ==============================================================================
# PLAYLIST OUTPUT TEMPLATE
# ==============================================================================

get_output_template() {

    local url="$1"
    local type="$2"

    case "$type" in

        video)

            if [[ "$url" == *"list="* ]] ||
               [[ "$url" == *"/playlist"* ]] ||
               [[ "$url" == *"/channel/"* ]] ||
               [[ "$url" == *"/@"* ]]; then

                OUTPUT_TEMPLATE="$TARGET_DIR/%(playlist_index)s - %(title)s.%(ext)s"

            else

                OUTPUT_TEMPLATE="$TARGET_DIR/%(title)s.%(ext)s"

            fi

            ;;

        audio)

            if [[ "$url" == *"list="* ]] ||
               [[ "$url" == *"/playlist"* ]] ||
               [[ "$url" == *"/channel/"* ]] ||
               [[ "$url" == *"/@"* ]]; then

                OUTPUT_TEMPLATE="$TARGET_DIR/%(playlist_index)s - %(title)s.%(ext)s"

            else

                OUTPUT_TEMPLATE="$TARGET_DIR/%(title)s.%(ext)s"

            fi

            ;;

        txt)

            OUTPUT_TEMPLATE="$TARGET_DIR/raw_sub"

            ;;

    esac
}

# ==============================================================================
# VIDEO DOWNLOAD
# ==============================================================================

download_video() {

    local url="$1"

    if ! require_download_engine; then
        return 1
    fi

    show_formats "$url"

    quality_menu

    select_storage

    create_target_dir "video" || return 1

    get_output_template "$url" "video"

    build_cookie_args
    build_aria2_args
    build_js_args
    build_extractor_args
    build_common_args

    clear

    echo -e "${GREEN}===================================================${NC}"
    echo -e "${GREEN}$T_DOWNLOAD${NC}"
    echo -e "${GREEN}===================================================${NC}"
    echo
    echo -e "${CYAN}Engine      : yt-dlp + aria2c${NC}"
    echo -e "${CYAN}JS runtime  : ${JS_RUNTIME:-none}${NC}"
    echo -e "${CYAN}Quality     : $QUALITY_NAME${NC}"
    echo -e "${CYAN}Connections : $ARIA2_CONNECTIONS${NC}"
    echo -e "${CYAN}Split       : $ARIA2_SPLIT${NC}"
    echo -e "${CYAN}Piece       : $ARIA2_MIN_SPLIT${NC}"
    echo -e "${CYAN}Location    : $TARGET_DIR${NC}"
    echo
    echo -e "${BLUE}===================================================${NC}"

    yt-dlp \
        -f "$FINAL_FORMAT" \
        -o "$OUTPUT_TEMPLATE" \
        --yes-playlist \
        "${COMMON_ARGS[@]}" \
        "${JS_ARGS[@]}" \
        "${EXTRACTOR_ARGS[@]}" \
        "${ARIA2_ARGS[@]}" \
        "${COOKIE_ARGS[@]}" \
        "$url"

    local status=$?

    if [ $status -eq 0 ]; then

        echo
        echo -e "${GREEN}[✓] $T_SUCCESS${NC}"

        add_history "VIDEO" "$url" "SUCCESS"

        return 0

    fi

    # --------------------------------------------------------------------------
    # FALLBACK
    #
    # Still aria2c.
    # We NEVER fall back to yt-dlp internal downloader.
    # --------------------------------------------------------------------------

    echo
    echo -e "${YELLOW}[!] Selected format failed.${NC}"
    echo -e "${YELLOW}[+] Trying automatic aria2c fallback...${NC}"
    echo

    yt-dlp \
        -f "bv*+ba/b" \
        -o "$OUTPUT_TEMPLATE" \
        --yes-playlist \
        "${COMMON_ARGS[@]}" \
        "${JS_ARGS[@]}" \
        "${EXTRACTOR_ARGS[@]}" \
        "${ARIA2_ARGS[@]}" \
        "${COOKIE_ARGS[@]}" \
        "$url"

    status=$?

    if [ $status -eq 0 ]; then

        echo
        echo -e "${GREEN}[✓] $T_SUCCESS${NC}"

        add_history "VIDEO" "$url" "SUCCESS_FALLBACK"

        return 0

    fi

    echo
    echo -e "${RED}[✗] $T_FAILED${NC}"

    add_history "VIDEO" "$url" "FAILED"

    return 1
}

# ==============================================================================
# AUDIO DOWNLOAD
# ==============================================================================

audio_download() {

    local url="$1"

    if ! require_download_engine; then
        return 1
    fi

    show_formats "$url"

    clear

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}$T_AUDIO_FORMAT${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo
    echo "1) MP3"
    echo "2) M4A"
    echo "3) OPUS"
    echo "4) FLAC"
    echo "5) WAV"
    echo "6) Custom format ID"
    echo

    read -r -p "👉 " AUDIO_CHOICE

    AUDIO_MODE="convert"

    case "$AUDIO_CHOICE" in

        1)
            AUDIO_FORMAT="mp3"
            ;;

        2)
            AUDIO_FORMAT="m4a"
            ;;

        3)
            AUDIO_FORMAT="opus"
            ;;

        4)
            AUDIO_FORMAT="flac"
            ;;

        5)
            AUDIO_FORMAT="wav"
            ;;

        6)

            AUDIO_MODE="custom"

            read -r -p "Format ID: " USER_FORMAT

            ;;

        *)

            AUDIO_FORMAT="mp3"

            ;;

    esac

    select_storage

    create_target_dir "audio" || return 1

    get_output_template "$url" "audio"

    build_cookie_args
    build_aria2_args
    build_js_args
    build_extractor_args
    build_common_args

    clear

    echo -e "${GREEN}===================================================${NC}"
    echo -e "${GREEN}$T_DOWNLOAD${NC}"
    echo -e "${GREEN}===================================================${NC}"
    echo
    echo -e "${CYAN}Engine     : yt-dlp + aria2c${NC}"
    echo -e "${CYAN}JS runtime : ${JS_RUNTIME:-none}${NC}"
    echo -e "${CYAN}Format     : ${AUDIO_FORMAT}${NC}"
    echo -e "${CYAN}Location   : ${TARGET_DIR}${NC}"
    echo
    echo -e "${BLUE}===================================================${NC}"

    if [ "$AUDIO_MODE" = "custom" ]; then

        yt-dlp \
            -f "$USER_FORMAT" \
            -o "$OUTPUT_TEMPLATE" \
            --yes-playlist \
            "${COMMON_ARGS[@]}" \
            "${JS_ARGS[@]}" \
            "${EXTRACTOR_ARGS[@]}" \
            "${ARIA2_ARGS[@]}" \
            "${COOKIE_ARGS[@]}" \
            "$url"

    else

        yt-dlp \
            -f "ba/b" \
            -x \
            --audio-format "$AUDIO_FORMAT" \
            --audio-quality "$AUDIO_QUALITY" \
            -o "$OUTPUT_TEMPLATE" \
            --yes-playlist \
            "${COMMON_ARGS[@]}" \
            "${JS_ARGS[@]}" \
            "${EXTRACTOR_ARGS[@]}" \
            "${ARIA2_ARGS[@]}" \
            "${COOKIE_ARGS[@]}" \
            "$url"

    fi

    local status=$?

    if [ $status -eq 0 ]; then

        echo
        echo -e "${GREEN}[✓] $T_SUCCESS${NC}"

        add_history "AUDIO" "$url" "SUCCESS"

        return 0

    fi

    echo
    echo -e "${RED}[✗] $T_FAILED${NC}"

    add_history "AUDIO" "$url" "FAILED"

    return 1
}

# ==============================================================================
# SUBTITLE CLEANING
# ==============================================================================

clean_subtitle() {

    local raw="$1"
    local output="$2"

    if [ ! -f "$raw" ]; then
        return 1
    fi

    local temp="${output}.tmp"

    sed -E \
        -e '/^WEBVTT/d' \
        -e '/^Kind:/d' \
        -e '/^Language:/d' \
        -e '/^[0-9]+$/d' \
        -e '/^[0-9]{2}:[0-9]{2}:[0-9]{2}/d' \
        -e '/^[0-9]{2}:[0-9]{2}\.[0-9]{3}/d' \
        -e 's/<[^>]*>//g' \
        -e 's/\{[^}]*\}//g' \
        -e 's/&amp;/\&/g' \
        -e 's/&lt;/</g' \
        -e 's/&gt;/>/g' \
        -e 's/^[[:space:]]*//' \
        -e '/^$/d' \
        "$raw" > "$temp"

    tr '\n' ' ' < "$temp" |
        sed -E \
            -e 's/[[:space:]]+/ /g' \
            -e 's/\. /\.\n/g' \
            -e 's/\? /?\n/g' \
            -e 's/! /!\n/g' \
            > "$output"

    rm -f "$temp"

    return 0
}

# ==============================================================================
# SUBTITLE DOWNLOAD
# ==============================================================================

subtitle_download() {

    local url="$1"

    if ! require_download_engine; then
        return 1
    fi

    build_cookie_args
    build_js_args
    build_extractor_args

    clear

    echo -e "${CYAN}$T_FETCH${NC}"
    echo

    yt-dlp --list-subs \
        --ignore-no-formats-error \
        "${JS_ARGS[@]}" \
        "${EXTRACTOR_ARGS[@]}" \
        "${COOKIE_ARGS[@]}" \
        "$url"

    echo
    echo -e "${BLUE}---------------------------------------------------${NC}"

    read -r -p "$T_SUB_LANG [default: $DEFAULT_SUB_LANG]: " SUB_LANG

    [ -z "$SUB_LANG" ] && SUB_LANG="$DEFAULT_SUB_LANG"

    select_storage

    create_target_dir "txt" || return 1

    get_output_template "$url" "txt"

    build_aria2_args

    clear

    echo -e "${GREEN}===================================================${NC}"
    echo -e "${GREEN}$T_DOWNLOAD${NC}"
    echo -e "${GREEN}===================================================${NC}"
    echo
    echo -e "${CYAN}Engine : yt-dlp + aria2c${NC}"
    echo -e "${CYAN}Lang   : $SUB_LANG${NC}"
    echo -e "${CYAN}Path   : $TARGET_DIR${NC}"
    echo
    echo -e "${BLUE}===================================================${NC}"

    yt-dlp \
        --skip-download \
        --write-sub \
        --sub-langs "$SUB_LANG" \
        --convert-subs vtt \
        -o "$OUTPUT_TEMPLATE" \
        --continue \
        --ignore-no-formats-error \
        --retries 3 \
        --extractor-retries 3 \
        --socket-timeout 30 \
        "${JS_ARGS[@]}" \
        "${EXTRACTOR_ARGS[@]}" \
        "${ARIA2_ARGS[@]}" \
        "${COOKIE_ARGS[@]}" \
        "$url"

    local status=$?

    # --------------------------------------------------------------------------
    # AUTO SUBTITLE FALLBACK
    # --------------------------------------------------------------------------

    if [ $status -ne 0 ]; then

        echo
        echo -e "${YELLOW}[!] Normal subtitles unavailable.${NC}"
        echo -e "${YELLOW}[+] Trying automatic subtitles...${NC}"

        yt-dlp \
            --skip-download \
            --write-auto-subs \
            --sub-langs "$SUB_LANG" \
            --convert-subs vtt \
            -o "$OUTPUT_TEMPLATE" \
            --continue \
            --ignore-no-formats-error \
            --retries 3 \
            --extractor-retries 3 \
            --socket-timeout 30 \
            "${JS_ARGS[@]}" \
            "${EXTRACTOR_ARGS[@]}" \
            "${ARIA2_ARGS[@]}" \
            "${COOKIE_ARGS[@]}" \
            "$url"

        status=$?

    fi

    RAW_FILE=$(find "$TARGET_DIR" -maxdepth 1 -type f \
        \( -name "raw_sub*.vtt" -o -name "raw_sub*.srt" \) \
        2>/dev/null | head -n 1)

    if [ -n "$RAW_FILE" ] && [ -f "$RAW_FILE" ]; then

        FINAL_TXT="$TARGET_DIR/cleaned_subtitles.txt"

        echo
        echo -e "${YELLOW}[+] Cleaning subtitle text...${NC}"

        clean_subtitle "$RAW_FILE" "$FINAL_TXT"

        rm -f "$RAW_FILE"

        if [ -f "$FINAL_TXT" ]; then
            echo -e "${GREEN}[✓] Cleaned subtitle:${NC}"
            echo "$FINAL_TXT"
        fi

    fi

    if [ $status -eq 0 ]; then

        echo
        echo -e "${GREEN}[✓] $T_SUCCESS${NC}"

        add_history "SUBTITLE" "$url" "SUCCESS"

        return 0

    fi

    echo
    echo -e "${RED}[✗] $T_FAILED${NC}"

    add_history "SUBTITLE" "$url" "FAILED"

    return 1
}

# ==============================================================================
# BATCH DOWNLOAD
# ==============================================================================

batch_download() {

    clear

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}$T_BATCH${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo
    echo "Enter URLs one by one."
    echo "Press ENTER on an empty line to start."
    echo

    BATCH_FILE="$CONFIG_DIR/batch_urls.txt"

    : > "$BATCH_FILE"

    while true; do

        read -r -p "URL: " BATCH_URL

        if [ -z "$BATCH_URL" ]; then
            break
        fi

        printf '%s\n' "$BATCH_URL" >> "$BATCH_FILE"

    done

    if [ ! -s "$BATCH_FILE" ]; then

        echo -e "${YELLOW}[!] No URLs entered.${NC}"

        sleep 2

        return

    fi

    clear

    echo -e "${GREEN}URLs in batch:${NC}"
    wc -l < "$BATCH_FILE"
    echo

    echo "1) Video"
    echo "2) Audio"
    echo "3) Subtitles"
    echo

    read -r -p "👉 " BATCH_TYPE

    while IFS= read -r URL || [ -n "$URL" ]; do

        [ -z "$URL" ] && continue

        case "$BATCH_TYPE" in

            1)
                download_video "$URL" < /dev/tty
                ;;

            2)
                audio_download "$URL" < /dev/tty
                ;;

            3)
                subtitle_download "$URL" < /dev/tty
                ;;

            *)
                echo -e "${RED}[!] Invalid batch type.${NC}"
                break
                ;;

        esac

    done < "$BATCH_FILE"

    rm -f "$BATCH_FILE"

    echo
    echo -e "${GREEN}[✓] Batch operation finished.${NC}"

    pause_screen
}

# ==============================================================================
# SETTINGS
# ==============================================================================

settings_menu() {

    while true; do

        clear

        echo -e "${BLUE}===================================================${NC}"
        echo -e "${GREEN}$T_SETTINGS${NC}"
        echo -e "${BLUE}===================================================${NC}"
        echo
        echo "1) aria2 connections     : $ARIA2_CONNECTIONS"
        echo "2) aria2 split           : $ARIA2_SPLIT"
        echo "3) aria2 piece size      : $ARIA2_MIN_SPLIT"
        echo "4) Speed limit           : $SPEED_LIMIT"
        echo "5) Default subtitle lang : $DEFAULT_SUB_LANG"
        echo "6) Audio format          : $AUDIO_FORMAT"
        echo "7) Audio quality         : $AUDIO_QUALITY"
        echo "8) Cookies               : $USE_COOKIES"
        echo "9) Cookies file          : $COOKIES_FILE"
        echo "10) Output root          : ${OUTPUT_ROOT:-automatic}"
        echo "11) Remote EJS (GitHub)  : $REMOTE_EJS"
        echo "12) YouTube client       : ${PLAYER_CLIENT:-auto}"
        echo "13) Save"
        echo "14) Reset"
        echo "0) $T_BACK"
        echo

        read -r -p "👉 " SET_CHOICE

        case "$SET_CHOICE" in

            1)

                read -r -p "Connections [16]: " value

                if [[ "$value" =~ ^[0-9]+$ ]] &&
                   [ "$value" -gt 0 ]; then

                    ARIA2_CONNECTIONS="$value"

                fi

                ;;

            2)

                read -r -p "Split [16]: " value

                if [[ "$value" =~ ^[0-9]+$ ]] &&
                   [ "$value" -gt 0 ]; then

                    ARIA2_SPLIT="$value"

                fi

                ;;

            3)

                read -r -p "Piece size [1M]: " value

                [ -n "$value" ] &&
                    ARIA2_MIN_SPLIT="$value"

                ;;

            4)

                echo
                echo "Examples:"
                echo "  0   = unlimited"
                echo "  500K"
                echo "  2M"
                echo "  10M"
                echo

                read -r -p "Speed limit: " value

                [ -n "$value" ] &&
                    SPEED_LIMIT="$value"

                ;;

            5)

                read -r -p "Subtitle language [en]: " value

                [ -n "$value" ] &&
                    DEFAULT_SUB_LANG="$value"

                ;;

            6)

                echo "mp3 / m4a / opus / flac / wav"

                read -r -p "Audio format: " value

                [ -n "$value" ] &&
                    AUDIO_FORMAT="$value"

                ;;

            7)

                read -r -p "Audio quality [192K]: " value

                [ -n "$value" ] &&
                    AUDIO_QUALITY="$value"

                ;;

            8)

                read -r -p "Use cookies? (yes/no): " value

                value=$(printf '%s' "$value" |
                    tr '[:upper:]' '[:lower:]')

                case "$value" in

                    yes|no)
                        USE_COOKIES="$value"
                        ;;

                esac

                ;;

            9)

                echo
                echo "Cookies file:"
                echo "$COOKIES_FILE"
                echo
                echo "Place cookies.txt at this location."
                pause_screen

                ;;

            10)

                read -r -p "Output root (empty = automatic): " value

                OUTPUT_ROOT="$value"

                ;;

            11)

                echo
                echo "Lets yt-dlp download its YouTube challenge solver"
                echo "(yt-dlp-ejs) from GitHub. Only needed if yt-dlp was"
                echo "installed without it. Leave 'no' if YouTube works."
                echo

                read -r -p "Enable remote EJS? (yes/no): " value

                value=$(printf '%s' "$value" |
                    tr '[:upper:]' '[:lower:]')

                case "$value" in

                    yes|no)
                        REMOTE_EJS="$value"
                        ;;

                esac

                ;;

            12)

                echo
                echo "Leave empty for automatic (recommended)."
                echo "Examples: tv / web_safari / android_vr"
                echo

                read -r -p "YouTube player client: " value

                PLAYER_CLIENT="$value"

                ;;

            13)

                save_config

                echo -e "${GREEN}[✓] Settings saved.${NC}"

                sleep 1

                ;;

            14)

                ARIA2_CONNECTIONS="16"
                ARIA2_SPLIT="16"
                ARIA2_MIN_SPLIT="1M"
                SPEED_LIMIT="0"
                DEFAULT_SUB_LANG="en"
                AUDIO_FORMAT="mp3"
                AUDIO_QUALITY="192K"
                USE_COOKIES="no"
                OUTPUT_ROOT=""
                REMOTE_EJS="no"
                PLAYER_CLIENT=""

                save_config

                echo -e "${GREEN}[✓] Settings reset.${NC}"

                sleep 1

                ;;

            0)

                save_config

                break

                ;;

        esac

    done
}

# ==============================================================================
# TARGETED UPDATE MENU
# ==============================================================================

update_menu() {

    clear

    detect_platform
    detect_js_runtime

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}$T_UPDATE${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo
    echo -e "${CYAN}Platform        : $PLATFORM${NC}"
    echo -e "${CYAN}Package manager : ${PACKAGE_MANAGER:-unknown}${NC}"
    echo
    echo -e "${YELLOW}IMPORTANT:${NC}"
    echo "Only yt-dlp, aria2, ffmpeg and a JS runtime are considered."
    echo "No full system upgrade will be performed."
    echo
    echo "1) Check versions"
    echo "2) Update yt-dlp only (stable / nightly)"
    echo "3) Update aria2 only"
    echo "4) Update ffmpeg only"
    echo "5) Install / update JavaScript runtime only"
    echo "6) Update all four components only"
    echo "0) $T_BACK"
    echo

    read -r -p "👉 " UPDATE_CHOICE

    case "$UPDATE_CHOICE" in

        1)

            echo
            echo "yt-dlp : $(get_version yt-dlp)"
            echo "aria2c : $(get_version aria2c)"
            echo "ffmpeg : $(get_version ffmpeg)"
            echo "js     : $(get_version js)"

            pause_screen

            ;;

        2)

            update_ytdlp

            pause_screen

            ;;

        3)

            if command_exists aria2c; then
                update_targeted_package "aria2"
            else
                install_targeted_package "aria2"
            fi

            pause_screen

            ;;

        4)

            if command_exists ffmpeg; then
                update_targeted_package "ffmpeg"
            else
                install_targeted_package "ffmpeg"
            fi

            pause_screen

            ;;

        5)

            update_js_runtime

            pause_screen

            ;;

        6)

            echo
            echo -e "${GREEN}[1/4] yt-dlp${NC}"

            update_ytdlp

            echo
            echo -e "${GREEN}[2/4] aria2${NC}"

            if command_exists aria2c; then
                update_targeted_package "aria2"
            else
                install_targeted_package "aria2"
            fi

            echo
            echo -e "${GREEN}[3/4] ffmpeg${NC}"

            if command_exists ffmpeg; then
                update_targeted_package "ffmpeg"
            else
                install_targeted_package "ffmpeg"
            fi

            echo
            echo -e "${GREEN}[4/4] JavaScript runtime${NC}"

            update_js_runtime

            echo
            echo -e "${GREEN}[✓] Targeted update completed.${NC}"

            pause_screen

            ;;

        0)

            return

            ;;

    esac
}

# ==============================================================================
# ABOUT
# ==============================================================================

about_screen() {

    clear

    detect_js_runtime

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}                 yt-dlpm v${VERSION}${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo
    echo "Universal Interactive Multi-Language Media Downloader"
    echo
    echo "Download architecture:"
    echo
    echo "  yt-dlp  (+ JS runtime for YouTube challenges)"
    echo "      │"
    echo "      ├── YouTube / media extraction"
    echo "      │"
    echo "      ▼"
    echo "    aria2c"
    echo "      │"
    echo "      ├── HTTP/HTTPS downloading"
    echo "      │"
    echo "      ▼"
    echo "    FILE"
    echo
    echo "Post-processing:"
    echo
    echo "  ffmpeg"
    echo "      ├── video/audio merge"
    echo "      └── audio conversion"
    echo
    echo "Version    : $VERSION"
    echo "Platform   : $PLATFORM"
    echo "JS runtime : ${JS_RUNTIME:-none}"
    echo
    echo -e "${YELLOW}No full system upgrade is performed.${NC}"
    echo -e "${YELLOW}Only required components are managed.${NC}"
    echo

    pause_screen
}

# ==============================================================================
# SINGLE DOWNLOAD MENU
# ==============================================================================

single_download_menu() {

    local type="$1"

    while true; do

        clear

        echo -e "${BLUE}===================================================${NC}"
        echo -e "${GREEN}$T_URL${NC}"
        echo -e "${BLUE}===================================================${NC}"
        echo

        read -r -p "🔗 " USER_URL

        if [ -z "$USER_URL" ]; then

            echo -e "${RED}$T_EMPTY${NC}"

            sleep 1.5

            continue

        fi

        break

    done

    case "$type" in

        video)
            download_video "$USER_URL"
            ;;

        audio)
            audio_download "$USER_URL"
            ;;

        subtitle)
            subtitle_download "$USER_URL"
            ;;

    esac

    echo
    pause_screen
}

# ==============================================================================
# STARTUP
# ==============================================================================

dependency_status

# ==============================================================================
# MAIN MENU
# ==============================================================================

while true; do

    clear

    echo -e "${BLUE}===================================================${NC}"
    echo -e "${GREEN}              yt-dlpm v${VERSION}${NC}"
    echo -e "${CYAN}                 $T_MAIN [$UI_LANG]${NC}"
    echo -e "${BLUE}===================================================${NC}"
    echo
    echo -e "  ${YELLOW}1)${NC} $T_VIDEO"
    echo -e "  ${YELLOW}2)${NC} $T_AUDIO"
    echo -e "  ${YELLOW}3)${NC} $T_SUB"
    echo -e "  ${YELLOW}4)${NC} $T_BATCH"
    echo -e "  ${YELLOW}5)${NC} $T_HISTORY"
    echo -e "  ${YELLOW}6)${NC} $T_SETTINGS"
    echo -e "  ${YELLOW}7)${NC} $T_UPDATE"
    echo -e "  ${YELLOW}8)${NC} $T_ABOUT"
    echo -e "  ${YELLOW}0)${NC} $T_EXIT"
    echo
    echo -e "${BLUE}===================================================${NC}"
    echo

    read -r -p "👉 " MAIN_CHOICE

    case "$MAIN_CHOICE" in

        1)
            single_download_menu "video"
            ;;

        2)
            single_download_menu "audio"
            ;;

        3)
            single_download_menu "subtitle"
            ;;

        4)
            batch_download
            ;;

        5)
            show_history
            ;;

        6)
            settings_menu
            ;;

        7)
            update_menu
            ;;

        8)
            about_screen
            ;;

        0)

            clear

            echo -e "${GREEN}yt-dlpm v${VERSION} finished.${NC}"

            exit 0

            ;;

        *)

            echo -e "${RED}[!] Invalid selection.${NC}"

            sleep 1

            ;;

    esac

done
