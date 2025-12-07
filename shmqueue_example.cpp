#include <iostream>
#include <string>
#include <thread>
#include <chrono>
#include "shmmqueue.h"

using namespace shmmqueue;
using namespace std;

// 写进程示例
void writer_process() {
    // 创建或连接到共享内存队列
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 
        10240, 
        eQueueModel::ONE_READ_ONE_WRITE
    );
    
    if (!queue) {
        cout << "Writer: Failed to create queue" << endl;
        return;
    }
    
    cout << "Writer: Queue created successfully" << endl;
    
    // 发送10条消息
    for (int i = 1; i <= 10; i++) {
        string message = "Message " + to_string(i);
        int result = queue->SendMessage((BYTE*)message.c_str(), message.length());
        
        if (result == 0) {
            cout << "Writer: Sent '" << message << "'" << endl;
        } else if (result == (int)eQueueErrorCode::QUEUE_NO_SPACE) {
            cout << "Writer: Queue is full, waiting..." << endl;
            this_thread::sleep_for(chrono::milliseconds(100));
            i--; // 重试
        } else {
            cout << "Writer: Send failed with error " << result << endl;
        }
        
        this_thread::sleep_for(chrono::milliseconds(500));
    }
    
    // 发送结束消息
    string end_msg = "END";
    queue->SendMessage((BYTE*)end_msg.c_str(), end_msg.length());
    
    cout << "Writer: Finished sending messages" << endl;
    
    // 注意：在实际多进程环境中，写进程可能不删除队列
    // 这里为了演示，我们删除它
    delete queue;
}

// 读进程示例
void reader_process() {
    // 等待一下确保写进程已创建队列
    this_thread::sleep_for(chrono::milliseconds(1000));
    
    // 连接到共享内存队列
    CMessageQueue* queue = CMessageQueue::CreateInstance(
        12345, 
        10240, 
        eQueueModel::ONE_READ_ONE_WRITE
    );
    
    if (!queue) {
        cout << "Reader: Failed to connect to queue" << endl;
        return;
    }
    
    cout << "Reader: Connected to queue successfully" << endl;
    
    // 读取消息直到收到"END"
    while (true) {
        BYTE buffer[1024];
        int len = queue->GetMessage(buffer);
        
        if (len > 0) {
            string message((char*)buffer, len);
            cout << "Reader: Received '" << message << "'" << endl;
            
            if (message == "END") {
                break;
            }
        } else if (len == (int)eQueueErrorCode::QUEUE_NO_MESSAGE) {
            // 队列为空，等待一下
            this_thread::sleep_for(chrono::milliseconds(100));
        } else {
            cout << "Reader: Read failed with error " << len << endl;
            break;
        }
    }
    
    cout << "Reader: Finished reading messages" << endl;
    
    delete queue;
}

int main() {
    cout << "=== Shared Memory Queue Example ===" << endl;
    
    // 在实际应用中，writer_process和reader_process会在不同的进程中运行
    // 这里为了演示，我们在同一个进程中使用线程模拟
    
    cout << "\n--- Simulating with threads ---" << endl;
    
    thread writer(writer_process);
    thread reader(reader_process);
    
    writer.join();
    reader.join();
    
    cout << "\n--- Example completed ---" << endl;
    
    return 0;
}