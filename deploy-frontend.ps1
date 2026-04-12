$PORT = "10012"
$BACKEND_PORT = "20012"
$SERVER = "49.235.161.106"
$USER = "root"
$REMOTE_DIR = "/opt/app/$PORT"
$NGINX_CONF = "/etc/nginx/conf.d/app-$PORT.conf"

$NVM_HOME = "$env:USERPROFILE\AppData\Roaming\nvm"
$NVM_SYMLINK = "$env:USERPROFILE\AppData\Roaming\nodejs"
$NODE_PATH = "$NVM_HOME\v18.20.8"
$env:PATH = "$NODE_PATH;$NVM_SYMLINK;$NVM_HOME;$env:PATH"

Write-Host "=== Frontend Deployment for Port $PORT ===" -ForegroundColor Green

Write-Host "[1/4] Building frontend..." -ForegroundColor Yellow
Set-Location "$PSScriptRoot/frontend"
& "$NODE_PATH\npm.cmd" install
& "$NODE_PATH\npm.cmd" run build
if (-not (Test-Path "dist")) {
    Write-Host "Build failed! dist directory not found." -ForegroundColor Red
    exit 1
}
Write-Host "Build completed successfully!" -ForegroundColor Green

Write-Host "[2/4] Creating remote directory..." -ForegroundColor Yellow
ssh ${USER}@${SERVER} "mkdir -p $REMOTE_DIR/dist"

Write-Host "[3/4] Uploading dist to server..." -ForegroundColor Yellow
scp -r dist/* ${USER}@${SERVER}:${REMOTE_DIR}/dist/

Write-Host "[4/4] Configuring Nginx..." -ForegroundColor Yellow
$nginxConfig = @"
server {
    listen $PORT;
    server_name _;
    
    root $REMOTE_DIR/dist;
    index index.html;
    
    location / {
        try_files `$uri `$uri/ /index.html;
    }
    
    location /api {
        proxy_pass http://127.0.0.1:${BACKEND_PORT};
        proxy_set_header Host `$host;
        proxy_set_header X-Real-IP `$remote_addr;
        proxy_set_header X-Forwarded-For `$proxy_add_x_forwarded_for;
    }
    
    access_log /var/log/nginx/app-${PORT}.access.log;
    error_log /var/log/nginx/app-${PORT}.error.log;
}
"@

ssh ${USER}@${SERVER} "echo '$nginxConfig' > $NGINX_CONF"

Write-Host "Testing Nginx configuration..." -ForegroundColor Yellow
ssh ${USER}@${SERVER} "nginx -t"

Write-Host "Reloading Nginx..." -ForegroundColor Yellow
ssh ${USER}@${SERVER} "nginx -s reload || systemctl reload nginx || service nginx reload"

Write-Host "=== Frontend Deployment Completed! ===" -ForegroundColor Green
Write-Host "Access: http://${SERVER}:${PORT}" -ForegroundColor Cyan
