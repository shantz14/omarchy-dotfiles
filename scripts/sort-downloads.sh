#!/usr/bin/bash
# Sort loose files in a directory (default ~/Downloads) into subfolders by extension.
# Usage: sort-downloads.sh [-n|--dry-run] [-r|--resumes-only] [dir]

dry_run=0
resumes_only=0
while [[ $1 == -* ]]; do
    case "$1" in
        -n|--dry-run)      dry_run=1 ;;
        -r|--resumes-only) resumes_only=1 ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
    shift
done

target="${1:-$HOME/Downloads}"
if [[ ! -d $target ]]; then
    echo "not a directory: $target" >&2
    exit 1
fi

category_for() {
    local name="${1,,}"

    # multi-part extensions first
    case "$name" in
        *.pkg.tar.zst|*.pkg.tar.xz) echo installers; return ;;
        *.appimage) echo installers; return ;;
    esac

    case "${name##*.}" in
        pdf|doc|docx|odt|rtf|txt|md|epub)            echo documents ;;
        xls|xlsx|ods|csv)                            echo spreadsheets ;;
        ppt|pptx|odp|key)                            echo presentations ;;
        jpg|jpeg|png|gif|webp|svg|bmp|heic|ico)      echo images ;;
        mp4|mkv|mov|webm|avi)                        echo videos ;;
        mp3|flac|wav|ogg|m4a)                        echo audio ;;
        zip|tar|gz|tgz|xz|bz2|zst|7z|rar)            echo archives ;;
        exe|msi|deb|rpm|dmg)                         echo installers ;;
        iso|img)                                     echo diskImages ;;
        tla|py|sh|rs|js|ts|json|yaml|yml|toml|c|cpp|h) echo code ;;
        *)                                           echo misc ;;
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
    # resumes: IsaacSchwarz_<Company>.pdf -> documents/resumes/<Company>/IsaacSchwarz.pdf
    # no age check: chromium only renames to the final name once the download is done;
    # firefox/zen leaves an empty placeholder next to name.part, so wait for that to go
    if [[ $name =~ ^IsaacSchwarz_([A-Za-z0-9.\&-]+)\ ?(\([0-9]+\))?\.pdf$ \
          && ${BASH_REMATCH[1]} != CoverLetter* ]]; then
        [[ -s $file && ! -e $file.part && ! -e $file.crdownload ]] || continue
        category="documents/resumes/${BASH_REMATCH[1]}"
        dest=$(unique_dest "$target/$category" "IsaacSchwarz.pdf")
    else
        (( resumes_only )) && continue
        # skip files touched in the last minute (may still be writing)
        (( now - $(stat -c %Y "$file") < 60 )) && continue
        category=$(category_for "$name")
        dest=$(unique_dest "$target/$category" "$name")
    fi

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
