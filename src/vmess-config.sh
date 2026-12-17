# 使用传输协议数据表与具名占位符渲染服务端和客户端配置

_srv_tpl="$(transport_server_tpl "$v2ray_transport")"
_cli_tpl="$(transport_client_tpl "$v2ray_transport")"
_header_type="$(transport_header "$v2ray_transport")"

v2ray_server_config_file="${_config_dir}/server/${_srv_tpl}.json"
v2ray_client_config_file="${_config_dir}/client/${_cli_tpl}.json"

_multi_port=""
if transport_is_dynamic "$v2ray_transport"; then
	_multi_port="${v2ray_dynamicPort_start}-${v2ray_dynamicPort_end}"
fi

_render_path=""
[[ $is_path ]] && _render_path="$path"

# 渲染服务端主配置
render_template "$v2ray_server_config_file" "$v2ray_server_config" \
	"V2RAY_PORT=${v2ray_port}" \
	"V2RAY_ID=${v2ray_id}" \
	"V2RAY_ALTER_ID=${alterId}" \
	"DYNAMIC_PORT=${_multi_port}" \
	"V2RAY_DOMAIN=${domain:-}" \
	"V2RAY_PATH=${_render_path}" \
	"HEADER_TYPE=${_header_type}"

# 渲染客户端配置
[[ -z $ip ]] && get_ip
if transport_is_tls "$v2ray_transport"; then
	_client_addr="$domain"
	_client_port="443"
else
	_client_addr="$ip"
	_client_port="$v2ray_port"
fi

render_template "$v2ray_client_config_file" "$v2ray_client_config" \
	"V2RAY_ADDRESS=${_client_addr}" \
	"V2RAY_PORT=${_client_port}" \
	"V2RAY_ID=${v2ray_id}" \
	"V2RAY_ALTER_ID=${alterId}" \
	"V2RAY_PATH=${_render_path}" \
	"HEADER_TYPE=${_header_type}"

unset _srv_tpl _cli_tpl _header_type _multi_port _render_path _client_addr _client_port
