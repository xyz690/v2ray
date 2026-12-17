# custom inbounds config
if [[ -f "${_v2ray_custom_dir}/in.json" ]]; then
	custom_config_file="${_v2ray_custom_dir}/in.json"
	sed -i "/\/\/include_in_config/r $custom_config_file" "$v2ray_server_config"
	sed -i "s#//include_in_config#,#" "$v2ray_server_config"
fi
# custom outbounds config
if [[ -f "${_v2ray_custom_dir}/out.json" ]]; then
	custom_config_file="${_v2ray_custom_dir}/out.json"
	sed -i "/\/\/include_out_config/r $custom_config_file" "$v2ray_server_config"
	sed -i "s#//include_out_config#,#" "$v2ray_server_config"
fi
# custom rules
if [[ -f "${_v2ray_custom_dir}/rules.json" ]]; then
	custom_rules_file="${_v2ray_custom_dir}/rules.json"
	sed -i "/\/\/include_rules/r $custom_rules_file" "$v2ray_server_config"
	sed -i "s#//include_rules#,#" "$v2ray_server_config"
fi
