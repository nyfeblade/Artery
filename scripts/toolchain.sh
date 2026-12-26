# Source from the repository root. Prefer the pin's local binary so a different
# system-wide default never has to be replaced to build this project.
pin=$(awk -F'"' '/^    toolchain: / {print $2}' package.blood)
if [[ -z "$pin" ]]; then echo "Missing Blood toolchain pin" >&2; exit 1; fi
export PATH="$PWD/.build/toolchains/$pin:$HOME/.blood/toolchains/v$pin:$PATH:$HOME/.blood/bin"
export BLOOD_TOOLCHAIN=local
if ! command -v blood >/dev/null || [[ "$(blood --version | awk '{print $2}')" != "$pin" ]]; then
    echo "Artery requires Blood $pin. Install with blood toolchain install $pin." >&2
    exit 1
fi
