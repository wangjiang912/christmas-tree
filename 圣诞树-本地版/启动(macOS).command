#!/bin/bash
# 双击运行：用系统自带的 Python / Ruby / PHP 起一个本地服务，然后打开浏览器。
# localhost 属于安全上下文，摄像头权限正常，手势识别可以启用。

cd "$(dirname "$0")" || exit 1
PORT=8123

start_server() {
    if command -v python3 >/dev/null 2>&1; then
        python3 -m http.server "$PORT"
    elif command -v ruby >/dev/null 2>&1; then
        ruby -run -e httpd . -p "$PORT"
    elif command -v php >/dev/null 2>&1; then
        php -S "localhost:$PORT"
    else
        return 1
    fi
}

if ! start_server >/dev/null 2>&1 &
then
    echo "没有找到可用的本地服务器，直接用浏览器打开 index.html。"
    open "index.html"
    exit 0
fi

SERVER_PID=$!
trap 'kill $SERVER_PID 2>/dev/null' EXIT

sleep 1
open "http://localhost:$PORT/"

echo ""
echo "  圣诞树已运行： http://localhost:$PORT/"
echo "  关掉这个终端窗口即可停止服务。"
echo ""

wait $SERVER_PID
