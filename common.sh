#!/bin/bash

function detect_os() {
	# Adapted from https://unix.stackexchange.com/questions/6345/how-can-i-get-distribution-name-and-version-number-in-a-simple-shell-script
	if [ -f /etc/os-release ]; then
		# freedesktop.org and systemd
		# shellcheck disable=SC1091
		. /etc/os-release
		echo "$NAME"
	else
		# Fall back to uname, e.g. "Darwin" on OSX, "Linux <version>"
		uname -s
	fi

}

function install_package() {
	if [ $# -lt 1 ]; then
		echo >&2 "usage: install_package <package> [--<os>=<package>]..."
		exit 1
	fi

	local pkg="$1" arg key value OS OS_KEY
	shift

	OS=$(detect_os)
	case "$OS" in
		Ubuntu)  OS_KEY=ubuntu ;;
		Fedora*) OS_KEY=fedora ;;
		"CachyOS Linux") OS_KEY=cachy ;;
		Darwin)  OS_KEY=mac ;;
		*)
			echo >&2 "Cannot detect install command, aborting."
			exit 1
			;;
	esac

	for arg in "$@"; do
		case "$arg" in
			--ubuntu=*) key=ubuntu ;;
			--fedora=*) key=fedora ;;
			--cachy=*)  key=cachy ;;
			--mac=*)    key=mac ;;
			--ubuntu|--fedora|--cachy|--mac)
				echo >&2 "install_package: missing package name for '$arg'"
				exit 1
				;;
			--*)
				echo >&2 "install_package: unknown option '$arg', expected --<os>=<package>"
				exit 1
				;;
			*)
				echo >&2 "install_package: unexpected argument '$arg', expected a single package name"
				exit 1
				;;
		esac
		value="${arg#*=}"
		if [ -z "$value" ]; then
			echo >&2 "install_package: empty package name in '$arg'"
			exit 1
		fi
		if [ "$key" = "$OS_KEY" ]; then
			pkg="$value"
		fi
	done

	case "$OS_KEY" in
		ubuntu) sudo apt-get install -y "$pkg" ;;
		fedora) sudo dnf install -y "$pkg" ;;
		cachy)  sudo pacman -Syu --noconfirm "$pkg" ;;
		mac)    brew install "$pkg" ;;
	esac
}

function safe_symlink() {
	if [ -f "$2" ] && ! cmp --silent -- "$1" "$2"; then
		echo "Files $1 and $2 differ, saving a backup to $2.bak"
		cp "$2"{,.bak}
	fi
	ln -sf "$1" "$2"
}

function safe_clone() {
	if [ -d "$2" ]; then
		pushd .
		cd "$2" || return
		git pull
		popd || return
	else
		git clone "$1" "$2"
	fi
}
