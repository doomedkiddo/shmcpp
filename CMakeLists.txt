cmake_minimum_required(VERSION 3.16)
project(shmqueue VERSION 1.0.0 LANGUAGES CXX)

# 设置C++标准
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# 设置编译选项
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -O2 -Wall -Wextra")

# 选项
option(BUILD_TESTS "Build tests" OFF)
option(BUILD_EXAMPLES "Build examples" ON)

# 源文件
set(SHMQUEUE_SOURCES
    shmmqueue.cpp
    shm_rwlock.cpp
)

# 头文件
set(SHMQUEUE_HEADERS
    shmmqueue.h
    shm_rwlock.h
)

# 创建库
add_library(shmqueue ${SHMQUEUE_SOURCES} ${SHMQUEUE_HEADERS})

# 设置目标属性
target_include_directories(shmqueue
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
        $<INSTALL_INTERFACE:include>
)

# 链接系统库
target_link_libraries(shmqueue PUBLIC pthread)

# 设置编译定义
target_compile_definitions(shmqueue PUBLIC
    $<$<CONFIG:Debug>:DEBUG>
    $<$<CONFIG:Release>:NDEBUG>
)

# 安装规则
install(TARGETS shmqueue
    EXPORT shmqueue_targets
    LIBRARY DESTINATION lib
    ARCHIVE DESTINATION lib
    RUNTIME DESTINATION bin
)

install(FILES ${SHMQUEUE_HEADERS}
    DESTINATION include
)

# 导出目标
install(EXPORT shmqueue_targets
    FILE shmqueue_targets.cmake
    NAMESPACE shmqueue::
    DESTINATION lib/cmake/shmqueue
)

# 创建配置文件
include(CMakePackageConfigHelpers)

configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/shmqueueConfig.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/shmqueueConfig.cmake"
    INSTALL_DESTINATION lib/cmake/shmqueue
)

write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/shmqueueConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
)

install(FILES
    "${CMAKE_CURRENT_BINARY_DIR}/shmqueueConfig.cmake"
    "${CMAKE_CURRENT_BINARY_DIR}/shmqueueConfigVersion.cmake"
    DESTINATION lib/cmake/shmqueue
)

# 示例程序
if(BUILD_EXAMPLES)
    # 将示例文件移动到examples目录
    file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/examples)
    configure_file(${CMAKE_CURRENT_SOURCE_DIR}/../shmqueue_example.cpp
                   ${CMAKE_CURRENT_BINARY_DIR}/examples/shmqueue_example.cpp COPYONLY)
    
    add_executable(shmqueue_example
        ${CMAKE_CURRENT_BINARY_DIR}/examples/shmqueue_example.cpp
    )
    
    target_link_libraries(shmqueue_example PRIVATE shmqueue)
    
    # 安装示例
    install(TARGETS shmqueue_example DESTINATION bin)
endif()

# 测试
if(BUILD_TESTS)
    enable_testing()
    
    # 查找GTest
    find_package(GTest REQUIRED)
    
    # 创建测试源文件
    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/tests/test_shmqueue.cpp
"#include <gtest/gtest.h>
#include <thread>
#include <chrono>
#include \"shmmqueue.h\"

using namespace shmmqueue;

class ShmQueueTest : public ::testing::Test {
protected:
    void SetUp() override {
        queue = CMessageQueue::CreateInstance(12345, 10240, eQueueModel::ONE_READ_ONE_WRITE);
        ASSERT_NE(queue, nullptr);
    }
    
    void TearDown() override {
        delete queue;
    }
    
    CMessageQueue* queue;
};

TEST_F(ShmQueueTest, BasicSendReceive) {
    std::string message = \"Hello World\";
    int result = queue->SendMessage((BYTE*)message.c_str(), message.length());
    EXPECT_EQ(result, 0);
    
    BYTE buffer[1024];
    int len = queue->GetMessage(buffer);
    EXPECT_GT(len, 0);
    
    std::string received((char*)buffer, len);
    EXPECT_EQ(message, received);
}

TEST_F(ShmQueueTest, EmptyQueue) {
    BYTE buffer[1024];
    int len = queue->GetMessage(buffer);
    EXPECT_EQ(len, (int)eQueueErrorCode::QUEUE_NO_MESSAGE);
}

TEST_F(ShmQueueTest, FullQueue) {
    // 填满队列
    std::string large_message(1024, 'A');
    int result;
    do {
        result = queue->SendMessage((BYTE*)large_message.c_str(), large_message.length());
    } while (result == 0);
    
    EXPECT_EQ(result, (int)eQueueErrorCode::QUEUE_NO_SPACE);
}

int main(int argc, char** argv) {
    ::testing::InitGoogleTest(&argc, argv);
    return RUN_ALL_TESTS();
}
")
    
    add_executable(test_shmqueue 
        ${CMAKE_CURRENT_BINARY_DIR}/tests/test_shmqueue.cpp
    )
    
    target_link_libraries(test_shmqueue PRIVATE shmqueue GTest::gtest GTest::gtest_main)
    
    add_test(NAME ShmQueueTest COMMAND test_shmqueue)
endif()
