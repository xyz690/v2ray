# V2Ray 服务控制、日志、BBR、更新、配置应用与卸载入口

install_caddy() {
	_load download-caddy.sh
	_download_caddy_file
	_install_caddy_service
}

v2ray_service() {
	while :; do
		echo
		echo -e "$yellow 1. $none启动 V2Ray"
		echo
		echo -e "$yellow 2. $none停止 V2Ray"
		echo
		echo -e "$yellow 3. $none重启 V2Ray"
		echo
		echo -e "$yellow 4. $none查看访问日志"
		echo
		echo -e "$yellow 5. $none查看错误日志"
		echo
		read -rp "$(echo -e "请选择 [${magenta}1-5$none]:")" _opt
		if [[ -z $_opt ]]; then
			error
		else
			case $_opt in
			1)
				start_v2ray
				break
				;;
			2)
				stop_v2ray
				break
				;;
			3)
				restart_v2ray
				break
				;;
			4)
				view_v2ray_log
				break
				;;
			5)
				view_v2ray_error_log
				break
				;;
			*)
				error
				;;
			esac
		fi
	done
}

start_v2ray() {
	if [[ $v2ray_pid ]]; then
		echo
		echo -e "${green} V2Ray 正在运行...无需再启动$none"
		echo
	else
		if ! do_service start v2ray >/dev/null 2>&1; then
			echo
			echo -e "${red} V2Ray 启动失败！$none"
			echo
		else
			echo
			echo -e "${green} V2Ray 已启动$none"
			echo
		fi
	fi
}

stop_v2ray() {
	if [[ $v2ray_pid ]]; then
		do_service stop v2ray >/dev/null 2>&1
		echo
		echo -e "${green} V2Ray 已停止$none"
		echo
	else
		echo
		echo -e "${red} V2Ray 没有在运行$none"
		echo
	fi
}

restart_v2ray() {
	if ! do_service restart v2ray >/dev/null 2>&1; then
		echo
		echo -e "${red} V2Ray 重启失败！$none"
		echo
	else
		echo
		echo -e "${green} V2Ray 重启完成 $none"
		echo
	fi
}

view_v2ray_log() {
	echo
	echo -e "$green 按 Ctrl + C 即可退出...$none"
	echo
	tail -f "${_v2ray_log_dir}/access.log"
}

view_v2ray_error_log() {
	echo
	echo -e "$green 按 Ctrl + C 即可退出...$none"
	echo
	tail -f "${_v2ray_log_dir}/error.log"
}

other() {
	while :; do
		echo
		echo -e "$yellow 1. $none安装 BBR"
		echo
		read -rp "$(echo -e "请选择 [${magenta}1$none]:")" _opt
		if [[ -z $_opt ]]; then
			error
		else
			case $_opt in
			1)
				install_bbr
				break
				;;
			*)
				error
				;;
			esac
		fi
	done
}

install_bbr() {
	local test1 test2
	test1="$(sed -n '/net.ipv4.tcp_congestion_control/p' /etc/sysctl.conf)"
	test2="$(sed -n '/net.core.default_qdisc/p' /etc/sysctl.conf)"
	if [[ $test1 == "net.ipv4.tcp_congestion_control = bbr" && $test2 == "net.core.default_qdisc = fq" ]]; then
		echo
		echo -e "$green BBR 已经启用啦...无需再安装$none"
		echo
	else
		_load bbr.sh
		_try_enable_bbr
		[[ ! $enable_bbr ]] && bash <(curl -s -L https://github.com/teddysun/across/raw/master/bbr.sh)
	fi
}

update() {
	while :; do
		echo
		echo -e "$yellow 1. $none更新 V2Ray 主程序"
		echo
		echo -e "$yellow 2. $none更新 V2Ray 管理脚本"
		echo
		read -rp "$(echo -e "请选择 [${magenta}1-2$none]:")" _opt
		if [[ -z $_opt ]]; then
			error
		else
			case $_opt in
			1)
				update_v2ray
				break
				;;
			2)
				update_v2ray.sh
				exit
				;;
			*)
				error
				;;
			esac
		fi
	done
}

update_v2ray() {
	_load download-v2ray.sh
	_update_v2ray_version
}

update_v2ray.sh() {
	local latest_version=""
	local branch=""

	# 优先通过 git 原生拉取远端元信息，避免 GitHub Raw CDN 缓存延迟，也支持离线/测试裸仓库
	if [[ -d "${_repo_dir}/.git" ]]; then
		branch="$(git -C "$_repo_dir" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
		[[ -z "$branch" || "$branch" == "HEAD" ]] && branch="master"
		if git -C "$_repo_dir" fetch --depth=1 origin "$branch" >/dev/null 2>&1; then
			latest_version="$(git -C "$_repo_dir" show FETCH_HEAD:v2ray.sh 2>/dev/null | grep '_version' -m1 | cut -d\" -f2)"
		fi
	else
		# 兼容通过 local 模式安装（无 .git 目录）的用户
		if [[ $_test ]]; then
			latest_version="$(curl -H 'Cache-Control: no-cache' -s -L "https://raw.githubusercontent.com/xyz690/v2ray/test/v2ray.sh" | grep '_version' -m1 | cut -d\" -f2)"
		else
			latest_version="$(curl -H 'Cache-Control: no-cache' -s -L "https://raw.githubusercontent.com/xyz690/v2ray/master/v2ray.sh" | grep '_version' -m1 | cut -d\" -f2)"
		fi
	fi

	if [[ ! $latest_version ]]; then
		echo
		echo -e " $red获取 V2Ray 最新版本失败!!!$none"
		echo
		echo -e " 请尝试执行如下命令: $green echo 'nameserver 8.8.8.8' >/etc/resolv.conf $none"
		echo
		echo " 然后再继续...."
		echo
		exit 1
	fi

	if [[ $latest_version == "$_version" ]]; then
		echo
		echo -e "$green 木有发现新版本 $none"
		echo
	else
		echo
		echo -e " $green 咦...发现新版本耶....正在拼命更新.......$none"
		echo
		if [[ -d "${_repo_dir}/.git" ]]; then
			if ! git -C "$_repo_dir" merge --ff-only FETCH_HEAD; then
				echo -e "\n $red 脚本仓库更新失败，请检查本地改动或重新安装！$none \n"
				exit 1
			fi
		else
			echo -e "\n $red 当前为本地安装模式，不支持 git 自动更新，请重新拉取最新仓库后本地覆盖。$none \n"
			exit 1
		fi
		cp -f "$_repo_dir/v2ray.sh" "$_v2ray_sh"
		chmod +x "$_v2ray_sh"
		echo
		echo -e "$green 更新成功啦...当前 V2Ray 管理脚本 版本: ${cyan}$latest_version$none"
		echo
	fi
}

uninstall_v2ray() {
	_load uninstall.sh
}

config() {
	_load config.sh

	if [[ $v2ray_port == "80" ]]; then
		remove_conflicting_httpd
	fi
	do_service restart v2ray
	firewall_sync --quiet
}
