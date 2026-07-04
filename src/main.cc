/* TFLite Micro sin demo on CH585M */

#include "CH58x_common.h"
#include "tensorflow/lite/micro/micro_interpreter.h"
#include "tensorflow/lite/micro/micro_log.h"
#include "tensorflow/lite/micro/micro_mutable_op_resolver.h"
#include "tensorflow/lite/micro/system_setup.h"
#include "tensorflow/lite/schema/schema_generated.h"

// ---- Model embedded as C array ----
#include "model_data.h"

namespace {

using OpResolver = tflite::MicroMutableOpResolver<3>;

TfLiteStatus RegisterOps(OpResolver& op_resolver) {
  TF_LITE_ENSURE_STATUS(op_resolver.AddFullyConnected());
  TF_LITE_ENSURE_STATUS(op_resolver.AddTanh());
  TF_LITE_ENSURE_STATUS(op_resolver.AddReshape());
  return kTfLiteOk;
}

// Static arena — no heap allocation
constexpr int kTensorArenaSize = 8 * 1024;
static uint8_t tensor_arena[kTensorArenaSize] __attribute__((aligned(16)));

void RunInference() {
  const tflite::Model* model = ::tflite::GetModel(g_model_data);
  if (model->version() != TFLITE_SCHEMA_VERSION) {
    printf("Bad model version\r\n");
    return;
  }

  OpResolver op_resolver;
  if (RegisterOps(op_resolver) != kTfLiteOk) {
    printf("Op register fail\r\n");
    return;
  }

  tflite::MicroInterpreter interpreter(model, op_resolver,
                                       tensor_arena, kTensorArenaSize);
  if (interpreter.AllocateTensors() != kTfLiteOk) {
    printf("Alloc fail\r\n");
    return;
  }

  TfLiteTensor* input  = interpreter.input(0);
  TfLiteTensor* output = interpreter.output(0);

  printf("\r\n=== TFLite sin demo ===\r\n");

  // Test several inputs
  float test_x[] = {0.0f, 0.5f, 1.0f, 1.5f, 2.0f, -1.0f, 3.14f};

  for (int i = 0; i < 7; i++) {
    input->data.f[0] = test_x[i];
    if (interpreter.Invoke() != kTfLiteOk) {
      printf("Invoke fail\r\n");
      return;
    }
    float y = output->data.f[0];
    printf("x=%.2f -> y=%.6f\r\n", test_x[i], y);
  }

  printf("=== Done ===\r\n");
}

}  // namespace

extern "C" int main() {
  HSECFG_Capacitance(HSECap_18p);
  SetSysClock(SYSCLK_FREQ);

  GPIOA_SetBits(GPIO_Pin_14);
  GPIOPinRemap(ENABLE, RB_PIN_UART0);
  GPIOA_ModeCfg(GPIO_Pin_15, GPIO_ModeIN_PU);
  GPIOA_ModeCfg(GPIO_Pin_14, GPIO_ModeOut_PP_5mA);
  UART0_DefInit();
  UART0_BaudRateCfg(115200);

  DelayMs(1000);

  printf("CH585M TFLite boot\r\n");

  tflite::InitializeTarget();
  RunInference();

  while (1) {

    // printf("Are You OK?\r\n");
  }
}
