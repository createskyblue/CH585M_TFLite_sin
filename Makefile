# TFLite Micro sin demo for CH585M (RISC-V RV32IMC)
# Using MRS GCC12 toolchain
TC = C:/MounRiver/MounRiver_Studio2/resources/app/resources/win32/components/WCH/Toolchain/RISC-V Embedded GCC12
CXX = $(TC)/bin/riscv-wch-elf-g++
CC  = $(TC)/bin/riscv-wch-elf-gcc

ARCH_FLAGS = -march=rv32imc_zba_zbb_zbc_zbs_xw -mabi=ilp32 -mcmodel=medany -msmall-data-limit=8 -mno-save-restore
OPT_FLAGS  = -fmax-errors=20 -Os -fmessage-length=0 -fsigned-char -ffunction-sections -fdata-sections -fno-common

CXXFLAGS = $(ARCH_FLAGS) $(OPT_FLAGS) -g -std=gnu++17 -fabi-version=0 \
           -fno-exceptions -fno-rtti -fno-threadsafe-statics \
           -DTF_LITE_STATIC_MEMORY -DTF_LITE_USE_GLOBAL_CMATH_FUNCTIONS
CFLAGS   = $(ARCH_FLAGS) $(OPT_FLAGS) -g -std=gnu11 -DDEBUG=0

INCLUDES = -I. -IStdPeriphDriver/inc -IRVMSIS -Ithird_party -Ithird_party/gemmlowp

LDFLAGS  = -Wl,--gc-sections -T Ld/Link.ld -nostartfiles -LStdPeriphDriver -lISP585 -lm -lc -lgcc -lstdc++ -u _printf_float

TFLM_SRCS = tensorflow/lite/micro/micro_interpreter.cc \
            tensorflow/lite/micro/micro_interpreter_graph.cc \
            tensorflow/lite/micro/micro_interpreter_context.cc \
            tensorflow/lite/micro/micro_allocator.cc \
            tensorflow/lite/micro/micro_allocation_info.cc \
            tensorflow/lite/micro/micro_context.cc \
            tensorflow/lite/micro/micro_op_resolver.cc \
            tensorflow/lite/micro/micro_resource_variable.cc \
            tensorflow/lite/micro/micro_utils.cc \
            tensorflow/lite/micro/memory_helpers.cc \
            tensorflow/lite/micro/flatbuffer_utils.cc \
            tensorflow/lite/micro/micro_log.cc \
            tensorflow/lite/micro/micro_profiler.cc

ARENA_SRCS = tensorflow/lite/micro/arena_allocator/single_arena_buffer_allocator.cc \
             tensorflow/lite/micro/arena_allocator/persistent_arena_buffer_allocator.cc \
             tensorflow/lite/micro/arena_allocator/non_persistent_arena_buffer_allocator.cc \
             tensorflow/lite/micro/arena_allocator/recording_single_arena_buffer_allocator.cc \
             tensorflow/lite/micro/memory_planner/greedy_memory_planner.cc \
             tensorflow/lite/micro/memory_planner/linear_memory_planner.cc \
             tensorflow/lite/micro/memory_planner/non_persistent_buffer_planner_shim.cc

KERNEL_SRCS = tensorflow/lite/micro/kernels/fully_connected.cc \
              tensorflow/lite/micro/kernels/fully_connected_common.cc \
              tensorflow/lite/micro/kernels/activations.cc \
              tensorflow/lite/micro/kernels/activations_common.cc \
              tensorflow/lite/micro/kernels/tanh.cc \
              tensorflow/lite/micro/kernels/reshape.cc \
              tensorflow/lite/micro/kernels/reshape_common.cc \
              tensorflow/lite/micro/kernels/kernel_util.cc \
              tensorflow/lite/micro/kernels/micro_tensor_utils.cc

API_SRCS = tensorflow/lite/core/api/flatbuffer_conversions.cc \
           tensorflow/lite/core/c/common.cc \
           tensorflow/lite/array.cc \
           tensorflow/lite/micro/tflite_bridge/micro_error_reporter.cc \
           tensorflow/lite/micro/tflite_bridge/flatbuffer_conversions_bridge.cc \
           tensorflow/compiler/mlir/lite/core/api/error_reporter.cc \
           tensorflow/compiler/mlir/lite/schema/schema_utils.cc

INT_SRCS = tensorflow/lite/kernels/internal/quantization_util.cc \
           tensorflow/lite/kernels/internal/portable_tensor_utils.cc \
           tensorflow/lite/kernels/internal/common.cc \
           tensorflow/lite/kernels/internal/tensor_ctypes.cc \
           tensorflow/lite/kernels/internal/runtime_shape.cc \
           tensorflow/lite/kernels/kernel_util.cc

PORT_SRCS = tflite_port/debug_log.cc tflite_port/system_setup.cc tflite_port/micro_time.cc

HAL_SRCS = StdPeriphDriver/CH58x_clk.c StdPeriphDriver/CH58x_gpio.c \
           StdPeriphDriver/CH58x_uart1.c StdPeriphDriver/CH58x_sys.c StdPeriphDriver/CH58x_pwr.c

APP_SRCS = src/main.cc
ASM_SRC  = Startup/startup_CH585.S

all: dirs build/mcu_demo.elf

dirs:
	mkdir -p build/tflite_port build/src build/StdPeriphDriver build/Startup
	mkdir -p build/tensorflow/lite/micro build/tensorflow/lite/micro/arena_allocator
	mkdir -p build/tensorflow/lite/micro/memory_planner build/tensorflow/lite/micro/kernels
	mkdir -p build/tensorflow/lite/micro/tflite_bridge build/tensorflow/lite/core/api
	mkdir -p build/tensorflow/lite/core/c build/tensorflow/lite/kernels/internal
	mkdir -p build/tensorflow/lite/kernels build/tensorflow/lite
	mkdir -p build/tensorflow/compiler/mlir/lite/core/api build/tensorflow/compiler/mlir/lite/schema
	mkdir -p build/tensorflow/compiler/mlir/lite/core/c

build/tflite_port/%.o: tflite_port/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/src/main.o: src/main.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/micro/%.o: tensorflow/lite/micro/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/micro/arena_allocator/%.o: tensorflow/lite/micro/arena_allocator/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/micro/memory_planner/%.o: tensorflow/lite/micro/memory_planner/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/micro/kernels/%.o: tensorflow/lite/micro/kernels/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/micro/tflite_bridge/%.o: tensorflow/lite/micro/tflite_bridge/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/core/api/%.o: tensorflow/lite/core/api/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/core/c/%.o: tensorflow/lite/core/c/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/kernels/internal/%.o: tensorflow/lite/kernels/internal/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/kernels/%.o: tensorflow/lite/kernels/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/lite/%.o: tensorflow/lite/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/compiler/mlir/lite/core/api/%.o: tensorflow/compiler/mlir/lite/core/api/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/compiler/mlir/lite/schema/%.o: tensorflow/compiler/mlir/lite/schema/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/tensorflow/compiler/mlir/lite/core/c/%.o: tensorflow/compiler/mlir/lite/core/c/%.cc
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

build/StdPeriphDriver/%.o: StdPeriphDriver/%.c
	$(CC) $(CFLAGS) $(INCLUDES) -c $< -o $@

build/Startup/startup_CH585.o: Startup/startup_CH585.S
	$(CC) $(CFLAGS) -x assembler-with-cpp -c $< -o $@

CXX_OBJS = $(patsubst %,build/%,$(TFLM_SRCS:.cc=.o) $(ARENA_SRCS:.cc=.o) $(KERNEL_SRCS:.cc=.o) $(API_SRCS:.cc=.o) $(INT_SRCS:.cc=.o) $(PORT_SRCS:.cc=.o) $(APP_SRCS:.cc=.o))
C_OBJS   = $(patsubst %,build/%,$(HAL_SRCS:.c=.o))

build/mcu_demo.elf: $(CXX_OBJS) $(C_OBJS) build/Startup/startup_CH585.o
	$(CXX) $(CXXFLAGS) $^ $(LDFLAGS) -o $@

clean:
	rm -rf build
