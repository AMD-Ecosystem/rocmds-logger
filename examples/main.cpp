// MIT License
//
// Copyright (c) 2025-2026 Advanced Micro Devices, Inc.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

#include <rapids_logger/logger.hpp>

#include <my_proj/logger_macros.hpp>

#include <iostream>

namespace my_proj {

inline rapids_logger::logger& default_logger()
{
  static rapids_logger::logger logger{"MY_PROJ", std::cerr};
  return logger;
}

}  // namespace my_proj

int main()
{
  auto& logger = my_proj::default_logger();

  // Log at different levels using project-specific macros
  MY_PROJ_LOG_INFO("Example application started");
  MY_PROJ_LOG_WARN("This is a warning message");
  MY_PROJ_LOG_ERROR("An error occurred with code: %d", 42);

  // Change the runtime log level
  logger.set_level(rapids_logger::level_enum::debug);
  MY_PROJ_LOG_DEBUG("Debug message now visible");

  // Use the logger directly (without macros)
  logger.info("Direct logger call");

  return 0;
}
