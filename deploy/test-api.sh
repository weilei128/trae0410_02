#!/bin/bash

# 测试 API 脚本
BASE_URL="http://localhost:10013"

echo "=========================================="
echo "  测试用户管理 API - 端口 10013"
echo "=========================================="
echo ""

# 1. 获取所有用户
echo "[1] 获取所有用户:"
curl -s "${BASE_URL}/api/users"
echo ""
echo ""

# 2. 创建用户
echo "[2] 创建用户:"
curl -s -X POST "${BASE_URL}/api/users" \
  -H "Content-Type: application/json" \
  -d '{"name":"张三","email":"zhangsan@example.com","age":25}'
echo ""
echo ""

# 3. 再次获取所有用户
echo "[3] 再次获取所有用户:"
curl -s "${BASE_URL}/api/users"
echo ""
echo ""

# 4. 获取单个用户
echo "[4] 获取 ID=1 的用户:"
curl -s "${BASE_URL}/api/users/1"
echo ""
echo ""

# 5. 更新用户
echo "[5] 更新 ID=1 的用户:"
curl -s -X PUT "${BASE_URL}/api/users/1" \
  -H "Content-Type: application/json" \
  -d '{"name":"张三(已更新)","email":"zhangsan_updated@example.com","age":26}'
echo ""
echo ""

# 6. 再次获取用户
echo "[6] 获取更新后的用户:"
curl -s "${BASE_URL}/api/users/1"
echo ""
echo ""

echo "=========================================="
echo "  API 测试完成"
echo "=========================================="
