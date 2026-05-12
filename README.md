<!-- MIT License
  --
  -- Modifications Copyright (c) 2025-2026 Advanced Micro Devices, Inc.
  --
  -- Permission is hereby granted, free of charge, to any person obtaining a copy
  -- of this software and associated documentation files (the "Software"), to deal
  -- in the Software without restriction, including without limitation the rights
  -- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  -- copies of the Software, and to permit persons to whom the Software is
  -- furnished to do so, subject to the following conditions:
  --
  -- The above copyright notice and this permission notice shall be included in all
  -- copies or substantial portions of the Software.
  --
  -- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
  -- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
  -- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
  -- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
  -- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
  -- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
  -- SOFTWARE.
-->

> [!CAUTION]
> This release is an *early-access* software technology preview. Running production workloads is *not* recommended.

> [!NOTE]
> This ROCm&trade; port is derived from the NVIDIA RAPIDS&reg; rapids-logger project (**commit: 8968ab3337f31c845d4e3bf6c55ae89242ded22b**). It aims to
> follow the latter's directory structure, file naming and API naming as closely as possible to minimize porting
> friction for users that are interested in using both projects.

# About

`rapids-logger` provides an ABI-stable logging library built on top of [spdlog](https://github.com/gabime/spdlog).
It uses the [PImpl idiom](https://en.cppreference.com/w/cpp/language/pimpl) to hide all spdlog (and fmt) symbols from the public interface, allowing safe coexistence of different projects in the same environment even if they use different versions of spdlog.

The library ships as a prebuilt shared (or static) library under the `rapids_logger` namespace and a CMake helper function `create_logger_macros()` that generates project-specific logging macros.

## Key Features

* **ABI stability** -- spdlog/fmt symbols are never exposed publicly.
* **Project-specific macros** -- `create_logger_macros()` generates `<PREFIX>_LOG_INFO(...)`, `<PREFIX>_LOG_WARN(...)`, etc. that dispatch to a logger you define.
* **Compile-time and runtime level control** -- strip verbose log calls at compile time, adjust verbosity at runtime.
* **printf-style formatting** -- format strings use `%d`, `%s`, `%zu`, etc. (not `{}`/fmt-style).

# Usage Guide

## CMake Integration

### Option A: `add_subdirectory` (building from source)

If the `rocmds-logger` source tree is available (e.g. as a Git submodule or sibling directory), you can add it directly:

```cmake
cmake_minimum_required(VERSION 3.30.4 FATAL_ERROR)

project(MY_PROJ LANGUAGES CXX)

set(BUILD_TESTS OFF)
add_subdirectory(path/to/rocmds-logger ${CMAKE_CURRENT_BINARY_DIR}/rapids_logger)

add_executable(my_app main.cpp)
target_link_libraries(my_app PUBLIC rapids_logger::rapids_logger)

# Generate MY_PROJ_LOG_INFO(...), MY_PROJ_LOG_WARN(...), etc.
create_logger_macros("MY_PROJ" "my_proj::default_logger()" "include/my_proj")
target_include_directories(
  my_app PUBLIC "$<BUILD_INTERFACE:${CMAKE_CURRENT_BINARY_DIR}/include>"
)

set_target_properties(my_app PROPERTIES CXX_STANDARD 17 CXX_STANDARD_REQUIRED ON)
```

### Option B: `find_package` (installed library)

After installing `rocmds-logger`, consume it with `find_package`:

```cmake
cmake_minimum_required(VERSION 3.30.4 FATAL_ERROR)

project(MY_PROJ LANGUAGES CXX)

find_package(rapids_logger REQUIRED)

add_executable(my_app main.cpp)
target_link_libraries(my_app PUBLIC rapids_logger::rapids_logger)

create_logger_macros("MY_PROJ" "my_proj::default_logger()" "include/my_proj")
target_include_directories(
  my_app PUBLIC "$<BUILD_INTERFACE:${CMAKE_CURRENT_BINARY_DIR}/include>"
)

set_target_properties(my_app PROPERTIES CXX_STANDARD 17 CXX_STANDARD_REQUIRED ON)
```

### `create_logger_macros()`

```cmake
create_logger_macros(<macro_prefix> <default_logger_expression> <header_dir>)
```

**Parameters:**

* `macro_prefix` -- Prefix for the generated macros (e.g. `"MY_PROJ"` produces `MY_PROJ_LOG_INFO`, etc.).
* `default_logger_expression` -- C++ expression that returns a `rapids_logger::logger&` (e.g. `"my_proj::default_logger()"`).
* `header_dir` -- Output directory for the generated `logger_macros.hpp` header, relative to `CMAKE_CURRENT_BINARY_DIR`.

The generated header is placed at `${CMAKE_CURRENT_BINARY_DIR}/${header_dir}/logger_macros.hpp`. Make sure to add the appropriate include directory to your target.

## C++ Usage

### Headers

```cpp
#include <rapids_logger/logger.hpp>       // Core logger API
#include <my_proj/logger_macros.hpp>       // Generated project macros
```

### Defining a Default Logger

Define a default logger function that the macros will call:

```cpp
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
```

### Logging

```cpp
int main()
{
  auto& logger = my_proj::default_logger();

  // Log using project-specific macros
  MY_PROJ_LOG_INFO("Example application started");
  MY_PROJ_LOG_WARN("This is a warning message");
  MY_PROJ_LOG_ERROR("An error occurred with code: %d", 42);

  // Change runtime log level
  logger.set_level(rapids_logger::level_enum::debug);
  MY_PROJ_LOG_DEBUG("Debug message now visible");

  // Use the logger directly (without macros)
  logger.info("Direct logger call");

  return 0;
}
```

See `examples/` for a complete working example.

## API Reference

### Namespace

Everything lives in the `rapids_logger` namespace.

### `rapids_logger::level_enum`

```cpp
enum class level_enum : int32_t {
  trace, debug, info, warn, error, critical, off
};
```

### `rapids_logger::logger`

| Method | Description |
|--------|-------------|
| `logger(name, filename)` | Create a logger that writes to a file |
| `logger(name, ostream&)` | Create a logger that writes to a stream |
| `logger(name, vector<sink_ptr>)` | Create a logger with custom sinks |
| `log(level_enum, format, args...)` | Log with printf-style formatting |
| `trace/debug/info/warn/error/critical(format, args...)` | Level-specific logging |
| `level()` / `set_level(level_enum)` | Get / set runtime log level |
| `should_log(level_enum)` | Check if a level would be logged |
| `flush()` | Flush all sinks |
| `flush_on(level_enum)` / `flush_level()` | Auto-flush control |
| `set_pattern(string)` | Set the log output pattern |
| `sinks()` | Access the sink vector |

### Sink Types

| Class | Description |
|-------|-------------|
| `basic_file_sink_mt(filename, truncate=false)` | File sink |
| `ostream_sink_mt(ostream&, force_flush=false)` | ostream sink |
| `stderr_sink_mt()` | stderr sink |
| `null_sink_mt()` | No-op sink |
| `callback_sink_mt(log_callback_t, flush_callback_t=nullptr)` | Callback sink |

### `rapids_logger::log_level_setter`

RAII guard that sets a log level on construction and restores the previous level on destruction:

```cpp
{
  rapids_logger::log_level_setter guard{logger, rapids_logger::level_enum::trace};
  // logger is at trace level here
}
// logger is back to its previous level
```

## Logging Macros

For a macro prefix `MY_PROJ`, the following macros are generated:

```cpp
MY_PROJ_LOG_TRACE(fmt, ...)
MY_PROJ_LOG_DEBUG(fmt, ...)
MY_PROJ_LOG_INFO(fmt, ...)
MY_PROJ_LOG_WARN(fmt, ...)
MY_PROJ_LOG_ERROR(fmt, ...)
MY_PROJ_LOG_CRITICAL(fmt, ...)
```

### Compile-Time Level Control

Define `<PREFIX>_LOG_ACTIVE_LEVEL` to strip log calls above a threshold at compile time:

```cmake
target_compile_definitions(my_app PRIVATE
  MY_PROJ_LOG_ACTIVE_LEVEL=RAPIDS_LOGGER_LOG_LEVEL_INFO
)
```

This compiles out `TRACE` and `DEBUG` calls entirely. If not set, defaults to `INFO`.

### printf-Style Formatting

Format strings use `snprintf` -- use `%d`, `%s`, `%zu`, etc. (not `{}`):

```cpp
MY_PROJ_LOG_INFO("loaded %zu bytes from %s", nbytes, path.c_str());
MY_PROJ_LOG_ERROR("failed with code=%d", err);
```

**Quick reference:**

| Type | Specifier | Notes |
|------|-----------|-------|
| C string | `%s` | Use `.c_str()` for `std::string` |
| int | `%d` | |
| unsigned | `%u` | |
| long long | `%lld` / `%llu` | |
| size_t | `%zu` | |
| double | `%f`, `%e`, `%g` | Precision: `%.3f` |
| pointer | `%p` | Cast to `void*` if needed |
| hex | `%x`, `%#x` | `%#x` adds `0x` prefix |
| uint64_t | `"%" PRIu64` | Requires `<cinttypes>` |
| percent | `%%` | Literal `%` |

## Building

```bash
cmake -B build -S .
cmake --build build
```

### Options

| Option | Default | Description |
|--------|---------|-------------|
| `BUILD_TESTS` | `ON` | Build tests |
| `BUILD_SHARED_LIBS` | `ON` | Build shared library |

### C++ Standard

Requires **C++17** or later.

# Making Releases

## Making major or minor releases
To make a release of rapids-logger, follow these steps:
1. Create a new branch off of `main` named `release/vX.Y` where `X.Y` is the new version number. **This branch must be on the main `rapidsai/rapids-logger` repo, not a fork.**
2. Create and merge a PR to the new branch updating the three-part version number in `VERSION`. Its contents should be `X.Y.Z`. Note that we do not create a separate branch for each patch version since patch releases are made directly on top of a preexisting release branch (whereas a minor release might need to maintain a long-running branch for future patch releases).
3. Make any other commits necessary for the release on this branch.
4. Open a PR from `release/vX.Y` to `main` and get it reviewed and merged.
5. Tag this new commit on main with `vX.{Y+1}a`. This alpha tag now sets the starting point of the next release.
6. Create a new tag `vX.Y` on the HEAD of `release/vX.Y` to mark the release.
7. Push both tags with `git push --tags`.

## Making patch Releases
To make a patch release of rapids-logger, follow these steps:
1. Create PRs to the appropriate release branch `release/vX.Y` where `X.Y` is the version number of the release branch containing any fixes needed for the patch release. Get these PRs reviewed and merged.
2. Create and merge a PR to update the patch version in `VERSION` to `X.Y.Z` where `Z` is the new patch version.
3. Tag the HEAD of the release branch with `vX.Y.Z` to mark the release.
4. Push the new tag with `git push --tags`.
