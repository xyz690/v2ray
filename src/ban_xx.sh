# ban domain
ban_xx_file="${_config_dir}/server/include/ban.json"
sed -i "/\/\/include_ban_xx/r $ban_xx_file" "$v2ray_server_config"
sed -i "s#//include_ban_xx#,#" "$v2ray_server_config"
