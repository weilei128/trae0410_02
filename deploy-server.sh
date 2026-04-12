#!/bin/bash
PORT=10011
APP_NAME=app-$PORT
REMOTE_DIR=/opt/$APP_NAME

echo "=== 开始服务器端部署 ==="

cd $REMOTE_DIR

echo "[1] 解压前端源码..."
tar -xzf frontend.tar.gz -C frontend-src

echo "[2] 安装Node.js..."
if ! command -v node &> /dev/null; then
    curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
    yum install -y nodejs
fi

echo "Node版本: $(node -v)"
echo "npm版本: $(npm -v)"

echo "[3] 安装依赖并打包前端..."
cd $REMOTE_DIR/frontend-src
npm install
npm run build

cp -rf dist/* $REMOTE_DIR/dist/
echo "前端打包完成"
ls -la $REMOTE_DIR/dist/

echo "[4] 关闭占用端口$PORT的旧进程..."
PID=$(lsof -t -i:$PORT 2>/dev/null)
if [ -n "$PID" ]; then
    echo "关闭进程 $PID"
    kill -9 $PID
    sleep 2
fi
echo "端口$PORT已清理"

echo "[5] 启动后端服务..."
cd $REMOTE_DIR
nohup java -jar $APP_NAME.jar --server.port=$PORT > $REMOTE_DIR/logs/$APP_NAME.log 2>&1 &
sleep 5

PID=$(ps aux | grep $APP_NAME.jar | grep -v grep | awk '{print $2}')
if [ -n "$PID" ]; then
    echo "后端启动成功，PID: $PID"
    curl -s http://127.0.0.1:$PORT/api/users
else
    echo "后端启动失败，查看日志:"
    tail -20 $REMOTE_DIR/logs/$APP_NAME.log
fi

echo "[6] 配置Nginx..."
cat > /etc/nginx/conf.d/$APP_NAME.conf << NGINXEOF
server {
    listen 80;
    server_name localhost;

    location /$PORT/ {
        alias $REMOTE_DIR/dist/;
        index index.html;
        try_files \$uri \$uri/ /$PORT/index.html;
    }

    location /$PORT/api/ {
        rewrite ^/$PORT/api/(.*)$ /\$1 break;
        proxy_pass http://127.0.0.1:$PORT;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
NGINXEOF

nginx -t && systemctl reload nginx
echo "Nginx配置完成"

echo ""
echo "=== 部署完成! ==="
echo "后端地址: http://49.235.161.106:$PORT"
echo "前端地址: http://49.235.161.106/$PORT/"
