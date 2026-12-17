# Socks config
if [[ $socks ]]; then
	socks_file="${_config_dir}/server/include/socks.json"
	socks_file_tmp="$(mktemp /tmp/socks.json.XXXXXX)"
	cp -f "$socks_file" "$socks_file_tmp"
	sed -i "s|6666|$(_sed_escape "$socks_port")|; s|233v2.com|$(_sed_escape "$socks_username")|; s|233blog.com|$(_sed_escape "$socks_userpass")|" "$socks_file_tmp"
	sed -i "/\/\/include_socks/r $socks_file_tmp" "$v2ray_server_config"
	sed -i "s#//include_socks#,#" "$v2ray_server_config"
	rm -rf "$socks_file_tmp"
fi
