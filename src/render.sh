# 声明式模板渲染、配置片段注入与配置预校验工具

# 使用 __KEY__ 占位符将模板文件渲染到目标路径
# 参数: $1 源模板路径  $2 目标文件路径  其余为 KEY=VALUE 对
render_template() {
	local src=$1 dst=$2
	shift 2
	local expr=() kv key val
	for kv in "$@"; do
		key="${kv%%=*}"
		val="$(_sed_escape "${kv#*=}")"
		expr+=(-e "s|__${key}__|${val}|g")
	done
	if [[ ${#expr[@]} -eq 0 ]]; then
		cp -f "$src" "$dst"
	else
		sed "${expr[@]}" "$src" >"$dst"
	fi
}

# 将片段文件注入目标 JSON 的 //include_<marker> 锚点处，并将锚点替换为逗号
# 参数: $1 目标文件  $2 锚点名（不含 //，如 include_ss）  $3 片段文件路径
inject_include() {
	local target=$1 marker=$2 snippet=$3
	sed -i "/\/\/${marker}/r ${snippet}" "$target"
	sed -i "s#//${marker}#,#" "$target"
}

# 使用已安装的 V2Ray 可执行文件预校验服务端配置文件语法与结构
# 兼容 V2Ray v5 (`test -c`) 与 v4 (`-test -config`)
# 参数: $1 待校验的 JSON 文件路径
# 返回: 0 合法 / 非 0 非法
v2ray_test_config() {
	local cfg=$1
	if [[ ! -x "$_v2ray_bin" ]]; then
		return 0
	fi
	if [[ -n "${v2ray_ver_v5:-}" ]]; then
		"$_v2ray_bin" test -c "$cfg" >/dev/null 2>&1
	else
		"$_v2ray_bin" -test -config "$cfg" >/dev/null 2>&1 || "$_v2ray_bin" test -c "$cfg" >/dev/null 2>&1
	fi
}
