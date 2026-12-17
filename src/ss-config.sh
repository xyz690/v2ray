# shadowsocks config
if [[ $shadowsocks ]]; then
	ss_file_tmp="$(mktemp /tmp/ss.json.XXXXXX)"
	render_template "${_config_dir}/server/include/ss.json" "$ss_file_tmp" \
		"SS_PORT=${ssport}" \
		"SS_CIPHERS=${ssciphers}" \
		"SS_PASS=${sspass}"
	inject_include "$v2ray_server_config" "include_ss" "$ss_file_tmp"
	rm -rf "$ss_file_tmp"
fi
