#!/usr/bin/env bash

update_dotfiles() {
    git -C ~/dotfiles restore .config/nvim/lazy-lock.json
    DIRTY=$(git -C ~/dotfiles status -s -uno | wc -l)
    git -C ~/dotfiles stash
    git -C ~/dotfiles checkout main
    git -C ~/dotfiles pull
    grep -q '^[+-]' < <(git -C ~/dotfiles submodule status) && git -C ~/dotfiles submodule update --init --recursive
    if (("$DIRTY" > 0)); then
        git -C ~/dotfiles stash pop
    fi
    stow -d ~/dotfiles --no-folding -R .
}

update_yay() {
    sudo -v || exit 1 # Set sudo
    PATH="/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin" yay --noconfirm
}

update_conda() {
    mamba update --all -n base -y
}

update_pixi() {
    pixi self-update --no-release-note
    pixi global sync
    pixi global update
    pixi completion --shell zsh >~/.local/bin/_pixi
}

update_brew() {
    brew update
    brew upgrade
    brew upgrade --cask
    brew cleanup
}

run() {
    LOGNAME="$HOME/.cache/pop/${DATE}_${FUNCTION}.log"
    (set -euxo pipefail && $FUNCTION) &>"$LOGNAME"
    if (($? > 0)); then
        echo !!! Failed $COUNT/"$TOTAL" "${FUNCTION//_/ }" !!!
    else
        echo Finished $COUNT/"$TOTAL" "${FUNCTION//_/ }"
    fi
    echo -ne "\r" # Clean new line
}

main() {
    sudo -v || exit 1 # Set sudo
    FUNCTIONS=(update_dotfiles update_conda update_pixi)
    case "$(uname)" in
    Linux) FUNCTIONS+=(update_yay) ;;
    Darwin) FUNCTIONS+=(update_brew) ;;
    esac

    TOTAL=${#FUNCTIONS[@]}
    COUNT=1
    DATE=$(date +%Y%m%d_%H%M%S)

    SECONDS=0
    for FUNCTION in "${FUNCTIONS[@]}"; do
        run &
        COUNT=$((COUNT + 1))
    done
    wait
    echo -e "\nUpdate time: $((("$SECONDS" / 60) % 60)) min and $(("$SECONDS" % 60)) sec"
}

mkdir -p ~/.cache/pop
if [[ -z $1 ]]; then
    main
else
    "update_$1"
fi

if [ -f /var/run/reboot-required ]; then
    echo 'reboot required'
fi
