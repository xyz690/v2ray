# MTProto config
if [[ $mtproto ]]; then
	mtproto_file_tmp="$(mktemp /tmp/mtproto.json.XXXXXX)"
	render_template "${_config_dir}/server/include/mtproto.json" "$mtproto_file_tmp" \
		"MTPROTO_PORT=${mtproto_port}" \
		"MTPROTO_SECRET=${mtproto_secret}"
	inject_include "$v2ray_server_config" "include_mtproto" "$mtproto_file_tmp"
	rm -rf "$mtproto_file_tmp"
fi
