# 公共基础工具库（被 source 时无任何副作用，便于独立单元测试）

red='\e[91m'
green='\e[92m'
yellow='\e[93m'
magenta='\e[95m'
cyan='\e[96m'
none='\e[0m'

_red() { echo -e "${red}$*${none}"; }
_green() { echo -e "${green}$*${none}"; }
_yellow() { echo -e "${yellow}$*${none}"; }
_magenta() { echo -e "${magenta}$*${none}"; }
_cyan() { echo -e "${cyan}$*${none}"; }

# 保留历史快捷封装，确保外部或旧脚本调用兼容
_rm() {
	rm -rf "$@"
}
_cp() {
	cp -f "$@"
}
_sed() {
	sed -i "$@"
}
_mkdir() {
	mkdir -p "$@"
}

# 转义 sed 替换文本中的特殊字符（\、&、|），防止密码或 URL 含特殊符号时写坏配置
# 参数: $1 原始字符串
# 输出: 可安全用于 sed "s|...|...|g" 替换区的字符串
_sed_escape() {
	local s=$1
	s=${s//\\/\\\\}
	s=${s//&/\\&}
	s=${s//|/\\|}
	printf '%s' "$s"
}

# 校验端口号是否合法（1-65535 纯整数）
# 参数: $1 待校验字符串
# 返回: 0 合法 / 1 非法
is_valid_port() {
	local p=${1:-}
	[[ "$p" =~ ^[1-9][0-9]{0,4}$ ]] && ((p >= 1 && p <= 65535))
}

# 校验 alterId 是否合法（0-65535 纯整数）
is_valid_alter_id() {
	local n=${1:-}
	[[ "$n" =~ ^(0|[1-9][0-9]{0,4})$ ]] && ((n >= 0 && n <= 65535))
}

# 探测 CPU 架构，设置 v2ray_bit 与 caddy_arch
# 参数: $1 可选，架构名（默认 uname -m）；$2 若为 "all" 则兼容 32 位及 armv6/v7（供 v2ray.sh）
# 返回: 0 支持 / 1 不支持
detect_arch() {
	local arch=${1:-$(uname -m)}
	local mode=${2:-standard}
	v2ray_bit=""
	caddy_arch=""
	case "$arch" in
	'amd64' | x86_64)
		v2ray_bit="64"
		caddy_arch="amd64"
		;;
	*aarch64* | *armv8*)
		v2ray_bit="arm64-v8a"
		caddy_arch="arm64"
		;;
	i[36]86)
		[[ "$mode" == "all" ]] || return 1
		v2ray_bit="32"
		caddy_arch="386"
		;;
	*armv6*)
		[[ "$mode" == "all" ]] || return 1
		v2ray_bit="arm32-v6"
		caddy_arch="arm6"
		;;
	*armv7*)
		[[ "$mode" == "all" ]] || return 1
		v2ray_bit="arm32-v7a"
		caddy_arch="arm7"
		;;
	*)
		return 1
		;;
	esac
	return 0
}

# 探测包管理器（apt-get / yum）
detect_pkg_mgr() {
	cmd="apt-get"
	if command -v yum >/dev/null 2>&1; then
		cmd="yum"
	fi
}

error() {
	echo -e "\n$red 输入错误！$none\n"
}

pause() {
	read -rsp "$(echo -e "按 $green Enter 回车键 $none 继续....或按 $red Ctrl + C $none 取消.")" -d $'\n'
	echo
}

do_service() {
	if [[ $systemd ]]; then
		systemctl "$1" "$2"
	else
		service "$2" "$1"
	fi
}

# 获取本机公网 IP（优先 IPv4，失败后回退 IPv6）
get_ip() {
	local trace_line
	trace_line="$(wget -4 -qO- https://dash.cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -m1 '^ip=' || true)"
	if [[ -z "$trace_line" ]]; then
		trace_line="$(wget -6 -qO- https://dash.cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -m1 '^ip=' || true)"
	fi
	ip="${trace_line#ip=}"
	if [[ -z "$ip" ]]; then
		echo -e "\n$red 获取IP失败, 这垃圾小鸡扔了吧！$none\n"
		exit 1
	fi
}

# 检查域名是否已解析到当前服务器 IP
# 参数: $1 域名（默认取 $new_domain，若为空则取 $domain）
domain_check() {
	local target_domain="${1:-${new_domain:-$domain}}"
	test_domain="$(ping "$target_domain" -c 1 -W 2 2>/dev/null | head -1 || true)"
	if ! printf '%s' "$test_domain" | grep -Fq "$ip"; then
		echo
		echo -e "$red 检测域名解析错误....$none"
		echo
		echo -e " 你的域名: $yellow$target_domain$none 未解析到: $cyan$ip$none"
		echo
		echo -e " PING 测试结果: $cyan$test_domain$none"
		echo
		echo "备注...如果你的域名是使用 Cloudflare 解析的话..在 DNS 那, 将 (Proxy status / 代理状态), 设置成 (DNS only / 仅限 DNS)"
		echo
		exit 1
	fi
}

# 释放 80 端口（停止并移除占用 80 端口的 httpd / apache2）
remove_conflicting_httpd() {
	if [[ $cmd == "yum" ]]; then
		[[ $(pgrep "httpd") ]] && systemctl stop httpd >/dev/null 2>&1
		[[ $(command -v httpd) ]] && yum remove httpd -y >/dev/null 2>&1
	else
		[[ $(pgrep "apache2") ]] && service apache2 stop >/dev/null 2>&1
		[[ $(command -v apache2) ]] && apt-get remove 'apache2*' -y >/dev/null 2>&1
	fi
}

caddy_config() {
	_load caddy-config.sh
	# TLS 首次启用或切换协议时先放行 80/443，再重启 Caddy 签发证书
	firewall_sync --quiet
	do_service restart caddy
}
