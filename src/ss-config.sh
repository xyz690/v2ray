# shadowsocks config
if [[ $shadowsocks ]]; then
	ss_file="${_config_dir}/server/include/ss.json"
	ss_file_tmp="$(mktemp /tmp/ss.json.XXXXXX)"
	cp -f "$ss_file" "$ss_file_tmp"
	sed -i "s|6666|$(_sed_escape "$ssport")|; s|chacha20-ietf|$(_sed_escape "$ssciphers")|; s|233blog.com|$(_sed_escape "$sspass")|" "$ss_file_tmp"
	sed -i "/\/\/include_ss/r $ss_file_tmp" "$v2ray_server_config"
	sed -i "s#//include_ss#,#" "$v2ray_server_config"
	rm -rf "$ss_file_tmp"
fi
