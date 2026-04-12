#!/bin/bash

# 端口 10013 实例停止脚本
PORT=10013
BASE_DIR="/opt/apps/port${PORT}"
PID_FILE="${BASE_DIR}/app-${PORT}.pid"

echo "=========================================="
echo "  停止服务 - 端口 ${PORT}"
echo "=========================================="

# 从 PID 文件停止
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if ps -p "$PID" > /dev/null 2>&1; then
        echo "停止进程 PID: $PID"
        kill "$PID"
        sleep 2
        # 强制终止
        if ps -p "$PID" > /dev/null 2>&1; then
            echo "强制终止进程..."
            kill -9 "$PID"
        fi
        echo "服务已停止"
    else
        echo "进程 $PID 不存在"
    fi
    rm -f "$PID_FILE"
else
    echo "PID 文件不存在，尝试查找占用端口 ${PORT} 的进程..."
fi

# 使用 lsof 查找并杀死占用端口的进程
PIDS=$(lsof -ti :${PORT} 2>/dev/null)
if [ -n "$PIDS" ]; then
    echo "发现占用端口 ${PORT} 的进程: $PIDS"
    kill -9 $PIDS 2>/dev/null
    echo "已终止占用端口的进程"
else
    echo "端口 ${PORT} 未被占用"
fi

echo "=========================================="
echo "  停止完成"
echo "=========================================="
