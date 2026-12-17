# 原子渲染与配置预校验：先写入临时文件并执行 v2ray test，通过后再覆盖正式配置，避免改坏线上服务

_orig_server_config="$v2ray_server_config"
_orig_client_config="$v2ray_client_config"
_tmp_server_config="${_orig_server_config%.json}.tmp.$$.json"
_tmp_client_config="${_orig_client_config%.json}.tmp.$$.json"

mkdir -p "$(dirname "$_orig_server_config")" "$(dirname "$_orig_client_config")"

v2ray_server_config="$_tmp_server_config"
v2ray_client_config="$_tmp_client_config"

# vmess / vless 主配置
_load vmess-config.sh
# ss
_load ss-config.sh
# socks
_load socks-config.sh
# mtproto
_load mtproto-config.sh
# ban domain
_load ban_xx.sh
# ban bt
_load ban_bt.sh
# ban ad
_load ban_ad.sh
# custom config
_load custom_config.sh

v2ray_server_config="$_orig_server_config"
v2ray_client_config="$_orig_client_config"

if ! _test_err="$(v2ray_test_config "$_tmp_server_config" 2>&1)"; then
	rm -f "$_tmp_server_config" "$_tmp_client_config"
	echo
	echo -e "$red 配置文件校验失败！已保留原有配置，未重启 V2Ray。$none"
	[[ -n "$_test_err" ]] && echo "$_test_err"
	echo
	unset _orig_server_config _orig_client_config _tmp_server_config _tmp_client_config _test_err
	exit 1
fi

mv -f "$_tmp_server_config" "$v2ray_server_config"
mv -f "$_tmp_client_config" "$v2ray_client_config"

unset _orig_server_config _orig_client_config _tmp_server_config _tmp_client_config _test_err
