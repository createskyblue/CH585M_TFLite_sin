$ErrorActionPreference = "Stop"
$TC = "C:\MounRiver\MounRiver_Studio2\resources\app\resources\win32\components\WCH\Toolchain\RISC-V Embedded GCC"
$CXX = "$TC\bin\riscv-none-embed-g++.exe"
$CC  = "$TC\bin\riscv-none-embed-gcc.exe"

$CXXFLAGS = @("-std=c++17", "-fno-exceptions", "-fno-rtti", "-fno-threadsafe-statics",
    "-ffunction-sections", "-fdata-sections", "-Os",
    "-march=rv32imc", "-mabi=ilp32", "-msave-restore",
    "-Wall", "-DTF_LITE_STATIC_MEMORY")
$CFLAGS = @("-std=c11", "-ffunction-sections", "-fdata-sections", "-Os",
    "-march=rv32imc", "-mabi=ilp32", "-msave-restore", "-Wall")
$INCLUDES = @("-I.")

$LDFLAGS = @("-Wl,--gc-sections", "-T", "Ld/Link.ld", "-nostartfiles", "-lm", "-lc", "-lgcc")

$TFLM_SRCS = @(
    "tensorflow/lite/micro/micro_interpreter.cc",
    "tensorflow/lite/micro/micro_interpreter_graph.cc",
    "tensorflow/lite/micro/micro_interpreter_context.cc",
    "tensorflow/lite/micro/micro_allocator.cc",
    "tensorflow/lite/micro/micro_allocation_info.cc",
    "tensorflow/lite/micro/micro_context.cc",
    "tensorflow/lite/micro/micro_op_resolver.cc",
    "tensorflow/lite/micro/micro_resource_variable.cc",
    "tensorflow/lite/micro/micro_utils.cc",
    "tensorflow/lite/micro/memory_helpers.cc",
    "tensorflow/lite/micro/flatbuffer_utils.cc",
    "tensorflow/lite/micro/micro_log.cc",
    "tensorflow/lite/micro/micro_profiler.cc"
)

$ARENA_SRCS = @(
    "tensorflow/lite/micro/arena_allocator/single_arena_buffer_allocator.cc",
    "tensorflow/lite/micro/arena_allocator/persistent_arena_buffer_allocator.cc",
    "tensorflow/lite/micro/arena_allocator/non_persistent_arena_buffer_allocator.cc",
    "tensorflow/lite/micro/arena_allocator/recording_single_arena_buffer_allocator.cc",
    "tensorflow/lite/micro/memory_planner/greedy_memory_planner.cc",
    "tensorflow/lite/micro/memory_planner/linear_memory_planner.cc",
    "tensorflow/lite/micro/memory_planner/non_persistent_buffer_planner_shim.cc"
)

$KERNEL_SRCS = @(
    "tensorflow/lite/micro/kernels/fully_connected.cc",
    "tensorflow/lite/micro/kernels/fully_connected_common.cc",
    "tensorflow/lite/micro/kernels/activations.cc",
    "tensorflow/lite/micro/kernels/activations_common.cc",
    "tensorflow/lite/micro/kernels/reshape.cc",
    "tensorflow/lite/micro/kernels/reshape_common.cc",
    "tensorflow/lite/micro/kernels/kernel_util.cc",
    "tensorflow/lite/micro/kernels/micro_tensor_utils.cc"
)

$API_SRCS = @(
    "tensorflow/lite/core/api/flatbuffer_conversions.cc",
    "tensorflow/lite/core/c/common.cc",
    "tensorflow/lite/array.cc",
    "tensorflow/lite/micro/tflite_bridge/micro_error_reporter.cc",
    "tensorflow/lite/micro/tflite_bridge/flatbuffer_conversions_bridge.cc",
    "tensorflow/compiler/mlir/lite/core/api/error_reporter.cc",
    "tensorflow/compiler/mlir/lite/schema/schema_utils.cc"
)

$INT_SRCS = @(
    "tensorflow/lite/kernels/internal/quantization_util.cc",
    "tensorflow/lite/kernels/internal/portable_tensor_utils.cc",
    "tensorflow/lite/kernels/internal/common.cc",
    "tensorflow/lite/kernels/internal/tensor_ctypes.cc",
    "tensorflow/lite/kernels/internal/runtime_shape.cc",
    "tensorflow/lite/kernels/kernel_util.cc"
)

$PORT_SRCS = @("tflite_port/debug_log.cc", "tflite_port/system_setup.cc", "tflite_port/micro_time.cc")
$APP_SRCS  = @("src/main.cc")
$HAL_SRCS  = @("StdPeriphDriver/CH58x_clk.c", "StdPeriphDriver/CH58x_gpio.c",
               "StdPeriphDriver/CH58x_uart1.c", "StdPeriphDriver/CH58x_sys.c",
               "StdPeriphDriver/CH58x_pwr.c")

$ALL_CXX = $TFLM_SRCS + $ARENA_SRCS + $KERNEL_SRCS + $API_SRCS + $INT_SRCS + $PORT_SRCS + $APP_SRCS
$ALL_C   = $HAL_SRCS

$OBJS = @()
$total = $ALL_CXX.Count + $ALL_C.Count + 1

function Compile-CXX($src) {
    $obj = "build/$src.o"
    $dir = Split-Path $obj -Parent
    if (!(Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $args = $CXXFLAGS + $INCLUDES + @("-c", $src, "-o", $obj)
    & $CXX @args 2>&1
    if ($LASTEXITCODE -ne 0) { throw "CXX $src failed" }
    return $obj
}

function Compile-C($src) {
    $obj = "build/$src.o"
    $dir = Split-Path $obj -Parent
    if (!(Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $args = $CFLAGS + $INCLUDES + @("-c", $src, "-o", $obj)
    & $CC @args 2>&1
    if ($LASTEXITCODE -ne 0) { throw "CC $src failed" }
    return $obj
}

Write-Host "=== Building TFLite Micro for CH585M ===" -ForegroundColor Cyan

$n = 0
foreach ($s in $ALL_CXX) {
    $n++
    Write-Host "[$n/$total] $s" -ForegroundColor Yellow
    $OBJS += Compile-CXX $s
}
foreach ($s in $ALL_C) {
    $n++
    Write-Host "[$n/$total] $s" -ForegroundColor Yellow
    $OBJS += Compile-C $s
}

# Startup assembly
$n++
Write-Host "[$n/$total] Startup/startup_CH585.S" -ForegroundColor Yellow
$asmdir = "build/Startup"
if (!(Test-Path $asmdir)) { New-Item -ItemType Directory -Force -Path $asmdir | Out-Null }
$asm_obj = "build/Startup/startup_CH585.o"
& $CC @CFLAGS "-x" "assembler-with-cpp" "-c" "Startup/startup_CH585.S" "-o" $asm_obj
if ($LASTEXITCODE -ne 0) { throw "ASM failed" }
$OBJS += $asm_obj

# Link
Write-Host "Linking..." -ForegroundColor Green
$link_args = $CXXFLAGS + $OBJS + $LDFLAGS + @("-o", "build/mcu_demo.elf")
& $CXX @link_args 2>&1
if ($LASTEXITCODE -ne 0) { throw "Link failed" }

$size = (Get-Item "build/mcu_demo.elf").Length
Write-Host "=== SUCCESS: build/mcu_demo.elf ($size bytes) ===" -ForegroundColor Green
