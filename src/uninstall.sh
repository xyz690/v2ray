# V2Ray 及可选 Caddy 卸载流程

while :; do
	echo
	read -rp "$(echo -e "是否卸载 ${yellow}V2Ray$none [${magenta}Y/N$none]:")" uninstall_v2ray_ask
	if [[ -z $uninstall_v2ray_ask ]]; then
		error
	else
		case $uninstall_v2ray_ask in
		Y | y)
			is_uninstall_v2ray=true
			echo
			echo -e "$yellow 卸载 V2Ray = ${cyan}是${none}"
			echo
			break
			;;
		N | n)
			echo
			echo -e "$red 卸载已取消...$none"
			echo
			break
			;;
		*)
			error
			;;
		esac
	fi
done

if [[ $caddy && $is_uninstall_v2ray ]] && [[ -f "$_caddy_bin" && -f "$_caddy_file" ]]; then
	while :; do
		echo
		read -rp "$(echo -e "是否卸载 ${yellow}Caddy$none [${magenta}Y/N$none]:")" uninstall_caddy_ask
		if [[ -z $uninstall_caddy_ask ]]; then
			error
		else
			case $uninstall_caddy_ask in
			Y | y)
				is_uninstall_caddy=true
				echo
				echo -e "$yellow 卸载 Caddy = ${cyan}是${none}"
				echo
				break
				;;
			N | n)
				echo
				echo -e "$yellow 卸载 Caddy = ${cyan}否${none}"
				echo
				break
				;;
			*)
				error
				;;
			esac
		fi
	done
fi

if [[ $is_uninstall_v2ray ]]; then
	pause
	echo

	[[ -f /etc/network/if-pre-up.d/iptables ]] && rm -rf /etc/network/if-pre-up.d/iptables

	# 删除配置目录前先按状态文件回收由本脚本放行的防火墙端口（保留 Caddy 时保留 80/443）
	if [[ -n ${caddy:-} && -z ${is_uninstall_caddy:-} ]]; then
		firewall_cleanup --keep-caddy
	else
		firewall_cleanup
	fi

	[[ -n ${v2ray_pid:-} ]] && do_service stop v2ray

	rm -rf "$_v2ray_bin_dir" "$_v2ray_sh" "$v2ray_dir" "$_v2ray_log_dir"
	[[ -f /root/.bashrc ]] && sed -i '/alias v2ray=/d' /root/.bashrc

	if [[ $systemd ]]; then
		systemctl disable v2ray >/dev/null 2>&1
		rm -rf "$_v2ray_service"
	else
		update-rc.d -f v2ray remove >/dev/null 2>&1
		rm -rf /etc/init.d/v2ray
	fi

	if [[ ${is_uninstall_caddy:-} ]]; then
		[[ -n ${caddy_pid:-} ]] && do_service stop caddy
		rm -rf "$_caddy_bin" "$_caddy_dir" "$_caddy_ssl_dir"
		if [[ $systemd ]]; then
			systemctl disable caddy >/dev/null 2>&1
			rm -rf "$_caddy_service"
		else
			update-rc.d -f caddy remove >/dev/null 2>&1
			rm -rf /etc/init.d/caddy
		fi
	fi

	echo
	echo -e "$green V2Ray 卸载完成啦 ....$none"
	echo
	echo "如果你觉得这个脚本有哪些地方不够好的话...请告诉我"
	echo
	echo "反馈问题: https://github.com/233boy/v2ray/issues"
	echo
	echo -e "${yellow}速度慢?怕被墙?..推荐使用JMS CN2 GIA高速线路: ${cyan}https://www.itblogcn.com/article/1012.html${none}"
	echo
fi
