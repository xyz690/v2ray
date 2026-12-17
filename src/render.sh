# 声明式模板渲染与配置片段注入工具（替代行号 sed，支持特殊字符安全替换）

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
