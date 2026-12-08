# Fruity Saga cheer recordings

Four offline synthetic female cheer clips: Nice move!, Amazing!, Wonderful!, Divine!
Generated locally with Kokoro ONNX 0.6.1, Kokoro v1.0 model, af_heart voice,
speed 1.12. Each clip is normalized to 0.82 peak and delivered as 24kHz mono
PCM16 WAV. No actor's identity is claimed and no third-party game audio is used.

Model: https://huggingface.co/hexgrad/Kokoro-82M (Apache-2.0 model license).
Inference: https://github.com/thewh1teagle/kokoro-onnx (MIT code license).
The app includes only the generated audio, not the model or inference runtime.
Generation script is retained in work/create-cheer-voices.py in the development
workspace. The build cache is outside the source and release folders.

Clips play through the game's effects bus, obey master/effects/volume controls,
stop during ads or backgrounding, and never speak the number of stars.
