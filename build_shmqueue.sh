#!/bin/bash

# 构建shmqueue conan包
echo "Building shmqueue conan package..."

# 进入shmqueue目录
cd shmqueue

# 创建构建目录
mkdir -p build

# 使用conan创建构建
conan build . --build=missing -pr:h=default -pr:b=default

if [ $? -eq 0 ]; then
    echo "Build successful!"
    echo "To install the package, run:"
    echo "  conan create . --build=missing"
    echo ""
    echo "To use in another project, add to conanfile.txt:"
    echo "  [requires]"
    echo "  shmqueue/1.0.0"
else
    echo "Build failed!"
    exit 1
fi