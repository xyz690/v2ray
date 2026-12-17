# ban ad
if [[ $ban_ad ]]; then
	ban_ad_file="${_config_dir}/server/include/ad.json"
	sed -i "/\/\/include_ban_ad/r $ban_ad_file" "$v2ray_server_config"
	sed -i "s#//include_ban_ad#,#" "$v2ray_server_config"
fi
