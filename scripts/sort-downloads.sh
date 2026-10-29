#!/usr/bin/bash
# Sort loose files in a directory (default ~/Downloads) into subfolders by extension.
# Usage: sort-downloads.sh [-n|--dry-run] [dir]

dry_run=0
if [[ $1 == "-n" || $1 == "--dry-run" ]]; then
    dry_run=1
    shift
fi

target="${1:-$HOME/Downloads}"
if [[ ! -d $target ]]; then
    echo "not a directory: $target" >&2
    exit 1
fi

category_for() {
    local name="${1,,}"

    # multi-part extensions first
    case "$name" in
        *.pkg.tar.zst|*.pkg.tar.xz) echo Installers; return ;;
        *.appimage) echo Installers; return ;;
    esac

    case "${name##*.}" in
        pdf|doc|docx|odt|rtf|txt|md|epub)            echo Documents ;;
        xls|xlsx|ods|csv)                            echo Spreadsheets ;;
        ppt|pptx|odp|key)                            echo Presentations ;;
        jpg|jpeg|png|gif|webp|svg|bmp|heic|ico)      echo Images ;;
        mp4|mkv|mov|webm|avi)                        echo Videos ;;
        mp3|flac|wav|ogg|m4a)                        echo Audio ;;
        zip|tar|gz|tgz|xz|bz2|zst|7z|rar)            echo Archives ;;
        exe|msi|deb|rpm|dmg)                         echo Installers ;;
        iso|img)                                     echo DiskImages ;;
        tla|py|sh|rs|js|ts|json|yaml|yml|toml|c|cpp|h) echo Code ;;
        *)                                           echo Misc ;;
    esac
}

# pick a destination path that doesn't clobber an existing file: "name (1).ext"
unique_dest() {
    local dir="$1" name="$2"
    local dest="$dir/$name"
    [[ ! -e $dest ]] && { echo "$dest"; return; }

    local base="$name" ext=""
    if [[ $name == *.* && $name != .* ]]; then
        base="${name%.*}"
        ext=".${name##*.}"
    fi

    local i=1
    while [[ -e "$dir/$base ($i)$ext" ]]; do
        ((i++))
    done
    echo "$dir/$base ($i)$ext"
}

moved=0
now=$(date +%s)

for file in "$target"/*; do
    [[ -f $file ]] || continue
    name=$(basename "$file")

    # skip in-progress downloads
    case "${name,,}" in
        *.part|*.crdownload|*.tmp|*.download) continue ;;
    esac
    # skip files touched in the last minute (may still be writing)
    (( now - $(stat -c %Y "$file") < 60 )) && continue

    category=$(category_for "$name")
    dest=$(unique_dest "$target/$category" "$name")

    if (( dry_run )); then
        echo "[dry-run] $name -> $category/$(basename "$dest")"
    else
        mkdir -p "$target/$category"
        mv -n -- "$file" "$dest" && echo "$name -> $category/$(basename "$dest")"
    fi
    ((moved++))
done

if (( dry_run )); then
    echo "would move $moved file(s)"
else
    echo "moved $moved file(s)"
fi
