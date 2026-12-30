#!/bin/bash
# Input 1 = config file name
#   - Any of the given repository config files (e.g., bashrc)

# It will NOT overwrite any existing files

# Explicit check because `cp -n` warns on GNU and `--update=none` fails on macOS
copy_new() {
    if [[ -e ${2} || -L ${2} ]]; then
        echo "Skipped: ${2} already exists"
    else
        cp -v "${1}" "${2}"
    fi
}

if [[ ${1} = "README.md" || ${1} = "copyCONFIG.sh" ]]; then
    echo "Nothing to do with ${1}"
elif [[ ${1} = "ssh-slash-config" ]]; then
    copy_new "./${1}" "$HOME/.ssh/config"
elif [[ ${1} = "air.toml" ]]; then
    copy_new "./${1}" "$HOME/${1}"
elif [[ ${1} = "buildr.sh" ]]; then
    mkdir -p $HOME/src/svn
    ln -vs $HOME/github/config/buildr/${1} $HOME/src/svn/${1}
else
    copy_new "./${1}" "$HOME/.${1}"
fi
