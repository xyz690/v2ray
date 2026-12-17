###----
echo
echo -e "$red V2RAY Telegram MTProto 相关配置暂时不推荐使用 $none"
echo
echo -e "$green 推荐使用 https://github.com/cutelua/mtg-dist $none"
echo
exit
###----

_view_mtproto_info() {
	if [[ $mtproto ]]; then
		_mtproto_info
	else
		_mtproto_ask
	fi
}

_mtproto_info() {
	[[ -z $ip ]] && get_ip
	echo
	echo "---------- Telegram MTProto 配置信息 -------------"
	echo
	echo -e "$yellow 主机 (Hostname) = $cyan${ip}$none"
	echo
	echo -e "$yellow 端口 (Port) = $cyan$mtproto_port$none"
	echo
	echo -e "$yellow 密钥 (Secret) = $cyan$mtproto_secret$none"
	echo
	echo -e "$yellow Telegram 代理配置链接 = ${cyan}https://t.me/proxy?server=${ip}&port=${mtproto_port}&secret=${mtproto_secret}$none"
	echo
}

_mtproto_main() {
	if [[ $mtproto ]]; then
		while :; do
			echo
			echo -e "$yellow 1. $none查看 Telegram MTProto 配置信息"
			echo
			echo -e "$yellow 2. $none修改 Telegram MTProto 端口"
			echo
			echo -e "$yellow 3. $none修改 Telegram MTProto 密钥"
			echo
			echo -e "$yellow 4. $none关闭 Telegram MTProto"
			echo
			read -rp "$(echo -e "请选择 [${magenta}1-4$none]:")" _opt
			if [[ -z $_opt ]]; then
				error
			else
				case $_opt in
				1)
					_mtproto_info
					break
					;;
				2)
					change_mtproto_port
					break
					;;
				3)
					change_mtproto_secret
					break
					;;
				4)
					disable_mtproto
					break
					;;
				*)
					error
					;;
				esac
			fi
		done
	else
		_mtproto_ask
	fi
}

_mtproto_ask() {
	echo
	echo
	echo -e " $red大佬...你没有配置 Telegram MTProto $none...不过现在想要配置的话也是可以的 ^_^"
	echo
	echo
	new_mtproto_secret="dd$(date | md5sum | cut -c-30)"
	while :; do
		echo -e "是否配置 ${yellow}Telegram MTProto${none} [${magenta}Y/N$none]"
		read -rp "$(echo -e "(默认 [${cyan}N$none]):") " new_mtproto
		[[ -z "$new_mtproto" ]] && new_mtproto="n"
		if [[ "$new_mtproto" == [Yy] ]]; then
			echo
			mtproto=true
			mtproto_port_config
			pause
			backup_config +mtproto
			mtproto_port=$new_mtproto_port
			mtproto_secret=$new_mtproto_secret
			config
			clear
			_mtproto_info
			break
		elif [[ "$new_mtproto" == [Nn] ]]; then
			echo
			echo -e " $green已取消配置 Telegram MTProto ....$none"
			echo
			break
		else
			error
		fi
	done
}

disable_mtproto() {
	echo
	while :; do
		echo -e "是否关闭 ${yellow}Telegram MTProto${none} [${magenta}Y/N$none]"
		read -rp "$(echo -e "(默认 [${cyan}N$none]):") " y_n
		[[ -z "$y_n" ]] && y_n="n"
		if [[ "$y_n" == [Yy] ]]; then
			echo
			echo
			echo -e "$yellow 关闭 Telegram MTProto = $cyan是$none"
			echo "----------------------------------------------------------------"
			echo
			pause
			backup_config -mtproto
			mtproto=''
			config
			echo
			echo
			echo
			echo -e "$green Telegram MTProto 已关闭...不过你也可以随时重新启用 Telegram MTProto ...只要你喜欢$none"
			echo
			break
		elif [[ "$y_n" == [Nn] ]]; then
			echo
			echo -e " $green已取消关闭 Telegram MTProto ....$none"
			echo
			break
		else
			error
		fi
	done
}

_check_mtproto_port_conflict() {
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
	elif [[ $shadowsocks && $p == "$ssport" ]]; then
		echo
		echo -e "抱歉, 此端口跟 Shadowsocks 端口冲突...当前 Shadowsocks 端口: ${cyan}$ssport$none"
		error
		return 1
	elif [[ $socks && $p == "$socks_port" ]]; then
		echo
		echo -e "抱歉, 此端口跟 Socks 端口冲突...当前 Socks 端口: ${cyan}$socks_port$none"
		error
		return 1
	fi
	return 0
}

mtproto_port_config() {
	local random
	random="$(shuf -i20001-65535 -n1)"
	echo
	while :; do
		echo -e "请输入 ${yellow}Telegram MTProto${none} 端口 [${magenta}1-65535${none}]，不能和 ${yellow}V2Ray${none} 端口相同"
		read -rp "$(echo -e "(默认端口: ${cyan}${random}$none):") " new_mtproto_port
		[[ -z "$new_mtproto_port" ]] && new_mtproto_port=$random
		if [[ "$new_mtproto_port" == "$v2ray_port" ]]; then
			echo
			echo " 不能和 V2Ray 端口一毛一样...."
			error
		elif is_valid_port "$new_mtproto_port"; then
			if _check_mtproto_port_conflict "$new_mtproto_port"; then
				echo
				echo
				echo -e "$yellow Telegram MTProto 端口 = $cyan$new_mtproto_port$none"
				echo "----------------------------------------------------------------"
				echo
				break
			fi
		else
			error
		fi
	done
}

change_mtproto_secret() {
	new_mtproto_secret="dd$(date | md5sum | cut -c-30)"
	echo
	while :; do
		read -rp "$(echo -e "是否更改 ${yellow}Telegram MTProto 密钥${none} [${magenta}Y/N$none]"): " y_n
		[[ -z "$y_n" ]] && error && continue
		case $y_n in
		n | N)
			echo
			echo -e " 已取消更改.... "
			echo
			break
			;;
		y | Y)
			echo
			echo
			echo -e "$yellow 更改 Telegram MTProto 密钥 = $cyan是$none"
			echo "----------------------------------------------------------------"
			echo
			pause
			backup_config mtproto_secret
			mtproto_secret=$new_mtproto_secret
			config
			clear
			_mtproto_info
			break
			;;
		esac
	done
}

change_mtproto_port() {
	echo
	while :; do
		echo -e "请输入新的 ${yellow}Telegram MTProto${none} 端口 [${magenta}1-65535${none}]"
		read -rp "$(echo -e "(当前端口: ${cyan}${mtproto_port}$none):") " new_mtproto_port
		[[ -z "$new_mtproto_port" ]] && error && continue
		if [[ "$new_mtproto_port" == "$mtproto_port" ]]; then
			echo
			echo " 不能跟当前端口一毛一样...."
			error
		elif [[ "$new_mtproto_port" == "$v2ray_port" ]]; then
			echo
			echo " 不能和 V2Ray 端口一毛一样...."
			error
		elif is_valid_port "$new_mtproto_port"; then
			if _check_mtproto_port_conflict "$new_mtproto_port"; then
				echo
				echo
				echo -e "$yellow Telegram MTProto 端口 = $cyan$new_mtproto_port$none"
				echo "----------------------------------------------------------------"
				echo
				pause
				backup_config mtproto_port
				mtproto_port=$new_mtproto_port
				config
				clear
				_mtproto_info
				break
			fi
		else
			error
		fi
	done
}
