#!/bin/bash

# 端口 10013 实例日志查看脚本
PORT=10013
BASE_DIR="/opt/apps/port${PORT}"
LOG_FILE="${BASE_DIR}/logs/app-${PORT}.log"

if [ "$1" == "-f" ] || [ "$1" == "--follow" ]; then
    echo "正在实时查看日志 (按 Ctrl+C 退出)..."
    tail -f "$LOG_FILE"
else
    echo "=========================================="
    echo "  日志文件 - 端口 ${PORT}"
    echo "  路径: $LOG_FILE"
    echo "=========================================="
    echo ""
    tail -n 100 "$LOG_FILE"
    echo ""
    echo "=========================================="
    echo "提示: 使用 -f 参数实时查看日志"
    echo "  bash logs.sh -f"
    echo "=========================================="
fi
