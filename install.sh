#! /bin/bash
set -e

buildDir="/tmp/archupdate"


mainFunction () {
	installBuildTools
	enterArchupdateBuildDir
	downloadArchupdatePackageComponents
	makePackage
	updatePackagesHere
}


downloadArchupdatePackageComponents () {
	local url="https://raw.githubusercontent.com/Imdabossou/ArchUpdate/main/package"

	curl --silent --fail "${url}/PKGBUILD" > PKGBUILD
	curl --silent --fail "${url}/recipes.sh" > recipes.sh
}


enterArchupdateBuildDir () {
	so sudo rm --recursive --force "${buildDir}"
	so mkdir --parents "${buildDir}"
	cd "${buildDir}"
	trap 'removeBuildDir' EXIT
}


installBuildTools () {
	echo "Installing git and base-devel if needed..."
	so sudo pacman --sync --needed --noconfirm git base-devel
}


makePackage () {
	export PACKAGER="${USER} <@${HOSTNAME}>"
	so makepkg --syncdeps --needed --rmdeps --force --noconfirm
}


refreshDatabases () {
	so sudo pacman --sync --refresh
	so sudo pacman --files --refresh
}


removeBuildDir () {
	cd /
	sudo rm --recursive --force "${buildDir}"
}


so () {
	local commands="${*}"

	if [[ "${verbose}" -eq 1 ]]; then
		if ! ${commands}; then
			exit "${?}"
		fi
	elif ! error="$(eval "${commands}" 2>&1 >"/dev/null")" ; then
		if [ "${error}" == "" ] ; then
			error="Command failed: ${commands}"
		fi

		echo "${FUNCNAME[1]}: ${error}" >&2
		exit 1
	fi
}


updatePackagesHere () {
	so sudo pacman --upgrade --noconfirm ./*.pkg.*
	refreshDatabases
}


if [[ "${EUID}" -eq 0 ]]; then
	echo "Run this as your normal user, not as root: makepkg refuses to build as root." >&2
	exit 1
fi

sudo -v
mainFunction
