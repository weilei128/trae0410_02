#!/bin/bash
PORT=10011
APP_NAME=app-$PORT
DIR=/opt/$APP_NAME

case "$1" in
    start)
        echo "启动 $APP_NAME..."
        cd $DIR
        nohup java -jar $APP_NAME.jar --server.port=$PORT > logs/$APP_NAME.log 2>&1 &
        echo "启动完成，PID: $!"
        ;;
    stop)
        echo "停止 $APP_NAME..."
        PID=$(lsof -t -i:$PORT 2>/dev/null)
        if [ -n "$PID" ]; then
            kill -9 $PID
            echo "已停止进程 $PID"
        else
            echo "没有运行中的进程"
        fi
        ;;
    restart)
        $0 stop
        sleep 2
        $0 start
        ;;
    logs)
        tail -f $DIR/logs/$APP_NAME.log
        ;;
    status)
        PID=$(lsof -t -i:$PORT 2>/dev/null)
        if [ -n "$PID" ]; then
            echo "运行中，PID: $PID"
            ps aux | grep $PID | grep -v grep
        else
            echo "未运行"
        fi
        ;;
    *)
        echo "用法: $0 {start|stop|restart|logs|status}"
        exit 1
        ;;
esac
