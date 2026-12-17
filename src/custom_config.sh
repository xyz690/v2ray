# custom config snippets
if [[ -f "${_v2ray_custom_dir}/in.json" ]]; then
	inject_include "$v2ray_server_config" "include_in_config" "${_v2ray_custom_dir}/in.json"
fi
if [[ -f "${_v2ray_custom_dir}/out.json" ]]; then
	inject_include "$v2ray_server_config" "include_out_config" "${_v2ray_custom_dir}/out.json"
fi
if [[ -f "${_v2ray_custom_dir}/rules.json" ]]; then
	inject_include "$v2ray_server_config" "include_rules" "${_v2ray_custom_dir}/rules.json"
fi
