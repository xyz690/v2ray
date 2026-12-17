# backup.conf 读写管理（按键名安全更新，取代易碎的行号 sed）

# 按键名更新 backup.conf 中的单个键值
# 说明: 普通安全值按原样 key=value 写入以保持与旧版文件逐字节一致；
#       含空格或 shell 元字符的值使用 printf %q 转义，保证后续 source 安全。
# 参数: $1 键名  $2 新值  $3 可选文件路径（默认 $backup）
backup_set() {
	local key=$1
	local raw_val=$2
	local file=${3:-$backup}
	local formatted_val

	if [[ -z "$raw_val" ]]; then
		formatted_val=""
	elif [[ "$raw_val" =~ ^[A-Za-z0-9._:/@+-]+$ ]]; then
		formatted_val="$raw_val"
	else
		printf -v formatted_val '%q' "$raw_val"
	fi

	if [[ -f "$file" ]] && grep -q "^${key}=" "$file"; then
		local escaped
		escaped="$(_sed_escape "$formatted_val")"
		sed -i "s|^${key}=.*|${key}=${escaped}|" "$file"
	else
		# 若旧文件末尾缺少换行符，先补换行再追加，避免与最后一行拼接
		if [[ -s "$file" ]] && [[ -n "$(tail -c 1 "$file")" ]]; then
			printf '\n' >>"$file"
		fi
		printf '%s=%s\n' "$key" "$formatted_val" >>"$file"
	fi
}

# 首次安装时将当前安装变量批量写入 backup.conf（取代 install.sh 中的行号 sed）
backup_init_install() {
	backup_set v2ray_transport "$v2ray_transport"
	backup_set v2ray_port "$v2ray_port"
	backup_set v2ray_id "$uuid"
	if transport_is_dynamic "$v2ray_transport"; then
		backup_set v2ray_dynamicPort_start "$v2ray_dynamic_port_start_input"
		backup_set v2ray_dynamicPort_end "$v2ray_dynamic_port_end_input"
	fi
	if [[ $shadowsocks ]]; then
		backup_set shadowsocks true
		backup_set ssport "$ssport"
		backup_set sspass "$sspass"
		backup_set ssciphers "$ssciphers"
	fi
	if transport_is_tls "$v2ray_transport"; then
		backup_set domain "$domain"
	fi
	[[ $caddy ]] && backup_set caddy true
	[[ $ban_ad ]] && backup_set ban_ad true
	if [[ $is_path ]]; then
		backup_set path_status true
		backup_set path "$path"
		backup_set proxy_site "$proxy_site"
	fi
}

# 管理脚本修改单项配置后同步更新 backup.conf（完全兼容旧版全部 key 参数）
# 参数: $@ 一个或多个键标识（如 v2ray_port、+ss、-ad 等）
backup_config() {
	local key
	for key in "$@"; do
		case "$key" in
		v2ray_transport)
			backup_set v2ray_transport "$v2ray_transport_opt"
			;;
		v2ray_port)
			backup_set v2ray_port "$v2ray_port_opt"
			;;
		uuid)
			backup_set v2ray_id "$uuid"
			;;
		alterId)
			backup_set alterId "$new_alterId"
			;;
		v2ray_dynamicPort_start)
			backup_set v2ray_dynamicPort_start "$v2ray_dynamic_port_start_input"
			;;
		v2ray_dynamicPort_end)
			backup_set v2ray_dynamicPort_end "$v2ray_dynamic_port_end_input"
			;;
		domain)
			backup_set domain "$new_domain"
			;;
		caddy)
			backup_set caddy true
			;;
		+ss)
			backup_set shadowsocks true
			backup_set ssport "$new_ssport"
			backup_set sspass "$new_sspass"
			backup_set ssciphers "$new_ssciphers"
			;;
		-ss)
			backup_set shadowsocks ""
			;;
		ssport)
			backup_set ssport "$new_ssport"
			;;
		sspass)
			backup_set sspass "$new_sspass"
			;;
		ssciphers)
			backup_set ssciphers "$new_ssciphers"
			;;
		+ad)
			backup_set ban_ad true
			;;
		-ad)
			backup_set ban_ad ""
			;;
		+path)
			backup_set path_status true
			backup_set path "$new_path"
			backup_set proxy_site "$new_proxy_site"
			;;
		-path)
			backup_set path_status ""
			;;
		path)
			backup_set path "$new_path"
			;;
		proxy_site)
			backup_set proxy_site "$new_proxy_site"
			;;
		+socks)
			backup_set socks true
			backup_set socks_port "$new_socks_port"
			backup_set socks_username "$new_socks_username"
			backup_set socks_userpass "$new_socks_userpass"
			;;
		-socks)
			backup_set socks ""
			;;
		socks_port)
			backup_set socks_port "$new_socks_port"
			;;
		socks_username)
			backup_set socks_username "$new_socks_username"
			;;
		socks_userpass)
			backup_set socks_userpass "$new_socks_userpass"
			;;
		+mtproto)
			backup_set mtproto true
			backup_set mtproto_port "$new_mtproto_port"
			backup_set mtproto_secret "$new_mtproto_secret"
			;;
		-mtproto)
			backup_set mtproto ""
			;;
		mtproto_port)
			backup_set mtproto_port "$new_mtproto_port"
			;;
		mtproto_secret)
			backup_set mtproto_secret "$new_mtproto_secret"
			;;
		+bt)
			backup_set ban_bt true
			;;
		-bt)
			backup_set ban_bt ""
			;;
		esac
	done
}
