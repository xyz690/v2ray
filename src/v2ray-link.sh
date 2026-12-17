# V2Ray 配置信息展示、客户端链接、分享 URL 与二维码生成

get_transport_args() {
	_load v2ray-info.sh
	_v2_args
}

create_vmess_URL_config() {
	[[ -z $net ]] && get_transport_args

	if [[ $v2ray_transport == [45] ]]; then
		cat >"$_vmess_qr_file" <<-EOF
			{
				"v": "2",
				"ps": "name_${domain}",
				"add": "${domain}",
				"port": "443",
				"id": "${v2ray_id}",
				"aid": "${alterId}",
				"net": "${net}",
				"type": "none",
				"host": "${domain}",
				"path": "$_path",
				"tls": "tls"
			}
		EOF
	elif [[ $v2ray_transport == 33 ]]; then
		cat >"$_vmess_qr_file" <<-EOF
			vless://${v2ray_id}@${domain}:443?encryption=none&security=tls&sni=${domain}&type=ws&host=${domain}&path=${_path}#233v2_${domain}
		EOF
	else
		[[ -z $ip ]] && get_ip
		cat >"$_vmess_qr_file" <<-EOF
			{
				"v": "2",
				"ps": "name_${ip}",
				"add": "${ip}",
				"port": "${v2ray_port}",
				"id": "${v2ray_id}",
				"aid": "${alterId}",
				"net": "${net}",
				"type": "${header}",
				"host": "${host}",
				"path": "",
				"tls": ""
			}
		EOF
	fi
}

view_v2ray_config_info() {
	_load v2ray-info.sh
	_v2_args
	_v2_info
}

download_v2ray_config_ask() {
	echo
	while :; do
		echo -e "是否需要 下载 V2Ray 配置 / 生成配置信息链接 / 生成二维码链接 [${magenta}Y/N$none]"
		read -rp "$(echo -e "默认 [${cyan}N$none]:")" y_n
		[[ -z $y_n ]] && y_n="n"
		if [[ $y_n == [Yy] ]]; then
			download_v2ray_config
			break
		elif [[ $y_n == [Nn] ]]; then
			break
		else
			error
		fi
	done
}

download_v2ray_config() {
	while :; do
		echo
		echo -e "$yellow 1. $none直接下载 V2Ray 客户端配置文件(仅支持 Xshell)"
		echo
		echo -e "$yellow 2. $none生成 V2Ray 客户端配置文件下载链接"
		echo
		echo -e "$yellow 3. $none生成 V2Ray 配置信息链接"
		echo
		echo -e "$yellow 4. $none生成 V2Ray 配置二维码链接"
		echo
		read -rp "$(echo -e "请选择 [${magenta}1-4$none]:")" other_opt
		if [[ -z $other_opt ]]; then
			error
		else
			case $other_opt in
			1)
				get_v2ray_config
				break
				;;
			2)
				get_v2ray_config_link
				break
				;;
			3)
				get_v2ray_config_info_link
				break
				;;
			4)
				get_v2ray_config_qr_link
				break
				;;
			*)
				error
				;;
			esac
		fi
	done
}

get_v2ray_config() {
	config
	echo
	echo " 如果你当前使用的 SSH 客户端不是 Xshell 的话...下载 V2Ray 客户端配置文件将会出现卡死情况"
	echo
	local tmpfile=""
	while :; do
		read -rp "$(echo -e "不要BB...哥就是在使用 Xshell [${magenta}Y$none]:")" is_xshell
		if [[ -z $is_xshell ]]; then
			error
		elif [[ $is_xshell == [yY] ]]; then
			echo
			echo "开始下载....请选择 V2Ray 客户端配置文件保存位置"
			echo
			tmpfile="/tmp/233blog_v2ray_config_$RANDOM.json"
			cp -f "$v2ray_client_config" "$tmpfile"
			sz "$tmpfile"
			echo
			echo
			echo -e "$green 下载完成咯...$none"
			echo
			echo -e "$yellow SOCKS 监听端口 = ${cyan}2333${none}"
			echo
			echo -e "${yellow} HTTP 监听端口 = ${cyan}6666$none"
			echo
			echo "V2Ray 客户端使用教程: https://git.io/v2ray-client"
			echo
			break
		else
			error
		fi
	done
	[[ -n $tmpfile && -f $tmpfile ]] && rm -rf "$tmpfile"
}

get_v2ray_config_link() {
	_load client_file.sh
	_get_client_file
}

create_v2ray_config_text() {
	get_transport_args

	echo
	echo
	echo "---------- V2Ray 配置信息 -------------"
	if [[ $v2ray_transport == [45] ]]; then
		if [[ ! $caddy ]]; then
			echo
			echo " 警告！请自行配置 TLS...教程: https://233v2.com/post/3/"
		fi
		echo
		echo "地址 (Address) = ${domain}"
		echo
		echo "端口 (Port) = 443"
		echo
		echo "用户ID (User ID / UUID) = ${v2ray_id}"
		echo
		echo "额外ID (Alter Id) = ${alterId}"
		echo
		echo "传输协议 (Network) = ${net}"
		echo
		echo "伪装类型 (header type) = ${header}"
		echo
		echo "伪装域名 (host) = ${domain}"
		echo
		echo "路径 (path) = ${_path}"
		echo
		echo "底层传输安全 (TLS) = tls"
		echo
		if [[ $ban_ad ]]; then
			echo " 备注: 广告拦截已开启.."
			echo
		fi
	elif [[ $v2ray_transport == 33 ]]; then
		echo
		echo '---提示..这是 VLESS 服务器配置---'
		echo
		echo "地址 (Address) = ${domain}"
		echo
		echo "端口 (Port) = 443"
		echo
		echo "用户ID (User ID / UUID) = ${v2ray_id}"
		echo
		echo "流控 (Flow) = 空"
		echo
		echo "加密 (Encryption) = none"
		echo
		echo "传输协议 (Network) = ${net}"
		echo
		echo "伪装类型 (header type) = ${header}"
		echo
		echo "伪装域名 (host) = ${domain}"
		echo
		echo "路径 (path) = ${_path}"
		echo
		echo "底层传输安全 (TLS) = tls"
		echo
		if [[ $ban_ad ]]; then
			echo " 备注: 广告拦截已开启.."
			echo
		fi
	else
		[[ -z $ip ]] && get_ip
		echo
		echo "地址 (Address) = ${ip}"
		echo
		echo "端口 (Port) = $v2ray_port"
		echo
		echo "用户ID (User ID / UUID) = ${v2ray_id}"
		echo
		echo "额外ID (Alter Id) = ${alterId}"
		echo
		echo "传输协议 (Network) = ${net}"
		echo
		echo "伪装类型 (header type) = ${header}"
		echo
	fi
	if transport_is_dynamic "$v2ray_transport" && [[ $ban_ad ]]; then
		echo "备注: 动态端口已启用...广告拦截已开启..."
		echo
	elif transport_is_dynamic "$v2ray_transport"; then
		echo "备注: 动态端口已启用..."
		echo
	elif [[ $ban_ad ]]; then
		echo "备注: 广告拦截已开启.."
		echo
	fi
	echo "---------- END -------------"
	echo
	echo "V2Ray 客户端使用教程: https://git.io/v2ray-client"
	echo
}

get_v2ray_config_info_link() {
	echo
	echo -e "$green 正在生成链接.... 稍等片刻即可....$none"
	echo
	create_v2ray_config_text >/tmp/233blog_v2ray.txt
	local random
	local link
	random="$(echo "$RANDOM-$RANDOM-$RANDOM" | base64 -w 0)"
	link="$(curl -s --upload-file /tmp/233blog_v2ray.txt "https://transfer.sh/${random}_233v2_v2ray.txt")"
	if [[ $link ]]; then
		echo
		echo "---------- V2Ray 配置信息链接-------------"
		echo
		echo -e "$yellow 链接 = $cyan$link$none"
		echo
		echo -e " V2Ray 客户端使用教程: https://git.io/v2ray-client"
		echo
		echo "备注...链接将在 14 天后失效..."
		echo
		echo "提醒...请不要把链接分享出去...除非你有特别的理由...."
		echo
	else
		echo
		echo -e "$red 哎呀呀呀...出错咯...请重试$none"
		echo
	fi
	rm -rf /tmp/233blog_v2ray.txt
}

get_v2ray_config_qr_link() {
	create_vmess_URL_config
	_load qr.sh
	_qr_create
}

get_v2ray_vmess_URL_link() {
	create_vmess_URL_config
	local vmess
	if [[ $v2ray_transport == 33 ]]; then
		vmess="$(cat "$_vmess_qr_file")"
	else
		vmess="vmess://$(base64 -w 0 "$_vmess_qr_file")"
	fi
	echo
	echo "---------- V2Ray vmess URL / V2RayNG v0.4.1+ / V2RayN v2.1+ / 仅适合部分客户端 -------------"
	echo
	echo -e "${cyan}${vmess}${none}"
	echo
	echo -e "${yellow}速度慢?怕被墙?..推荐使用JMS CN2 GIA高速线路: ${cyan}https://www.itblogcn.com/article/1012.html${none}"
	echo
	rm -rf "$_vmess_qr_file"
}
