# 共享内存消息队列 (ShmQueue) 使用指南

## 概述

ShmQueue 是一个高性能的共享内存消息队列，用于进程间通信。它基于环形缓冲区设计，支持多种读写模式，从单读单写到多读多写。

## 特性

- 高性能：基于共享内存，避免数据拷贝
- 多种读写模式：支持单读单写、单读多写、多读单写、多读多写
- 线程安全：使用信号量保证多进程安全
- 跨平台：支持 Linux、macOS 和 Windows
- 简单易用：提供简洁的 API 接口

## 安装

### 使用 Conan (推荐)

```bash
# 在 conanfile.txt 中添加
[requires]
shmqueue/1.0.0

[generators]
CMakeDeps
CMakeToolchain
```

### 手动编译

```bash
git clone https://github.com/DGuco/shmqueue.git
cd shmqueue
mkdir build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release
make -j$(nproc)
sudo make install
```

## 基本使用

### 1. 包含头文件

```cpp
#include "shmmqueue.h"
using namespace shmmqueue;
```

### 2. 创建消息队列

```cpp
// 创建共享内存消息队列
// 参数：共享内存key, 队列大小, 读写模式
CMessageQueue* queue = CMessageQueue::CreateInstance(
    12345,                                    // 共享内存key
    10240,                                    // 队列大小（字节）
    eQueueModel::ONE_READ_ONE_WRITE          // 读写模式
);
```

### 3. 读写模式选择

```cpp
enum class eQueueModel {
    ONE_READ_ONE_WRITE,   // 单进程读单进程写（最高效）
    ONE_READ_MUL_WRITE,   // 单进程读多进程写
    MUL_READ_ONE_WRITE,   // 多进程读单进程写
    MUL_READ_MUL_WRITE    // 多进程读多进程写
};
```

### 4. 发送消息

```cpp
// 发送消息
std::string message = "Hello World";
int result = queue->SendMessage((BYTE*)message.c_str(), message.length());

if (result == 0) {
    // 发送成功
} else if (result == (int)eQueueErrorCode::QUEUE_NO_SPACE) {
    // 队列已满
} else {
    // 其他错误
}
```

### 5. 接收消息

```cpp
// 接收消息
BYTE buffer[1024];
int len = queue->GetMessage(buffer);

if (len > 0) {
    // 成功接收到消息，长度为len
    std::string received((char*)buffer, len);
} else if (len == (int)eQueueErrorCode::QUEUE_NO_MESSAGE) {
    // 队列为空
} else {
    // 其他错误
}
```

### 6. 其他操作

```cpp
// 查看队列头部消息（不删除）
int len = queue->ReadHeadMessage(buffer);

// 删除队列头部消息
queue->DeleteHeadMessage();

// 打印队列信息
queue->PrintTrunk();
```

### 7. 清理资源

```cpp
// 删除队列对象（会自动清理共享内存）
delete queue;
```

## 完整示例

### 写进程示例

```cpp
#include <iostream>
#include <string>
#include <thread>
#include <chrono>
#include "shmmqueue.h"

using namespace shmmqueue;
using namespace std;

int main() {
    // 创建或连接到共享内存队列
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 
        10240, 
        eQueueModel::ONE_READ_ONE_WRITE
    );
    
    if (!queue) {
        cout << "Failed to create queue" << endl;
        return -1;
    }
    
    // 发送10条消息
    for (int i = 1; i <= 10; i++) {
        string message = "Message " + to_string(i);
        int result = queue->SendMessage((BYTE*)message.c_str(), message.length());
        
        if (result == 0) {
            cout << "Sent: " << message << endl;
        } else if (result == (int)eQueueErrorCode::QUEUE_NO_SPACE) {
            cout << "Queue is full, waiting..." << endl;
            this_thread::sleep_for(chrono::milliseconds(100));
            i--; // 重试
        }
        
        this_thread::sleep_for(chrono::milliseconds(500));
    }
    
    // 发送结束消息
    string end_msg = "END";
    queue->SendMessage((BYTE*)end_msg.c_str(), end_msg.length());
    
    delete queue;
    return 0;
}
```

### 读进程示例

```cpp
#include <iostream>
#include <string>
#include <thread>
#include <chrono>
#include "shmmqueue.h"

using namespace shmmqueue;
using namespace std;

int main() {
    // 连接到共享内存队列
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 
        10240, 
        eQueueModel::ONE_READ_ONE_WRITE
    );
    
    if (!queue) {
        cout << "Failed to connect to queue" << endl;
        return -1;
    }
    
    // 读取消息直到收到"END"
    while (true) {
        BYTE buffer[1024];
        int len = queue->GetMessage(buffer);
        
        if (len > 0) {
            string message((char*)buffer, len);
            cout << "Received: " << message << endl;
            
            if (message == "END") {
                break;
            }
        } else if (len == (int)eQueueErrorCode::QUEUE_NO_MESSAGE) {
            // 队列为空，等待一下
            this_thread::sleep_for(chrono::milliseconds(100));
        } else {
            cout << "Read failed with error " << len << endl;
            break;
        }
    }
    
    delete queue;
    return 0;
}
```

## 性能考虑

1. **队列大小**：队列大小必须是2的幂次方，如果不是，系统会自动调整为大于等于指定大小的最小2的幂次方。

2. **读写模式**：
   - `ONE_READ_ONE_WRITE` 模式性能最高，因为不需要锁
   - 多进程读写模式会使用信号量，会有一定性能开销

3. **消息大小**：建议消息大小不要超过队列大小的1/4，以避免频繁的内存拷贝。

4. **错误处理**：始终检查返回值，特别是 `QUEUE_NO_SPACE` 和 `QUEUE_NO_MESSAGE` 错误。

## 注意事项

1. **共享内存Key**：确保不同队列使用不同的key，建议key之间至少相差2。

2. **进程退出**：如果进程意外退出，共享内存中的数据不会丢失，重启后可以继续读取。

3. **字节序**：如果数据来自网络，需要注意字节序（大小端）问题。

4. **权限**：确保进程有足够的权限访问共享内存。

## 错误码

```cpp
enum class eQueueErrorCode {
    QUEUE_OK = 0,                    // 成功
    QUEUE_PARAM_ERROR = -1,           // 参数错误
    QUEUE_NO_SPACE = -2,              // 队列已满
    QUEUE_NO_MESSAGE = -3,            // 队列为空
    QUEUE_DATA_SEQUENCE_ERROR = -4,   // 数据序列错误
};
```

## 更多信息

- [GitHub 仓库](https://github.com/DGuco/shmqueue)
- [API 文档](https://github.com/DGuco/shmqueue/wiki)
- [性能测试](https://github.com/DGuco/shmqueue/blob/master/README.md)