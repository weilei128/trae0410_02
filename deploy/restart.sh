#!/bin/bash

# 端口 10013 实例重启脚本
PORT=10013
BASE_DIR="/opt/apps/port${PORT}"

echo "=========================================="
echo "  重启服务 - 端口 ${PORT}"
echo "=========================================="

# 先停止
bash "${BASE_DIR}/stop.sh"

echo ""
echo "等待 2 秒..."
sleep 2

echo ""
# 再启动
bash "${BASE_DIR}/start.sh"
