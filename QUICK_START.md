# ShmQueue 快速开始指南

## 项目已经复制到此目录

所有文件已成功复制，包括：
- 核心源代码（shmmqueue.h/cpp, shm_rwlock.h/cpp）
- Conan 包配置（conanfile.py）
- CMake 构建配置（CMakeLists.txt）
- 示例代码（shmqueue_example.cpp, main.cpp）
- 构建脚本（build_shmqueue.sh）
- 完整文档（USAGE.md, SHMQUEUE_SUMMARY.md）

## 快速构建

### 方法 1：使用 Conan 构建（推荐）

```bash
# 直接构建
conan build . --build=missing

# 运行示例
./build/Release/shmqueue_example

# 或者运行原始测试
./build/Release/shmqueue
```

### 方法 2：使用构建脚本

```bash
chmod +x build_shmqueue.sh
./build_shmqueue.sh
```

### 方法 3：创建 Conan 包

```bash
# 创建并安装到本地 Conan 仓库
conan create . --build=missing

# 在其他项目中使用
# 在 conanfile.txt 中添加：
# [requires]
# shmqueue/1.0.0
```

## 快速示例

### 写进程（生产者）

```cpp
#include "shmmqueue.h"
using namespace shmmqueue;

int main() {
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 10240, eQueueModel::ONE_READ_ONE_WRITE
    );
    
    std::string message = "Hello World";
    queue->SendMessage((BYTE*)message.c_str(), message.length());
    
    delete queue;
    return 0;
}
```

### 读进程（消费者）

```cpp
#include "shmmqueue.h"
using namespace shmmqueue;

int main() {
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 10240, eQueueModel::ONE_READ_ONE_WRITE
    );
    
    BYTE buffer[1024];
    int len = queue->GetMessage(buffer);
    if (len > 0) {
        std::string received((char*)buffer, len);
        std::cout << "Received: " << received << std::endl;
    }
    
    delete queue;
    return 0;
}
```

## 文档

- **USAGE.md** - 详细使用指南
- **SHMQUEUE_SUMMARY.md** - 项目总结和架构说明
- **README.md** - 原始项目说明

## 支持的平台

- ✅ macOS (ARM64/x86_64)
- ✅ Linux (x86_64/ARM)
- ⚠️ Windows (需要修改部分 API)

## 主要特性

- 高性能共享内存通信
- 支持多种读写模式
- 跨平台内存屏障
- C++20 标准
- Conan 包管理支持

## 下一步

1. 阅读 `USAGE.md` 了解详细用法
2. 运行 `shmqueue_example.cpp` 查看示例
3. 根据需要修改读写模式
4. 集成到你的项目中

## 性能提示

- 使用 `ONE_READ_ONE_WRITE` 模式获得最高性能（无锁）
- 队列大小会自动调整为 2 的幂次方
- 注意共享内存 key 的选择（避免冲突）