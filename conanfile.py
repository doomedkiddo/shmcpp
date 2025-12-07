import os
import platform
from conan import ConanFile
from conan.tools.cmake import CMakeDeps, CMakeToolchain, cmake_layout, CMake
from conan.tools.files import copy


class ShmQueueConan(ConanFile):
    name = "shmqueue"
    version = "1.0.0"
    
    # Package metadata
    description = "High-performance shared memory message queue for inter-process communication"
    author = "DGuco"
    license = "MIT"
    url = "https://github.com/DGuco/shmqueue"
    
    # Binary configuration
    settings = "os", "compiler", "build_type", "arch"
    options = {
        "enable_tests": [True, False],
        "enable_examples": [True, False]
    }
    default_options = {
        "enable_tests": False,
        "enable_examples": True,
    }
    
    # Sources are located in the same place as this recipe
    exports_sources = "CMakeLists.txt", "*.h", "*.cpp", "examples/*", "tests/*"
    
    generators = "CMakeDeps"

    def requirements(self):
        # 测试依赖
        if self.options.enable_tests:
            self.test_requires("gtest/1.15.0")
        
    def generate(self):
        tc = CMakeToolchain(self)
        tc.variables["BUILD_TESTS"] = "ON" if self.options.enable_tests else "OFF"
        tc.variables["BUILD_EXAMPLES"] = "ON" if self.options.enable_examples else "OFF"
        tc.variables["CMAKE_BUILD_TYPE"] = "Release" if not self.options.enable_tests else "Debug"
        tc.variables["CMAKE_EXPORT_COMPILE_COMMANDS"] = "ON" if self.options.enable_tests else "OFF"
        tc.generate()

    def build_requirements(self):
        pass

    def layout(self):
        cmake_layout(self)

    def build(self):
        cmake = CMake(self)
        cmake.configure()
        cmake.build()

    def package(self):
        # 拷贝头文件
        copy(self, "*.h",
            src=self.source_folder,
            dst=os.path.join(self.package_folder, "include"))

        # 拷贝静态库
        copy(self, "*.a",
            src=os.path.join(self.build_folder, "lib"),
            dst=os.path.join(self.package_folder, "lib"),
            keep_path=False)

        # 拷贝动态库 (Linux .so)
        copy(self, "*.so*",
            src=os.path.join(self.build_folder, "lib"),
            dst=os.path.join(self.package_folder, "lib"),
            keep_path=False)

        # 拷贝 Windows DLL
        copy(self, "*.dll",
            src=os.path.join(self.build_folder, "bin"),
            dst=os.path.join(self.package_folder, "bin"),
            keep_path=False)

        # 拷贝 macOS 动态库
        copy(self, "*.dylib",
            src=os.path.join(self.build_folder, "lib"),
            dst=os.path.join(self.package_folder, "lib"),
            keep_path=False)

    def package_info(self):
        self.cpp_info.libs = ["shmqueue"]
        self.cpp_info.system_libs = ["pthread"]