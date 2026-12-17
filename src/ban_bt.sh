# ban bt
if [[ $ban_bt ]]; then
	inject_include "$v2ray_server_config" "include_ban_bt" "${_config_dir}/server/include/bt.json"
fi
