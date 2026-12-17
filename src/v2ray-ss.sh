# Shadowsocks 配置查看与交互式修改

get_shadowsocks_config() {
	if [[ $shadowsocks ]]; then
		while :; do
			echo
			echo -e "$yellow 1. $none查看 Shadowsocks 配置信息"
			echo
			echo -e "$yellow 2. $none生成二维码链接"
			echo
			read -rp "$(echo -e "请选择 [${magenta}1-2$none]:")" _opt
			if [[ -z $_opt ]]; then
				error
			else
				case $_opt in
				1)
					view_shadowsocks_config_info
					break
					;;
				2)
					get_shadowsocks_config_qr_link
					break
					;;
				*)
					error
					;;
				esac
			fi
		done
	else
		shadowsocks_config
	fi
}

view_shadowsocks_config_info() {
	if [[ $shadowsocks ]]; then
		_load ss-info.sh
	else
		shadowsocks_config
	fi
}

get_shadowsocks_config_qr_link() {
	if [[ $shadowsocks ]]; then
		get_ip
		_load qr.sh
		_ss_qr
	else
		shadowsocks_config
	fi
}

get_shadowsocks_config_qr_ask() {
	echo
	while :; do
		echo -e "是否需要生成$yellow Shadowsocks 配置信息 $none二维码链接 [${magenta}Y/N$none]"
		read -rp "$(echo -e "默认 [${magenta}N$none]:")" y_n
		[[ -z $y_n ]] && y_n="n"
		if [[ $y_n == [Yy] ]]; then
			get_shadowsocks_config_qr_link
			break
		elif [[ $y_n == [Nn] ]]; then
			break
		else
			error
		fi
	done
}

change_shadowsocks_config() {
	if [[ $shadowsocks ]]; then
		while :; do
			echo
			echo -e "$yellow 1. $none修改 Shadowsocks 端口"
			echo
			echo -e "$yellow 2. $none修改 Shadowsocks 密码"
			echo
			echo -e "$yellow 3. $none修改 Shadowsocks 加密协议"
			echo
			echo -e "$yellow 4. $none关闭 Shadowsocks"
			echo
			read -rp "$(echo -e "请选择 [${magenta}1-4$none]:")" _opt
			if [[ -z $_opt ]]; then
				error
			else
				case $_opt in
				1)
					change_shadowsocks_port
					break
					;;
				2)
					change_shadowsocks_password
					break
					;;
				3)
					change_shadowsocks_ciphers
					break
					;;
				4)
					disable_shadowsocks
					break
					;;
				*)
					error
					;;
				esac
			fi
		done
	else
		shadowsocks_config
	fi
}

shadowsocks_config() {
	echo
	echo
	echo -e " $red大佬...你没有配置 Shadowsocks $none...不过现在想要配置的话也是可以的 ^_^"
	echo
	echo

	while :; do
		echo -e "是否配置 ${yellow}Shadowsocks${none} [${magenta}Y/N$none]"
		read -rp "$(echo -e "(默认 [${cyan}N$none]):") " install_shadowsocks
		[[ -z "$install_shadowsocks" ]] && install_shadowsocks="n"
		if [[ "$install_shadowsocks" == [Yy] ]]; then
			echo
			shadowsocks=true
			shadowsocks_port_config
			shadowsocks_password_config
			shadowsocks_ciphers_config
			pause
			backup_config +ss
			ssport=$new_ssport
			sspass=$new_sspass
			ssciphers=$new_ssciphers
			config
			clear
			view_shadowsocks_config_info
			break
		elif [[ "$install_shadowsocks" == [Nn] ]]; then
			echo
			echo -e " $green已取消配置 Shadowsocks ....$none"
			echo
			break
		else
			error
		fi
	done
}

# 校验 Shadowsocks 新端口是否与 TLS/动态端口/其他协议冲突
_check_ss_port_conflict() {
	local p=$1
	if transport_is_tls "$v2ray_transport" && [[ $p == "80" || $p == "443" ]]; then
		echo
		echo -e "由于你已选择了 ${green}WebSocket + TLS ${none}或${green} HTTP/2${none} 传输协议."
		echo
		echo -e "所以不能选择 ${magenta}80${none} 或 ${magenta}443${none} 端口"
		error
		return 1
	elif [[ $dynamicPort ]] && ((p >= v2ray_dynamicPort_start && p <= v2ray_dynamicPort_end)); then
		echo
		echo -e " 抱歉，此端口和 V2Ray 动态端口 冲突，当前 V2Ray 动态端口范围为：${cyan}$port_range${none}"
		error
		return 1
	elif [[ $socks && $p == "$socks_port" ]]; then
		echo
		echo -e "抱歉, 此端口跟 Socks 端口冲突...当前 Socks 端口: ${cyan}$socks_port$none"
		error
		return 1
	elif [[ $mtproto && $p == "$mtproto_port" ]]; then
		echo
		echo -e "抱歉, 此端口跟 MTProto 端口冲突...当前 MTProto 端口: ${cyan}$mtproto_port$none"
		error
		return 1
	fi
	return 0
}

shadowsocks_port_config() {
	local random
	random="$(shuf -i20001-65535 -n1)"
	while :; do
		echo -e "请输入 ${yellow}Shadowsocks${none} 端口 [${magenta}1-65535${none}]，不能和 ${yellow}V2ray${none} 端口相同"
		read -rp "$(echo -e "(默认端口: ${cyan}${random}$none):") " new_ssport
		[[ -z "$new_ssport" ]] && new_ssport=$random
		if [[ "$new_ssport" == "$v2ray_port" ]]; then
			echo
			echo -e " 不能和$cyan V2Ray 端口 $none一毛一样...."
			echo
			echo -e " 当前 V2Ray 端口：${cyan}$v2ray_port${none}"
			error
		elif is_valid_port "$new_ssport"; then
			if _check_ss_port_conflict "$new_ssport"; then
				echo
				echo
				echo -e "$yellow Shadowsocks 端口 = $cyan$new_ssport$none"
				echo "----------------------------------------------------------------"
				echo
				break
			fi
		else
			error
		fi
	done
}

shadowsocks_password_config() {
	while :; do
		echo -e "请输入 ${yellow}Shadowsocks${none} 密码"
		read -rp "$(echo -e "(默认密码: ${cyan}233blog.com$none)"): " new_sspass
		[[ -z "$new_sspass" ]] && new_sspass="233blog.com"
		case $new_sspass in
		*[/$]*)
			echo
			echo -e " 由于这个脚本太辣鸡了..所以密码不能包含$red / $none或$red $ $none这两个符号.... "
			echo
			error
			;;
		*)
			echo
			echo
			echo -e "$yellow Shadowsocks 密码 = $cyan$new_sspass$none"
			echo "----------------------------------------------------------------"
			echo
			break
			;;
		esac
	done
}

shadowsocks_ciphers_config() {
	local i ciphers_show ssciphers_opt
	while :; do
		echo -e "请选择 ${yellow}Shadowsocks${none} 加密协议 [${magenta}1-3$none]"
		for ((i = 1; i <= ${#ciphers[*]}; i++)); do
			ciphers_show="${ciphers[$i - 1]}"
			echo
			echo -e "$yellow $i. $none${ciphers_show}"
		done
		echo
		read -rp "$(echo -e "(默认加密协议: ${cyan}${ciphers[1]}$none)"):" ssciphers_opt
		[[ -z "$ssciphers_opt" ]] && ssciphers_opt=2
		case $ssciphers_opt in
		[1-3])
			new_ssciphers=${ciphers[$ssciphers_opt - 1]}
			echo
			echo
			echo -e "$yellow Shadowsocks 加密协议 = $cyan${new_ssciphers}$none"
			echo "----------------------------------------------------------------"
			echo
			break
			;;
		*)
			error
			;;
		esac
	done
}

change_shadowsocks_port() {
	echo
	while :; do
		echo -e "请输入 ${yellow}Shadowsocks${none} 端口 [${magenta}1-65535${none}]"
		read -rp "$(echo -e "(当前端口: ${cyan}$ssport$none):") " new_ssport
		[[ -z "$new_ssport" ]] && error && continue
		if [[ "$new_ssport" == "$ssport" ]]; then
			echo
			echo " 跟当前端口一毛一样....修改个鸡鸡哦"
			error
		elif [[ "$new_ssport" == "$v2ray_port" ]]; then
			echo
			echo -e " 不能和$cyan V2Ray 端口 $none一毛一样...."
			error
		elif is_valid_port "$new_ssport"; then
			if _check_ss_port_conflict "$new_ssport"; then
				echo
				echo
				echo -e "$yellow Shadowsocks 端口 = $cyan$new_ssport$none"
				echo "----------------------------------------------------------------"
				echo
				pause
				backup_config ssport
				ssport=$new_ssport
				config
				clear
				view_shadowsocks_config_info
				break
			fi
		else
			error
		fi
	done
}

change_shadowsocks_password() {
	echo
	while :; do
		echo -e "请输入 ${yellow}Shadowsocks${none} 密码"
		read -rp "$(echo -e "(当前密码：${cyan}$sspass$none)"): " new_sspass
		[[ -z "$new_sspass" ]] && error && continue
		case $new_sspass in
		"$sspass")
			echo
			echo " 跟当前密码一毛一样....修改个鸡鸡哦"
			error
			;;
		*[/$]*)
			echo
			echo -e " 由于这个脚本太辣鸡了..所以密码不能包含$red / $none或$red $ $none这两个符号.... "
			echo
			error
			;;
		*)
			echo
			echo
			echo -e "$yellow Shadowsocks 密码 = $cyan$new_sspass$none"
			echo "----------------------------------------------------------------"
			echo
			pause
			backup_config sspass
			sspass=$new_sspass
			config
			clear
			view_shadowsocks_config_info
			break
			;;
		esac
	done
}

change_shadowsocks_ciphers() {
	local i ciphers_show ssciphers_opt
	echo
	while :; do
		echo -e "请选择 ${yellow}Shadowsocks${none} 加密协议 [${magenta}1-${#ciphers[*]}$none]"
		for ((i = 1; i <= ${#ciphers[*]}; i++)); do
			ciphers_show="${ciphers[$i - 1]}"
			echo
			echo -e "$yellow $i. $none${ciphers_show}"
		done
		echo
		read -rp "$(echo -e "(当前加密协议: ${cyan}${ssciphers}$none)"):" ssciphers_opt
		[[ -z "$ssciphers_opt" ]] && error && continue
		case $ssciphers_opt in
		[1-3])
			new_ssciphers=${ciphers[$ssciphers_opt - 1]}
			if [[ $new_ssciphers == "$ssciphers" ]]; then
				echo
				echo " 跟当前加密协议一毛一样....修改个鸡鸡哦"
				error && continue
			fi
			echo
			echo
			echo -e "$yellow Shadowsocks 加密协议 = $cyan${new_ssciphers}$none"
			echo "----------------------------------------------------------------"
			echo
			pause
			backup_config ssciphers
			ssciphers=$new_ssciphers
			config
			clear
			view_shadowsocks_config_info
			break
			;;
		*)
			error
			;;
		esac
	done
}

disable_shadowsocks() {
	echo
	while :; do
		echo -e "是否关闭 ${yellow}Shadowsocks${none} [${magenta}Y/N$none]"
		read -rp "$(echo -e "(默认 [${cyan}N$none]):") " y_n
		[[ -z "$y_n" ]] && y_n="n"
		if [[ "$y_n" == [Yy] ]]; then
			echo
			echo
			echo -e "$yellow 关闭 Shadowsocks = $cyan是$none"
			echo "----------------------------------------------------------------"
			echo
			pause
			backup_config -ss
			shadowsocks=''
			config
			echo
			echo
			echo
			echo -e "$green Shadowsocks 已关闭...不过你也可以随时重新启用 Shadowsocks ...只要你喜欢$none"
			echo
			break
		elif [[ "$y_n" == [Nn] ]]; then
			echo
			echo -e " $green已取消关闭 Shadowsocks ....$none"
			echo
			break
		else
			error
		fi
	done
}
