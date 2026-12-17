# Socks config
if [[ $socks ]]; then
	socks_file_tmp="$(mktemp /tmp/socks.json.XXXXXX)"
	render_template "${_config_dir}/server/include/socks.json" "$socks_file_tmp" \
		"SOCKS_PORT=${socks_port}" \
		"SOCKS_USER=${socks_username}" \
		"SOCKS_PASS=${socks_userpass}"
	inject_include "$v2ray_server_config" "include_socks" "$socks_file_tmp"
	rm -rf "$socks_file_tmp"
fi
