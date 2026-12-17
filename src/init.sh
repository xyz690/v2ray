# 核心初始化入口（契约要求：必须保留本文件及 _load 函数）

_init_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

_load() {
	local _dir="${_src_dir:-$_init_dir}/"
	# shellcheck disable=SC1090
	. "${_dir}$1"
}

if [[ -z "${_V2RAY_INIT_LOADED:-}" ]]; then
	_V2RAY_INIT_LOADED=1
	# shellcheck source=paths.sh
	. "${_init_dir}/paths.sh"
	# shellcheck source=common.sh
	. "${_init_dir}/common.sh"
	# shellcheck source=transport.sh
	. "${_init_dir}/transport.sh"
	# shellcheck source=render.sh
	. "${_init_dir}/render.sh"
	# shellcheck source=backup.sh
	. "${_init_dir}/backup.sh"
	# shellcheck source=firewall.sh
	. "${_init_dir}/firewall.sh"
fi
