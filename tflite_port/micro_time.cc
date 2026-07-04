/* CH585M Platform: Timer via SysTick */
#include "tensorflow/lite/micro/micro_time.h"

extern "C" {
extern uint32_t SystemCoreClock;
}

namespace tflite {

uint32_t ticks_per_second() {
  return (SystemCoreClock / 1000) ? (SystemCoreClock / 1000) : 1;
}

uint32_t GetCurrentTimeTicks() {
  // For a real implementation, use a hardware timer counter.
  // For now, return a dummy value (profiling is optional).
  volatile uint32_t dummy = 0;
  return dummy;
}

}  // namespace tflite
