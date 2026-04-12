param(
    [Parameter(Position=0)]
    [ValidateSet("deploy", "start", "stop", "restart", "logs", "status")]
    [string]$Action = "deploy"
)

$PORT = "10012"
$BACKEND_PORT = "20012"
$SERVER = "49.235.161.106"
$USER = "root"
$REMOTE_DIR = "/opt/app/$PORT"
$JAR_NAME = "app-$PORT.jar"
$LOG_FILE = "/opt/app/$PORT/app-$PORT.log"
$PID_FILE = "/opt/app/$PORT/app-$PORT.pid"

function Deploy-Backend {
    Write-Host "=== Backend Deployment for Port $PORT ===" -ForegroundColor Green
    
    Write-Host "[1/4] Building backend JAR..." -ForegroundColor Yellow
    Set-Location "$PSScriptRoot/backend"
    
    $MAVEN_HOME = "D:\soft\apache-maven-3.6.1"
    $env:Path = "$MAVEN_HOME\bin;$env:Path"
    
    & "$MAVEN_HOME\bin\mvn.cmd" clean package -DskipTests
    if (-not (Test-Path "target/user-management-1.0.0.jar")) {
        Write-Host "Build failed! JAR file not found." -ForegroundColor Red
        exit 1
    }
    Write-Host "Build completed successfully!" -ForegroundColor Green
    
    Write-Host "[2/4] Creating remote directory..." -ForegroundColor Yellow
    ssh ${USER}@${SERVER} "mkdir -p $REMOTE_DIR"
    
    Write-Host "[3/4] Stopping old process on port ${BACKEND_PORT}..." -ForegroundColor Yellow
    ssh ${USER}@${SERVER} @"
        if [ -f $PID_FILE ]; then
            PID=\`$(cat $PID_FILE)
            if kill -0 \$PID 2>/dev/null; then
                kill \$PID
                echo 'Stopped process \$PID'
            fi
            rm -f $PID_FILE
        fi
        # Also kill any process on port ${BACKEND_PORT}
        PORT_PID=\`$(lsof -t -i:${BACKEND_PORT} 2>/dev/null)
        if [ -n \"\$PORT_PID\" ]; then
            kill \$PORT_PID 2>/dev/null
            echo 'Killed process on port ${BACKEND_PORT}: '\$PORT_PID
        fi
"@
    
    Write-Host "[4/4] Uploading JAR to server..." -ForegroundColor Yellow
    scp target/user-management-1.0.0.jar ${USER}@${SERVER}:${REMOTE_DIR}/${JAR_NAME}
    
    Write-Host "Starting application..." -ForegroundColor Yellow
    ssh ${USER}@${SERVER} @"
        cd $REMOTE_DIR
        nohup java -jar ${JAR_NAME} --server.port=${BACKEND_PORT} > ${LOG_FILE} 2>&1 &
        echo \$! > ${PID_FILE}
        sleep 2
        if kill -0 \$(cat ${PID_FILE}) 2>/dev/null; then
            echo 'Application started successfully! PID: '\$(cat ${PID_FILE})
        else
            echo 'Failed to start application. Check logs:'
            tail -20 ${LOG_FILE}
        fi
"@
    
    Write-Host "=== Backend Deployment Completed! ===" -ForegroundColor Green
    Write-Host "API: http://${SERVER}:${PORT}/api (via Nginx proxy)" -ForegroundColor Cyan
    Write-Host "Direct API: http://${SERVER}:${BACKEND_PORT}/api" -ForegroundColor Cyan
}

function Start-Backend {
    Write-Host "Starting backend on port ${BACKEND_PORT}..." -ForegroundColor Yellow
    ssh ${USER}@${SERVER} @"
        cd $REMOTE_DIR
        if [ -f ${PID_FILE} ] && kill -0 \$(cat ${PID_FILE}) 2>/dev/null; then
            echo 'Application already running! PID: '\$(cat ${PID_FILE})
            exit 0
        fi
        nohup java -jar ${JAR_NAME} --server.port=${BACKEND_PORT} > ${LOG_FILE} 2>&1 &
        echo \$! > ${PID_FILE}
        sleep 2
        if kill -0 \$(cat ${PID_FILE}) 2>/dev/null; then
            echo 'Application started successfully! PID: '\$(cat ${PID_FILE})
        else
            echo 'Failed to start application.'
        fi
"@
}

function Stop-Backend {
    Write-Host "Stopping backend on port ${BACKEND_PORT}..." -ForegroundColor Yellow
    ssh ${USER}@${SERVER} @"
        if [ -f ${PID_FILE} ]; then
            PID=\`$(cat ${PID_FILE})
            if kill -0 \$PID 2>/dev/null; then
                kill \$PID
                echo 'Stopped process \$PID'
            else
                echo 'Process not running'
            fi
            rm -f ${PID_FILE}
        else
            echo 'PID file not found'
        fi
        # Also kill any process on port ${BACKEND_PORT}
        PORT_PID=\`$(lsof -t -i:${BACKEND_PORT} 2>/dev/null)
        if [ -n \"\$PORT_PID\" ]; then
            kill \$PORT_PID 2>/dev/null
            echo 'Killed process on port ${BACKEND_PORT}: '\$PORT_PID
        fi
"@
}

function Restart-Backend {
    Stop-Backend
    Start-Sleep -Seconds 2
    Start-Backend
}

function Show-Logs {
    Write-Host "Showing logs for port $PORT (Ctrl+C to exit)..." -ForegroundColor Yellow
    ssh ${USER}@${SERVER} "tail -100f ${LOG_FILE}"
}

function Show-Status {
    Write-Host "Checking status for port ${PORT} (backend: ${BACKEND_PORT})..." -ForegroundColor Yellow
    ssh ${USER}@${SERVER} @"
        echo '=== Process Status ==='
        if [ -f ${PID_FILE} ]; then
            PID=\`$(cat ${PID_FILE})
            if kill -0 \$PID 2>/dev/null; then
                echo "Running (PID: \$PID)"
                ps -p \$PID -o pid,ppid,cmd,%mem,%cpu
            else
                echo "Not running (stale PID file)"
            fi
        else
            echo "Not running (no PID file)"
        fi
        
        echo ''
        echo '=== Port Status (Backend ${BACKEND_PORT}) ==='
        lsof -i:${BACKEND_PORT} 2>/dev/null || echo "No process on port ${BACKEND_PORT}"
        
        echo ''
        echo '=== Recent Logs ==='
        tail -20 ${LOG_FILE} 2>/dev/null || echo "No logs found"
"@
}

switch ($Action) {
    "deploy" { Deploy-Backend }
    "start" { Start-Backend }
    "stop" { Stop-Backend }
    "restart" { Restart-Backend }
    "logs" { Show-Logs }
    "status" { Show-Status }
}
