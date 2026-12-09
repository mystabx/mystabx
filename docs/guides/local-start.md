---
access: all
---

# 本机启动参考实现

1. 在仓库根执行 `./start.sh`（API `8080` + Vue `5173`）。  
2. 打开 `http://127.0.0.1:5173/`（知识平台门户）。  
3. 健康检查：`GET http://127.0.0.1:8080/api/health`。  
4. 行情 WS：`ws://127.0.0.1:8080/ws/md?inst=c2705`。  

停止：`./start.sh stop`。详见根目录 `README.md` 与 `start.sh`。
