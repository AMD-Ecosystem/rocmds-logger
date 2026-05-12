# MIT License
#
# Copyright (c) 2025-2026 Advanced Micro Devices, Inc.
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this software and
# associated documentation files (the "Software"), to deal in the Software without restriction,
# including without limitation the rights to use, copy, modify, merge, publish, distribute,
# sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies or
# substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT
# NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
# NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
# DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT
# OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

cmake_minimum_required(VERSION 3.30.4 FATAL_ERROR)

project(
  MY_PROJ
  LANGUAGES CXX
)

set(BUILD_TESTS OFF)
add_subdirectory(.. ${CMAKE_CURRENT_BINARY_DIR}/rapids_logger)

add_executable(logger_example main.cpp)
target_link_libraries(logger_example PUBLIC rapids_logger::rapids_logger)

# Generate project-specific logging macros that dispatch to a default logger.
# This creates MY_PROJ_LOG_INFO(...), MY_PROJ_LOG_WARN(...), etc.
create_logger_macros("MY_PROJ" "my_proj::default_logger()" "include/my_proj")
target_include_directories(
  logger_example PUBLIC "$<BUILD_INTERFACE:${CMAKE_CURRENT_BINARY_DIR}/include>"
)

set_target_properties(logger_example PROPERTIES CXX_STANDARD 17 CXX_STANDARD_REQUIRED ON)
