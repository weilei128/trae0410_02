#!/bin/bash

# 端口 10013 实例启动脚本
PORT=10013
BASE_DIR="/opt/apps/port${PORT}"
JAR_FILE="${BASE_DIR}/backend/app-${PORT}.jar"
LOG_FILE="${BASE_DIR}/logs/app-${PORT}.log"
PID_FILE="${BASE_DIR}/app-${PORT}.pid"

echo "=========================================="
echo "  启动服务 - 端口 ${PORT}"
echo "=========================================="

# 检查 jar 文件是否存在
if [ ! -f "$JAR_FILE" ]; then
    echo "错误: JAR 文件不存在: $JAR_FILE"
    exit 1
fi

# 停止已存在的进程
echo "[1/3] 检查并停止占用 ${PORT} 端口的旧进程..."
if [ -f "$PID_FILE" ]; then
    OLD_PID=$(cat "$PID_FILE")
    if ps -p "$OLD_PID" > /dev/null 2>&1; then
        echo "  停止旧进程 PID: $OLD_PID"
        kill "$OLD_PID"
        sleep 2
    fi
    rm -f "$PID_FILE"
fi

# 使用 lsof 查找并杀死占用端口的进程
PIDS=$(lsof -ti :${PORT} 2>/dev/null)
if [ -n "$PIDS" ]; then
    echo "  发现占用端口 ${PORT} 的进程: $PIDS"
    kill -9 $PIDS 2>/dev/null
    sleep 1
fi

# 启动新进程
echo "[2/3] 启动新进程..."
nohup java -Djava.net.preferIPv4Stack=true -Dserver.port=${PORT} -Dserver.address=0.0.0.0 -jar "$JAR_FILE" > "$LOG_FILE" 2>&1 &
NEW_PID=$!
echo $NEW_PID > "$PID_FILE"

echo "[3/3] 等待服务启动..."
sleep 3

# 检查是否启动成功
if ps -p "$NEW_PID" > /dev/null 2>&1; then
    echo ""
    echo "=========================================="
    echo "  服务启动成功！"
    echo "  端口: ${PORT}"
    echo "  PID: $NEW_PID"
    echo "  日志: $LOG_FILE"
    echo "=========================================="
    echo ""
    echo "常用命令:"
    echo "  查看日志: tail -f $LOG_FILE"
    echo "  停止服务: bash ${BASE_DIR}/stop.sh"
    echo "  重启服务: bash ${BASE_DIR}/restart.sh"
else
    echo "错误: 服务启动失败，请检查日志"
    exit 1
fi
