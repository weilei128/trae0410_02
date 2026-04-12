$PORT = "10011"
$SERVER = "root@49.235.161.106"
$APP_NAME = "app-$PORT"
$REMOTE_DIR = "/opt/$APP_NAME"

Write-Host "=== 开始部署端口 $PORT 实例 ===" -ForegroundColor Green

Write-Host "`n[1/8] 后端打包..." -ForegroundColor Cyan
Set-Location backend
mvn clean package -DskipTests
Set-Location ..
Write-Host "后端打包完成" -ForegroundColor Green

Write-Host "`n[2/8] 创建远程目录..." -ForegroundColor Cyan
ssh $SERVER "mkdir -p $REMOTE_DIR/dist $REMOTE_DIR/logs $REMOTE_DIR/frontend-src"
Write-Host "远程目录创建完成" -ForegroundColor Green

Write-Host "`n[3/8] 上传后端jar..." -ForegroundColor Cyan
scp backend/target/user-management-1.0.0.jar "$SERVER`:$REMOTE_DIR/$APP_NAME.jar"
Write-Host "后端jar上传完成" -ForegroundColor Green

Write-Host "`n[4/8] 上传前端源码..." -ForegroundColor Cyan
scp -r frontend/* "$SERVER`:$REMOTE_DIR/frontend-src/"
Write-Host "前端源码上传完成" -ForegroundColor Green

Write-Host "`n[5/8] 服务器上安装Node.js并打包前端..." -ForegroundColor Cyan
ssh $SERVER @"
cd $REMOTE_DIR/frontend-src

if ! command -v node &> /dev/null; then
    echo "安装Node.js..."
    curl -fsSL https://rpm.nodesource.com/setup_18.x | bash -
    yum install -y nodejs
fi

echo "Node版本: \$(node -v)"
echo "npm版本: \$(npm -v)"

npm install
npm run build

cp -rf dist/* $REMOTE_DIR/dist/
echo "前端打包完成"
"@
Write-Host "前端打包完成" -ForegroundColor Green

Write-Host "`n[6/8] 关闭旧进程..." -ForegroundColor Cyan
ssh $SERVER @"
PID=\$(lsof -t -i:$PORT 2>/dev/null)
if [ -n "\$PID" ]; then
    echo "关闭进程 \$PID"
    kill -9 \$PID
    sleep 2
fi
echo "端口 $PORT 已清理"
"@
Write-Host "旧进程关闭完成" -ForegroundColor Green

Write-Host "`n[7/8] 启动后端服务..." -ForegroundColor Cyan
ssh $SERVER @"
cd $REMOTE_DIR
nohup java -jar $APP_NAME.jar --server.port=$PORT > $REMOTE_DIR/logs/$APP_NAME.log 2>&1 &
sleep 5
PID=\$(ps aux | grep $APP_NAME.jar | grep -v grep | awk '{print \$2}')
if [ -n "\$PID" ]; then
    echo "后端启动成功，PID: \$PID"
else
    echo "后端启动失败，查看日志:"
    tail -20 $REMOTE_DIR/logs/$APP_NAME.log
fi
"@
Write-Host "后端启动完成" -ForegroundColor Green

Write-Host "`n[8/8] 配置Nginx..." -ForegroundColor Cyan
ssh $SERVER @"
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
        rewrite ^/$PORT/api/(.*)\$ /\$1 break;
        proxy_pass http://127.0.0.1:$PORT;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
NGINXEOF

nginx -t && systemctl reload nginx
echo "Nginx配置完成"
"@
Write-Host "Nginx配置完成" -ForegroundColor Green

Write-Host "`n=== 部署完成! ===" -ForegroundColor Green
Write-Host "后端地址: http://49.235.161.106:$PORT" -ForegroundColor Yellow
Write-Host "前端地址: http://49.235.161.106/$PORT/" -ForegroundColor Yellow
Write-Host "`n常用命令:" -ForegroundColor Cyan
Write-Host "查看日志: ssh $SERVER 'tail -f $REMOTE_DIR/logs/$APP_NAME.log'"
Write-Host "停止服务: ssh $SERVER 'kill \$(lsof -t -i:$PORT)'"
Write-Host "重启服务: ssh $SERVER 'cd $REMOTE_DIR && kill \$(lsof -t -i:$PORT) && nohup java -jar $APP_NAME.jar --server.port=$PORT > logs/$APP_NAME.log 2>&1 &'"
