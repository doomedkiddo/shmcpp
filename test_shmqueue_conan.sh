#!/bin/bash

# 测试shmqueue conan包
echo "Testing shmqueue conan package..."

# 创建测试目录
mkdir -p test_shmqueue_conan
cd test_shmqueue_conan

# 创建conanfile.txt
cat > conanfile.txt << EOF
[requires]
shmqueue/1.0.0

[generators]
CMakeDeps
CMakeToolchain

[options]
shmqueue/*:enable_examples=True
EOF

# 创建CMakeLists.txt
cat > CMakeLists.txt << EOF
cmake_minimum_required(VERSION 3.16)
project(test_shmqueue)

find_package(shmqueue REQUIRED)

add_executable(test_consumer consumer.cpp)
target_link_libraries(test_consumer PRIVATE shmqueue::shmqueue)

add_executable(test_producer producer.cpp)
target_link_libraries(test_producer PRIVATE shmqueue::shmqueue)
EOF

# 创建生产者程序
cat > producer.cpp << EOF
#include <iostream>
#include <string>
#include <thread>
#include <chrono>
#include "shmmqueue.h"

using namespace shmmqueue;
using namespace std;

int main() {
    cout << "Producer: Starting..." << endl;
    
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 
        10240, 
        eQueueModel::ONE_READ_ONE_WRITE
    );
    
    if (!queue) {
        cout << "Producer: Failed to create queue" << endl;
        return -1;
    }
    
    cout << "Producer: Queue created successfully" << endl;
    
    // 发送5条消息
    for (int i = 1; i <= 5; i++) {
        string message = "Message " + to_string(i);
        int result = queue->SendMessage((BYTE*)message.c_str(), message.length());
        
        if (result == 0) {
            cout << "Producer: Sent '" << message << "'" << endl;
        } else if (result == (int)eQueueErrorCode::QUEUE_NO_SPACE) {
            cout << "Producer: Queue is full, waiting..." << endl;
            this_thread::sleep_for(chrono::milliseconds(100));
            i--; // 重试
        } else {
            cout << "Producer: Send failed with error " << result << endl;
        }
        
        this_thread::sleep_for(chrono::milliseconds(1000));
    }
    
    // 发送结束消息
    string end_msg = "END";
    queue->SendMessage((BYTE*)end_msg.c_str(), end_msg.length());
    
    cout << "Producer: Finished sending messages" << endl;
    
    delete queue;
    return 0;
}
EOF

# 创建消费者程序
cat > consumer.cpp << EOF
#include <iostream>
#include <string>
#include <thread>
#include <chrono>
#include "shmmqueue.h"

using namespace shmmqueue;
using namespace std;

int main() {
    cout << "Consumer: Starting..." << endl;
    
    // 等待一下确保生产者已创建队列
    this_thread::sleep_for(chrono::milliseconds(500));
    
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 
        10240, 
        eQueueModel::ONE_READ_ONE_WRITE
    );
    
    if (!queue) {
        cout << "Consumer: Failed to connect to queue" << endl;
        return -1;
    }
    
    cout << "Consumer: Connected to queue successfully" << endl;
    
    // 读取消息直到收到"END"
    while (true) {
        BYTE buffer[1024];
        int len = queue->GetMessage(buffer);
        
        if (len > 0) {
            string message((char*)buffer, len);
            cout << "Consumer: Received '" << message << "'" << endl;
            
            if (message == "END") {
                break;
            }
        } else if (len == (int)eQueueErrorCode::QUEUE_NO_MESSAGE) {
            // 队列为空，等待一下
            this_thread::sleep_for(chrono::milliseconds(100));
        } else {
            cout << "Consumer: Read failed with error " << len << endl;
            break;
        }
    }
    
    cout << "Consumer: Finished reading messages" << endl;
    
    delete queue;
    return 0;
}
EOF

echo "Test files created in test_shmqueue_conan directory"
echo ""
echo "To build and test:"
echo "  cd test_shmqueue_conan"
echo "  conan install . --build=missing"
echo "  cmake --preset conan-release"
echo "  cmake --build --preset conan-release"
echo ""
echo "Then run in separate terminals:"
echo "  ./build/Release/test_producer"
echo "  ./build/Release/test_consumer"