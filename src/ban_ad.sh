# ban ad
if [[ $ban_ad ]]; then
	inject_include "$v2ray_server_config" "include_ban_ad" "${_config_dir}/server/include/ad.json"
fi
