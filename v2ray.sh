#!/bin/bash

red='\e[91m'
green='\e[92m'
yellow='\e[93m'
magenta='\e[95m'
cyan='\e[96m'
none='\e[0m'

# 仅支持 root 运行
[[ $(id -u) != 0 ]] && echo -e " 哎呀……请使用 ${red}root ${none}用户运行 ${yellow}~(^_^) ${none}" && exit 1

_version="v3.67"

_init_sh="${V2RAY_PREFIX:-}/etc/v2ray/233boy/v2ray/src/init.sh"
if [[ ! -f "$_init_sh" ]]; then
	echo -e " 哎呀哎呀…… ${red}出错咯...请重新安装V2Ray${none} ${yellow}~(^_^) ${none}" && exit 1
fi
# shellcheck disable=SC1090
. "$_init_sh"

if ! detect_arch "$(uname -m)" all; then
	echo -e " 
	哈哈……这个 ${red}辣鸡脚本${none} 不支持你的系统。 ${yellow}(-_-) ${none}

	备注: 仅支持 Ubuntu 16+ / Debian 8+ / CentOS 7+ 系统
	" && exit 1
fi

detect_pkg_mgr

if [[ -f "$_v2ray_bin" && -f "$v2ray_server_config" ]] && [[ -f "$backup" && -d "$_repo_dir" ]]; then
	# shellcheck disable=SC1090
	. "$backup"
elif [[ -f "$_v2ray_bin" && -f "$v2ray_server_config" ]] && [[ -f "$backup_legacy" && -d "$_repo_dir" ]]; then
	# shellcheck disable=SC1090
	. "${_tools_dir}/v1xx_to_v3xx.sh"
else
	echo -e " 哎呀哎呀…… ${red}出错咯...请重新安装V2Ray${none} ${yellow}~(^_^) ${none}" && exit 1
fi

if [[ $mark != "v3" ]]; then
	# shellcheck disable=SC1090
	. "${_tools_dir}/v3.sh"
fi

if transport_is_dynamic "$v2ray_transport"; then
	dynamicPort=true
	port_range="${v2ray_dynamicPort_start}-${v2ray_dynamicPort_end}"
fi
if [[ $path_status ]]; then
	is_path=true
fi

uuid="$(cat /proc/sys/kernel/random/uuid)"
v2ray_pid="$(pgrep -f "$_v2ray_bin" || true)"
caddy_pid="$(pgrep -f "$_caddy_bin" || true)"

if "$_v2ray_bin" -version >/dev/null 2>&1; then
	v2ray_ver="$("$_v2ray_bin" -version | head -n 1 | cut -d " " -f2)"
else
	v2ray_ver="$("$_v2ray_bin" version | head -n 1 | cut -d " " -f2)"
	v2ray_ver_v5=1
fi

systemd=true
# _test=true

# 兼容 V2Ray v5 的 systemd 启动参数（自动迁移旧版 service）
if [[ -f "$_v2ray_service" ]] && ! grep -q 'run -config' "$_v2ray_service" && [[ $v2ray_ver_v5 ]]; then
	_load download-v2ray.sh
	_install_v2ray_service
	systemctl daemon-reload
	systemctl restart v2ray
fi

# 兼容旧版 Caddy v1 自动升级到 Caddy v2
if [[ $caddy ]]; then
	"$_caddy_bin" version >/dev/null 2>&1
	if [[ $? == 1 ]]; then
		echo -e "\n $yellow 警告: 脚本将自动更新 Caddy 版本。 $none  \n"
		systemctl stop caddy
		_load download-caddy.sh
		_download_caddy_file
		_install_caddy_service
		systemctl daemon-reload
		_load caddy-config.sh
		systemctl restart caddy
		echo -e "\n $green 更新 Caddy 版本完成, 要是出问题了你可以重装解决。 $none  \n"
		exit 0
	fi
fi

if [[ $v2ray_ver != v* ]]; then
	v2ray_ver="v$v2ray_ver"
fi
if [[ ! -f "$_v2ray_sh" ]]; then
	mv -f /usr/local/bin/v2ray "$_v2ray_sh"
	chmod +x "$_v2ray_sh"
	echo -e "\n $yellow 警告: 请重新登录 SSH 以避免出现 v2ray 命令未找到的情况。$none  \n" && exit 1
fi

if [[ -n $v2ray_pid ]]; then
	v2ray_status="$green正在运行$none"
else
	v2ray_status="$red未在运行$none"
fi
if transport_is_tls "$v2ray_transport" && [[ -n $caddy_pid && $caddy ]]; then
	caddy_run_status="$green正在运行$none"
else
	caddy_run_status="$red未在运行$none"
fi

# 加载拆分后的业务模块
_load v2ray-link.sh
_load v2ray-ss.sh
_load v2ray-config-ui.sh
_load v2ray-service.sh

_help() {
	echo
	echo "........... V2Ray 管理脚本帮助信息 by 233v2 .........."
	echo -e "
	${green}v2ray menu $none管理 V2Ray (同等于直接输入 v2ray)

	${green}v2ray info $none查看 V2Ray 配置信息

	${green}v2ray config $none修改 V2Ray 配置

	${green}v2ray link $none生成 V2Ray 客户端配置文件链接

	${green}v2ray textlink $none生成 V2Ray 配置信息链接

	${green}v2ray qr $none生成 V2Ray 配置二维码链接

	${green}v2ray ss $none修改 Shadowsocks 配置

	${green}v2ray ssinfo $none查看 Shadowsocks 配置信息

	${green}v2ray ssqr $none生成 Shadowsocks 配置二维码链接

	${green}v2ray status $none查看 V2Ray 运行状态

	${green}v2ray start $none启动 V2Ray

	${green}v2ray stop $none停止 V2Ray

	${green}v2ray restart $none重启 V2Ray

	${green}v2ray log $none查看 V2Ray 运行日志

	${green}v2ray update $none更新 V2Ray

	${green}v2ray update.sh $none更新 V2Ray 管理脚本

	${green}v2ray uninstall $none卸载 V2Ray
"
}

menu() {
	clear
	while :; do
		echo
		echo "........... V2Ray 管理脚本 $_version by 233v2 .........."
		echo
		echo -e "## V2Ray 版本: $cyan$v2ray_ver$none  /  V2Ray 状态: $v2ray_status ##"
		echo
		echo "反馈问题: https://github.com/233boy/v2ray/issues"
		echo
		echo "捐助 V2Ray: https://www.v2ray.com/chapter_00/02_donate.html"
		echo
		echo -e "$yellow  1. $none查看 V2Ray 配置"
		echo
		echo -e "$yellow  2. $none修改 V2Ray 配置"
		echo
		echo -e "$yellow  3. $none下载 V2Ray 配置 / 生成配置信息链接 / 生成二维码链接"
		echo
		echo -e "$yellow  4. $none查看 Shadowsocks 配置 / 生成二维码链接"
		echo
		echo -e "$yellow  5. $none修改 Shadowsocks 配置"
		echo
		echo -e "$yellow  6. $none查看 MTProto 配置 / 修改 MTProto 配置"
		echo
		echo -e "$yellow  7. $none查看 Socks5 配置 / 修改 Socks5 配置"
		echo
		echo -e "$yellow  8. $none启动 / 停止 / 重启 / 查看日志"
		echo
		echo -e "$yellow  9. $none更新 V2Ray / 更新 V2Ray 管理脚本"
		echo
		echo -e "$yellow 10. $none卸载 V2Ray"
		echo
		echo -e "$yellow 11. $none其他"
		echo
		echo -e "温馨提示...如果你不想执行选项...按$yellow Ctrl + C $none即可退出"
		echo
		read -rp "$(echo -e "请选择菜单 [${magenta}1-11$none]:")" choose
		if [[ -z $choose ]]; then
			exit 1
		else
			case $choose in
			1)
				view_v2ray_config_info
				break
				;;
			2)
				change_v2ray_config
				break
				;;
			3)
				download_v2ray_config
				break
				;;
			4)
				get_shadowsocks_config
				break
				;;
			5)
				change_shadowsocks_config
				break
				;;
			6)
				_load mtproto.sh
				_mtproto_main
				break
				;;
			7)
				_load socks.sh
				_socks_main
				break
				;;
			8)
				v2ray_service
				break
				;;
			9)
				update
				break
				;;
			10)
				uninstall_v2ray
				break
				;;
			11)
				other
				break
				;;
			*)
				error
				;;
			esac
		fi
	done
}

args=${1:-menu}
case $args in
menu)
	menu
	;;
i | info)
	view_v2ray_config_info
	;;
c | config)
	change_v2ray_config
	;;
l | link)
	get_v2ray_config_link
	;;
L | infolink)
	get_v2ray_config_info_link
	;;
q | qr)
	get_v2ray_config_qr_link
	;;
s | ss)
	change_shadowsocks_config
	;;
S | ssinfo)
	view_shadowsocks_config_info
	;;
Q | ssqr)
	get_shadowsocks_config_qr_link
	;;
socks)
	_load socks.sh
	_socks_main
	;;
socksinfo)
	_load socks.sh
	_view_socks_info
	;;
tg)
	_load mtproto.sh
	_mtproto_main
	;;
tginfo)
	_load mtproto.sh
	_view_mtproto_info
	;;
bt)
	_load bt.sh
	_ban_bt_main
	;;
status)
	echo
	if transport_is_tls "$v2ray_transport" && [[ $caddy ]]; then
		echo -e " V2Ray 状态: $v2ray_status  /  Caddy 状态: $caddy_run_status"
	else
		echo -e " V2Ray 状态: $v2ray_status"
	fi
	echo
	;;
start)
	start_v2ray
	;;
stop)
	stop_v2ray
	;;
restart)
	if transport_is_tls "$v2ray_transport" && [[ $caddy ]]; then
		do_service restart caddy
	fi
	restart_v2ray
	;;
reload)
	config
	if transport_is_tls "$v2ray_transport" && [[ $caddy ]]; then
		caddy_config
	fi
	clear
	view_v2ray_config_info
	;;
time)
	date -s "$(curl -sI g.cn | grep Date | cut -d' ' -f3-6)Z"
	;;
log)
	view_v2ray_log
	;;
url | URL)
	get_v2ray_vmess_URL_link
	;;
u | update)
	update_v2ray
	;;
U | update.sh)
	update_v2ray.sh
	exit
	;;
un | uninstall)
	uninstall_v2ray
	;;
reinstall)
	uninstall_v2ray
	if [[ $is_uninstall_v2ray ]]; then
		cd || true
		cd - >/dev/null 2>&1 || true
		bash <(curl -s -L https://raw.githubusercontent.com/xyz690/v2ray/master/install.sh)
	fi
	;;
[aA][Ii] | [Dd])
	change_v2ray_alterId
	;;
[aA][Ii][aA][Ii] | [Dd][Dd] | aid)
	custom_uuid
	;;
reuuid)
	backup_config uuid
	v2ray_id=$uuid
	config
	clear
	view_v2ray_config_info
	;;
v | version)
	echo
	echo -e " 当前 V2Ray 版本: ${green}$v2ray_ver$none  /  当前 V2Ray 管理脚本版本: ${cyan}$_version$none"
	echo
	;;
bbr)
	other
	;;
help | *)
	_help
	;;
esac
