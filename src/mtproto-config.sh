# MTProto config
if [[ $mtproto ]]; then
	mtproto_file="${_config_dir}/server/include/mtproto.json"
	mtproto_file_tmp="$(mktemp /tmp/mtproto.json.XXXXXX)"
	cp -f "$mtproto_file" "$mtproto_file_tmp"
	sed -i "s|6666|$(_sed_escape "$mtproto_port")|; s|bb8a7fbd7190e345024845f07373ec48|$(_sed_escape "$mtproto_secret")|" "$mtproto_file_tmp"
	sed -i "/\/\/include_mtproto/r $mtproto_file_tmp" "$v2ray_server_config"
	sed -i "s#//include_mtproto#,#" "$v2ray_server_config"
	rm -rf "$mtproto_file_tmp"
fi
