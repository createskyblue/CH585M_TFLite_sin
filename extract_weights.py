"""Extract int8 model weights as C arrays for CH585M."""
import numpy as np
import tensorflow as tf

model_path = r"C:\GITHUB\STM32L496_CubeAI_DEMO\sine_calcu_int8.tflite"

interp = tf.lite.Interpreter(model_path=model_path)
interp.allocate_tensors()

# Get tensor details
details = interp.get_tensor_details()
print("// Auto-generated from sine_calcu_int8.tflite")
print(f"// Input scale={interp.get_input_details()[0]['quantization'][0]:.6f}, zp={interp.get_input_details()[0]['quantization'][1]}")
print(f"// Output scale={interp.get_output_details()[0]['quantization'][0]:.6f}, zp={interp.get_output_details()[0]['quantization'][1]}")

for d in details:
    name = d['name']
    shape = d['shape']
    dtype = d['dtype']
    try:
        data = interp.get_tensor(d['index'])
        if data.size > 0 and 'MatMul' in name or 'BiasAdd' in name or 'constant' in name:
            c_name = name.replace('/', '_').replace(';', '_').replace(':', '_')
            print(f"\n// {name} shape={list(shape)}, dtype={dtype}")
            flat = data.flatten()
            print(f"static const int8_t {c_name}[] = {{")
            for i in range(0, len(flat), 16):
                line = ", ".join(str(int(x)) for x in flat[i:i+16])
                if i + 16 < len(flat):
                    line += ","
                print(f"  {line}")
            print(f"}};")
    except:
        pass

# Also extract float model weights for comparison
print("\n// --- Float model weights (for reference) ---")
float_path = r"C:\GITHUB\STM32L496_CubeAI_DEMO\sine_calcu.tflite"
fi = tf.lite.Interpreter(model_path=float_path)
fi.allocate_tensors()
for d in fi.get_tensor_details():
    name = d['name']
    try:
        data = fi.get_tensor(d['index'])
        if data.size > 0 and ('MatMul' in name or 'BiasAdd' in name or 'constant' in name):
            print(f"// {name} shape={list(d['shape'])}, values: {data.flatten()[:5]}...")
    except:
        pass
